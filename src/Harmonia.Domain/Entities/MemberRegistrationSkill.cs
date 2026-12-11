using Harmonia.Domain.Common;

namespace Harmonia.Domain.Entities;

/// <summary>
/// A skill the applicant picked on the public registration form. Accepting the registration turns each row into a
/// pending <see cref="MemberSkill"/> for the director to review; the rows go with the registration.
/// </summary>
public class MemberRegistrationSkill : BaseEntity
{
    public Guid RegistrationId { get; set; }

    public Guid SkillId { get; set; }

    public MemberRegistration Registration { get; set; } = null!;

    public Skill Skill { get; set; } = null!;
}
