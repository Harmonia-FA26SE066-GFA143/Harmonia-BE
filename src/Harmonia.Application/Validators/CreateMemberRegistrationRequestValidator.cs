using FluentValidation;
using Harmonia.Application.DTOs;

namespace Harmonia.Application.Validators;

public class CreateMemberRegistrationRequestValidator : AbstractValidator<CreateMemberRegistrationRequest>
{
    public CreateMemberRegistrationRequestValidator()
    {
        // Same limits as the User columns the Admin later creates from this row.
        RuleFor(x => x.FullName).NotEmpty().MaximumLength(100);
        RuleFor(x => x.Email).NotEmpty().EmailAddress().MaximumLength(256);
        RuleFor(x => x.Phone).MaximumLength(20);
        RuleFor(x => x.SaintName).MaximumLength(50);
        RuleFor(x => x.Gender).NotNull().IsInEnum();
        RuleFor(x => x.Note).MaximumLength(500);
        RuleFor(x => x.SkillIds)
            .Must(x => x!.Count <= 10).WithMessage("At most 10 skills.")
            .Must(x => x!.Distinct().Count() == x!.Count).WithMessage("Skills must not repeat.")
            .When(x => x.SkillIds is not null);
    }
}
