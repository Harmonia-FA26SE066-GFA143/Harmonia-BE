namespace Harmonia.Application.DTOs;

/// <summary>
/// A stretch of the recording that strays from the reference. Times are in the recording, so the member can replay it.
/// <see cref="Amount"/> is in semitones for <see cref="Flat"/> / <see cref="Sharp"/> and for <see cref="KeyShift"/>
/// (signed, positive = higher), in percent of the reference tempo for <see cref="Rushing"/> / <see cref="Dragging"/>,
/// in percent of chords wrong for <see cref="WrongChord"/>, in seconds of silence for <see cref="Stopped"/>, and for
/// <see cref="WrongPart"/> in points the matched track scores above the member's own part.
/// </summary>
public record PracticeScoreIssue(double StartSeconds, double EndSeconds, string Kind, double Amount)
{
    public const string Flat = "Flat";
    public const string Sharp = "Sharp";
    public const string Rushing = "Rushing";
    public const string Dragging = "Dragging";
    public const string WrongChord = "WrongChord";
    public const string Stopped = "Stopped";
    // The whole recording is played in another key; reported, not penalised (the director may have moved the key).
    public const string KeyShift = "KeyShift";
    // The recording follows another voice part better than the member's own (PracticeAudioScoreResponse.MatchedTrackName).
    public const string WrongPart = "WrongPart";
}
