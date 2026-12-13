namespace Harmonia.Application.DTOs;

/// <summary>MusicXML playback timed in written measure order. Measure positions are one-based.</summary>
public record ScoreTimelineMetadata(
    IReadOnlySet<string> PartIds,
    IReadOnlyDictionary<int, (double Start, double End)> MeasuresWithBounds)
{
    public bool TryGetWindow(int from, int to, out (double Start, double End) window)
    {
        if (from > 0 && from <= to && MeasuresWithBounds.TryGetValue(from, out var first)
            && MeasuresWithBounds.TryGetValue(to, out var last) && last.End > first.Start)
        {
            window = (first.Start, last.End);
            return true;
        }
        window = default;
        return false;
    }
}
