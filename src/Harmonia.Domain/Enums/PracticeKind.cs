namespace Harmonia.Domain.Enums;

/// <summary>
/// What a practice assignment asks for, chosen by the director; it decides how recordings are scored automatically.
/// Any is first so assignments made before the column existed keep the old rule (by the member's skills).
/// </summary>
public enum PracticeKind
{
    /// <summary>Not stated: members reached only through instrument skills get chords scored, the rest singing.</summary>
    Any,
    Vocal,
    Instrument,
    /// <summary>Anything else (a psalm read aloud, conducting): no automatic score, the director listens.</summary>
    Other
}
