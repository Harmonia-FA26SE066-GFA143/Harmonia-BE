using System.Text;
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
    ICurrentUserService currentUser,
    INotificationService notificationService,
    ISystemSettingService systemSettingService,
    IChoirScopeService choirScope,
    IRehearsalRepository rehearsalRepository,
    IMapper mapper) : IRosterService
{
    /// <summary>LastServed and RecentServiceCount are for the slot's skill only, inside the recent-service window.</summary>
    private sealed record Candidate(Guid MemberId, DateOnly? LastServed, int RecentServiceCount);

    /// <summary>One requirement of the event: Item is null for a whole-service one (organist, conductor...).</summary>
    private sealed record Need(SongListItem? Item, Guid SkillId, Skill Skill, int RequiredCount);

    /// <summary>One requirement still to be staffed; Candidates are ordered best first for the rule-based fill.</summary>
    private sealed record Slot(Need Need, int ManualCount, List<Candidate> Candidates)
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
        // Keep legacy manual and locked lines intact until the director explicitly removes them.
        if (roster?.Assignments.FirstOrDefault(a => a.Status == RosterAssignmentStatus.Active
            && a.SongListItemId == null && IsVocal(a.Skill)
            && (a.Source == AssignmentSource.Manual || wholeServiceLocked)) is { } legacy)
            return Result<RosterSuggestionResponse>.Failure(ErrorCodes.RosterAssignmentVocalSongOnly,
                details: new Dictionary<string, string> { ["assignmentId"] = legacy.Id.ToString() });

        // Locked whole-service lines are neither re-picked nor reported here.
        var requirements = CollectNeeds(liturgicalEvent, songList).Where(x => x.Item is not null || !wholeServiceLocked).ToList();
        if (requirements.Count == 0) return Result<RosterSuggestionResponse>.Failure(ErrorCodes.RosterNoPersonnelRequirement);

        if (roster is { Status: RosterStatus.Finalized }) return Result<RosterSuggestionResponse>.Failure(ErrorCodes.RosterAlreadyFinalized);

        var slots = await BuildSlotsAsync(liturgicalEvent, requirements, roster, cancellationToken);
        FillByRules(slots, roster, cancellationToken);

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
        var assignments = await rosterRepository.GetAssignmentsWithEligibilityAsync(roster.Id, roster.EventId, cancellationToken);
        var eventMemberIds = await choirScope.GetEventMemberIdsAsync(roster.EventId, cancellationToken);
        if (FirstIneligible(assignments.Where(x => x.SongListItemId is null), eventMemberIds) is { } ineligible)
            return Result<ServiceRosterDto>.Failure(
                ineligible.Code, $"Assignment {ineligible.AssignmentId} is no longer valid.",
                new Dictionary<string, string> { ["assignmentId"] = ineligible.AssignmentId.ToString() });

        if (!roster.LiturgicalEvent.PersonnelRequirements.Any(r => !IsVocal(r.Skill)))
            return Result<ServiceRosterDto>.Failure(ErrorCodes.RosterNoPersonnelRequirement);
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
        var vocalAssignments = new HashSet<(Guid SongListItemId, Guid MemberId)>();
        foreach (var assignment in assignments)
        {
            var code = assignment switch
            {
                { SongListItemId: null } when IsVocal(assignment.Skill) => ErrorCodes.RosterAssignmentVocalSongOnly,
                _ when eventMemberIds is not null && !eventMemberIds.Contains(assignment.MemberId) => ErrorCodes.MemberNotFound,
                { Member.Status: not MemberStatus.Active } => ErrorCodes.MemberNotActive,
                { Source: AssignmentSource.Suggested } when !assignment.Member.MemberSkills.Any(s => s.SkillId == assignment.SkillId) =>
                    ErrorCodes.RosterAssignmentMemberSkillNotApproved,
                { Member.EventParticipations.Count: 0 } => ErrorCodes.RosterAssignmentMemberNotConfirmed,
                _ when assignment.SongListItemId is { } songId && IsVocal(assignment.Skill)
                    && !vocalAssignments.Add((songId, assignment.MemberId)) => ErrorCodes.RosterAssignmentDuplicate,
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
        var wholeService = liturgicalEvent.PersonnelRequirements.Where(x => !IsVocal(x.Skill)).ToList();
        var wholeServiceCount = wholeService.ToDictionary(x => x.SkillId, x => x.RequiredCount);

        return wholeService
            .OrderBy(x => x.Skill.Name)
            .Select(x => new Need(null, x.SkillId, x.Skill, x.RequiredCount))
            .Concat((songList?.Items ?? [])
                .OrderBy(item => item.DisplayOrder)
                .SelectMany(item => item.PersonnelRequirements
                    // Instruments are staffed for the whole service only; song rows of them predate that rule.
                    .Where(r => r.Skill.CategoryId != SkillCategoryIds.Instrument)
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
        LiturgicalEvent liturgicalEvent, SongList? songList, List<RosterAssignment> activeAssignments)
    {
        var staffed = CountedAssignments(activeAssignments).ToLookup(a => (a.SongListItemId, a.SkillId));
        return CollectNeeds(liturgicalEvent, songList)
            .Select(n => ToShortage(n, staffed[(n.Item?.Id, n.SkillId)].Count()))
            .Where(x => x.AssignedCount < x.RequiredCount)
            .ToList();
    }

    /// <summary>Count a singer once per song even when an older roster still has multiple vocal lines.</summary>
    private static IEnumerable<RosterAssignment> CountedAssignments(IEnumerable<RosterAssignment> assignments)
    {
        var vocalAssignments = new HashSet<(Guid SongListItemId, Guid MemberId)>();
        return assignments.OrderBy(a => a.Skill?.Name, StringComparer.Ordinal).ThenBy(a => a.SkillId).ThenBy(a => a.Id)
            .Where(a => a.SongListItemId is not { } songId || !IsVocal(a.Skill)
                || vocalAssignments.Add((songId, a.MemberId)));
    }

    public async Task<Result<RosterAssignmentDto>> AddAssignmentAsync(CreateRosterAssignmentRequest request, CancellationToken cancellationToken)
    {
        var liturgicalEvent = await rosterRepository.GetEventWithRosterAsync(request.EventId, cancellationToken);
        if (liturgicalEvent is null) return Result<RosterAssignmentDto>.Failure(ErrorCodes.LiturgicalEventNotFound);
        if (await choirScope.CheckCanLeadEventAsync(liturgicalEvent.Id, ErrorCodes.LiturgicalEventNotFound, cancellationToken)
            is { } scopeError)
            return Result<RosterAssignmentDto>.Failure(scopeError);
        if (EventNotEditableCode(liturgicalEvent) is { } eventError) return Result<RosterAssignmentDto>.Failure(eventError);

        var roster = liturgicalEvent.ServiceRoster;
        var isVocal = false;
        if (request.SongListItemId is null)
        {
            var whole = liturgicalEvent.PersonnelRequirements.FirstOrDefault(r => r.SkillId == request.SkillId);
            if (whole == null)
                return Result<RosterAssignmentDto>.Failure(ErrorCodes.PersonnelRequirementNotFound);
            isVocal = IsVocal(whole.Skill);
        }
        else
        {
            var songList = await rosterRepository.GetApprovedSongListAsync(request.EventId, cancellationToken);
            if (songList is null) return Result<RosterAssignmentDto>.Failure(ErrorCodes.RosterSongListNotApproved);
            var requirement = songList.Items.FirstOrDefault(i => i.Id == request.SongListItemId)?
                .PersonnelRequirements.FirstOrDefault(r => r.SkillId == request.SkillId);
            if (requirement is null) return Result<RosterAssignmentDto>.Failure(ErrorCodes.PersonnelRequirementNotFound);
            if (requirement.Skill.CategoryId == SkillCategoryIds.Instrument)
                return Result<RosterAssignmentDto>.Failure(ErrorCodes.RosterAssignmentInstrumentWholeServiceOnly);
            isVocal = IsVocal(requirement.Skill);
        }

        var memberError = await MemberNotAssignableCodeAsync(
            roster, liturgicalEvent, request.SongListItemId, request.SkillId, request.MemberId, isVocal, cancellationToken);
        if (memberError is not null) return Result<RosterAssignmentDto>.Failure(memberError);

        if (roster is null)
        {
            roster = new ServiceRoster { Id = Guid.NewGuid(), EventId = liturgicalEvent.Id, Status = RosterStatus.Draft };
            await rosterRepository.AddAsync(roster, cancellationToken);
        }

        var assignment = NewManualAssignment(roster.Id, request.SongListItemId, request.SkillId, request.MemberId);
        assignment.Note = NormalizeNote(request.Note);
        roster.Assignments.Add(assignment);
        roster.UpdatedAt = DateTime.UtcNow;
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
            roster, roster.LiturgicalEvent, old.SongListItemId, old.SkillId, request.MemberId, IsVocal(old.Skill), cancellationToken);
        if (memberError is not null) return Result<RosterAssignmentDto>.Failure(memberError);

        var notice = await BuildDroppedLineNoticeAsync(roster, old, cancellationToken);
        var replacement = NewManualAssignment(roster.Id, old.SongListItemId, old.SkillId, request.MemberId);
        replacement.Note = request.Note is null ? old.Note : NormalizeNote(request.Note);
        roster.Assignments.Add(replacement);
        old.Status = RosterAssignmentStatus.Replaced;
        old.ReplacedByAssignment = replacement; // Its Id is generated only when EF starts tracking it.
        roster.UpdatedAt = DateTime.UtcNow;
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
        roster.UpdatedAt = DateTime.UtcNow;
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
        bool isVocal, CancellationToken cancellationToken)
    {
        var eventId = liturgicalEvent.Id;
        // Same song and skill, or the same skill across the whole service and a song: the organist already plays every song.
        if (roster?.Assignments.Any(a => a.Status == RosterAssignmentStatus.Active && a.SkillId == skillId && a.MemberId == memberId
                && (a.SongListItemId == songListItemId || a.SongListItemId is null || songListItemId is null)) == true)
            return ErrorCodes.RosterAssignmentDuplicate;
        if (isVocal && songListItemId is null) return ErrorCodes.RosterAssignmentVocalSongOnly;
        if (isVocal && roster?.Assignments.Any(a =>
                a.Status == RosterAssignmentStatus.Active && (a.SongListItemId == songListItemId || a.SongListItemId == null)
                && a.MemberId == memberId && IsVocal(a.Skill)) == true)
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
            ? new Dictionary<(Guid, Guid), RecentSkillService>()
            : (await rosterRepository.GetRecentSkillServicesAsync(
                    memberIds, skillIds, liturgicalEvent.EventDate.AddDays(-recentServiceDays), liturgicalEvent.EventDate,
                    cancellationToken))
                .ToDictionary(x => (x.MemberId, x.SkillId));

        var kept = roster?.Assignments
            .Where(x => x.Source == AssignmentSource.Manual || x.Status == RosterAssignmentStatus.Replaced)
            .ToList() ?? [];
        var countedManual = CountedAssignments(kept.Where(a => a.Status == RosterAssignmentStatus.Active))
            .ToLookup(a => (a.SongListItemId, a.SkillId));

        // Whole-service lines that survive this suggestion: their members already play that skill in every song.
        var wholeServiceHolders = roster?.Assignments
            .Where(a => a.Status == RosterAssignmentStatus.Active && a.SongListItemId is null
                && (a.Source == AssignmentSource.Manual || roster.WholeServiceFinalizedAt is not null))
            .ToList() ?? [];

        return requirements.Select(x =>
        {
            var inSlot = kept.Where(a => a.SongListItemId == x.Item?.Id && a.SkillId == x.SkillId).ToList();
            var manualCount = countedManual[(x.Item?.Id, x.SkillId)].Count();
            // One tier per member and skill (ROSTER_ASSIGNMENT_DUPLICATE): a song slot skips the whole-service holders, a
            // whole-service slot skips members kept on a song line of that skill.
            var otherTier = x.Item is null
                ? kept.Where(a => a.Status == RosterAssignmentStatus.Active && a.SongListItemId is not null && a.SkillId == x.SkillId)
                : wholeServiceHolders.Where(a => a.SkillId == x.SkillId);
            var excludedMemberIds = inSlot.Select(a => a.MemberId).Concat(otherTier.Select(a => a.MemberId)).ToHashSet();

            // Rotation: whoever has gone longest without serving this skill comes first; never inside the window ranks first.
            var candidates = candidateSkills
                .Where(c => c.SkillId == x.SkillId && !excludedMemberIds.Contains(c.MemberId))
                .Select(c => recent.TryGetValue((c.MemberId, c.SkillId), out var served)
                    ? new Candidate(c.MemberId, served.LastEventDate, served.EventCount)
                    : new Candidate(c.MemberId, null, 0))
                .OrderBy(c => c.LastServed ?? DateOnly.MinValue)
                .ThenBy(c => c.RecentServiceCount)
                .ThenBy(c => c.MemberId)
                .ToList();

            return new Slot(x, manualCount, candidates);
        }).ToList();
    }

    private static void FillByRules(List<Slot> slots, ServiceRoster? roster, CancellationToken cancellationToken)
    {
        var fixedLines = roster?.Assignments.Where(a => a.Status == RosterAssignmentStatus.Active
            && (a.Source == AssignmentSource.Manual || a.SongListItemId is null && roster.WholeServiceFinalizedAt != null))
            .ToList() ?? [];
        var load = fixedLines.GroupBy(a => a.MemberId).ToDictionary(g => g.Key, g => g.Count());
        var vocal = fixedLines.Where(a => IsVocal(a.Skill)).Select(a => (a.SongListItemId, a.MemberId)).ToHashSet();
        var whole = new HashSet<(Guid SkillId, Guid MemberId)>();

        // A whole-service pick covers that skill on every song. Resolve overlapping skills first.
        var pending = slots.Where(s => s.NeededCount > 0).OrderBy(s => s.Need.Item?.DisplayOrder)
            .ThenBy(s => s.Need.Item?.Id).ThenBy(s => s.Need.SkillId).ToList();
        var songSkills = pending.Where(s => s.Need.Item != null).Select(s => s.Need.SkillId).ToHashSet();
        foreach (var group in pending.GroupBy(s => s.Need.Item == null && songSkills.Contains(s.Need.SkillId))
                     .OrderByDescending(g => g.Key))
        {
            var batch = group.ToList();
            var positions = batch.Select(s =>
            {
                var song = IsVocal(s.Need.Skill) ? s.Need.Item?.Id : null;
                var members = s.Candidates.Select(c => c.MemberId)
                    .Where(id => !whole.Contains((s.Need.SkillId, id)) && (song == null || !vocal.Contains((song, id))));
                return new RosterMatchingSolver.Position(song, RosterTier(s.Need.Skill), s.NeededCount, members.ToList());
            }).ToList();
            var picks = RosterMatchingSolver.Solve(positions, load, cancellationToken);
            for (var i = 0; i < batch.Count; i++)
            {
                batch[i].Picked.AddRange(picks[i]);
                foreach (var id in picks[i])
                {
                    if (batch[i].Need.Item == null) whole.Add((batch[i].Need.SkillId, id));
                    load[id] = load.GetValueOrDefault(id) + 1;
                }
            }
        }
    }

    private static int RosterTier(Skill skill)
    {
        if (skill.CategoryId == SkillCategoryIds.Instrument) return 1;
        if (skill.RosterPriority is { } priority) return priority;
        if (!IsVocal(skill)) return 4;

        var name = string.Concat(skill.Name.Trim().ToUpperInvariant().Normalize(NormalizationForm.FormD)
            .Where(c => char.IsAsciiLetter(c) || char.IsWhiteSpace(c)));
        return name switch
        {
            "BASS" or "ALTO" or "NAM TRAM" or "NU TRAM" => 2,
            _ => 3,
        };
    }

    private static bool IsVocal(Skill? skill) => skill?.CategoryId == SkillCategoryIds.Vocal;

}
