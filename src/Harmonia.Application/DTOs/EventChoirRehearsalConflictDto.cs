namespace Harmonia.Application.DTOs;

/// <summary>A joint rehearsal that overlaps another rehearsal for a newly added choir.</summary>
public record EventChoirRehearsalConflictDto(
    Guid JointRehearsalId, DateTime JointStartTime, DateTime JointEndTime,
    Guid ConflictingRehearsalId, DateTime StartTime, DateTime EndTime);
