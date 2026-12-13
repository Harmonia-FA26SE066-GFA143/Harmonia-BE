using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IRepositories;
using Harmonia.Application.Interfaces.IServices;
using Harmonia.Application.Services;
using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;
using NSubstitute;

namespace Harmonia.Application.Tests;

public class PracticeScoreCommentServiceTests
{
    private readonly IPracticeScoreCommenter _commenter = Substitute.For<IPracticeScoreCommenter>();
    private readonly IAiUsageLogRepository _aiUsage = Substitute.For<IAiUsageLogRepository>();
    private readonly ICurrentUserService _currentUser = Substitute.For<ICurrentUserService>();
    private readonly PracticeScoreCommentService _sut;
    private readonly Guid _userId = Guid.NewGuid();
    private readonly CancellationToken _ct = TestContext.Current.CancellationToken;
    private const string Title = "Week 3: Kyrie";
    private const string Instruction = "Mind the refrain";

    private static readonly PracticeAudioScoreResponse Score = new(80, 85, 70, 100, "Alto")
    {
        Issues = [new PracticeScoreIssue(12, 17, PracticeScoreIssue.Flat, 0.6)],
    };

    public PracticeScoreCommentServiceTests()
    {
        _currentUser.UserId.Returns(_userId);
        _sut = new PracticeScoreCommentService(_commenter, _aiUsage, _currentUser);
    }

    [Fact]
    public async Task AddComment_AiAnswers_AttachesCommentAndLogsUsage_Async()
    {
        _commenter.CommentAsync(Score, Title, Instruction, false, _ct)
            .Returns((Result<string>.Success("Bạn giữ nhịp tốt."), new AiUsage("gemini-2.5-flash", 400, 80)));

        var result = await _sut.AddCommentAsync(Result<PracticeAudioScoreResponse>.Success(Score), Title, Instruction, false, _ct);

        Assert.Equal("Bạn giữ nhịp tốt.", result.Value!.AiComment);
        Assert.Equal(Score.Issues, result.Value.Issues);
        await _aiUsage.Received(1).AddAsync(Arg.Is<AiUsageLog>(x => x.Feature == AiFeature.PracticeScoreComment
            && x.IsSuccess && x.UserId == _userId && x.InputTokens == 400 && x.OutputTokens == 80), _ct);
        await _aiUsage.Received(1).SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task AddComment_AiOutOfQuota_ReturnsScoreWithoutComment_AndLogsFailure_Async()
    {
        _commenter.CommentAsync(Score, Title, Instruction, true, _ct)
            .Returns((Result<string>.Failure(ErrorCodes.AiQuotaExceeded), new AiUsage("gemini-2.5-flash", 0, 0)));

        var result = await _sut.AddCommentAsync(Result<PracticeAudioScoreResponse>.Success(Score), Title, Instruction, true, _ct);

        Assert.True(result.IsSuccess);
        Assert.Null(result.Value!.AiComment);
        Assert.Equal(ErrorCodes.AiQuotaExceeded, result.Value.AiCommentError);
        await _aiUsage.Received(1).AddAsync(
            Arg.Is<AiUsageLog>(x => !x.IsSuccess && x.ErrorCode == ErrorCodes.AiQuotaExceeded), _ct);
    }

    [Fact]
    public async Task AddComment_AiNeverAsked_LogsNothing_Async()
    {
        _commenter.CommentAsync(Score, Title, Instruction, false, _ct).Returns((Result<string>.Failure(ErrorCodes.ExternalAiFailed), (AiUsage?)null));

        var result = await _sut.AddCommentAsync(Result<PracticeAudioScoreResponse>.Success(Score), Title, Instruction, false, _ct);

        Assert.Equal(Score.Score, result.Value!.Score);
        Assert.Equal(ErrorCodes.ExternalAiFailed, result.Value.AiCommentError);
        await _aiUsage.DidNotReceiveWithAnyArgs().AddAsync(default!, default);
    }

    [Fact]
    public async Task AddComment_FailedScore_PassesThroughWithoutAskingAi_Async()
    {
        var result = await _sut.AddCommentAsync(
            Result<PracticeAudioScoreResponse>.Failure(ErrorCodes.PracticeAudioUnreadable), Title, Instruction, false, _ct);

        Assert.Equal(ErrorCodes.PracticeAudioUnreadable, result.Code);
        await _commenter.DidNotReceiveWithAnyArgs().CommentAsync(default!, default!, default, default, default);
    }
}
