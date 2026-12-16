using System.Text.Json;
using Harmonia.Domain.Entities;

namespace Harmonia.Application.DTOs;

/// <summary>Optional passage and explicit MusicXML voice-part assignments supplied to the scorer.</summary>
public record PracticeScoreReferenceOptions(
    int? FromMeasure, int? ToMeasure, IReadOnlyDictionary<string, Guid> TrackVoiceParts,
    IReadOnlySet<Guid> ExpectedSkillIds)
{
    public IReadOnlyDictionary<Guid, string> VoiceNames { get; init; } = new Dictionary<Guid, string>();

    public (Guid MaterialId, int Revision, string NotesId, string? Hash)? NotesKey { get; init; }

    public static PracticeScoreReferenceOptions From(
        PracticeAssignment assignment, MusicMaterial material, IReadOnlyCollection<Skill> vocalSkills)
    {
        return new PracticeScoreReferenceOptions(assignment.FromMeasure, assignment.ToMeasure,
            ReadTrackVoiceParts(material).ToDictionary(x => x.PartId, x => x.SkillId, StringComparer.Ordinal),
            vocalSkills.Select(x => x.Id).ToHashSet())
        {
            NotesKey = material.PlaybackNotesPublicId is { } id
                ? (material.Id, material.FileRevision, id, material.PlaybackNotesSha256) : null,
            VoiceNames = material.MaterialType == Domain.Enums.MaterialType.InteractiveScore
                ? vocalSkills.ToDictionary(x => x.Id, x => x.Name)
                : new Dictionary<Guid, string>(),
        };
    }

    public static List<ScoreTrackVoicePartDto> ReadTrackVoiceParts(MusicMaterial material) =>
        material.TrackVoicePartsJson is { } json ? JsonSerializer.Deserialize<List<ScoreTrackVoicePartDto>>(json) ?? [] : [];
}
