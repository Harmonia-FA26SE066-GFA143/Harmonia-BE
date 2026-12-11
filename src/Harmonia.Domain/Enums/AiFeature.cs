namespace Harmonia.Domain.Enums;

/// <summary>What an AI call was for. LyricsExtraction is first so rows saved before the column existed read as it.</summary>
public enum AiFeature
{
    LyricsExtraction,
    PracticeScoreComment
}
