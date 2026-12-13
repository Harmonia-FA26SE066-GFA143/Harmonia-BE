using Harmonia.Domain.Common;
using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IRepositories;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;
using Harmonia.Infrastructure.Data;
using Microsoft.EntityFrameworkCore;

namespace Harmonia.Infrastructure.Repositories;

public class PracticeSubmissionRepository(HarmoniaDbContext dbContext)
    : GenericRepository<PracticeSubmission>(dbContext), IPracticeSubmissionRepository
{
    public async Task SaveAnalysisAsync(PracticeSubmission submission, CancellationToken cancellationToken)
    {
        // Only write score fields. A concurrent review owns the submission status and feedback.
        await DbContext.PracticeSubmissions.Where(x => x.Id == submission.Id)
            .ExecuteUpdateAsync(setters => setters
                .SetProperty(x => x.ScoredAt, submission.ScoredAt)
                .SetProperty(x => x.ScoreMaterialId, submission.ScoreMaterialId)
                .SetProperty(x => x.ScoreFileRevision, submission.ScoreFileRevision)
                .SetProperty(x => x.ScoreVoiceSkillId, submission.ScoreVoiceSkillId)
                .SetProperty(x => x.ScoreAnalysisJson, submission.ScoreAnalysisJson), cancellationToken);
    }

    public Task<Skill?> GetVoiceSkillAsync(Guid skillId, CancellationToken cancellationToken) =>
        DbContext.Skills.AsNoTracking().FirstOrDefaultAsync(
            s => s.Id == skillId && s.CategoryId == SkillCategoryIds.Vocal, cancellationToken);

    public Task<List<PracticeSubmission>> GetLatestAnalysesAsync(Guid? assignmentId, Guid? songId, Guid materialId,
        int fileRevision, Guid skillId, IReadOnlyCollection<Guid>? choirIds, CancellationToken cancellationToken)
    {
        var query = DbContext.PracticeSubmissions.AsNoTracking()
            .Where(x => x.ScoreMaterialId == materialId && x.ScoreFileRevision == fileRevision
                && x.ScoreVoiceSkillId == skillId && x.ScoredAt != null && x.ScoreAnalysisJson != null);
        if (choirIds != null)
            query = query.Where(x => x.PracticeAssignment.ChoirId == null ||
                choirIds.Contains(x.PracticeAssignment.ChoirId.Value));
        if (assignmentId != null)
            query = query.Where(x => x.PracticeAssignmentId == assignmentId);
        else
            query = query.Where(x => x.PracticeAssignment.SongId == songId);

        // Rescoring an older submission must not displace a more recent recording.
        return query.GroupBy(x => x.MemberId)
            .Select(g => g.OrderByDescending(x => x.SubmittedAt).ThenByDescending(x => x.AttemptNo)
                .ThenByDescending(x => x.Id).First())
            .ToListAsync(cancellationToken);
    }

    public async Task<bool> TryAddAsync(PracticeSubmission submission, CancellationToken cancellationToken)
    {
        DbContext.PracticeSubmissions.Add(submission);

        try
        {
            await DbContext.SaveChangesAsync(cancellationToken);
            return true;
        }
        catch (DbUpdateException) when (DbContext.Entry(submission).State == EntityState.Added)
        {
            // Another request took this attempt number between our read and our insert, so the unique
            // (assignment, member, attempt) index rejected ours. Checking for that row rather than the
            // provider's error number keeps this provider-neutral; any other failure is rethrown.
            DbContext.Entry(submission).State = EntityState.Detached;
            var taken = await DbContext.PracticeSubmissions.AnyAsync(
                x => x.PracticeAssignmentId == submission.PracticeAssignmentId
                    && x.MemberId == submission.MemberId
                    && x.AttemptNo == submission.AttemptNo,
                cancellationToken);
            if (taken) return false;
            throw;
        }
    }

    public async Task<PagedList<PracticeSubmission>> SearchAsync(
        Guid? assignmentId, SearchPracticeSubmissionsRequest filter, IReadOnlyCollection<Guid>? choirIds,
        CancellationToken cancellationToken)
    {
        var query = DbContext.PracticeSubmissions.AsNoTracking();

        if (assignmentId is { } id) query = query.Where(x => x.PracticeAssignmentId == id);

        // One assignment has one choir, so the choir and skill filters only narrow the queue across assignments.
        if (assignmentId is null && filter.ChoirId is { } choirId)
            query = query.Where(x => x.PracticeAssignment.ChoirId == choirId);

        if (assignmentId is null && filter.SkillId is { } skillId)
            query = query.Where(x => x.PracticeAssignment.Targets.Any(t => t.SkillId == skillId));

        if (!string.IsNullOrWhiteSpace(filter.Keyword))
        {
            var keyword = filter.Keyword.Trim();
            query = query.Where(x =>
                EF.Functions.Collate(x.Member.User.FullName, HarmoniaDbContext.SearchCollation).Contains(keyword));
        }

        if (choirIds is not null)
            query = query.Where(x => x.PracticeAssignment.ChoirId == null
                || choirIds.Contains(x.PracticeAssignment.ChoirId.Value));

        // Overdue is a state of the member's newest attempt, so it never looks at older ones.
        var isOverdueFilter = filter.Status == SubmissionStatus.Overdue;
        if (!filter.AllAttempts || isOverdueFilter)
        {
            query = query.Where(x => !DbContext.PracticeSubmissions.Any(newer =>
                newer.PracticeAssignmentId == x.PracticeAssignmentId
                && newer.MemberId == x.MemberId
                && newer.AttemptNo > x.AttemptNo));
        }

        if (isOverdueFilter)
        {
            // SQL copy of PracticeAssignment.IsOverdue for a member who has submitted; no row is stored as Overdue.
            var now = DateTime.UtcNow;
            query = query.Where(x => x.PracticeAssignment.DueDate < now && x.Status != SubmissionStatus.Passed);
        }
        else if (filter.Status is { } status)
        {
            query = query.Where(x => x.Status == status);
        }

        var totalCount = await query.CountAsync(cancellationToken);

        var ordered = assignmentId is null
            ? query.OrderBy(x => x.SubmittedAt).ThenBy(x => x.Id)
            : query.OrderBy(x => x.Member.User.FullName).ThenByDescending(x => x.AttemptNo).ThenBy(x => x.Id);

        var items = await WithMemberAndAssignment(ordered)
            .Skip((filter.PageNumber - 1) * filter.PageSize)
            .Take(filter.PageSize)
            .ToListAsync(cancellationToken);

        return new PagedList<PracticeSubmission>(items, filter.PageNumber, filter.PageSize, totalCount);
    }

    public async Task<PagedList<PracticeSubmission>> SearchForMemberAsync(
        Guid memberId, SearchMyPracticeSubmissionsRequest filter, CancellationToken cancellationToken)
    {
        var query = DbContext.PracticeSubmissions.AsNoTracking().Where(x => x.MemberId == memberId);

        if (filter.AssignmentId is { } assignmentId) query = query.Where(x => x.PracticeAssignmentId == assignmentId);

        var totalCount = await query.CountAsync(cancellationToken);

        var items = await WithMemberAndAssignment(query.OrderByDescending(x => x.SubmittedAt).ThenBy(x => x.Id))
            .Skip((filter.PageNumber - 1) * filter.PageSize)
            .Take(filter.PageSize)
            .ToListAsync(cancellationToken);

        return new PagedList<PracticeSubmission>(items, filter.PageNumber, filter.PageSize, totalCount);
    }

    public Task<PracticeSubmission?> GetWithMemberAsync(Guid id, CancellationToken cancellationToken) =>
        WithMemberAndAssignment(DbContext.PracticeSubmissions.AsNoTracking())
            .FirstOrDefaultAsync(x => x.Id == id, cancellationToken);

    public Task<PracticeSubmission?> GetForReviewAsync(Guid id, CancellationToken cancellationToken) =>
        WithMemberAndAssignment(DbContext.PracticeSubmissions)
            .FirstOrDefaultAsync(x => x.Id == id, cancellationToken);

    public async Task<bool> IsLatestAttemptAsync(PracticeSubmission submission, CancellationToken cancellationToken) =>
        !await DbContext.PracticeSubmissions.AnyAsync(
            x => x.PracticeAssignmentId == submission.PracticeAssignmentId
                && x.MemberId == submission.MemberId
                && x.AttemptNo > submission.AttemptNo,
            cancellationToken);

    public async Task<bool> TrySaveReviewAsync(
        PracticeSubmission submission, PracticeFeedback feedback, CancellationToken cancellationToken)
    {
        // Added explicitly: a new child with its Id already set, reached only through the tracked parent's
        // collection, would be taken for an existing row and UPDATEd instead of inserted.
        DbContext.PracticeFeedbacks.Add(feedback);

        try
        {
            await DbContext.SaveChangesAsync(cancellationToken);
            return true;
        }
        catch (DbUpdateConcurrencyException)
        {
            // Status is a concurrency token: the UPDATE matched no row because another review got there first.
            // The save ran in one transaction, so our feedback was rolled back with it; detach both.
            DbContext.Entry(feedback).State = EntityState.Detached;
            DbContext.Entry(submission).State = EntityState.Detached;
            return false;
        }
    }

    private static IQueryable<PracticeSubmission> WithMemberAndAssignment(IQueryable<PracticeSubmission> query) =>
        query
            .Include(x => x.Member.User)
            .Include(x => x.PracticeAssignment)
            .Include(x => x.Feedbacks)
                .ThenInclude(f => f.Reviewer)
            // Feedbacks is a collection: one query per include keeps paging from multiplying rows.
            .AsSplitQuery();
}
