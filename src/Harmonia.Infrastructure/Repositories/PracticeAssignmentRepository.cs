using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IRepositories;
using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;
using Harmonia.Infrastructure.Data;
using Microsoft.EntityFrameworkCore;

namespace Harmonia.Infrastructure.Repositories;

public class PracticeAssignmentRepository(HarmoniaDbContext dbContext)
    : GenericRepository<PracticeAssignment>(dbContext), IPracticeAssignmentRepository
{
    public async Task<PagedList<PracticeAssignment>> GetForMemberAsync(
        Guid memberId, SearchMyPracticeAssignmentsRequest filter, CancellationToken cancellationToken)
    {
        var query = VisibleToMember(memberId);

        if (filter.IsOpen is { } isOpen)
        {
            var now = DateTime.UtcNow;
            query = isOpen ? query.Where(x => x.DueDate >= now) : query.Where(x => x.DueDate < now);
        }

        if (filter.HasSubmission is { } hasSubmission)
            query = query.Where(x => x.Submissions.Any(s => s.MemberId == memberId) == hasSubmission);

        // "Newest attempt" is spelled out in each Where: EF cannot inline a shared C# helper into SQL.
        if (filter.Status == SubmissionStatus.Overdue)
        {
            // SQL copy of PracticeAssignment.IsOverdue; a repository test keeps the two in step.
            var now = DateTime.UtcNow;
            query = query.Where(x => x.DueDate < now
                && x.Submissions.Where(s => s.MemberId == memberId).OrderByDescending(s => s.AttemptNo)
                    .Select(s => (SubmissionStatus?)s.Status).FirstOrDefault() != SubmissionStatus.Passed);
        }
        else if (filter.Status is { } status)
        {
            query = query.Where(x => x.Submissions.Where(s => s.MemberId == memberId).OrderByDescending(s => s.AttemptNo)
                .Select(s => (SubmissionStatus?)s.Status).FirstOrDefault() == status);
        }

        var totalCount = await query.CountAsync(cancellationToken);

        var items = await WithDetails(query, memberId)
            .OrderByDescending(x => x.CreatedAt)
            .ThenBy(x => x.Id)
            .Skip((filter.PageNumber - 1) * filter.PageSize)
            .Take(filter.PageSize)
            .ToListAsync(cancellationToken);

        return new PagedList<PracticeAssignment>(items, filter.PageNumber, filter.PageSize, totalCount);
    }

    public async Task<PagedList<PracticeAssignment>> SearchAsync(
        SearchPracticeAssignmentsRequest filter, IReadOnlyCollection<Guid>? choirIds, CancellationToken cancellationToken)
    {
        var query = DbContext.PracticeAssignments.AsNoTracking();

        if (choirIds is not null)
            query = query.Where(x => x.ChoirId == null || choirIds.Contains(x.ChoirId.Value));

        if (filter.EventId is { } eventId)
            query = query.Where(x => x.EventId == eventId);

        if (filter.SongId is { } songId)
            query = query.Where(x => x.SongId == songId);

        if (filter.ChoirId is { } choirId)
            query = query.Where(x => x.ChoirId == choirId);

        if (filter.SkillId is { } skillId)
            query = query.Where(x => x.Targets.Any(t => t.SkillId == skillId));

        if (!string.IsNullOrWhiteSpace(filter.Keyword))
        {
            var keyword = filter.Keyword.Trim();
            query = query.Where(x => EF.Functions.Collate(x.Title, HarmoniaDbContext.SearchCollation).Contains(keyword)
                || x.Targets.Any(t => t.MemberId != null
                    && EF.Functions.Collate(t.Member!.User.FullName, HarmoniaDbContext.SearchCollation).Contains(keyword)));
        }

        var totalCount = await query.CountAsync(cancellationToken);

        var items = await query
            .Include(x => x.Targets)
            .Include(x => x.Materials)
            .AsSplitQuery()
            .OrderByDescending(x => x.DueDate)
            .ThenBy(x => x.Id)
            .Skip((filter.PageNumber - 1) * filter.PageSize)
            .Take(filter.PageSize)
            .ToListAsync(cancellationToken);

        return new PagedList<PracticeAssignment>(items, filter.PageNumber, filter.PageSize, totalCount);
    }

    public async Task<List<(DateTime DueDate, SubmissionStatus? LatestStatus)>> GetProgressForMemberAsync(
        Guid memberId, CancellationToken cancellationToken)
    {
        var rows = await VisibleToMember(memberId)
            .Select(x => new
            {
                x.DueDate,
                LatestStatus = x.Submissions.Where(s => s.MemberId == memberId).OrderByDescending(s => s.AttemptNo)
                    .Select(s => (SubmissionStatus?)s.Status).FirstOrDefault(),
            })
            .ToListAsync(cancellationToken);

        return rows.Select(x => (x.DueDate, x.LatestStatus)).ToList();
    }

    public Task<PracticeAssignment?> GetByIdForMemberAsync(Guid id, Guid memberId, CancellationToken cancellationToken) =>
        WithDetails(VisibleToMember(memberId), memberId).FirstOrDefaultAsync(x => x.Id == id, cancellationToken);

    public Task<PracticeAssignment?> GetForUpdateAsync(Guid id, CancellationToken cancellationToken) =>
        DbContext.PracticeAssignments
            .Include(x => x.Targets)
            .Include(x => x.Materials)
            .AsSplitQuery()
            .FirstOrDefaultAsync(x => x.Id == id, cancellationToken);

    public Task<bool> HasSubmissionsAsync(Guid id, CancellationToken cancellationToken) =>
        DbContext.PracticeSubmissions.AnyAsync(x => x.PracticeAssignmentId == id, cancellationToken);

    public Task<bool> TrySavePassageChangesAsync(Guid id, CancellationToken cancellationToken) =>
        DbContext.Database.CreateExecutionStrategy().ExecuteAsync(async () =>
        {
            await using var transaction = await DbContext.Database.BeginTransactionAsync(
                System.Data.IsolationLevel.Serializable, cancellationToken);
            if (await HasSubmissionsAsync(id, cancellationToken)) return false;

            await DbContext.SaveChangesAsync(acceptAllChangesOnSuccess: false, cancellationToken);
            await transaction.CommitAsync(cancellationToken);
            DbContext.ChangeTracker.AcceptAllChanges();
            return true;
        });

    public Task<MusicMaterial?> GetScoringReferenceAsync(Guid id, Guid? referenceMaterialId, CancellationToken cancellationToken) =>
        DbContext.PracticeAssignmentMaterials
            .AsNoTracking()
            .Where(x => x.PracticeAssignmentId == id && x.Material.IsActive && x.Material.PlaybackNotesPublicId != null
                && (referenceMaterialId == null || x.MaterialId == referenceMaterialId))
            .OrderBy(x => x.DisplayOrder)
            .Select(x => x.Material)
            .FirstOrDefaultAsync(cancellationToken);

    public Task<bool> IsInstrumentOnlyForMemberAsync(Guid id, Guid memberId, CancellationToken cancellationToken)
    {
        var matched = DbContext.PracticeAssignmentTargets.Where(t => t.PracticeAssignmentId == id
            && t.SkillId != null
            && DbContext.MemberSkills.Any(ms =>
                ms.MemberId == memberId && ms.SkillId == t.SkillId && ms.Status == ApprovalStatus.Approved));

        return DbContext.PracticeAssignments.AnyAsync(x => x.Id == id
            && x.Scope == AssignmentScope.SkillGroup
            && matched.Any()
            && !matched.Any(t => t.Skill!.CategoryId != SkillCategoryIds.Instrument), cancellationToken);
    }

    public async Task<List<Skill>> GetVocalSkillsForMemberAsync(Guid id, Guid memberId, CancellationToken cancellationToken)
    {
        var vocal = DbContext.MemberSkills.AsNoTracking().Where(ms => ms.MemberId == memberId
            && ms.Status == ApprovalStatus.Approved
            && ms.Skill.CategoryId == SkillCategoryIds.Vocal);

        var targeted = await vocal
            .Where(ms => DbContext.PracticeAssignments.Any(a => a.Id == id && a.Scope == AssignmentScope.SkillGroup)
                && DbContext.PracticeAssignmentTargets.Any(t => t.PracticeAssignmentId == id && t.SkillId == ms.SkillId))
            .Select(ms => ms.Skill)
            .ToListAsync(cancellationToken);

        return targeted.Count > 0 ? targeted : await vocal.Select(ms => ms.Skill).ToListAsync(cancellationToken);
    }

    public Task<List<PracticeAssignment>> GetByEventWithSubmissionsAsync(Guid eventId, CancellationToken cancellationToken) =>
        DbContext.PracticeAssignments
            .AsNoTracking()
            .Where(x => x.EventId == eventId)
            .Include(x => x.Targets)
            .Include(x => x.Submissions)
            .AsSplitQuery()
            .ToListAsync(cancellationToken);

    public Task<List<PracticeAssignment>> GetForMemberByEventsAsync(
        Guid memberId, IReadOnlyCollection<Guid> eventIds, CancellationToken cancellationToken) =>
        VisibleToMember(memberId)
            .Where(x => x.EventId != null && eventIds.Contains(x.EventId.Value))
            .Include(x => x.Submissions.Where(s => s.MemberId == memberId).OrderByDescending(s => s.AttemptNo).Take(1))
            .ToListAsync(cancellationToken);

    public Task<List<PracticeAssignment>> GetForReportAsync(
        SearchReportsRequest filter, IReadOnlyCollection<Guid> memberIds, CancellationToken cancellationToken)
    {
        var (eventId, seasonId) = (filter.EventId, filter.LiturgicalSeasonId);
        DateTime? fromUtc = filter.FromDate is { } from ? VietnamTime.StartOfDayUtc(from) : null;
        DateTime? toUtc = filter.ToDate is { } to ? VietnamTime.StartOfDayUtc(to.AddDays(1)) : null;

        return DbContext.PracticeAssignments
            .AsNoTracking()
            .Where(x => (fromUtc == null || x.DueDate >= fromUtc)
                && (toUtc == null || x.DueDate < toUtc)
                && (eventId == null || x.EventId == eventId)
                && (seasonId == null || x.LiturgicalEvent!.LiturgicalSeasonId == seasonId))
            .Include(x => x.Targets)
            .Include(x => x.Submissions.Where(s => memberIds.Contains(s.MemberId)))
            .AsSplitQuery()
            .ToListAsync(cancellationToken);
    }

    /// <summary>
    /// Scope All, a target naming the member, or a target skill the member holds approved today. Skill targets
    /// follow the member's current skills, so a newly approved skill also brings its earlier assignments.
    /// An assignment of a choir (D8) reaches only that choir's active members.
    /// EventPreparationService.Receives repeats this rule in memory; change both together.
    /// </summary>
    private IQueryable<PracticeAssignment> VisibleToMember(Guid memberId) =>
        DbContext.PracticeAssignments
            .AsNoTracking()
            .Where(x => x.ChoirId == null
                || DbContext.ChoirMemberships.Any(m => m.ChoirId == x.ChoirId && m.MemberId == memberId && m.IsActive))
            .Where(x => x.Scope == AssignmentScope.All
                || x.Targets.Any(t => t.MemberId == memberId
                    || DbContext.MemberSkills.Any(ms => ms.MemberId == memberId
                        && ms.SkillId == t.SkillId
                        && ms.Status == ApprovalStatus.Approved)));

    private static IQueryable<PracticeAssignment> WithDetails(IQueryable<PracticeAssignment> query, Guid memberId) =>
        query
            .Include(x => x.LiturgicalEvent)
            .Include(x => x.Song)
            .Include(x => x.Material)
            .Include(x => x.Materials).ThenInclude(x => x.Material)
            .Include(x => x.Submissions.Where(s => s.MemberId == memberId).OrderByDescending(s => s.AttemptNo).Take(1))
            .AsSplitQuery();
}
