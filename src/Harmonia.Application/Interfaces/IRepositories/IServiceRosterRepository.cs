using Harmonia.Application.Common.Models;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;

namespace Harmonia.Application.Interfaces.IRepositories;

public interface IServiceRosterRepository : IGenericRepository<ServiceRoster>
{
    /// <summary>
    /// Tracked event with its ServiceRoster and the roster's assignments loaded (roster may be null), plus its
    /// whole-service personnel requirements with their Skill.
    /// </summary>
    Task<LiturgicalEvent?> GetEventWithRosterAsync(Guid eventId, CancellationToken cancellationToken);

    /// <summary>
    /// Read-only approved song list of the event, with each item's Song and its personnel requirements
    /// (each with its Skill) loaded. Null when the event has no approved version.
    /// </summary>
    Task<SongList?> GetApprovedSongListAsync(Guid eventId, CancellationToken cancellationToken);

    /// <summary>
    /// Read-only approved declarations of the given skills held by Active members who confirmed
    /// participation in the event.
    /// </summary>
    Task<List<MemberSkill>> GetCandidateSkillsAsync(
        Guid eventId, IReadOnlyCollection<Guid> skillIds, CancellationToken cancellationToken);

    /// <summary>
    /// Per member and skill, the distinct events with an Active line of that skill dated from <paramref name="from"/>
    /// up to but excluding <paramref name="to"/>, and the latest of their dates. Pairs with none are absent from the result.
    /// </summary>
    Task<List<RecentSkillService>> GetRecentSkillServicesAsync(
        IReadOnlyCollection<Guid> memberIds, IReadOnlyCollection<Guid> skillIds, DateOnly from, DateOnly to,
        CancellationToken cancellationToken);

    /// <summary>
    /// Members among <paramref name="memberIds"/> holding an Active line on the roster of another non-cancelled event
    /// dated <paramref name="date"/> whose start time lies between <paramref name="from"/> and <paramref name="to"/>, both
    /// included, when it is held at <paramref name="locationId"/>; between <paramref name="farFrom"/> and
    /// <paramref name="farTo"/> when it is held elsewhere.
    /// </summary>
    Task<List<Guid>> GetMembersServingNearAsync(
        IReadOnlyCollection<Guid> memberIds, Guid excludeEventId, DateOnly date, TimeOnly from, TimeOnly to,
        Guid locationId, TimeOnly farFrom, TimeOnly farTo, CancellationToken cancellationToken);

    /// <summary>
    /// Read-only Active assignments of the roster, with Member.User, Skill and SongListItem.Song loaded and, on each
    /// Member, only their approved skill declarations.
    /// </summary>
    Task<List<RosterAssignment>> GetAssignmentsAsync(Guid rosterId, CancellationToken cancellationToken);

    /// <summary>
    /// Read-only member with User and only their Confirmed or Unsure participation in <paramref name="eventId"/> loaded
    /// (may be empty).
    /// </summary>
    Task<MemberProfile?> GetMemberForAssignmentAsync(Guid memberId, Guid eventId, CancellationToken cancellationToken);

    /// <summary>The gender the skill is limited to; null when the skill is open to everyone or does not exist.</summary>
    Task<Gender?> GetSkillGenderAsync(Guid skillId, CancellationToken cancellationToken);

    /// <summary>Tracked roster owning the assignment, with its LiturgicalEvent and all its assignments loaded.</summary>
    Task<ServiceRoster?> GetRosterByAssignmentAsync(Guid assignmentId, CancellationToken cancellationToken);

    /// <summary>
    /// Tracked roster with its LiturgicalEvent and the event's whole-service personnel requirements (with Skill)
    /// loaded; assignments not loaded.
    /// </summary>
    Task<ServiceRoster?> GetRosterWithEventAsync(Guid rosterId, CancellationToken cancellationToken);

    /// <summary>
    /// Read-only Active assignments of the roster, loaded like <see cref="GetAssignmentsAsync"/> plus, on each Member,
    /// only their Confirmed or Unsure participation in <paramref name="eventId"/>.
    /// </summary>
    Task<List<RosterAssignment>> GetAssignmentsWithEligibilityAsync(
        Guid rosterId, Guid eventId, CancellationToken cancellationToken);

    /// <summary>
    /// Tracked roster with its LiturgicalEvent and only its Active assignments loaded, each with Member, Skill
    /// and SongListItem.Song.
    /// </summary>
    Task<ServiceRoster?> GetRosterForNotificationAsync(Guid rosterId, CancellationToken cancellationToken);

    /// <summary>
    /// Read-only Active lines on rosters of non-cancelled events dated <paramref name="fromDate"/> to
    /// <paramref name="toDate"/> (both included), with Member.User and Roster.LiturgicalEvent loaded.
    /// </summary>
    Task<List<RosterAssignment>> GetActiveLinesBetweenAsync(
        DateOnly fromDate, DateOnly toDate, CancellationToken cancellationToken);

    /// <summary>
    /// Tracked Active lines on rosters of events from fromDate on, not cancelled, for the skill and, when given, the member;
    /// each with its Roster and the Roster's LiturgicalEvent.
    /// </summary>
    Task<List<RosterAssignment>> GetUpcomingAssignmentsForUpdateAsync(
        Guid? memberId, Guid skillId, DateOnly fromDate, CancellationToken cancellationToken);
}
