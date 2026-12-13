using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;

namespace Harmonia.Application.Interfaces.IServices;

public interface IScoreTimelineReader
{
    Task<Result<ScoreTimelineMetadata>> ReadAsync(string notesUrl, CancellationToken cancellationToken);
}
