using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;

namespace Harmonia.Application.Interfaces.IServices;

/// <summary>
/// Asks the AI model for a few sentences of Vietnamese advice built only from a score's numbers and issues: no audio,
/// nothing about the member. Usage is null when the model was never asked; the caller records it.
/// </summary>
public interface IPracticeScoreCommenter
{
    Task<(Result<string> Comment, AiUsage? Usage)> CommentAsync(
        PracticeAudioScoreResponse score, CancellationToken cancellationToken);
}
