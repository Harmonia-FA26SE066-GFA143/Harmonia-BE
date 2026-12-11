using FluentValidation;
using Harmonia.Application.DTOs;

namespace Harmonia.Application.Validators;

public class DeclareMemberSkillRequestValidator : AbstractValidator<DeclareMemberSkillRequest>
{
    public DeclareMemberSkillRequestValidator()
    {
        RuleFor(x => x.SkillIds)
            .NotEmpty()
            .Must(x => x.Count <= 10).WithMessage("At most 10 skills.")
            .Must(x => x.Distinct().Count() == x.Count).WithMessage("Skills must not repeat.");

    }
}
