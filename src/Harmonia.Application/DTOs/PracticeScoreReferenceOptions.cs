using System.Text.Json;
using Harmonia.Domain.Entities;

namespace Harmonia.Application.DTOs;

/// <summary>Optional passage and explicit MusicXML voice-part assignments supplied to the scorer.</summary>
public record PracticeScoreReferenceOptions(
    int? FromMeasure, int? ToMeasure, IReadOnlyDictionary<string, Guid> TrackVoiceParts,
    IReadOnlySet<Guid> ExpectedSkillIds)
{
    public static PracticeScoreReferenceOptions? From(
        PracticeAssignment assignment, MusicMaterial material, IReadOnlyCollection<Skill> vocalSkills)
    {
        if (assignment.FromMeasure is null && material.TrackVoicePartsJson is null) return null;

        return new PracticeScoreReferenceOptions(assignment.FromMeasure, assignment.ToMeasure,
            ReadTrackVoiceParts(material).ToDictionary(x => x.PartId, x => x.SkillId, StringComparer.Ordinal),
            vocalSkills.Select(x => x.Id).ToHashSet());
    }

    public static List<ScoreTrackVoicePartDto> ReadTrackVoiceParts(MusicMaterial material) =>
        material.TrackVoicePartsJson is { } json ? JsonSerializer.Deserialize<List<ScoreTrackVoicePartDto>>(json) ?? [] : [];
}
