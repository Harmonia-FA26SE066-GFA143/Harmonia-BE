using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;

namespace Harmonia.Application.Interfaces.IServices;

/// <summary>Adds the AI comment to a successful score and records the AI call; a failed score passes through.</summary>
public interface IPracticeScoreCommentService
{
    Task<Result<PracticeAudioScoreResponse>> AddCommentAsync(
        Result<PracticeAudioScoreResponse> score, CancellationToken cancellationToken);
}
