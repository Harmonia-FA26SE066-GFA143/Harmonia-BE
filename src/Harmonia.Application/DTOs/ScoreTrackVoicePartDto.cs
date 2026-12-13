namespace Harmonia.Application.DTOs;

/// <summary>Links a MusicXML part identifier to a vocal skill.</summary>
public record ScoreTrackVoicePartDto(string PartId, Guid SkillId);
