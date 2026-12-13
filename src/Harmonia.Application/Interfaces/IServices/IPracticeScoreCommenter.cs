using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;

namespace Harmonia.Application.Interfaces.IServices;

/// <summary>
/// Asks the AI model for a few sentences of Vietnamese advice built from a score's numbers and issues and the
/// assignment's title and instruction: no audio, nothing about the member. Usage is null when the model was never
/// asked; the caller records it.
/// </summary>
public interface IPracticeScoreCommenter
{
    Task<(Result<string> Comment, AiUsage? Usage)> CommentAsync(
        PracticeAudioScoreResponse score, string title, string? instruction, bool isForDirector,
        CancellationToken cancellationToken);
}
