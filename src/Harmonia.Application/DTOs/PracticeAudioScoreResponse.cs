namespace Harmonia.Application.DTOs;

/// <summary>
/// Advisory score of a recording against the assignment's reference. Directors' measure analysis is stored separately.
/// Scores are 0–100. A sung recording (<see cref="Vocal"/>): <see cref="Score"/> weighs pitch 70% and rhythm 30%.
/// An instrument recording (<see cref="Instrument"/>): chords 60% and rhythm 40%, with no pitch score or track.
/// </summary>
/// <param name="PitchScore">Null for an instrument recording.</param>
/// <param name="CoveragePercent">Share of reference frames matched. The total is weighted by this share.</param>
/// <param name="TrackName">The MIDI track (voice part) scored: the member's own part when a track name matches one of
/// their approved vocal skills, otherwise the track the recording matched best; null for an instrument recording,
/// which is compared with every track together.</param>
public record PracticeAudioScoreResponse(
    int Score, int? PitchScore, int RhythmScore, int CoveragePercent, string? TrackName)
{
    [System.Text.Json.Serialization.JsonIgnore]
    public PracticeScoreAnalysis? Analysis { get; init; }

    public const string Vocal = "Vocal";
    public const string Instrument = "Instrument";

    /// <summary><see cref="Vocal"/> or <see cref="Instrument"/>: which way the recording was scored.</summary>
    public string RecordingKind { get; init; } = Vocal;

    /// <summary>When false, ignore RhythmScore. Only pitch contributes to the coverage-weighted vocal score.</summary>
    public bool IsRhythmAvailable { get; init; } = true;

    /// <summary>
    /// The track the member seems to sing instead of their own part (<see cref="PracticeScoreIssue.WrongPart"/>);
    /// null when they hold their part or their part is not known.
    /// </summary>
    public string? MatchedTrackName { get; init; }

    /// <summary>True when the track scored for a vocal recording could not be identified as a voice part.</summary>
    public bool IsTrackVoicePartUnknown { get; init; }

    /// <summary>Share of chords played right (root and major/minor); null for a sung recording.</summary>
    public int? ChordScore { get; init; }

    /// <summary>The worst stretches of the recording, at most five, in recording order.</summary>
    public IReadOnlyList<PracticeScoreIssue> Issues { get; init; } = [];

    /// <summary>A few sentences of Vietnamese advice the AI wrote from the numbers above; null when the AI did not answer.</summary>
    public string? AiComment { get; init; }

    /// <summary>The error code for a failed AI comment while the measured score is still available.</summary>
    public string? AiCommentError { get; init; }
}
