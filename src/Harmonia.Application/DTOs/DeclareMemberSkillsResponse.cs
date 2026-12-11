namespace Harmonia.Application.DTOs;

/// <summary>Each skill is declared on its own: some may pass while others fail.</summary>
public class DeclareMemberSkillsResponse
{
    public List<MemberSkillDto> Declared { get; set; } = [];

    /// <summary>Skills that could not be declared; <c>Id</c> is the skill id.</summary>
    public List<MemberSkillReviewFailureDto> Failed { get; set; } = [];
}
