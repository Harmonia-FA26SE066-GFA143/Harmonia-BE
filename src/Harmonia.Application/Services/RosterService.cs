using AutoMapper;
using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IRepositories;
using Harmonia.Application.Interfaces.IServices;
using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;

namespace Harmonia.Application.Services;

public class RosterService(
    IServiceRosterRepository rosterRepository,
    IRosterSuggestionGenerator suggestionGenerator,
    ICurrentUserService currentUser,
    INotificationService notificationService,
    ISystemSettingService systemSettingService,
    IChoirScopeService choirScope,
    IRehearsalRepository rehearsalRepository,
    IMapper mapper) : IRosterService
{
    private sealed record Candidate(Guid MemberId, int RecentServiceCount);

    /// <summary>One requirement of the event: Item is null for a whole-service one (organist, conductor...).</summary>
    private sealed record Need(SongListItem? Item, Guid SkillId, Skill Skill, int RequiredCount);

    /// <summary>One requirement still to be staffed; Candidates are ordered best first for the rule-based fill.</summary>
    private sealed record Slot(string Code, Need Need, int ManualCount, List<Candidate> Candidates)
    {
        public int NeededCount => Math.Max(0, Need.RequiredCount - ManualCount);

        public List<Guid> Picked { get; } = [];
    }

    public async Task<Result<RosterSuggestionResponse>> SuggestAsync(SuggestServiceRosterRequest request, CancellationToken cancellationToken)
    {
        var liturgicalEvent = await rosterRepository.GetEventWithRosterAsync(request.EventId, cancellationToken);
        if (liturgicalEvent is null) return Result<RosterSuggestionResponse>.Failure(ErrorCodes.LiturgicalEventNotFound);
        if (await choirScope.CheckCanLeadEventAsync(liturgicalEvent.Id, ErrorCodes.LiturgicalEventNotFound, cancellationToken)
            is { } scopeError)
            return Result<RosterSuggestionResponse>.Failure(scopeError);
        if (EventNotEditableCode(liturgicalEvent) is { } eventError) return Result<RosterSuggestionResponse>.Failure(eventError);

        // Whole-service requirements can be staffed before the song list is approved; song ones cannot.
        var songList = await rosterRepository.GetApprovedSongListAsync(request.EventId, cancellationToken);
        if (songList is null && liturgicalEvent.PersonnelRequirements.Count == 0)
            return Result<RosterSuggestionResponse>.Failure(ErrorCodes.RosterSongListNotApproved);

        var roster = liturgicalEvent.ServiceRoster;
        var wholeServiceLocked = roster?.WholeServiceFinalizedAt is not null;

        // Locked whole-service lines are neither re-picked nor reported here.
        var requirements = CollectNeeds(liturgicalEvent, songList).Where(x => x.Item is not null || !wholeServiceLocked).ToList();
        if (requirements.Count == 0) return Result<RosterSuggestionResponse>.Failure(ErrorCodes.RosterNoPersonnelRequirement);

        if (roster is { Status: RosterStatus.Finalized }) return Result<RosterSuggestionResponse>.Failure(ErrorCodes.RosterAlreadyFinalized);

        var slots = await BuildSlotsAsync(liturgicalEvent, requirements, roster, cancellationToken);
        var isAiGenerated = await PickWithAiAsync(slots, cancellationToken);
        FillByRules(slots);

        if (roster is null)
        {
            roster = new ServiceRoster { Id = Guid.NewGuid(), EventId = liturgicalEvent.Id };
            await rosterRepository.AddAsync(roster, cancellationToken);
        }

        roster.Status = RosterStatus.Suggested;
        roster.GeneratedAt = DateTime.UtcNow;
        roster.GeneratedBy = currentUser.UserId;

        // Replaced lines stay as history even when they came from a suggestion.
        foreach (var old in roster.Assignments
                     .Where(x => x.Source == AssignmentSource.Suggested && x.Status == RosterAssignmentStatus.Active
                         && (x.SongListItemId is not null || !wholeServiceLocked))
                     .ToList())
            roster.Assignments.Remove(old);

        foreach (var slot in slots)
        {
            foreach (var memberId in slot.Picked)
            {
                roster.Assignments.Add(new RosterAssignment
                {
                    RosterId = roster.Id,
                    MemberId = memberId,
                    SkillId = slot.Need.SkillId,
                    SongListItemId = slot.Need.Item?.Id,
                    Source = AssignmentSource.Suggested,
                });
            }
        }

        await rosterRepository.SaveChangesAsync(cancellationToken);

        var assignments = await rosterRepository.GetAssignmentsAsync(roster.Id, cancellationToken);
        return Result<RosterSuggestionResponse>.Success(new RosterSuggestionResponse
        {
            RosterId = roster.Id,
            EventId = liturgicalEvent.Id,
            Status = roster.Status,
            GeneratedAt = roster.GeneratedAt,
            IsAiGenerated = isAiGenerated,
            Assignments = await ToAssignmentDtosAsync(liturgicalEvent, assignments, cancellationToken),
            Shortages = slots
                .Where(x => x.Picked.Count < x.NeededCount)
                .Select(x => ToShortage(x.Need, x.ManualCount + x.Picked.Count))
                .ToList(),
        });
    }

    public async Task<Result<List<RosterShortageDto>>> GetShortagesAsync(Guid eventId, CancellationToken cancellationToken)
    {
        var liturgicalEvent = await rosterRepository.GetEventWithRosterAsync(eventId, cancellationToken);
        if (liturgicalEvent is null || !await choirScope.CanViewEventAsync(eventId, cancellationToken))
            return Result<List<RosterShortageDto>>.Failure(ErrorCodes.LiturgicalEventNotFound);

        var songList = await rosterRepository.GetApprovedSongListAsync(eventId, cancellationToken);
        // Nothing to staff yet is a normal state of a new event, so no shortage rather than an error (B39).
        if (songList is null && liturgicalEvent.PersonnelRequirements.Count == 0)
            return Result<List<RosterShortageDto>>.Success([]);

        var assignments = liturgicalEvent.ServiceRoster?.Assignments.Where(x => x.Status == RosterAssignmentStatus.Active).ToList() ?? [];

        return Result<List<RosterShortageDto>>.Success(ComputeShortages(liturgicalEvent, songList, assignments));
    }

    public async Task<Result<ServiceRosterDto>> GetByEventAsync(Guid eventId, CancellationToken cancellationToken)
    {
        var liturgicalEvent = await rosterRepository.GetEventWithRosterAsync(eventId, cancellationToken);
        if (liturgicalEvent is null || !await choirScope.CanViewEventAsync(eventId, cancellationToken))
            return Result<ServiceRosterDto>.Failure(ErrorCodes.LiturgicalEventNotFound);
        if (liturgicalEvent.ServiceRoster is not { } roster) return Result<ServiceRosterDto>.Failure(ErrorCodes.RosterNotFound);

        var assignments = await rosterRepository.GetAssignmentsAsync(roster.Id, cancellationToken);
        var songList = await rosterRepository.GetApprovedSongListAsync(eventId, cancellationToken);

        var dto = mapper.Map<ServiceRosterDto>(roster);
        dto.Assignments = await ToAssignmentDtosAsync(liturgicalEvent, assignments, cancellationToken);
        dto.Shortages = ComputeShortages(liturgicalEvent, songList, assignments);
        return Result<ServiceRosterDto>.Success(dto);
    }

    public async Task<bool> HasAssignedMemberTimeConflictAsync(
        Guid eventId, DateOnly date, TimeOnly time, Guid locationId, CancellationToken cancellationToken)
    {
        var roster = (await rosterRepository.GetEventWithRosterAsync(eventId, cancellationToken))?.ServiceRoster;
        var memberIds = roster?.Assignments
            .Where(x => x.Status == RosterAssignmentStatus.Active)
            .Select(x => x.MemberId)
            .Distinct()
            .ToList() ?? [];
        if (memberIds.Count == 0) return false;

        return (await FindMembersServingNearAsync(memberIds, eventId, date, time, locationId, cancellationToken)).Count > 0;
    }

    public async Task<IReadOnlyCollection<Guid>> GetMembersServingNearAsync(
        LiturgicalEvent liturgicalEvent, IReadOnlyCollection<Guid> memberIds, CancellationToken cancellationToken)
    {
        if (memberIds.Count == 0) return [];

        return await FindMembersServingNearAsync(memberIds, liturgicalEvent, cancellationToken);
    }

    public async Task<Result<ServiceRosterDto>> FinalizeAsync(Guid rosterId, CancellationToken cancellationToken)
    {
        var roster = await rosterRepository.GetRosterWithEventAsync(rosterId, cancellationToken);
        if (roster is null) return Result<ServiceRosterDto>.Failure(ErrorCodes.RosterNotFound);
        if (await choirScope.CheckCanLeadEventAsync(roster.EventId, ErrorCodes.RosterNotFound, cancellationToken)
            is { } scopeError)
            return Result<ServiceRosterDto>.Failure(scopeError);
        if (NotFinalizableCode(roster) is { } rosterError) return Result<ServiceRosterDto>.Failure(rosterError);

        var songList = await rosterRepository.GetApprovedSongListAsync(roster.EventId, cancellationToken);
        if (songList is null) return Result<ServiceRosterDto>.Failure(ErrorCodes.RosterSongListNotApproved);

        var assignments = await rosterRepository.GetAssignmentsWithEligibilityAsync(roster.Id, roster.EventId, cancellationToken);
        var eventMemberIds = await choirScope.GetEventMemberIdsAsync(roster.EventId, cancellationToken);
        if (FirstIneligible(assignments, eventMemberIds) is { } ineligible)
            return Result<ServiceRosterDto>.Failure(
                ineligible.Code, $"Assignment {ineligible.AssignmentId} is no longer valid.",
                new Dictionary<string, string> { ["assignmentId"] = ineligible.AssignmentId.ToString() });

        roster.Status = RosterStatus.Finalized;
        roster.FinalizedAt = DateTime.UtcNow;
        roster.FinalizedBy = currentUser.UserId;
        await rosterRepository.SaveChangesAsync(cancellationToken);

        // Owner decision 2026-12-03: finalizing announces at once, to members not told yet; the roster stays finalized
        // if this fails, and the director can still send from POST .../notifications.
        if ((await SendNotificationsAsync(roster.Id, new SendRosterNotificationsRequest(), cancellationToken)).IsSuccess)
        {
            assignments = await rosterRepository.GetAssignmentsWithEligibilityAsync(roster.Id, roster.EventId, cancellationToken);
        }

        var dto = mapper.Map<ServiceRosterDto>(roster);
        dto.Assignments = await ToAssignmentDtosAsync(roster.LiturgicalEvent, assignments, cancellationToken);
        dto.Shortages = ComputeShortages(roster.LiturgicalEvent, songList, assignments);
        return Result<ServiceRosterDto>.Success(dto);
    }

    public async Task<Result<ServiceRosterDto>> FinalizeWholeServiceAsync(Guid rosterId, CancellationToken cancellationToken)
    {
        var roster = await rosterRepository.GetRosterWithEventAsync(rosterId, cancellationToken);
        if (roster is null) return Result<ServiceRosterDto>.Failure(ErrorCodes.RosterNotFound);
        if (await choirScope.CheckCanLeadEventAsync(roster.EventId, ErrorCodes.RosterNotFound, cancellationToken)
            is { } scopeError)
            return Result<ServiceRosterDto>.Failure(scopeError);
        if (NotFinalizableCode(roster) is { } rosterError) return Result<ServiceRosterDto>.Failure(rosterError);
        if (roster.WholeServiceFinalizedAt is not null) return Result<ServiceRosterDto>.Failure(ErrorCodes.RosterAlreadyFinalized);
        if (roster.LiturgicalEvent.PersonnelRequirements.Count == 0)
            return Result<ServiceRosterDto>.Failure(ErrorCodes.RosterNoPersonnelRequirement);

        var assignments = await rosterRepository.GetAssignmentsWithEligibilityAsync(roster.Id, roster.EventId, cancellationToken);
        var eventMemberIds = await choirScope.GetEventMemberIdsAsync(roster.EventId, cancellationToken);
        if (FirstIneligible(assignments.Where(x => x.SongListItemId is null), eventMemberIds) is { } ineligible)
            return Result<ServiceRosterDto>.Failure(
                ineligible.Code, $"Assignment {ineligible.AssignmentId} is no longer valid.",
                new Dictionary<string, string> { ["assignmentId"] = ineligible.AssignmentId.ToString() });

        roster.WholeServiceFinalizedAt = DateTime.UtcNow;
        await rosterRepository.SaveChangesAsync(cancellationToken);

        var songList = await rosterRepository.GetApprovedSongListAsync(roster.EventId, cancellationToken);
        var dto = mapper.Map<ServiceRosterDto>(roster);
        dto.Assignments = await ToAssignmentDtosAsync(roster.LiturgicalEvent, assignments, cancellationToken);
        dto.Shortages = ComputeShortages(roster.LiturgicalEvent, songList, assignments);
        return Result<ServiceRosterDto>.Success(dto);
    }

    /// <summary>
    /// First line whose member has since left the parish or the serving choirs, lost the skill (suggested lines only:
    /// the director may hand-pick someone without it) or withdrawn from the event, with the code to report; null when
    /// every line is still valid. Lines must come from
    /// GetAssignmentsWithEligibilityAsync; eventMemberIds is null for an event with no choirs.
    /// </summary>
    private static (string Code, Guid AssignmentId)? FirstIneligible(
        IEnumerable<RosterAssignment> assignments, IReadOnlyCollection<Guid>? eventMemberIds)
    {
        foreach (var assignment in assignments)
        {
            var code = assignment switch
            {
                _ when eventMemberIds is not null && !eventMemberIds.Contains(assignment.MemberId) => ErrorCodes.MemberNotFound,
                { Member.Status: not MemberStatus.Active } => ErrorCodes.MemberNotActive,
                { Source: AssignmentSource.Suggested } when !assignment.Member.MemberSkills.Any(s => s.SkillId == assignment.SkillId) =>
                    ErrorCodes.RosterAssignmentMemberSkillNotApproved,
                { Member.EventParticipations.Count: 0 } => ErrorCodes.RosterAssignmentMemberNotConfirmed,
                _ => null,
            };
            if (code is not null) return (code, assignment.Id);
        }

        return null;
    }

    public async Task<Result> ReopenAsync(Guid rosterId, CancellationToken cancellationToken)
    {
        var roster = await rosterRepository.GetRosterForNotificationAsync(rosterId, cancellationToken);
        if (roster is null) return Result.Failure(ErrorCodes.RosterNotFound);
        if (await choirScope.CheckCanLeadEventAsync(roster.EventId, ErrorCodes.RosterNotFound, cancellationToken)
            is { } scopeError)
            return Result.Failure(scopeError);
        if (EventNotEditableCode(roster.LiturgicalEvent) is { } eventError) return Result.Failure(eventError);
        if (roster.Status != RosterStatus.Finalized && roster.WholeServiceFinalizedAt is null)
            return Result.Failure(ErrorCodes.RosterNotFinalized);

        roster.Status = RosterStatus.Draft;
        roster.FinalizedAt = null;
        roster.FinalizedBy = null;
        roster.WholeServiceFinalizedAt = null;
        await rosterRepository.SaveChangesAsync(cancellationToken);

        // Only members already told of a line know they serve; NotifiedAt stays, so re-finalizing tells just newcomers.
        var notifiedUserIds = roster.Assignments
            .Where(x => x.NotifiedAt is not null)
            .Select(x => x.Member.UserId)
            .Distinct()
            .ToList();
        if (notifiedUserIds.Count > 0)
        {
            var liturgicalEvent = roster.LiturgicalEvent;
            await notificationService.SendAsync(
                new SendNotificationRequest(
                    NotificationType.AssignmentNotice,
                    "Phân công phục vụ đang được điều chỉnh",
                    $"Ca trưởng đang điều chỉnh phân công phục vụ tại {liturgicalEvent.Title ?? "sự kiện"} ngày "
                        + $"{liturgicalEvent.EventDate:dd/MM/yyyy} lúc {liturgicalEvent.Time:HH:mm}. "
                        + "Bạn sẽ nhận thông báo nếu phần việc của mình thay đổi.",
                    notifiedUserIds,
                    nameof(LiturgicalEvent),
                    roster.EventId),
                cancellationToken);
        }

        return Result.Success();
    }

    public async Task<Result> SendNotificationsAsync(
        Guid rosterId, SendRosterNotificationsRequest request, CancellationToken cancellationToken)
    {
        var roster = await rosterRepository.GetRosterForNotificationAsync(rosterId, cancellationToken);
        if (roster is null) return Result.Failure(ErrorCodes.RosterNotFound);
        if (await choirScope.CheckCanLeadEventAsync(roster.EventId, ErrorCodes.RosterNotFound, cancellationToken)
            is { } scopeError)
            return Result.Failure(scopeError);
        if (EventDayOverCode(roster.LiturgicalEvent) is { } eventError) return Result.Failure(eventError);
        if (roster.Status != RosterStatus.Finalized && roster.WholeServiceFinalizedAt is null)
            return Result.Failure(ErrorCodes.RosterNotFinalized);

        // Before the full finalization only the locked whole-service lines may be announced.
        var linesByMember = roster.Assignments
            .Where(x => x.Status == RosterAssignmentStatus.Active
                && (roster.Status == RosterStatus.Finalized || x.SongListItemId is null))
            .GroupBy(x => x.MemberId)
            .ToDictionary(g => g.Key, g => g.OrderBy(x => x.SongListItem?.DisplayOrder).ToList());

        var memberIds = request.MemberIds.Distinct().ToList();
        if (memberIds.Any(id => !linesByMember.ContainsKey(id))) return Result.Failure(ErrorCodes.RosterAssignmentNotFound);
        if (memberIds.Count == 0)
            memberIds = linesByMember.Where(x => x.Value.Any(a => a.NotifiedAt is null)).Select(x => x.Key).ToList();

        var liturgicalEvent = roster.LiturgicalEvent;
        var eventLabel = $"{liturgicalEvent.Title ?? "sự kiện"} ngày {liturgicalEvent.EventDate:dd/MM/yyyy} lúc {liturgicalEvent.Time:HH:mm}";

        foreach (var memberId in memberIds)
        {
            var lines = linesByMember[memberId];
            var notifiedAt = DateTime.UtcNow;
            foreach (var line in lines) line.NotifiedAt = notifiedAt;

            // SendAsync saves through the same scoped DbContext, so each member's NotifiedAt is stored with their notification.
            await notificationService.SendAsync(
                new SendNotificationRequest(
                    NotificationType.AssignmentNotice,
                    "Phân công phục vụ",
                    $"Bạn được phân công phục vụ tại {eventLabel}: "
                        + string.Join("; ", lines.Select(DescribeLine))
                        + ".",
                    [lines[0].Member.UserId],
                    nameof(LiturgicalEvent),
                    roster.EventId),
                cancellationToken);
        }

        await rosterRepository.SaveChangesAsync(cancellationToken);
        return Result.Success();
    }

    /// <summary>"Organ (cả buổi lễ)" or "Solo - Lễ vật đơn sơ", followed by the role note when there is one.</summary>
    private static string DescribeLine(RosterAssignment line) =>
        (line.SongListItem is null ? $"{line.Skill.Name} (cả buổi lễ)" : $"{line.Skill.Name} - {line.SongListItem.Song.Title}")
        + (line.Note is null ? string.Empty : $" ({line.Note})");

    /// <summary>
    /// Whole-service requirements first (by skill name), then song ones in song order. The whole-service people play every
    /// song, so a song needs only the people beyond them: Guitar x2 on a song with Guitar x1 for the service leaves Guitar x1
    /// on that song; a song asking no more than the service has is covered and skipped.
    /// </summary>
    private static List<Need> CollectNeeds(LiturgicalEvent liturgicalEvent, SongList? songList)
    {
        var wholeServiceCount = liturgicalEvent.PersonnelRequirements.ToDictionary(x => x.SkillId, x => x.RequiredCount);

        return liturgicalEvent.PersonnelRequirements
            .OrderBy(x => x.Skill.Name)
            .Select(x => new Need(null, x.SkillId, x.Skill, x.RequiredCount))
            .Concat((songList?.Items ?? [])
                .OrderBy(item => item.DisplayOrder)
                .SelectMany(item => item.PersonnelRequirements
                    .Select(r => new Need(item, r.SkillId, r.Skill, r.RequiredCount - wholeServiceCount.GetValueOrDefault(r.SkillId)))
                    .Where(n => n.RequiredCount > 0)))
            .ToList();
    }

    private static RosterShortageDto ToShortage(Need need, int assignedCount) => new()
    {
        SongListItemId = need.Item?.Id,
        SongTitle = need.Item?.Song.Title,
        SkillId = need.SkillId,
        SkillName = need.Skill.Name,
        RequiredCount = need.RequiredCount,
        AssignedCount = assignedCount,
    };

    /// <summary>Requirements the given Active assignments do not fully staff, ordered like <see cref="CollectNeeds"/>.</summary>
    private static List<RosterShortageDto> ComputeShortages(
        LiturgicalEvent liturgicalEvent, SongList? songList, List<RosterAssignment> activeAssignments) =>
        CollectNeeds(liturgicalEvent, songList)
            .Select(n => ToShortage(n, activeAssignments.Count(a => a.SongListItemId == n.Item?.Id && a.SkillId == n.SkillId)))
            .Where(x => x.AssignedCount < x.RequiredCount)
            .ToList();

    public async Task<Result<RosterAssignmentDto>> AddAssignmentAsync(CreateRosterAssignmentRequest request, CancellationToken cancellationToken)
    {
        var liturgicalEvent = await rosterRepository.GetEventWithRosterAsync(request.EventId, cancellationToken);
        if (liturgicalEvent is null) return Result<RosterAssignmentDto>.Failure(ErrorCodes.LiturgicalEventNotFound);
        if (await choirScope.CheckCanLeadEventAsync(liturgicalEvent.Id, ErrorCodes.LiturgicalEventNotFound, cancellationToken)
            is { } scopeError)
            return Result<RosterAssignmentDto>.Failure(scopeError);
        if (EventNotEditableCode(liturgicalEvent) is { } eventError) return Result<RosterAssignmentDto>.Failure(eventError);

        var roster = liturgicalEvent.ServiceRoster;
        if (request.SongListItemId is null)
        {
            if (liturgicalEvent.PersonnelRequirements.All(r => r.SkillId != request.SkillId))
                return Result<RosterAssignmentDto>.Failure(ErrorCodes.PersonnelRequirementNotFound);
        }
        else
        {
            var songList = await rosterRepository.GetApprovedSongListAsync(request.EventId, cancellationToken);
            if (songList is null) return Result<RosterAssignmentDto>.Failure(ErrorCodes.RosterSongListNotApproved);
            if (!songList.Items.Any(i => i.Id == request.SongListItemId && i.PersonnelRequirements.Any(r => r.SkillId == request.SkillId)))
                return Result<RosterAssignmentDto>.Failure(ErrorCodes.PersonnelRequirementNotFound);
        }

        var memberError = await MemberNotAssignableCodeAsync(
            roster, liturgicalEvent, request.SongListItemId, request.SkillId, request.MemberId, cancellationToken);
        if (memberError is not null) return Result<RosterAssignmentDto>.Failure(memberError);

        if (roster is null)
        {
            roster = new ServiceRoster { Id = Guid.NewGuid(), EventId = liturgicalEvent.Id, Status = RosterStatus.Draft };
            await rosterRepository.AddAsync(roster, cancellationToken);
        }

        var assignment = NewManualAssignment(roster.Id, request.SongListItemId, request.SkillId, request.MemberId);
        assignment.Note = NormalizeNote(request.Note);
        roster.Assignments.Add(assignment);
        await rosterRepository.SaveChangesAsync(cancellationToken);

        return Result<RosterAssignmentDto>.Success(
            await GetAssignmentDtoAsync(liturgicalEvent, roster.Id, assignment.Id, cancellationToken));
    }

    public async Task<Result<RosterAssignmentDto>> ReplaceAssignmentAsync(
        Guid assignmentId, ReplaceRosterAssignmentRequest request, CancellationToken cancellationToken)
    {
        var roster = await rosterRepository.GetRosterByAssignmentAsync(assignmentId, cancellationToken);
        var old = roster?.Assignments.FirstOrDefault(x => x.Id == assignmentId && x.Status == RosterAssignmentStatus.Active);
        if (roster is null || old is null) return Result<RosterAssignmentDto>.Failure(ErrorCodes.RosterAssignmentNotFound);
        if (await choirScope.CheckCanLeadEventAsync(roster.EventId, ErrorCodes.RosterAssignmentNotFound, cancellationToken)
            is { } scopeError)
            return Result<RosterAssignmentDto>.Failure(scopeError);
        if (EventNotEditableCode(roster.LiturgicalEvent) is { } eventError) return Result<RosterAssignmentDto>.Failure(eventError);

        var memberError = await MemberNotAssignableCodeAsync(
            roster, roster.LiturgicalEvent, old.SongListItemId, old.SkillId, request.MemberId, cancellationToken);
        if (memberError is not null) return Result<RosterAssignmentDto>.Failure(memberError);

        var notice = await BuildDroppedLineNoticeAsync(roster, old, cancellationToken);
        var replacement = NewManualAssignment(roster.Id, old.SongListItemId, old.SkillId, request.MemberId);
        replacement.Note = request.Note is null ? old.Note : NormalizeNote(request.Note);
        roster.Assignments.Add(replacement);
        old.Status = RosterAssignmentStatus.Replaced;
        old.ReplacedByAssignment = replacement; // Its Id is generated only when EF starts tracking it.
        await rosterRepository.SaveChangesAsync(cancellationToken);
        if (notice is not null) await notificationService.SendAsync(notice, cancellationToken);

        return Result<RosterAssignmentDto>.Success(
            await GetAssignmentDtoAsync(roster.LiturgicalEvent, roster.Id, replacement.Id, cancellationToken));
    }

    public async Task<Result> RemoveAssignmentAsync(Guid assignmentId, CancellationToken cancellationToken)
    {
        var roster = await rosterRepository.GetRosterByAssignmentAsync(assignmentId, cancellationToken);
        var assignment = roster?.Assignments.FirstOrDefault(x => x.Id == assignmentId && x.Status == RosterAssignmentStatus.Active);
        if (roster is null || assignment is null) return Result.Failure(ErrorCodes.RosterAssignmentNotFound);
        if (await choirScope.CheckCanLeadEventAsync(roster.EventId, ErrorCodes.RosterAssignmentNotFound, cancellationToken)
            is { } scopeError)
            return Result.Failure(scopeError);
        if (EventNotEditableCode(roster.LiturgicalEvent) is { } eventError) return Result.Failure(eventError);

        var notice = await BuildDroppedLineNoticeAsync(roster, assignment, cancellationToken);
        // A line it replaced keeps its Replaced status; the FK clears its ReplacedByAssignmentId.
        roster.Assignments.Remove(assignment);
        await rosterRepository.SaveChangesAsync(cancellationToken);
        if (notice is not null) await notificationService.SendAsync(notice, cancellationToken);
        return Result.Success();
    }

    public async Task<Result<RosterAssignmentDto>> UpdateNoteAsync(
        Guid assignmentId, UpdateRosterAssignmentNoteRequest request, CancellationToken cancellationToken)
    {
        var roster = await rosterRepository.GetRosterByAssignmentAsync(assignmentId, cancellationToken);
        var assignment = roster?.Assignments.FirstOrDefault(x => x.Id == assignmentId && x.Status == RosterAssignmentStatus.Active);
        if (roster is null || assignment is null) return Result<RosterAssignmentDto>.Failure(ErrorCodes.RosterAssignmentNotFound);
        if (await choirScope.CheckCanLeadEventAsync(roster.EventId, ErrorCodes.RosterAssignmentNotFound, cancellationToken)
            is { } scopeError)
            return Result<RosterAssignmentDto>.Failure(scopeError);
        if (EventNotEditableCode(roster.LiturgicalEvent) is { } eventError) return Result<RosterAssignmentDto>.Failure(eventError);

        assignment.Note = NormalizeNote(request.Note);
        await rosterRepository.SaveChangesAsync(cancellationToken);
        return Result<RosterAssignmentDto>.Success(
            await GetAssignmentDtoAsync(roster.LiturgicalEvent, roster.Id, assignment.Id, cancellationToken));
    }

    /// <summary>
    /// Notice for the member losing the line, or null when they were never told of it. Build it before changing
    /// the line: the names come from the roster's Active lines.
    /// </summary>
    private async Task<SendNotificationRequest?> BuildDroppedLineNoticeAsync(
        ServiceRoster roster, RosterAssignment dropped, CancellationToken cancellationToken)
    {
        if (dropped.NotifiedAt is null) return null;

        var line = (await rosterRepository.GetAssignmentsAsync(roster.Id, cancellationToken)).FirstOrDefault(x => x.Id == dropped.Id);
        if (line is null) return null;

        var liturgicalEvent = roster.LiturgicalEvent;
        return new SendNotificationRequest(
            NotificationType.AssignmentNotice,
            "Thay đổi phân công phục vụ",
            $"Bạn không còn được phân công {DescribeLine(line)} tại {liturgicalEvent.Title ?? "sự kiện"} ngày "
                + $"{liturgicalEvent.EventDate:dd/MM/yyyy} lúc {liturgicalEvent.Time:HH:mm}.",
            [line.Member.UserId],
            nameof(LiturgicalEvent),
            roster.EventId);
    }

    private static string? NormalizeNote(string? note) => string.IsNullOrWhiteSpace(note) ? null : note.Trim();

    /// <summary>Error code when the event's roster can no longer change (cancelled, or the service has started), or null when it can.</summary>
    private static string? EventNotEditableCode(LiturgicalEvent liturgicalEvent)
    {
        if (liturgicalEvent.Status == EventStatus.Cancelled) return ErrorCodes.LiturgicalEventCancelled;

        return liturgicalEvent.EventDate.ToDateTime(liturgicalEvent.Time) <= VietnamTime.Now
            ? ErrorCodes.LiturgicalEventAlreadyPassed
            : null;
    }

    /// <summary>
    /// Finalizing and notifying stay open until the end of the event's day: service history and reports count only
    /// finalized rosters, so a director who forgot before the service can still finalize.
    /// </summary>
    private static string? EventDayOverCode(LiturgicalEvent liturgicalEvent)
    {
        if (liturgicalEvent.Status == EventStatus.Cancelled) return ErrorCodes.LiturgicalEventCancelled;

        return liturgicalEvent.EventDate < VietnamTime.Today ? ErrorCodes.LiturgicalEventAlreadyPassed : null;
    }

    private static string? NotFinalizableCode(ServiceRoster roster) =>
        EventDayOverCode(roster.LiturgicalEvent)
        ?? (roster.Status == RosterStatus.Finalized ? ErrorCodes.RosterAlreadyFinalized : null);

    /// <summary>
    /// Error code when the member cannot take the song / skill: already holds it on the roster (also when one line is
    /// whole-service and the other a song line of the same skill), missing, not Active,
    /// participation neither Confirmed nor Unsure, or serving another event near the same time.
    /// Null when they can; an approved skill is not required, the director decides.
    /// </summary>
    private async Task<string?> MemberNotAssignableCodeAsync(
        ServiceRoster? roster, LiturgicalEvent liturgicalEvent, Guid? songListItemId, Guid skillId, Guid memberId,
        CancellationToken cancellationToken)
    {
        var eventId = liturgicalEvent.Id;
        // Same song and skill, or the same skill across the whole service and a song: the organist already plays every song.
        if (roster?.Assignments.Any(a => a.Status == RosterAssignmentStatus.Active && a.SkillId == skillId && a.MemberId == memberId
                && (a.SongListItemId == songListItemId || a.SongListItemId is null || songListItemId is null)) == true)
            return ErrorCodes.RosterAssignmentDuplicate;

        var member = await rosterRepository.GetMemberForAssignmentAsync(memberId, eventId, cancellationToken);
        if (member is null) return ErrorCodes.MemberNotFound;

        // Only members of the choirs serving the event can serve it (D8); others read as not found.
        if (await choirScope.GetEventMemberIdsAsync(eventId, cancellationToken) is { } eventMemberIds
            && !eventMemberIds.Contains(memberId))
            return ErrorCodes.MemberNotFound;
        if (member.Status != MemberStatus.Active) return ErrorCodes.MemberNotActive;

        // Same rule as declaring the skill: a hand-picked member need not hold it, but must fit its gender (Tenor → Male).
        if (await rosterRepository.GetSkillGenderAsync(skillId, cancellationToken) is { } skillGender)
        {
            if (member.User.Gender is null) return ErrorCodes.MemberSkillGenderRequired;
            if (member.User.Gender != skillGender) return ErrorCodes.MemberSkillGenderMismatch;
        }

        if (member.EventParticipations.Count == 0) return ErrorCodes.RosterAssignmentMemberNotConfirmed;

        var busy = await FindMembersServingNearAsync([memberId], liturgicalEvent, cancellationToken);
        return busy.Count > 0 ? ErrorCodes.RosterMemberTimeConflict : null;
    }

    private Task<List<Guid>> FindMembersServingNearAsync(
        IReadOnlyCollection<Guid> memberIds, LiturgicalEvent liturgicalEvent, CancellationToken cancellationToken) =>
        FindMembersServingNearAsync(
            memberIds, liturgicalEvent.Id, liturgicalEvent.EventDate, liturgicalEvent.Time, liturgicalEvent.LocationId,
            cancellationToken);

    /// <summary>
    /// Members among <paramref name="memberIds"/> serving another event that clashes with one at this date, time and
    /// place. Events have a start time only, so two events clash when they start less than Roster.EventOverlapMinutes
    /// apart, plus Roster.DifferentLocationExtraMinutes when held at different places; 0 means the same start only.
    /// </summary>
    private async Task<List<Guid>> FindMembersServingNearAsync(
        IReadOnlyCollection<Guid> memberIds, Guid eventId, DateOnly date, TimeOnly time, Guid locationId,
        CancellationToken cancellationToken)
    {
        var minutes = await systemSettingService.GetIntAsync(SystemSettingKeys.RosterEventOverlapMinutes, cancellationToken);
        var extra = await systemSettingService.GetIntAsync(
            SystemSettingKeys.RosterDifferentLocationExtraMinutes, cancellationToken);
        var (from, to) = OverlapWindow(time, minutes);
        var (farFrom, farTo) = OverlapWindow(time, minutes + extra);
        return await rosterRepository.GetMembersServingNearAsync(
            memberIds, eventId, date, from, to, locationId, farFrom, farTo, cancellationToken);
    }

    public async Task<List<RehearsalMemberConflictDto>> GetRehearsalConflictsAsync(
        IReadOnlyCollection<Guid>? memberIds, Guid? eventId, Guid? locationId, DateTime startUtc, DateTime endUtc,
        CancellationToken cancellationToken)
    {
        var (minutes, extra) = await GetEventSpanSettingsAsync(cancellationToken);
        var start = VietnamTime.FromUtc(startUtc);
        var end = VietnamTime.FromUtc(endUtc);
        var reach = TimeSpan.FromMinutes(EventLengthMinutes(minutes) + extra);
        var lines = await rosterRepository.GetActiveLinesBetweenAsync(
            DateOnly.FromDateTime(start - reach), DateOnly.FromDateTime(end + reach), cancellationToken);

        return lines
            .Where(x => x.Roster.EventId != eventId
                && (memberIds is null || memberIds.Contains(x.MemberId))
                && Clashes(x.Roster.LiturgicalEvent, start, end, locationId, minutes, extra))
            .DistinctBy(x => (x.MemberId, x.Roster.EventId))
            .OrderBy(x => x.Roster.LiturgicalEvent.EventDate).ThenBy(x => x.Roster.LiturgicalEvent.Time)
            .ThenBy(x => x.Member.User.FullName)
            .Select(x => new RehearsalMemberConflictDto
            {
                MemberId = x.MemberId, FullName = x.Member.User.FullName, EventId = x.Roster.EventId,
                EventDate = x.Roster.LiturgicalEvent.EventDate, Time = x.Roster.LiturgicalEvent.Time,
            })
            .ToList();
    }

    /// <summary>Maps the lines and flags members whose choir rehearses at a time that clashes with the event.</summary>
    private async Task<List<RosterAssignmentDto>> ToAssignmentDtosAsync(
        LiturgicalEvent liturgicalEvent, List<RosterAssignment> assignments, CancellationToken cancellationToken)
    {
        var dtos = mapper.Map<List<RosterAssignmentDto>>(assignments);
        var rehearsing = await GetMembersInRehearsalAsync(
            dtos.Select(x => x.MemberId).Distinct().ToList(), liturgicalEvent, cancellationToken);
        foreach (var dto in dtos)
        {
            dto.HasRehearsalConflict = rehearsing.Contains(dto.MemberId);
        }

        return dtos;
    }

    /// <summary>
    /// The given members whose choir has a rehearsal clashing with the event; a joint rehearsal counts for the members of
    /// its event's choirs, one with no choir for everyone, and one held for this event (a warm-up before the Mass) is
    /// not a clash.
    /// </summary>
    private async Task<HashSet<Guid>> GetMembersInRehearsalAsync(
        IReadOnlyCollection<Guid> memberIds, LiturgicalEvent liturgicalEvent, CancellationToken cancellationToken)
    {
        if (memberIds.Count == 0) return [];

        var (minutes, extra) = await GetEventSpanSettingsAsync(cancellationToken);
        var eventStart = liturgicalEvent.EventDate.ToDateTime(liturgicalEvent.Time);
        var reach = TimeSpan.FromMinutes(extra);
        var rehearsals = await rehearsalRepository.GetOverlappingAsync(
            VietnamTime.ToUtc(eventStart - reach),
            VietnamTime.ToUtc(eventStart + TimeSpan.FromMinutes(EventLengthMinutes(minutes)) + reach),
            cancellationToken);

        var busy = new HashSet<Guid>();
        foreach (var rehearsal in rehearsals.Where(x => x.EventId != liturgicalEvent.Id && Clashes(
                     liturgicalEvent, VietnamTime.FromUtc(x.StartTime), VietnamTime.FromUtc(x.EndTime), x.LocationId,
                     minutes, extra)))
        {
            var rehearsalMemberIds = await choirScope.GetRehearsalMemberIdsAsync(rehearsal, cancellationToken);
            busy.UnionWith(rehearsalMemberIds is null ? memberIds : memberIds.Where(rehearsalMemberIds.Contains));
        }

        return busy;
    }

    private async Task<(int Minutes, int Extra)> GetEventSpanSettingsAsync(CancellationToken cancellationToken) =>
        (await systemSettingService.GetIntAsync(SystemSettingKeys.RosterEventOverlapMinutes, cancellationToken),
            await systemSettingService.GetIntAsync(SystemSettingKeys.RosterDifferentLocationExtraMinutes, cancellationToken));

    // An event has a start time only; with a 0 setting it still holds its first minute.
    private static int EventLengthMinutes(int overlapMinutes) => Math.Max(overlapMinutes, 1);

    /// <summary>
    /// Whether a rehearsal at [start, end) (parish wall-clock) clashes with the event, taken to last
    /// <paramref name="minutes"/> and widened on both sides by <paramref name="extra"/> when the rehearsal is elsewhere.
    /// A rehearsal with no location counts as held at the event's place.
    /// </summary>
    private static bool Clashes(
        LiturgicalEvent liturgicalEvent, DateTime start, DateTime end, Guid? locationId, int minutes, int extra)
    {
        var travel = locationId is { } id && id != liturgicalEvent.LocationId ? TimeSpan.FromMinutes(extra) : TimeSpan.Zero;
        var eventStart = liturgicalEvent.EventDate.ToDateTime(liturgicalEvent.Time);
        return start < eventStart + TimeSpan.FromMinutes(EventLengthMinutes(minutes)) + travel && eventStart - travel < end;
    }

    /// <summary>Start times, both ends included, that lie less than <paramref name="minutes"/> from <paramref name="time"/>.</summary>
    private static (TimeOnly From, TimeOnly To) OverlapWindow(TimeOnly time, int minutes)
    {
        // "Less than N minutes apart" with inclusive bounds: one tick short of N.
        var margin = minutes == 0 ? TimeSpan.Zero : TimeSpan.FromMinutes(minutes) - TimeSpan.FromTicks(1);
        var start = time.ToTimeSpan();

        // shortcut: only events of the same date are compared, so 23:30 and 00:30 the next day never clash; compare full date-times if night events appear.
        return (start <= margin ? TimeOnly.MinValue : TimeOnly.FromTimeSpan(start - margin),
            start + margin >= TimeSpan.FromDays(1) ? TimeOnly.MaxValue : TimeOnly.FromTimeSpan(start + margin));
    }

    // No Id: EF generates it. A preset key on a line added to a tracked roster makes EF issue an UPDATE instead of an INSERT.
    private static RosterAssignment NewManualAssignment(Guid rosterId, Guid? songListItemId, Guid skillId, Guid memberId) => new()
    {
        RosterId = rosterId,
        MemberId = memberId,
        SkillId = skillId,
        SongListItemId = songListItemId,
        Source = AssignmentSource.Manual,
    };

    private async Task<RosterAssignmentDto> GetAssignmentDtoAsync(
        LiturgicalEvent liturgicalEvent, Guid rosterId, Guid assignmentId, CancellationToken cancellationToken)
    {
        var assignments = await rosterRepository.GetAssignmentsAsync(rosterId, cancellationToken);
        return (await ToAssignmentDtosAsync(
            liturgicalEvent, [assignments.First(x => x.Id == assignmentId)], cancellationToken))[0];
    }

    /// <summary>
    /// One slot per requirement. Manual assignments already on the roster count as filled and their
    /// members are not candidates again for that slot, nor are members the Choir Director replaced in it.
    /// A member may fill several skills of one song.
    /// </summary>
    private async Task<List<Slot>> BuildSlotsAsync(
        LiturgicalEvent liturgicalEvent, List<Need> requirements, ServiceRoster? roster, CancellationToken cancellationToken)
    {
        var skillIds = requirements.Select(x => x.SkillId).Distinct().ToList();
        var candidateSkills = await rosterRepository.GetCandidateSkillsAsync(liturgicalEvent.Id, skillIds, cancellationToken);
        if (await choirScope.GetEventMemberIdsAsync(liturgicalEvent.Id, cancellationToken) is { } eventMemberIds)
            candidateSkills = candidateSkills.Where(x => eventMemberIds.Contains(x.MemberId)).ToList();

        // Members already serving another event near the same time are not suggested.
        if (candidateSkills.Count > 0)
        {
            var busy = await FindMembersServingNearAsync(
                candidateSkills.Select(x => x.MemberId).Distinct().ToList(), liturgicalEvent, cancellationToken);
            candidateSkills = candidateSkills.Where(x => !busy.Contains(x.MemberId)).ToList();
        }

        // Nor are members whose choir rehearses at a clashing time; a hand-picked one is only flagged.
        if (candidateSkills.Count > 0)
        {
            var rehearsing = await GetMembersInRehearsalAsync(
                candidateSkills.Select(x => x.MemberId).Distinct().ToList(), liturgicalEvent, cancellationToken);
            candidateSkills = candidateSkills.Where(x => !rehearsing.Contains(x.MemberId)).ToList();
        }

        var memberIds = candidateSkills.Select(x => x.MemberId).Distinct().ToList();
        var recentServiceDays = await systemSettingService.GetIntAsync(
            SystemSettingKeys.RosterRecentServiceDays, cancellationToken);
        var recent = memberIds.Count == 0
            ? new Dictionary<Guid, int>()
            : await rosterRepository.CountRecentServicesAsync(
                memberIds, liturgicalEvent.EventDate.AddDays(-recentServiceDays), liturgicalEvent.EventDate, cancellationToken);

        var kept = roster?.Assignments
            .Where(x => x.Source == AssignmentSource.Manual || x.Status == RosterAssignmentStatus.Replaced)
            .ToList() ?? [];

        // Whole-service lines that survive this suggestion: their members already play that skill in every song.
        var wholeServiceHolders = roster?.Assignments
            .Where(a => a.Status == RosterAssignmentStatus.Active && a.SongListItemId is null
                && (a.Source == AssignmentSource.Manual || roster.WholeServiceFinalizedAt is not null))
            .ToList() ?? [];

        return requirements.Select((x, index) =>
        {
            var inSlot = kept.Where(a => a.SongListItemId == x.Item?.Id && a.SkillId == x.SkillId).ToList();
            var manualCount = inSlot.Count(a => a.Status == RosterAssignmentStatus.Active);
            // One tier per member and skill (ROSTER_ASSIGNMENT_DUPLICATE): a song slot skips the whole-service holders, a
            // whole-service slot skips members kept on a song line of that skill.
            var otherTier = x.Item is null
                ? kept.Where(a => a.Status == RosterAssignmentStatus.Active && a.SongListItemId is not null && a.SkillId == x.SkillId)
                : wholeServiceHolders.Where(a => a.SkillId == x.SkillId);
            var excludedMemberIds = inSlot.Select(a => a.MemberId).Concat(otherTier.Select(a => a.MemberId)).ToHashSet();

            var candidates = candidateSkills
                .Where(c => c.SkillId == x.SkillId && !excludedMemberIds.Contains(c.MemberId))
                .Select(c => new Candidate(c.MemberId, recent.GetValueOrDefault(c.MemberId)))
                .OrderBy(c => c.RecentServiceCount)
                .ThenBy(c => c.MemberId)
                .ToList();

            return new Slot($"S{index + 1}", x, manualCount, candidates);
        }).ToList();
    }

    /// <summary>
    /// Asks the AI to pick within each slot's candidates, then keeps only picks that are real candidates of
    /// that slot, not repeated, and within the needed count. Returns false when the AI was not used or failed.
    /// </summary>
    private async Task<bool> PickWithAiAsync(List<Slot> slots, CancellationToken cancellationToken)
    {
        var open = slots.Where(x => x.NeededCount > 0 && x.Candidates.Count > 0).ToList();
        if (open.Count == 0) return false;

        // Switched off by the Admin: the caller then fills every slot by the built-in rules, as after an AI failure.
        if (!await systemSettingService.GetBoolAsync(SystemSettingKeys.RosterAiSuggestionEnabled, cancellationToken))
        {
            return false;
        }

        // Codes instead of ids, and no names or contact details, ever leave the server.
        var codes = open.SelectMany(x => x.Candidates).Select(x => x.MemberId).Distinct()
            .Select((id, index) => (Id: id, Code: $"M{index + 1}"))
            .ToList();
        var codeOf = codes.ToDictionary(x => x.Id, x => x.Code);
        var idOf = codes.ToDictionary(x => x.Code, x => x.Id);

        var input = open.Select(x => new RosterSlotInput
        {
            SlotCode = x.Code,
            SkillName = x.Need.Skill.Name,
            NeededCount = x.NeededCount,
            IsWholeService = x.Need.Item is null,
            Candidates = x.Candidates.Select(c => new RosterCandidateInput
            {
                MemberCode = codeOf[c.MemberId],
                RecentServiceCount = c.RecentServiceCount,
            }).ToList(),
        }).ToList();

        var result = await suggestionGenerator.GenerateAsync(input, cancellationToken);
        if (!result.IsSuccess) return false;

        ApplyAiPicks(open.ToDictionary(x => x.Code), result.Value!, idOf);
        DropWholeServiceRepeats(slots);
        return true;
    }

    /// <summary>Keeps only AI picks that are real candidates of their slot, not repeated, and within the needed count.</summary>
    private static void ApplyAiPicks(
        Dictionary<string, Slot> slotByCode, IEnumerable<RosterSlotPick> picks, Dictionary<string, Guid> idOf)
    {
        foreach (var pick in picks)
        {
            if (!slotByCode.TryGetValue(pick.SlotCode, out var slot)) continue;

            foreach (var code in pick.MemberCodes)
            {
                if (slot.Picked.Count >= slot.NeededCount) break;
                if (idOf.TryGetValue(code, out var memberId)
                    && slot.Candidates.Any(c => c.MemberId == memberId)
                    && !slot.Picked.Contains(memberId))
                    slot.Picked.Add(memberId);
            }
        }
    }

    /// <summary>
    /// Tops every slot up from its remaining candidates. The whole fallback when the AI failed. Members holding fewer
    /// lines in this suggestion come first, best first among equals, so solos spread instead of piling on one singer.
    /// </summary>
    private static void FillByRules(List<Slot> slots)
    {
        var load = slots.SelectMany(x => x.Picked).GroupBy(x => x).ToDictionary(g => g.Key, g => g.Count());

        // Whole-service slots come first in the list, so their picks are known before any song slot of the same skill.
        foreach (var slot in slots)
        {
            // OrderBy is stable: candidates with the same load keep their best-first order.
            foreach (var memberId in slot.Candidates.Select(c => c.MemberId).OrderBy(id => load.GetValueOrDefault(id)).ToList())
            {
                if (slot.Picked.Count >= slot.NeededCount) break;
                if (slot.Picked.Contains(memberId) || HoldsWholeService(slots, slot, memberId)) continue;

                slot.Picked.Add(memberId);
                load[memberId] = load.GetValueOrDefault(memberId) + 1;
            }
        }
    }

    /// <summary>True when a song slot's member already fills the same skill for the whole service: one person, not two.</summary>
    private static bool HoldsWholeService(List<Slot> slots, Slot slot, Guid memberId) =>
        slot.Need.Item is not null
        && slots.Any(x => x.Need.Item is null && x.Need.SkillId == slot.Need.SkillId && x.Picked.Contains(memberId));

    /// <summary>Removes AI picks that put a whole-service member on a song slot of the same skill; the rules refill them.</summary>
    private static void DropWholeServiceRepeats(List<Slot> slots)
    {
        foreach (var slot in slots)
            slot.Picked.RemoveAll(memberId => HoldsWholeService(slots, slot, memberId));
    }
}
