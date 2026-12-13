using System.Text.Json;
using Harmonia.Domain.Entities;

namespace Harmonia.Application.DTOs;

/// <summary>Optional passage and explicit MusicXML voice-part assignments supplied to the scorer.</summary>
public record PracticeScoreReferenceOptions(
    int? FromMeasure, int? ToMeasure, IReadOnlyDictionary<string, Guid> TrackVoiceParts,
    IReadOnlySet<Guid> ExpectedSkillIds)
{
    public IReadOnlyDictionary<Guid, string> VoiceNames { get; init; } = new Dictionary<Guid, string>();

    public static PracticeScoreReferenceOptions? From(
        PracticeAssignment assignment, MusicMaterial material, IReadOnlyCollection<Skill> vocalSkills)
    {
        if (material.MaterialType != Domain.Enums.MaterialType.InteractiveScore && assignment.FromMeasure is null && material.TrackVoicePartsJson is null) return null;

        return new PracticeScoreReferenceOptions(assignment.FromMeasure, assignment.ToMeasure,
            ReadTrackVoiceParts(material).ToDictionary(x => x.PartId, x => x.SkillId, StringComparer.Ordinal),
            vocalSkills.Select(x => x.Id).ToHashSet())
        {
            VoiceNames = vocalSkills.ToDictionary(x => x.Id, x => x.Name),
        };
    }

    public static List<ScoreTrackVoicePartDto> ReadTrackVoiceParts(MusicMaterial material) =>
        material.TrackVoicePartsJson is { } json ? JsonSerializer.Deserialize<List<ScoreTrackVoicePartDto>>(json) ?? [] : [];
}
