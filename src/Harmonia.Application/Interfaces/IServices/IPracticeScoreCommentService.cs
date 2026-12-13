using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;

namespace Harmonia.Application.Interfaces.IServices;

/// <summary>
/// Adds the AI comment to a successful score and records the AI call; a failed score passes through. The assignment's
/// title and instruction, written by the director, let the comment follow what was asked.
/// </summary>
public interface IPracticeScoreCommentService
{
    Task<Result<PracticeAudioScoreResponse>> AddCommentAsync(
        Result<PracticeAudioScoreResponse> score, string title, string? instruction, bool isForDirector,
        CancellationToken cancellationToken);
}
