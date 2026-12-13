using AutoMapper;
using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IRepositories;
using Harmonia.Application.Interfaces.IServices;
using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;

namespace Harmonia.Application.Services;

public class PracticeAssignmentService(
    IPracticeAssignmentRepository practiceAssignmentRepository,
    ILiturgicalEventRepository liturgicalEventRepository,
    ISongRepository songRepository,
    IMusicMaterialRepository musicMaterialRepository,
    IGenericRepository<Skill> skillRepository,
    IMemberProfileRepository memberProfileRepository,
    IMemberSkillRepository memberSkillRepository,
    IPracticeSubmissionRepository practiceSubmissionRepository,
    INotificationService notificationService,
    IFileStorageService fileStorageService,
    ISystemSettingService systemSettingService,
    IChoirScopeService choirScope,
    IPracticeAudioScorer audioScorer,
    IPracticeScoreCommentService scoreCommentService,
    IScoreTimelineReader scoreTimelineReader,
    IMapper mapper) : IPracticeAssignmentService
{
    public const long MaxAudioSizeBytes = 20 * 1024 * 1024;

    // .mp4: the mobile recorder saves AAC audio in an MP4 container, the same format as .m4a.
    private static readonly string[] AudioExtensions = [".mp3", ".m4a", ".mp4", ".wav"];

    public async Task<Result<PagedList<PracticeAssignmentDto>>> SearchAsync(
        SearchPracticeAssignmentsRequest request, CancellationToken cancellationToken)
    {
        var choirIds = await choirScope.GetDirectedChoirIdsAsync(cancellationToken);
        if (request.ChoirId is { } choirId && choirIds is not null && !choirIds.Contains(choirId))
            return Result<PagedList<PracticeAssignmentDto>>.Failure(ErrorCodes.ChoirNotFound);

        var page = await practiceAssignmentRepository.SearchAsync(request, choirIds, cancellationToken);

        return Result<PagedList<PracticeAssignmentDto>>.Success(new PagedList<PracticeAssignmentDto>(
            mapper.Map<List<PracticeAssignmentDto>>(page.Items), page.PageNumber, page.PageSize, page.TotalCount));
    }

    public async Task<Result<PracticeAssignmentDto>> CreateAsync(
        CreatePracticeAssignmentRequest request, CancellationToken cancellationToken)
    {
        var referenceError = await CheckReferencesAsync(request, cancellationToken);
        if (referenceError is not null)
        {
            return Result<PracticeAssignmentDto>.Failure(referenceError);
        }

        if (await choirScope.CheckChoirForNewRecordAsync(request.ChoirId, request.EventId, cancellationToken)
            is { } choirError)
        {
            return Result<PracticeAssignmentDto>.Failure(choirError);
        }

        // Every scope stays inside the choir: All means the whole choir, targets must be its members.
        var choirMemberIds = (await choirScope.GetChoirMemberIdsAsync(request.ChoirId, cancellationToken))!;
        var choirMembers = await memberProfileRepository.ListAsync(
            x => choirMemberIds.Contains(x.Id) && x.Status == MemberStatus.Active, cancellationToken);
        var choirUserIds = choirMembers.Select(x => x.UserId).ToHashSet();
        var materialIds = MaterialIdsOf(request);
        MusicMaterial? reference = null;
        if (request.FromMeasure is not null || request.ToMeasure is not null || request.ReferenceMaterialId is not null)
        {
            var passage = await CheckPassageAsync(materialIds, request.ReferenceMaterialId, request.FromMeasure,
                request.ToMeasure, cancellationToken);
            if (!passage.IsSuccess) return Result<PracticeAssignmentDto>.Failure(passage.Code!);
            reference = passage.Value;
        }

        var assignment = new PracticeAssignment
        {
            Id = Guid.NewGuid(),
            ChoirId = request.ChoirId,
            EventId = request.EventId,
            SongId = request.SongId,
            MaterialId = materialIds.Count > 0 ? materialIds[0] : null,
            FromMeasure = request.FromMeasure,
            ToMeasure = request.ToMeasure,
            ReferenceMaterialId = reference?.Id,
            ReferenceFileRevision = reference?.FileRevision,
            Title = request.Title,
            Instruction = request.Instruction,
            Scope = request.Scope,
            Kind = request.Kind,
            DueDate = request.DueDate,
            Materials = materialIds
                .Select((id, i) => new PracticeAssignmentMaterial { Id = Guid.NewGuid(), MaterialId = id, DisplayOrder = i })
                .ToList(),
        };

        List<Guid> recipientUserIds;
        switch (request.Scope)
        {
            case AssignmentScope.SkillGroup:
            {
                var skillIds = request.SkillIds!.Distinct().ToList();
                var skills = await skillRepository.ListAsync(x => skillIds.Contains(x.Id), cancellationToken);
                if (skills.Count != skillIds.Count)
                {
                    return Result<PracticeAssignmentDto>.Failure(ErrorCodes.SkillNotFound);
                }

                if (skills.Any(x => !x.IsActive))
                {
                    return Result<PracticeAssignmentDto>.Failure(ErrorCodes.SkillInactive);
                }

                assignment.Targets = skillIds
                    .Select(id => new PracticeAssignmentTarget { Id = Guid.NewGuid(), TargetType = TargetType.Skill, SkillId = id })
                    .ToList();
                recipientUserIds = (await memberSkillRepository.GetActiveMemberUserIdsBySkillsAsync(skillIds, cancellationToken))
                    .Where(choirUserIds.Contains)
                    .ToList();
                break;
            }

            case AssignmentScope.Individual:
            {
                var memberIds = request.MemberIds!.Distinct().ToList();
                var members = choirMembers.Where(x => memberIds.Contains(x.Id)).ToList();

                // An inactive or departed member, or one outside the choir, counts as missing, same as an unknown id.
                if (members.Count != memberIds.Count)
                {
                    return Result<PracticeAssignmentDto>.Failure(ErrorCodes.MemberNotFound);
                }

                assignment.Targets = memberIds
                    .Select(id => new PracticeAssignmentTarget { Id = Guid.NewGuid(), TargetType = TargetType.Member, MemberId = id })
                    .ToList();
                recipientUserIds = members.Select(x => x.UserId).ToList();
                break;
            }

            default:
                recipientUserIds = choirUserIds.ToList();
                break;
        }

        if (recipientUserIds.Count == 0)
        {
            return Result<PracticeAssignmentDto>.Failure(ErrorCodes.PracticeAssignmentNoRecipients);
        }

        await practiceAssignmentRepository.AddAsync(assignment, cancellationToken);
        await practiceAssignmentRepository.SaveChangesAsync(cancellationToken);

        await notificationService.SendAsync(
            new SendNotificationRequest(
                Type: NotificationType.AssignmentNotice,
                Title: "Bài tập mới",
                Content: $"Bạn có bài tập mới: {assignment.Title}.",
                RecipientUserIds: recipientUserIds,
                ReferenceType: nameof(PracticeAssignment),
                ReferenceId: assignment.Id),
            cancellationToken);

        var dto = mapper.Map<PracticeAssignmentDto>(assignment);
        dto.RecipientCount = recipientUserIds.Count;
        return Result<PracticeAssignmentDto>.Success(dto);
    }

    public async Task<Result<PracticeAssignmentDto>> UpdateAsync(
        Guid id, UpdatePracticeAssignmentRequest request, CancellationToken cancellationToken)
    {
        var assignment = await practiceAssignmentRepository.GetForUpdateAsync(id, cancellationToken);
        if (assignment is null || !await choirScope.CanManageChoirAsync(assignment.ChoirId, cancellationToken))
        {
            return Result<PracticeAssignmentDto>.Failure(ErrorCodes.PracticeAssignmentNotFound);
        }

        // Checked only when the date moves, so an overdue assignment can still be retitled.
        if (request.DueDate != assignment.DueDate && request.DueDate <= DateTime.UtcNow)
        {
            return Result<PracticeAssignmentDto>.Failure(ErrorCodes.PracticeDueDateInPast);
        }

        // Checked only when the date moves, so an older assignment due after its event can still be retitled.
        if (request.DueDate != assignment.DueDate && assignment.EventId is { } eventId
            && await liturgicalEventRepository.GetByIdAsync(eventId, cancellationToken) is { } liturgicalEvent
            && IsDueAfterEvent(request.DueDate, liturgicalEvent))
        {
            return Result<PracticeAssignmentDto>.Failure(ErrorCodes.PracticeDueDateAfterEvent);
        }

        var setsPassage = request.FromMeasure is not null || request.ToMeasure is not null || request.ReferenceMaterialId is not null;
        var changesPassage = setsPassage || (request.ClearPassage && assignment.FromMeasure is not null);
        if (request.ClearPassage && setsPassage)
            return Result<PracticeAssignmentDto>.Failure(ErrorCodes.PracticePassageInvalid);
        if (changesPassage)
        {
            if (await practiceAssignmentRepository.HasSubmissionsAsync(assignment.Id, cancellationToken))
                return Result<PracticeAssignmentDto>.Failure(ErrorCodes.PracticeAssignmentHasSubmissions);

            MusicMaterial? reference = null;
            if (setsPassage)
            {
                var materialIds = assignment.Materials.Select(m => m.MaterialId).ToList();
                var passage = await CheckPassageAsync(materialIds, request.ReferenceMaterialId ?? assignment.ReferenceMaterialId,
                    request.FromMeasure, request.ToMeasure, cancellationToken);
                if (!passage.IsSuccess) return Result<PracticeAssignmentDto>.Failure(passage.Code!);
                reference = passage.Value;
            }
            assignment.FromMeasure = request.FromMeasure;
            assignment.ToMeasure = request.ToMeasure;
            assignment.ReferenceMaterialId = reference?.Id;
            assignment.ReferenceFileRevision = reference?.FileRevision;
        }

        assignment.Title = request.Title;
        assignment.Instruction = request.Instruction;
        assignment.DueDate = request.DueDate;
        if (request.Kind is { } kind) assignment.Kind = kind;
        if (changesPassage)
        {
            if (!await practiceAssignmentRepository.TrySavePassageChangesAsync(id, cancellationToken))
                return Result<PracticeAssignmentDto>.Failure(ErrorCodes.PracticeAssignmentHasSubmissions);
        }
        else
        {
            await practiceAssignmentRepository.SaveChangesAsync(cancellationToken);
        }

        return Result<PracticeAssignmentDto>.Success(mapper.Map<PracticeAssignmentDto>(assignment));
    }

    public async Task<Result> DeleteAsync(Guid id, CancellationToken cancellationToken)
    {
        var assignment = await practiceAssignmentRepository.GetForUpdateAsync(id, cancellationToken);
        if (assignment is null || !await choirScope.CanManageChoirAsync(assignment.ChoirId, cancellationToken))
        {
            return Result.Failure(ErrorCodes.PracticeAssignmentNotFound);
        }

        // Submissions cascade with the assignment, so a member's recording would be lost.
        if (await practiceAssignmentRepository.HasSubmissionsAsync(id, cancellationToken))
        {
            return Result.Failure(ErrorCodes.PracticeAssignmentHasSubmissions);
        }

        practiceAssignmentRepository.Remove(assignment);
        await practiceAssignmentRepository.SaveChangesAsync(cancellationToken);
        return Result.Success();
    }

    public async Task<Result<PagedList<PracticeAssignmentDetailDto>>> GetMineAsync(
        Guid userId, SearchMyPracticeAssignmentsRequest request, CancellationToken cancellationToken)
    {
        var member = await memberProfileRepository.GetByUserIdAsync(userId, cancellationToken);
        if (member is null) return Result<PagedList<PracticeAssignmentDetailDto>>.Failure(ErrorCodes.MemberNotFound);

        var page = await practiceAssignmentRepository.GetForMemberAsync(member.Id, request, cancellationToken);
        var items = mapper.Map<List<PracticeAssignmentDetailDto>>(page.Items);
        await FillCanSubmitAsync(items, cancellationToken);
        return Result<PagedList<PracticeAssignmentDetailDto>>.Success(new PagedList<PracticeAssignmentDetailDto>(
            items, page.PageNumber, page.PageSize, page.TotalCount));
    }

    public async Task<Result<PracticeAssignmentDetailDto>> GetMineByIdAsync(
        Guid userId, Guid id, CancellationToken cancellationToken)
    {
        var member = await memberProfileRepository.GetByUserIdAsync(userId, cancellationToken);
        if (member is null) return Result<PracticeAssignmentDetailDto>.Failure(ErrorCodes.MemberNotFound);

        var assignment = await practiceAssignmentRepository.GetByIdForMemberAsync(id, member.Id, cancellationToken);
        if (assignment is null) return Result<PracticeAssignmentDetailDto>.Failure(ErrorCodes.PracticeAssignmentNotFound);

        var dto = mapper.Map<PracticeAssignmentDetailDto>(assignment);
        await FillCanSubmitAsync([dto], cancellationToken);
        return Result<PracticeAssignmentDetailDto>.Success(dto);
    }

    // Reads the setting once per request; the rule itself is CannotSubmitCode, shared with SubmitAsync.
    private async Task FillCanSubmitAsync(List<PracticeAssignmentDetailDto> items, CancellationToken cancellationToken)
    {
        if (items.Count == 0) return;

        var allowLate = await systemSettingService.GetBoolAsync(SystemSettingKeys.PracticeAllowLateSubmission, cancellationToken);
        var now = DateTime.UtcNow;
        foreach (var item in items)
        {
            item.CannotSubmitReason = CannotSubmitCode(item.LatestSubmissionStatus, now > item.DueDate, allowLate);
            item.CanSubmit = item.CannotSubmitReason is null;
        }
    }

    // A late recording is still counted as overdue in progress and reports; the setting only lets it in.
    private static string? CannotSubmitCode(SubmissionStatus? latestStatus, bool isPastDue, bool allowLate)
    {
        if (latestStatus == SubmissionStatus.Passed) return ErrorCodes.PracticeSubmissionAlreadyPassed;
        return isPastDue && !allowLate ? ErrorCodes.PracticeSubmissionPastDue : null;
    }

    public async Task<Result<MyPracticeAssignmentCountsResponse>> GetMyCountsAsync(
        Guid userId, CancellationToken cancellationToken)
    {
        var member = await memberProfileRepository.GetByUserIdAsync(userId, cancellationToken);
        if (member is null) return Result<MyPracticeAssignmentCountsResponse>.Failure(ErrorCodes.MemberNotFound);

        // ponytail: counts in memory over one row per assignment; move to SQL GROUP BY if a member ever gets thousands.
        var progress = await practiceAssignmentRepository.GetProgressForMemberAsync(member.Id, cancellationToken);
        var now = DateTime.UtcNow;

        return Result<MyPracticeAssignmentCountsResponse>.Success(new MyPracticeAssignmentCountsResponse(
            Total: progress.Count,
            NotSubmitted: progress.Count(x => x.LatestStatus is null),
            Submitted: progress.Count(x => x.LatestStatus == SubmissionStatus.Submitted),
            NeedsRevision: progress.Count(x => x.LatestStatus == SubmissionStatus.NeedsRevision),
            Passed: progress.Count(x => x.LatestStatus == SubmissionStatus.Passed),
            Overdue: progress.Count(x => PracticeAssignment.IsOverdue(x.DueDate, x.LatestStatus, now))));
    }

    public async Task<Result<PracticeSubmissionDto>> SubmitAsync(
        Guid userId, Guid assignmentId, CreatePracticeSubmissionRequest request, FileContent? file,
        CancellationToken cancellationToken)
    {
        var member = await memberProfileRepository.GetByUserIdAsync(userId, cancellationToken);
        if (member is null) return Result<PracticeSubmissionDto>.Failure(ErrorCodes.MemberNotFound);

        // Same scope as GetMineAsync: an assignment the member does not receive is reported as missing.
        var assignment = await practiceAssignmentRepository.GetByIdForMemberAsync(assignmentId, member.Id, cancellationToken);
        if (assignment is null) return Result<PracticeSubmissionDto>.Failure(ErrorCodes.PracticeAssignmentNotFound);

        // Cancelling the event kept only assignments that already have recordings, as history.
        if (assignment.LiturgicalEvent?.Status == EventStatus.Cancelled)
            return Result<PracticeSubmissionDto>.Failure(ErrorCodes.LiturgicalEventCancelled);

        // Submissions holds only the member's newest attempt.
        var latest = assignment.Submissions.MaxBy(x => x.AttemptNo);
        var isPastDue = DateTime.UtcNow > assignment.DueDate;
        // The setting is read only when it can matter.
        var allowLate = isPastDue
            && await systemSettingService.GetBoolAsync(SystemSettingKeys.PracticeAllowLateSubmission, cancellationToken);
        if (CannotSubmitCode(latest?.Status, isPastDue, allowLate) is { } cannotSubmit)
            return Result<PracticeSubmissionDto>.Failure(cannotSubmit);

        if (CheckAudio(file) is { } fileError) return Result<PracticeSubmissionDto>.Failure(fileError);

        var upload = await fileStorageService.UploadAsync(
            file!.Content, file.FileName, "practice-submissions", isPrivate: true, cancellationToken);
        if (!upload.IsSuccess) return Result<PracticeSubmissionDto>.Failure(upload.Code!);

        var submission = new PracticeSubmission
        {
            Id = Guid.NewGuid(),
            PracticeAssignmentId = assignment.Id,
            MemberId = member.Id,
            AudioPublicId = upload.Value!.PublicId,
            DurationSeconds = request.DurationSeconds,
            AttemptNo = (latest?.AttemptNo ?? 0) + 1,
            SubmittedAt = DateTime.UtcNow,
            Status = SubmissionStatus.Submitted,
        };

        bool added;
        try
        {
            added = await practiceSubmissionRepository.TryAddAsync(submission, cancellationToken);
        }
        catch
        {
            // No row points at the file, so remove it rather than leave an orphan in storage.
            await fileStorageService.DeleteAsync(submission.AudioPublicId, isPrivate: true, CancellationToken.None);
            throw;
        }

        if (!added)
        {
            await fileStorageService.DeleteAsync(submission.AudioPublicId, isPrivate: true, CancellationToken.None);
            return Result<PracticeSubmissionDto>.Failure(ErrorCodes.PracticeSubmissionConflict);
        }

        var dto = mapper.Map<PracticeSubmissionDto>(submission);
        dto.AudioUrl = fileStorageService.GetSignedUrl(submission.AudioPublicId);
        return Result<PracticeSubmissionDto>.Success(dto);
    }

    /// <summary>Extension and size come from the server-side upload; the client's Content-Type is never trusted.</summary>
    public async Task<Result<PracticeAudioScoreResponse>> ScoreMyRecordingAsync(
        Guid userId, Guid assignmentId, FileContent? file, CancellationToken cancellationToken)
    {
        var member = await memberProfileRepository.GetByUserIdAsync(userId, cancellationToken);
        if (member is null) return Result<PracticeAudioScoreResponse>.Failure(ErrorCodes.MemberNotFound);

        // Same scope as SubmitAsync; due date and status do not matter, nothing is stored.
        var assignment = await practiceAssignmentRepository.GetByIdForMemberAsync(assignmentId, member.Id, cancellationToken);
        if (assignment is null) return Result<PracticeAudioScoreResponse>.Failure(ErrorCodes.PracticeAssignmentNotFound);

        if (assignment.Kind == PracticeKind.Other)
            return Result<PracticeAudioScoreResponse>.Failure(ErrorCodes.PracticeScoringNotApplicable);

        if (CheckAudio(file) is { } fileError) return Result<PracticeAudioScoreResponse>.Failure(fileError);

        // The director's kind wins; with Any, a member reached only through instrument skills gets chords scored.
        var asInstrument = assignment.Kind switch
        {
            PracticeKind.Vocal => false,
            PracticeKind.Instrument => true,
            _ => await practiceAssignmentRepository.IsInstrumentOnlyForMemberAsync(assignment.Id, member.Id, cancellationToken),
        };

        var material = await practiceAssignmentRepository.GetScoringReferenceAsync(
            assignment.Id, assignment.ReferenceMaterialId, cancellationToken);
        if (assignment.ReferenceFileRevision is { } revision && material?.FileRevision != revision)
            return Result<PracticeAudioScoreResponse>.Failure(ErrorCodes.PracticeReferenceChanged);
        if (material?.PlaybackNotesPublicId is not { } notesId)
            return Result<PracticeAudioScoreResponse>.Failure(ErrorCodes.PracticeReferenceMissing);

        // A singer is scored against their own voice part when the reference names it.
        List<Skill> parts = asInstrument
            ? []
            : await practiceAssignmentRepository.GetVocalSkillsForMemberAsync(assignment.Id, member.Id, cancellationToken);

        var score = await audioScorer.ScoreAsync(
            file!.Content, file.FileName, fileStorageService.GetSignedUrl(notesId), asInstrument,
            parts.Select(x => x.Name).ToList(), cancellationToken, PracticeScoreReferenceOptions.From(assignment, material, parts));
        return await scoreCommentService.AddCommentAsync(score, assignment.Title, assignment.Instruction,
            isForDirector: false, cancellationToken);
    }

    private static string? CheckAudio(FileContent? file)
    {
        if (file is null || file.Length == 0) return ErrorCodes.PracticeAudioRequired;

        var extension = Path.GetExtension(file.FileName).ToLowerInvariant();
        if (!AudioExtensions.Contains(extension)) return ErrorCodes.PracticeAudioTypeNotAllowed;

        return file.Length > MaxAudioSizeBytes ? ErrorCodes.PracticeAudioTooLarge : null;
    }

    /// <summary>True when a UTC due date falls after the event starts (its date and time are Vietnam wall clock).</summary>
    private static bool IsDueAfterEvent(DateTime dueDateUtc, LiturgicalEvent liturgicalEvent) =>
        dueDateUtc > VietnamTime.ToUtc(liturgicalEvent.EventDate.ToDateTime(liturgicalEvent.Time));

    /// <summary>Returns the error code of the first optional reference that is missing or unusable, or null.</summary>
    private async Task<string?> CheckReferencesAsync(
        CreatePracticeAssignmentRequest request, CancellationToken cancellationToken)
    {
        if (request.EventId is { } eventId)
        {
            var liturgicalEvent = await liturgicalEventRepository.GetByIdAsync(eventId, cancellationToken);
            if (liturgicalEvent is null) return ErrorCodes.LiturgicalEventNotFound;
            if (liturgicalEvent.Status == EventStatus.Cancelled) return ErrorCodes.LiturgicalEventCancelled;
            if (IsDueAfterEvent(request.DueDate, liturgicalEvent)) return ErrorCodes.PracticeDueDateAfterEvent;
        }

        if (request.SongId is { } songId)
        {
            var song = await songRepository.GetByIdAsync(songId, cancellationToken);
            if (song is null) return ErrorCodes.SongNotFound;
            if (!song.IsActive) return ErrorCodes.SongInactive;
        }

        return await CheckMaterialsAsync(request, cancellationToken);
    }

    /// <summary>MATERIAL_NOT_FOUND when a listed material is missing, inactive or belongs to another song; else null.</summary>
    private async Task<string?> CheckMaterialsAsync(
        CreatePracticeAssignmentRequest request, CancellationToken cancellationToken)
    {
        var materialIds = MaterialIdsOf(request);
        if (materialIds.Count == 0) return null;

        var materials = await musicMaterialRepository.ListAsync(x => materialIds.Contains(x.Id), cancellationToken);
        return materials.Count != materialIds.Count
            || materials.Any(m => !m.IsActive || (request.SongId.HasValue && m.SongId != request.SongId))
            ? ErrorCodes.MaterialNotFound
            : null;
    }

    /// <summary>MaterialIds when sent, else the older single MaterialId; duplicates dropped, order kept.</summary>
    private static List<Guid> MaterialIdsOf(CreatePracticeAssignmentRequest request) =>
        (request.MaterialIds ?? (request.MaterialId is { } id ? [id] : [])).Distinct().ToList();

    private async Task<Result<MusicMaterial>> CheckPassageAsync(
        List<Guid> materialIds, Guid? selectedId, int? from, int? to, CancellationToken cancellationToken)
    {
        if (from is null or < 1 || to is null || from > to)
            return Result<MusicMaterial>.Failure(ErrorCodes.PracticePassageInvalid);

        var candidates = await musicMaterialRepository.ListAsync(m => materialIds.Contains(m.Id)
            && (selectedId == null || m.Id == selectedId) && m.IsActive
            && m.MaterialType == MaterialType.InteractiveScore && m.PlaybackNotesPublicId != null, cancellationToken);
        if (candidates.Count != 1)
            return Result<MusicMaterial>.Failure(ErrorCodes.PracticePassageInvalid);

        var material = candidates[0];
        var timeline = await scoreTimelineReader.ReadAsync(
            fileStorageService.GetSignedUrl(material.PlaybackNotesPublicId!), cancellationToken);
        if (!timeline.IsSuccess) return Result<MusicMaterial>.Failure(timeline.Code!);

        return timeline.Value!.TryGetWindow(from.Value, to.Value, out _)
            ? Result<MusicMaterial>.Success(material)
            : Result<MusicMaterial>.Failure(ErrorCodes.PracticePassageInvalid);
    }
}
