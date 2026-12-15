using Harmonia.Domain.Enums;

namespace Harmonia.Application.DTOs;

public class RosterAssignmentDto
{
    public Guid Id { get; set; }

    public Guid MemberId { get; set; }

    public string MemberName { get; set; } = string.Empty;

    public Guid SkillId { get; set; }

    public string SkillName { get; set; } = string.Empty;

    public Guid? SongListItemId { get; set; }

    public string? SongTitle { get; set; }

    public string? Note { get; set; }

    public AssignmentSource Source { get; set; }

    /// <summary>When the member was last told of this line; null when not yet.</summary>
    public DateTime? NotifiedAt { get; set; }

    /// <summary>The member's choir rehearses at a time that clashes with this event; a warning only.</summary>
    public bool HasRehearsalConflict { get; set; }

    /// <summary>The member both sings and plays an instrument at the same time. Manual override only.</summary>
    public bool HasRoleConflict { get; set; }

    /// <summary>False when the director hand-picked a member without this skill approved; a warning only.</summary>
    public bool HasApprovedSkill { get; set; }
}
