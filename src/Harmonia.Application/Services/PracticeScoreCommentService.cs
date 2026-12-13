using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IRepositories;
using Harmonia.Application.Interfaces.IServices;
using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;

namespace Harmonia.Application.Services;

/// <summary>
/// The comment is a bonus on top of the measured score: when the AI fails, times out or is out of quota the score
/// still goes back with a reason for the missing comment.
/// </summary>
public class PracticeScoreCommentService(
    IPracticeScoreCommenter commenter,
    IAiUsageLogRepository aiUsageLogRepository,
    ICurrentUserService currentUser) : IPracticeScoreCommentService
{
    public async Task<Result<PracticeAudioScoreResponse>> AddCommentAsync(
        Result<PracticeAudioScoreResponse> score, string title, string? instruction, bool isForDirector,
        CancellationToken cancellationToken)
    {
        if (!score.IsSuccess) return score;

        var (comment, usage) = await commenter.CommentAsync(score.Value!, title, instruction, isForDirector, cancellationToken);
        if (usage is not null)
        {
            await aiUsageLogRepository.AddAsync(new AiUsageLog
            {
                Id = Guid.NewGuid(),
                Feature = AiFeature.PracticeScoreComment,
                Model = usage.Model,
                InputTokens = usage.InputTokens,
                OutputTokens = usage.OutputTokens,
                EstimatedCostUsd = AiModelPricing.EstimateCostUsd(usage.Model, usage.InputTokens, usage.OutputTokens),
                IsSuccess = comment.IsSuccess,
                ErrorCode = comment.Code,
                UserId = currentUser.UserId,
                CreatedAt = DateTime.UtcNow,
            }, cancellationToken);
            await aiUsageLogRepository.SaveChangesAsync(cancellationToken);
        }

        return comment.IsSuccess
            ? Result<PracticeAudioScoreResponse>.Success(score.Value! with { AiComment = comment.Value })
            : Result<PracticeAudioScoreResponse>.Success(score.Value! with { AiCommentError = comment.Code });
    }
}
