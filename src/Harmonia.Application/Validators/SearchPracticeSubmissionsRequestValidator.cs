using FluentValidation;
using Harmonia.Application.DTOs;

namespace Harmonia.Application.Validators;

public class SearchPracticeSubmissionsRequestValidator : AbstractValidator<SearchPracticeSubmissionsRequest>
{
    public SearchPracticeSubmissionsRequestValidator()
    {
        RuleFor(x => x.Status).IsInEnum();
        RuleFor(x => x.ChoirId).NotEqual(Guid.Empty);
        RuleFor(x => x.SkillId).NotEqual(Guid.Empty);
        RuleFor(x => x.Keyword).MaximumLength(100);
    }
}
