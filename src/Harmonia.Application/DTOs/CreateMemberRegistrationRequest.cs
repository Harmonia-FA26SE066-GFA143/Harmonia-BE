using Harmonia.Domain.Enums;

namespace Harmonia.Application.DTOs;

/// <summary>Body of the anonymous POST api/member-registrations sent from the public home page.</summary>
public class CreateMemberRegistrationRequest
{
    public string FullName { get; set; } = string.Empty;

    public string Email { get; set; } = string.Empty;

    public string? Phone { get; set; }

    public string? SaintName { get; set; }

    public Gender? Gender { get; set; }

    public string? Note { get; set; }

    /// <summary>Optional, from GET api/choirs/public.</summary>
    public Guid? PreferredChoirId { get; set; }

    /// <summary>Optional, at most 10, from GET api/lookups/skills/public.</summary>
    public List<Guid>? SkillIds { get; set; }
}
