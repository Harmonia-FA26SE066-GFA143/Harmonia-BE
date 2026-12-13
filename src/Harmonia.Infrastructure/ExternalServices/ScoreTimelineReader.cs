using System.Text.Json;
using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IServices;
using Harmonia.Domain.Common;

namespace Harmonia.Infrastructure.ExternalServices;

public class ScoreTimelineReader(HttpClient httpClient) : IScoreTimelineReader
{
    public async Task<Result<ScoreTimelineMetadata>> ReadAsync(string notesUrl, CancellationToken cancellationToken)
    {
        try
        {
            using var response = await httpClient.GetAsync(notesUrl, cancellationToken);
            if (!response.IsSuccessStatusCode)
                return Result<ScoreTimelineMetadata>.Failure(ErrorCodes.ExternalStorageFailed);

            await using var stream = await response.Content.ReadAsStreamAsync(cancellationToken);
            using var document = await JsonDocument.ParseAsync(stream, cancellationToken: cancellationToken);
            return Result<ScoreTimelineMetadata>.Success(Read(document.RootElement));
        }
        catch (Exception ex) when (ex is HttpRequestException || (ex is OperationCanceledException && !cancellationToken.IsCancellationRequested))
        {
            return Result<ScoreTimelineMetadata>.Failure(ErrorCodes.ExternalStorageFailed);
        }
        catch (Exception ex) when (ex is JsonException or KeyNotFoundException or InvalidOperationException or FormatException)
        {
            return Result<ScoreTimelineMetadata>.Failure(ErrorCodes.PracticeReferenceMissing);
        }
    }

    internal static ScoreTimelineMetadata Read(JsonElement root, string? selectedPart = null)
    {
        if (!root.TryGetProperty("measures", out var measures)) return new(new HashSet<string>(), new Dictionary<int, (double, double)>());

        var partIds = root.GetProperty("tracks").EnumerateArray()
            .Select(track => track.TryGetProperty("partId", out var partId) ? partId.GetString() : null)
            .OfType<string>().Where(id => selectedPart == null || id == selectedPart).ToHashSet(StringComparer.Ordinal);
        var bounds = measures.EnumerateArray()
            .Where(x => partIds.Contains(x.GetProperty("partId").GetString() ?? string.Empty))
            .Select(x => (Position: x.GetProperty("measureIndex").GetInt32() + 1,
                Start: x.GetProperty("start").GetDouble(), End: x.GetProperty("end").GetDouble()))
            .GroupBy(x => x.Position)
            .ToDictionary(g => g.Key, g => (g.Min(x => x.Start), g.Max(x => x.End)));

        return new ScoreTimelineMetadata(partIds, bounds);
    }
}
