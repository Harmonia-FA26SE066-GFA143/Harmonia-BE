using AutoMapper;
using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IRepositories;
using Harmonia.Application.Interfaces.IServices;
using Harmonia.Application.Mappings;
using Harmonia.Application.Services;
using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;
using Microsoft.Extensions.Logging.Abstractions;
using NSubstitute;

namespace Harmonia.Application.Tests;

public class PracticeSubmissionServiceTests
{
    private readonly IPracticeSubmissionRepository _submissions = Substitute.For<IPracticeSubmissionRepository>();
    private readonly IPracticeAssignmentRepository _assignments = Substitute.For<IPracticeAssignmentRepository>();
    private readonly IFileStorageService _storage = Substitute.For<IFileStorageService>();
    private readonly INotificationService _notifications = Substitute.For<INotificationService>();
    private readonly IMemberProfileRepository _members = Substitute.For<IMemberProfileRepository>();
    private readonly IChoirScopeService _scope = ChoirScopeFakes.Unrestricted();
    private readonly IPracticeAudioScorer _scorer = Substitute.For<IPracticeAudioScorer>();
    private readonly IPracticeScoreCommentService _comments = Substitute.For<IPracticeScoreCommentService>();
    private readonly PracticeSubmissionService _sut;
    private readonly CancellationToken _ct = TestContext.Current.CancellationToken;

    private readonly PracticeAssignment _assignment = new()
    {
        Id = Guid.NewGuid(), Title = "Learn the entrance hymn", DueDate = DateTime.UtcNow.AddDays(2),
    };

    private readonly PracticeSubmission _submission;

    public PracticeSubmissionServiceTests()
    {
        _assignments.GetVocalSkillsForMemberAsync(Arg.Any<Guid>(), Arg.Any<Guid>(), _ct).Returns([]);
        var mapper = new MapperConfiguration(
                cfg =>
                {
                    cfg.AddProfile<PracticeSubmissionProfile>();
                    cfg.AddProfile<PracticeFeedbackProfile>();
                },
                NullLoggerFactory.Instance)
            .CreateMapper();
        _sut = new PracticeSubmissionService(_submissions, _assignments, _members, _notifications, _storage, _scope, _scorer, _comments, mapper);
        // Passes the score through; PracticeScoreCommentServiceTests covers the comment.
        _comments.AddCommentAsync(
                Arg.Any<Result<PracticeAudioScoreResponse>>(), Arg.Any<string>(), Arg.Any<string?>(), Arg.Any<CancellationToken>())
            .Returns(call => call.Arg<Result<PracticeAudioScoreResponse>>());
        _storage.GetSignedUrl(Arg.Any<string>()).Returns(call => $"signed:{call.Arg<string>()}");

        _submission = new PracticeSubmission
        {
            Id = Guid.NewGuid(),
            PracticeAssignmentId = _assignment.Id,
            PracticeAssignment = _assignment,
            MemberId = Guid.NewGuid(),
            Member = new MemberProfile { UserId = Guid.NewGuid(), User = new User { FullName = "Anna", AvatarUrl = "avatar" } },
            AudioPublicId = "harmonia/practice-submissions/a.m4a",
            AttemptNo = 2,
            Status = SubmissionStatus.Submitted,
        };
    }

    private void AssertReviewView(PracticeSubmissionDetailDto dto)
    {
        Assert.Equal(_submission.Id, dto.Id);
        Assert.Equal("Anna", dto.MemberName);
        Assert.Equal("avatar", dto.MemberAvatarUrl);
        Assert.Equal(_assignment.Title, dto.AssignmentTitle);
        Assert.Equal(_assignment.DueDate, dto.AssignmentDueDate);
        Assert.Equal($"signed:{_submission.AudioPublicId}", dto.AudioUrl);
    }

    [Fact]
    public async Task GetByAssignment_ExistingAssignment_ReturnsSubmissionsWithSignedAudio_Async()
    {
        var request = new SearchPracticeSubmissionsRequest();
        _assignments.GetByIdAsync(_assignment.Id, _ct).Returns(_assignment);
        _submissions.SearchAsync(_assignment.Id, request, null, _ct)
            .Returns(new PagedList<PracticeSubmission>([_submission], 1, 20, 1));

        var result = await _sut.GetByAssignmentAsync(_assignment.Id, request, _ct);

        Assert.True(result.IsSuccess);
        AssertReviewView(Assert.Single(result.Value!.Items));
    }

    [Fact]
    public async Task GetByAssignment_UnknownAssignment_ReturnsPracticeAssignmentNotFound_Async()
    {
        var result = await _sut.GetByAssignmentAsync(Guid.NewGuid(), new SearchPracticeSubmissionsRequest(), _ct);

        Assert.Equal(ErrorCodes.PracticeAssignmentNotFound, result.Code);
        await _submissions.DidNotReceiveWithAnyArgs().SearchAsync(default, default!, default, default);
    }

    [Fact]
    public async Task Search_ByChoirTheDirectorDoesNotLead_ReturnsChoirNotFound_Async()
    {
        _scope.GetDirectedChoirIdsAsync(_ct).Returns([Guid.NewGuid()]);

        var result = await _sut.SearchAsync(new SearchPracticeSubmissionsRequest { ChoirId = Guid.NewGuid() }, _ct);

        Assert.Equal(ErrorCodes.ChoirNotFound, result.Code);
        await _submissions.DidNotReceiveWithAnyArgs().SearchAsync(default, default!, default, default);
    }

    [Fact]
    public async Task Search_SearchesEveryAssignment_Async()
    {
        var request = new SearchPracticeSubmissionsRequest { Status = SubmissionStatus.Submitted };
        _submissions.SearchAsync(null, request, null, _ct)
            .Returns(new PagedList<PracticeSubmission>([_submission], 1, 20, 1));

        var result = await _sut.SearchAsync(request, _ct);

        AssertReviewView(Assert.Single(result.Value!.Items));
    }

    [Fact]
    public async Task GetById_ExistingSubmission_ReturnsFreshSignedAudio_Async()
    {
        _submissions.GetWithMemberAsync(_submission.Id, _ct).Returns(_submission);

        var result = await _sut.GetByIdAsync(_submission.Id, _ct);

        AssertReviewView(result.Value!);
    }

    [Fact]
    public async Task GetById_UnknownSubmission_ReturnsPracticeSubmissionNotFound_Async()
    {
        var result = await _sut.GetByIdAsync(Guid.NewGuid(), _ct);

        Assert.Equal(ErrorCodes.PracticeSubmissionNotFound, result.Code);
        _storage.DidNotReceiveWithAnyArgs().GetSignedUrl(default!);
    }

    // ---- Review (FE-43, FE-44) ----

    private readonly Guid _directorId = Guid.NewGuid();

    private PracticeFeedback? _savedFeedback;

    /// <summary>
    /// A saved review shows up in the submission's Feedbacks with its reviewer, as the service's reload after
    /// saving would find it in the database.
    /// </summary>
    private void ReviewableSubmission(bool isLatest = true, bool saves = true)
    {
        _submissions.GetForReviewAsync(_submission.Id, _ct).Returns(_submission);
        _submissions.GetWithMemberAsync(_submission.Id, _ct).Returns(_submission);
        _submissions.IsLatestAttemptAsync(_submission, _ct).Returns(isLatest);
        _submissions.TrySaveReviewAsync(_submission, Arg.Do<PracticeFeedback>(f =>
            {
                _savedFeedback = f;
                if (!saves) return;
                f.Reviewer = new User { FullName = "Director" };
                _submission.Feedbacks.Add(f);
            }), _ct)
            .Returns(saves);
    }

    private Task<Result<PracticeSubmissionReviewDto>> ReviewAsync(SubmissionStatus result, string? comment = null) =>
        _sut.ReviewAsync(_directorId, _submission.Id, new ReviewPracticeSubmissionRequest { Result = result, Comment = comment }, _ct);

    private async Task AssertNotReviewedAsync()
    {
        Assert.Equal(SubmissionStatus.Submitted, _submission.Status);
        await _submissions.DidNotReceiveWithAnyArgs().TrySaveReviewAsync(default!, default!, default);
        await _notifications.DidNotReceiveWithAnyArgs().SendAsync(default!, default);
    }

    [Theory]
    [InlineData(SubmissionStatus.Passed, null, "Bài tập đạt yêu cầu")]
    [InlineData(SubmissionStatus.NeedsRevision, "  Hold the last note longer  ", "Bài tập cần chỉnh sửa")]
    public async Task Review_LatestSubmitted_RecordsFeedbackAndNotifiesMember_Async(
        SubmissionStatus decision, string? comment, string expectedTitle)
    {
        ReviewableSubmission();

        var result = await ReviewAsync(decision, comment);

        Assert.True(result.IsSuccess);
        Assert.Equal(decision, _submission.Status);
        var feedback = Assert.IsType<PracticeFeedback>(_savedFeedback);
        Assert.Equal(_submission.Id, feedback.SubmissionId);
        Assert.Equal(decision, feedback.Result);
        Assert.Equal(_directorId, feedback.ReviewerId);
        Assert.Equal(comment?.Trim(), feedback.Comment);
        Assert.Equal(decision, result.Value!.Status);
        Assert.Equal(decision, result.Value.Feedback.Result);
        Assert.Equal(comment?.Trim(), result.Value.Feedback.Comment);
        Assert.Equal("Director", result.Value.Feedback.ReviewerName);
        Assert.Equal(feedback.Id, Assert.Single(result.Value.Feedbacks).Id);
        Assert.Equal($"signed:{_submission.AudioPublicId}", result.Value.AudioUrl);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x =>
                x.Type == NotificationType.PracticeFeedback
                && x.Title == expectedTitle
                && x.ReferenceType == nameof(PracticeSubmission)
                && x.ReferenceId == _submission.Id
                && x.RecipientUserIds.SequenceEqual(new[] { _submission.Member.UserId })),
            _ct);
    }

    [Fact]
    public async Task Review_UnknownSubmission_ReturnsPracticeSubmissionNotFound_Async()
    {
        var result = await ReviewAsync(SubmissionStatus.Passed);

        Assert.Equal(ErrorCodes.PracticeSubmissionNotFound, result.Code);
        await AssertNotReviewedAsync();
    }

    [Fact]
    public async Task Review_OlderAttempt_ReturnsSuperseded_Async()
    {
        ReviewableSubmission(isLatest: false);

        var result = await ReviewAsync(SubmissionStatus.Passed);

        Assert.Equal(ErrorCodes.PracticeSubmissionSuperseded, result.Code);
        await AssertNotReviewedAsync();
    }

    [Theory]
    [InlineData(SubmissionStatus.Passed)]
    [InlineData(SubmissionStatus.NeedsRevision)]
    [InlineData(SubmissionStatus.Overdue)]
    public async Task Review_NotSubmitted_ReturnsAlreadyReviewed_Async(SubmissionStatus status)
    {
        _submission.Status = status;
        ReviewableSubmission();

        var result = await ReviewAsync(SubmissionStatus.Passed);

        Assert.Equal(ErrorCodes.PracticeSubmissionAlreadyReviewed, result.Code);
        Assert.Equal(status, _submission.Status);
        await _notifications.DidNotReceiveWithAnyArgs().SendAsync(default!, default);
    }

    [Fact]
    public async Task Review_ConcurrentReviewWins_ReturnsAlreadyReviewedWithoutNotifying_Async()
    {
        ReviewableSubmission(saves: false);

        var result = await ReviewAsync(SubmissionStatus.Passed);

        Assert.Equal(ErrorCodes.PracticeSubmissionAlreadyReviewed, result.Code);
        await _notifications.DidNotReceiveWithAnyArgs().SendAsync(default!, default);
    }

    // ---- Extra feedback and result change (FE-44) ----

    private Task<Result<PracticeSubmissionDetailDto>> AddFeedbackAsync(string comment, SubmissionStatus? result = null) =>
        _sut.AddFeedbackAsync(_directorId, _submission.Id, new AddPracticeFeedbackRequest { Comment = comment, Result = result }, _ct);

    private Task AssertNotifiedAsync(string expectedTitle) =>
        _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x =>
                x.Type == NotificationType.PracticeFeedback
                && x.Title == expectedTitle
                && x.ReferenceId == _submission.Id
                && x.RecipientUserIds.SequenceEqual(new[] { _submission.Member.UserId })),
            _ct);

    [Theory]
    [InlineData(null)]
    [InlineData(SubmissionStatus.Passed)]
    public async Task AddFeedback_CommentOnly_KeepsResultAndAppendsFeedback_Async(SubmissionStatus? sameResult)
    {
        _submission.Status = SubmissionStatus.Passed;
        ReviewableSubmission();

        var result = await AddFeedbackAsync("  Nice phrasing  ", sameResult);

        Assert.True(result.IsSuccess);
        Assert.Equal(SubmissionStatus.Passed, _submission.Status);
        Assert.Equal(SubmissionStatus.Passed, _savedFeedback!.Result);
        Assert.Equal("Nice phrasing", _savedFeedback.Comment);
        Assert.Equal("Director", Assert.Single(result.Value!.Feedbacks).ReviewerName);
        // A plain comment never asks whether the attempt is the newest.
        await _submissions.DidNotReceiveWithAnyArgs().IsLatestAttemptAsync(default!, default);
        await AssertNotifiedAsync("Nhận xét mới cho bài tập");
    }

    [Theory]
    [InlineData(SubmissionStatus.NeedsRevision, SubmissionStatus.Passed)]
    [InlineData(SubmissionStatus.Passed, SubmissionStatus.NeedsRevision)]
    public async Task AddFeedback_ResultChangeOnNewestAttempt_ChangesStatusAndNotifies_Async(
        SubmissionStatus from, SubmissionStatus to)
    {
        _submission.Status = from;
        ReviewableSubmission();

        var result = await AddFeedbackAsync("Listened again", to);

        Assert.True(result.IsSuccess);
        Assert.Equal(to, _submission.Status);
        Assert.Equal(to, _savedFeedback!.Result);
        Assert.Equal(to, result.Value!.Status);
        await AssertNotifiedAsync("Kết quả bài tập đã thay đổi");
    }

    [Fact]
    public async Task AddFeedback_ResultChangeOnOlderAttempt_ReturnsSuperseded_Async()
    {
        _submission.Status = SubmissionStatus.NeedsRevision;
        ReviewableSubmission(isLatest: false);

        var result = await AddFeedbackAsync("Actually fine", SubmissionStatus.Passed);

        Assert.Equal(ErrorCodes.PracticeSubmissionSuperseded, result.Code);
        Assert.Equal(SubmissionStatus.NeedsRevision, _submission.Status);
        await _submissions.DidNotReceiveWithAnyArgs().TrySaveReviewAsync(default!, default!, default);
    }

    [Fact]
    public async Task AddFeedback_CommentOnOlderAttempt_IsAllowed_Async()
    {
        _submission.Status = SubmissionStatus.NeedsRevision;
        ReviewableSubmission(isLatest: false);

        var result = await AddFeedbackAsync("For the record");

        Assert.True(result.IsSuccess);
    }

    [Fact]
    public async Task AddFeedback_NotYetGraded_ReturnsNotReviewed_Async()
    {
        ReviewableSubmission();

        var result = await AddFeedbackAsync("Too early");

        Assert.Equal(ErrorCodes.PracticeSubmissionNotReviewed, result.Code);
        await AssertNotReviewedAsync();
    }

    [Fact]
    public async Task AddFeedback_UnknownSubmission_ReturnsPracticeSubmissionNotFound_Async()
    {
        var result = await AddFeedbackAsync("Hello");

        Assert.Equal(ErrorCodes.PracticeSubmissionNotFound, result.Code);
    }

    [Fact]
    public async Task AddFeedback_ConcurrentResultChange_ReturnsAlreadyReviewedWithoutNotifying_Async()
    {
        _submission.Status = SubmissionStatus.NeedsRevision;
        ReviewableSubmission(saves: false);

        var result = await AddFeedbackAsync("Changed my mind", SubmissionStatus.Passed);

        Assert.Equal(ErrorCodes.PracticeSubmissionAlreadyReviewed, result.Code);
        await _notifications.DidNotReceiveWithAnyArgs().SendAsync(default!, default);
    }

    // ---- Member's own submissions (UC-10) ----

    private readonly MemberProfile _caller = new() { Id = Guid.NewGuid(), UserId = Guid.NewGuid() };

    [Fact]
    public async Task GetMine_ReturnsOwnSubmissionsWithFeedback_Async()
    {
        _members.GetByUserIdAsync(_caller.UserId, _ct).Returns(_caller);
        _submission.Status = SubmissionStatus.NeedsRevision;
        _submission.Feedbacks.Add(new PracticeFeedback
        {
            Result = SubmissionStatus.NeedsRevision, Comment = "Breathe earlier", ReviewedAt = DateTime.UtcNow,
            Reviewer = new User { FullName = "Director" },
        });
        var request = new SearchMyPracticeSubmissionsRequest { AssignmentId = _assignment.Id };
        _submissions.SearchForMemberAsync(_caller.Id, request, _ct)
            .Returns(new PagedList<PracticeSubmission>([_submission], 1, 20, 1));

        var result = await _sut.GetMineAsync(_caller.UserId, request, _ct);

        var item = Assert.Single(result.Value!.Items);
        Assert.Equal(SubmissionStatus.NeedsRevision, item.Status);
        Assert.Equal($"signed:{_submission.AudioPublicId}", item.AudioUrl);
        var feedback = Assert.Single(item.Feedbacks);
        Assert.Equal("Breathe earlier", feedback.Comment);
        Assert.Equal("Director", feedback.ReviewerName);
    }

    [Fact]
    public async Task GetMine_NoMemberProfile_ReturnsMemberNotFound_Async()
    {
        var result = await _sut.GetMineAsync(Guid.NewGuid(), new SearchMyPracticeSubmissionsRequest(), _ct);

        Assert.Equal(ErrorCodes.MemberNotFound, result.Code);
    }

    [Fact]
    public async Task GetMineById_OwnSubmission_ReturnsIt_Async()
    {
        _members.GetByUserIdAsync(_caller.UserId, _ct).Returns(_caller);
        _submission.MemberId = _caller.Id;
        _submissions.GetWithMemberAsync(_submission.Id, _ct).Returns(_submission);

        var result = await _sut.GetMineByIdAsync(_caller.UserId, _submission.Id, _ct);

        Assert.Equal(_submission.Id, result.Value!.Id);
    }

    [Fact]
    public async Task GetMineById_AnotherMembersSubmission_ReturnsNotFound_Async()
    {
        _members.GetByUserIdAsync(_caller.UserId, _ct).Returns(_caller);
        _submissions.GetWithMemberAsync(_submission.Id, _ct).Returns(_submission);

        var result = await _sut.GetMineByIdAsync(_caller.UserId, _submission.Id, _ct);

        Assert.Equal(ErrorCodes.PracticeSubmissionNotFound, result.Code);
        _storage.DidNotReceiveWithAnyArgs().GetSignedUrl(default!);
    }

    [Fact]
    public async Task Score_MusicXml_SavesAnalysisOnTheSubmittedAttempt_Async()
    {
        var material = new MusicMaterial { Id = Guid.NewGuid(), PlaybackNotesPublicId = "notes.json",
            MaterialType = MaterialType.InteractiveScore, FileRevision = 3 };
        var analysis = new PracticeScoreAnalysis(Guid.NewGuid(), [2, 3], []);
        _submissions.GetWithMemberAsync(_submission.Id, _ct).Returns(_submission);
        _assignments.GetScoringReferenceAsync(_assignment.Id, null, _ct).Returns(material);
        _scorer.ScoreAsync(Arg.Any<string>(), Arg.Any<string>(), Arg.Any<string>(), false,
            Arg.Any<IReadOnlyCollection<string>>(), _ct, Arg.Any<PracticeScoreReferenceOptions>())
            .Returns(Result<PracticeAudioScoreResponse>.Success(new(90, 90, 90, 100, "Alto") { Analysis = analysis }));
        var result = await _sut.ScoreAsync(_submission.Id, _ct);
        Assert.True(result.IsSuccess);
        await _submissions.Received(1).SaveAnalysisAsync(_submission, _ct);
        Assert.Equal(material.Id, _submission.ScoreMaterialId);
        Assert.Equal(3, _submission.ScoreFileRevision);
        Assert.Equal(analysis.SkillId, _submission.ScoreVoiceSkillId);
        Assert.NotNull(_submission.ScoredAt);
        Assert.Equal(System.Text.Json.JsonSerializer.Serialize(analysis), _submission.ScoreAnalysisJson);
    }

    [Fact]
    public async Task Statistics_UsesCoverageAndCountsEachKindOncePerMember_Async()
    {
        var skill = new Skill { Id = Guid.NewGuid(), Name = "Alto" };
        var request = new GetPracticeMeasureStatisticsRequest { SkillId = skill.Id, SongId = Guid.NewGuid(),
            MaterialId = Guid.NewGuid(), FileRevision = 2 };
        PracticeSubmission Row(int[] covered, params PracticeMeasureIssue[] issues) => new()
        {
            MemberId = Guid.NewGuid(),
            ScoreAnalysisJson = System.Text.Json.JsonSerializer.Serialize(new PracticeScoreAnalysis(skill.Id, covered, issues)),
        };
        var flat = new PracticeMeasureIssue("Flat", 1, 2, 3);
        _submissions.GetVoiceSkillAsync(skill.Id, _ct).Returns(skill);
        _submissions.GetLatestAnalysesAsync(null, request.SongId, request.MaterialId.Value, 2, skill.Id,
            Arg.Any<IReadOnlyCollection<Guid>?>(), _ct).Returns([
                Row([1, 2, 3], flat, flat, new PracticeMeasureIssue("Rushing", 10, 2, 2)),
                Row([1, 2], new PracticeMeasureIssue("KeyShift", 2, null, null)), Row([2]), Row([3]),
            ]);
        var result = await _sut.GetMeasureStatisticsAsync(request, _ct);
        var row = Assert.Single(result.Value!.Measures);
        Assert.Equal(2, row.Measure);
        Assert.Equal(3, row.CoveredMemberCount);
        Assert.Equal(1, row.AffectedMemberCount);
        Assert.Equal(33.33, row.ErrorRate);
        Assert.Equal(1, row.Issues["flat"]);
        Assert.Equal(1, row.Issues["rushing"]);
    }

    [Fact]
    public async Task Statistics_AnotherDirectorsAssignment_IsHidden_Async()
    {
        _assignment.ChoirId = Guid.NewGuid();
        _assignments.GetByIdAsync(_assignment.Id, _ct).Returns(_assignment);
        _scope.CanManageChoirAsync(_assignment.ChoirId, _ct).Returns(false);
        var result = await _sut.GetMeasureStatisticsAsync(new GetPracticeMeasureStatisticsRequest
            { AssignmentId = _assignment.Id, SkillId = Guid.NewGuid() }, _ct);
        Assert.Equal(ErrorCodes.PracticeAssignmentNotFound, result.Code);
    }

    [Fact]
    public async Task Score_WithMidiReference_ScoresStoredAudio_Async()
    {
        var expected = new PracticeAudioScoreResponse(80, 85, 70, 100, "Soprano");
        List<string> parts = ["Soprano"];
        _submissions.GetWithMemberAsync(_submission.Id, _ct).Returns(_submission);
        _assignments.GetVocalSkillsForMemberAsync(_assignment.Id, _submission.MemberId, _ct).Returns(parts.Select(name => new Skill { Name = name }).ToList());
        _assignments.GetScoringReferenceAsync(_assignment.Id, null, _ct).Returns(new MusicMaterial { PlaybackNotesPublicId = "notes.json" });
        _scorer.ScoreAsync($"signed:{_submission.AudioPublicId}", _submission.AudioPublicId, "signed:notes.json", false, Arg.Is<IReadOnlyCollection<string>>(x => x.SequenceEqual(parts)), _ct,
            Arg.Is<PracticeScoreReferenceOptions>(r => r.NotesKey.HasValue && r.NotesKey.Value.NotesId == "notes.json"))
            .Returns(Result<PracticeAudioScoreResponse>.Success(expected));

        var result = await _sut.ScoreAsync(_submission.Id, _ct);

        Assert.Equal(expected, result.Value);
    }

    [Fact]
    public async Task Score_InstrumentOnly_ScoresChords_Async()
    {
        var expected = new PracticeAudioScoreResponse(75, null, 70, 100, null)
        {
            RecordingKind = PracticeAudioScoreResponse.Instrument, ChordScore = 78,
        };
        _submissions.GetWithMemberAsync(_submission.Id, _ct).Returns(_submission);
        _assignments.IsInstrumentOnlyForMemberAsync(_assignment.Id, _submission.MemberId, _ct).Returns(true);
        _assignments.GetScoringReferenceAsync(_assignment.Id, null, _ct).Returns(new MusicMaterial { PlaybackNotesPublicId = "notes.json" });
        _scorer.ScoreAsync($"signed:{_submission.AudioPublicId}", _submission.AudioPublicId, "signed:notes.json", true, Arg.Is<IReadOnlyCollection<string>>(x => x.Count == 0), _ct,
            Arg.Is<PracticeScoreReferenceOptions>(r => r.NotesKey.HasValue && r.NotesKey.Value.NotesId == "notes.json"))
            .Returns(Result<PracticeAudioScoreResponse>.Success(expected));

        var result = await _sut.ScoreAsync(_submission.Id, _ct);

        Assert.Equal(expected, result.Value);
        await _assignments.DidNotReceiveWithAnyArgs().GetVocalSkillsForMemberAsync(default, default, default);
    }

    [Fact]
    public async Task Score_KindOther_ReturnsNotApplicableWithoutScoring_Async()
    {
        _assignment.Kind = PracticeKind.Other;
        _submissions.GetWithMemberAsync(_submission.Id, _ct).Returns(_submission);

        var result = await _sut.ScoreAsync(_submission.Id, _ct);

        Assert.Equal(ErrorCodes.PracticeScoringNotApplicable, result.Code);
        await _scorer.DidNotReceiveWithAnyArgs().ScoreAsync(default(string)!, default!, default!, default, default!, default);
    }

    [Fact]
    public async Task Score_KindInstrument_ScoresChordsForAnyMember_Async()
    {
        _assignment.Kind = PracticeKind.Instrument;
        var expected = new PracticeAudioScoreResponse(75, null, 70, 100, null) { RecordingKind = PracticeAudioScoreResponse.Instrument };
        _submissions.GetWithMemberAsync(_submission.Id, _ct).Returns(_submission);
        _assignments.GetScoringReferenceAsync(_assignment.Id, null, _ct).Returns(new MusicMaterial { PlaybackNotesPublicId = "notes.json" });
        _scorer.ScoreAsync($"signed:{_submission.AudioPublicId}", _submission.AudioPublicId, "signed:notes.json", true, Arg.Any<IReadOnlyCollection<string>>(), _ct,
            Arg.Is<PracticeScoreReferenceOptions>(r => r.NotesKey.HasValue && r.NotesKey.Value.NotesId == "notes.json"))
            .Returns(Result<PracticeAudioScoreResponse>.Success(expected));

        var result = await _sut.ScoreAsync(_submission.Id, _ct);

        Assert.Equal(expected, result.Value);
        await _assignments.DidNotReceiveWithAnyArgs().IsInstrumentOnlyForMemberAsync(default, default, default);
        await _comments.Received(1).AddCommentAsync(
            Arg.Any<Result<PracticeAudioScoreResponse>>(), _assignment.Title, _assignment.Instruction, _ct);
    }

    [Fact]
    public async Task Score_NoMidiReference_ReturnsReferenceMissing_Async()
    {
        _submissions.GetWithMemberAsync(_submission.Id, _ct).Returns(_submission);
        _assignments.GetScoringReferenceAsync(_assignment.Id, null, _ct).Returns((MusicMaterial?)null);

        var result = await _sut.ScoreAsync(_submission.Id, _ct);

        Assert.Equal(ErrorCodes.PracticeReferenceMissing, result.Code);
    }

    [Fact]
    public async Task Score_OutsideDirectorsChoirs_ReturnsNotFound_Async()
    {
        _submissions.GetWithMemberAsync(_submission.Id, _ct).Returns(_submission);
        _scope.CanManageChoirAsync(Arg.Any<Guid?>(), _ct).Returns(false);

        var result = await _sut.ScoreAsync(_submission.Id, _ct);

        Assert.Equal(ErrorCodes.PracticeSubmissionNotFound, result.Code);
        await _scorer.DidNotReceiveWithAnyArgs().ScoreAsync(default(string)!, default!, default!, default, default!, _ct);
    }
}
