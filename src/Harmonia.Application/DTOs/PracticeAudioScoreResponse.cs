namespace Harmonia.Application.DTOs;

/// <summary>
/// Advisory score of a recording against the assignment's MIDI reference, computed on request and never stored.
/// Scores are 0–100; <see cref="Score"/> weighs pitch 70% and rhythm 30%.
/// </summary>
/// <param name="CoveragePercent">Share of the reference melody the recording reached; informational, not in the score.</param>
/// <param name="TrackName">The MIDI track (voice part) the recording matched best.</param>
public record PracticeAudioScoreResponse(
    int Score, int PitchScore, int RhythmScore, int CoveragePercent, string TrackName)
{
    /// <summary>The worst stretches of the recording, at most five, in recording order.</summary>
    public IReadOnlyList<PracticeScoreIssue> Issues { get; init; } = [];

    /// <summary>A few sentences of Vietnamese advice the AI wrote from the numbers above; null when the AI did not answer.</summary>
    public string? AiComment { get; init; }
}
