namespace Harmonia.Application.DTOs;

/// <summary>Body of POST api/member-skills. The member is the caller, never taken from the body; up to 10 skills at once.</summary>
public class DeclareMemberSkillRequest
{
    public List<Guid> SkillIds { get; set; } = [];
}
