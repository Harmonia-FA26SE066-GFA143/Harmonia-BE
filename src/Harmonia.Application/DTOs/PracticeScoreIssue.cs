namespace Harmonia.Application.DTOs;

/// <summary>
/// A stretch of the recording that strays from the reference. Times are in the recording, so the member can replay it.
/// <see cref="Amount"/> is in semitones for <see cref="Flat"/> / <see cref="Sharp"/> and in percent of the reference
/// tempo for <see cref="Rushing"/> / <see cref="Dragging"/>.
/// </summary>
public record PracticeScoreIssue(double StartSeconds, double EndSeconds, string Kind, double Amount)
{
    public const string Flat = "Flat";
    public const string Sharp = "Sharp";
    public const string Rushing = "Rushing";
    public const string Dragging = "Dragging";
}
