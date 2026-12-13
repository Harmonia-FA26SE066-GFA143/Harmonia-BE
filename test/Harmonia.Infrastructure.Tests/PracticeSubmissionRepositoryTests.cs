using Harmonia.Domain.Entities;
using Harmonia.Infrastructure.Repositories;
using Microsoft.EntityFrameworkCore;

namespace Harmonia.Infrastructure.Tests;

public class PracticeSubmissionRepositoryTests
{
    [Fact]
    public async Task Analyses_FilterBeforeSelectingLatestRecording_AndKeepReview_Async()
    {
        var ct = TestContext.Current.CancellationToken;
        using var db = new TestDb();
        var user = await db.AddUserAsync("analysis@test.com", cancellationToken: ct);
        await using var context = db.NewContext();
        var member = new MemberProfile { Id = Guid.NewGuid(), UserId = user.Id };
        var song = new Song { Id = Guid.NewGuid(), Title = "Song" };
        var assignment = new PracticeAssignment { Id = Guid.NewGuid(), Song = song, Title = "First" };
        var second = new PracticeAssignment { Id = Guid.NewGuid(), Song = song, Title = "Second" };
        var other = new PracticeAssignment { Song = song, Choir = new Choir { Name = "Other" } };
        var materialId = Guid.NewGuid();
        var skillId = Guid.NewGuid();
        PracticeSubmission Add(PracticeAssignment task, int attempt, int revision = 1)
        {
            var row = new PracticeSubmission
            {
                Id = Guid.NewGuid(), PracticeAssignment = task, Member = member, AttemptNo = attempt,
                SubmittedAt = DateTime.UtcNow.Date.AddMinutes(attempt), ScoredAt = DateTime.UtcNow,
                ScoreMaterialId = materialId, ScoreFileRevision = revision, ScoreVoiceSkillId = skillId,
                ScoreAnalysisJson = "{}",
            };
            context.Add(row);
            return row;
        }

        var first = Add(assignment, 1);
        var latest = Add(assignment, 2);
        var newest = Add(second, 3);
        Add(assignment, 4, 2);
        Add(other, 5);
        Add(assignment, 6).ScoredAt = null;
        await context.SaveChangesAsync(ct);
        context.ChangeTracker.Clear();
        var repo = new PracticeSubmissionRepository(context);
        first.ScoredAt = DateTime.UtcNow.AddDays(1);
        first.ScoreAnalysisJson = "updated";
        first.Status = Harmonia.Domain.Enums.SubmissionStatus.Passed;
        await repo.SaveAnalysisAsync(first, ct);
        var saved = await context.PracticeSubmissions.SingleAsync(x => x.Id == first.Id, ct);
        Assert.Equal("updated", saved.ScoreAnalysisJson);
        Assert.NotEqual(first.Status, saved.Status);
        Assert.Equal(latest.Id, Assert.Single(await repo.GetLatestAnalysesAsync(
            assignment.Id, null, materialId, 1, skillId, [], ct)).Id);
        Assert.Equal(newest.Id, Assert.Single(await repo.GetLatestAnalysesAsync(
            null, song.Id, materialId, 1, skillId, [], ct)).Id);
    }
}
