using Harmonia.Application.Common.Models;
using Harmonia.Application.Interfaces.IRepositories;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;
using Harmonia.Infrastructure.Data;
using Microsoft.EntityFrameworkCore;

namespace Harmonia.Infrastructure.Repositories;

public class ServiceRosterRepository(HarmoniaDbContext dbContext)
    : GenericRepository<ServiceRoster>(dbContext), IServiceRosterRepository
{
    public Task<LiturgicalEvent?> GetEventWithRosterAsync(Guid eventId, CancellationToken cancellationToken) =>
        DbContext.LiturgicalEvents
            .AsSplitQuery()
            .Include(x => x.ServiceRoster!.Assignments).ThenInclude(x => x.Skill)
            .Include(x => x.PersonnelRequirements).ThenInclude(x => x.Skill)
            .FirstOrDefaultAsync(x => x.Id == eventId, cancellationToken);

    public Task<SongList?> GetApprovedSongListAsync(Guid eventId, CancellationToken cancellationToken) =>
        DbContext.SongLists
            .AsNoTracking()
            .Include(x => x.Items).ThenInclude(x => x.Song)
            .Include(x => x.Items).ThenInclude(x => x.PersonnelRequirements).ThenInclude(x => x.Skill)
            .FirstOrDefaultAsync(x => x.EventId == eventId && x.Status == SongListStatus.Approved, cancellationToken);

    public Task<List<MemberSkill>> GetCandidateSkillsAsync(
        Guid eventId, IReadOnlyCollection<Guid> skillIds, CancellationToken cancellationToken) =>
        DbContext.MemberSkills
            .AsNoTracking()
            .Where(x => x.Status == ApprovalStatus.Approved
                && skillIds.Contains(x.SkillId)
                && x.Member.Status == MemberStatus.Active
                // The gender may have been edited after the skill was approved.
                && (x.Skill.Gender == null || x.Skill.Gender == x.Member.User.Gender)
                && x.Member.EventParticipations.Any(p => p.EventId == eventId && p.Status == ParticipationStatus.Confirmed))
            .ToListAsync(cancellationToken);

    public Task<List<RecentSkillService>> GetRecentSkillServicesAsync(
        IReadOnlyCollection<Guid> memberIds, IReadOnlyCollection<Guid> skillIds, DateOnly from, DateOnly to,
        CancellationToken cancellationToken) =>
        DbContext.RosterAssignments
            .Where(x => memberIds.Contains(x.MemberId)
                && skillIds.Contains(x.SkillId)
                && x.Status == RosterAssignmentStatus.Active
                && x.Roster.LiturgicalEvent.EventDate >= from
                && x.Roster.LiturgicalEvent.EventDate < to)
            .GroupBy(x => new { x.MemberId, x.SkillId })
            .Select(g => new RecentSkillService(
                g.Key.MemberId,
                g.Key.SkillId,
                g.Select(x => x.RosterId).Distinct().Count(),
                g.Max(x => x.Roster.LiturgicalEvent.EventDate)))
            .ToListAsync(cancellationToken);

    public Task<List<Guid>> GetMembersServingNearAsync(
        IReadOnlyCollection<Guid> memberIds, Guid excludeEventId, DateOnly date, TimeOnly from, TimeOnly to,
        Guid locationId, TimeOnly farFrom, TimeOnly farTo, CancellationToken cancellationToken) =>
        DbContext.RosterAssignments
            .Where(x => memberIds.Contains(x.MemberId)
                && x.Status == RosterAssignmentStatus.Active
                && x.Roster.EventId != excludeEventId
                && x.Roster.LiturgicalEvent.Status != EventStatus.Cancelled
                && x.Roster.LiturgicalEvent.EventDate == date
                && (x.Roster.LiturgicalEvent.LocationId == locationId
                    ? x.Roster.LiturgicalEvent.Time >= from && x.Roster.LiturgicalEvent.Time <= to
                    : x.Roster.LiturgicalEvent.Time >= farFrom && x.Roster.LiturgicalEvent.Time <= farTo))
            .Select(x => x.MemberId)
            .Distinct()
            .ToListAsync(cancellationToken);

    public Task<List<RosterAssignment>> GetAssignmentsAsync(Guid rosterId, CancellationToken cancellationToken) =>
        DbContext.RosterAssignments
            .AsNoTracking()
            .AsSplitQuery()
            .Include(x => x.Member.User)
            .Include(x => x.Member.MemberSkills.Where(s => s.Status == ApprovalStatus.Approved))
            .Include(x => x.Skill)
            .Include(x => x.SongListItem!.Song)
            .Where(x => x.RosterId == rosterId && x.Status == RosterAssignmentStatus.Active)
            .OrderBy(x => x.SongListItem!.DisplayOrder).ThenBy(x => x.Skill.Name).ThenBy(x => x.Member.User.FullName)
            .ToListAsync(cancellationToken);

    public Task<MemberProfile?> GetMemberForAssignmentAsync(
        Guid memberId, Guid eventId, CancellationToken cancellationToken) =>
        DbContext.MemberProfiles
            .AsNoTracking()
            .Include(x => x.User)
            // The director may hand-pick an Unsure member; only the suggestion is limited to Confirmed.
            .Include(x => x.EventParticipations.Where(p => p.EventId == eventId
                && (p.Status == ParticipationStatus.Confirmed || p.Status == ParticipationStatus.Unsure)))
            .FirstOrDefaultAsync(x => x.Id == memberId, cancellationToken);

    public Task<Gender?> GetSkillGenderAsync(Guid skillId, CancellationToken cancellationToken) =>
        DbContext.Skills.Where(x => x.Id == skillId).Select(x => x.Gender).FirstOrDefaultAsync(cancellationToken);

    public Task<ServiceRoster?> GetRosterByAssignmentAsync(Guid assignmentId, CancellationToken cancellationToken) =>
        DbContext.ServiceRosters
            .Include(x => x.LiturgicalEvent)
            .Include(x => x.Assignments).ThenInclude(x => x.Skill)
            .FirstOrDefaultAsync(x => x.Assignments.Any(a => a.Id == assignmentId), cancellationToken);

    public Task<ServiceRoster?> GetRosterWithEventAsync(Guid rosterId, CancellationToken cancellationToken) =>
        DbContext.ServiceRosters
            .Include(x => x.LiturgicalEvent.PersonnelRequirements).ThenInclude(x => x.Skill)
            .FirstOrDefaultAsync(x => x.Id == rosterId, cancellationToken);

    public Task<List<RosterAssignment>> GetAssignmentsWithEligibilityAsync(
        Guid rosterId, Guid eventId, CancellationToken cancellationToken) =>
        DbContext.RosterAssignments
            .AsNoTracking()
            .AsSplitQuery()
            .Include(x => x.Member.User)
            .Include(x => x.Member.MemberSkills.Where(s => s.Status == ApprovalStatus.Approved))
            .Include(x => x.Member.EventParticipations
                .Where(p => p.EventId == eventId
                    && (p.Status == ParticipationStatus.Confirmed || p.Status == ParticipationStatus.Unsure)))
            .Include(x => x.Skill)
            .Include(x => x.SongListItem!.Song)
            .Where(x => x.RosterId == rosterId && x.Status == RosterAssignmentStatus.Active)
            .OrderBy(x => x.SongListItem!.DisplayOrder).ThenBy(x => x.Skill.Name).ThenBy(x => x.Member.User.FullName)
            .ToListAsync(cancellationToken);

    public Task<ServiceRoster?> GetRosterForNotificationAsync(Guid rosterId, CancellationToken cancellationToken) =>
        DbContext.ServiceRosters
            .AsSplitQuery()
            .Include(x => x.LiturgicalEvent)
            .Include(x => x.Assignments.Where(a => a.Status == RosterAssignmentStatus.Active)).ThenInclude(x => x.Member)
            .Include(x => x.Assignments).ThenInclude(x => x.Skill)
            .Include(x => x.Assignments).ThenInclude(x => x.SongListItem!.Song)
            .FirstOrDefaultAsync(x => x.Id == rosterId, cancellationToken);

    public Task<List<RosterAssignment>> GetActiveLinesBetweenAsync(
        DateOnly fromDate, DateOnly toDate, CancellationToken cancellationToken) =>
        DbContext.RosterAssignments
            .AsNoTracking()
            .Include(x => x.Member.User)
            .Include(x => x.Roster.LiturgicalEvent)
            .Where(x => x.Status == RosterAssignmentStatus.Active
                && x.Roster.LiturgicalEvent.Status != EventStatus.Cancelled
                && x.Roster.LiturgicalEvent.EventDate >= fromDate
                && x.Roster.LiturgicalEvent.EventDate <= toDate)
            .ToListAsync(cancellationToken);

    public Task<List<RosterAssignment>> GetUpcomingAssignmentsForUpdateAsync(
        Guid? memberId, Guid skillId, DateOnly fromDate, CancellationToken cancellationToken) =>
        DbContext.RosterAssignments
            .Include(x => x.Roster.LiturgicalEvent)
            .Where(x => x.SkillId == skillId
                && (memberId == null || x.MemberId == memberId)
                && x.Status == RosterAssignmentStatus.Active
                && x.Roster.LiturgicalEvent.Status != EventStatus.Cancelled
                && x.Roster.LiturgicalEvent.EventDate >= fromDate)
            .ToListAsync(cancellationToken);
}
