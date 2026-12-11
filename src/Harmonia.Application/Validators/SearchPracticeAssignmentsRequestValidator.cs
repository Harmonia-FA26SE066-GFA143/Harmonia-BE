using FluentValidation;
using Harmonia.Application.DTOs;

namespace Harmonia.Application.Validators;

public class SearchPracticeAssignmentsRequestValidator : AbstractValidator<SearchPracticeAssignmentsRequest>
{
    public SearchPracticeAssignmentsRequestValidator()
    {
        RuleFor(x => x.ChoirId).NotEqual(Guid.Empty);
        RuleFor(x => x.SkillId).NotEqual(Guid.Empty);
        RuleFor(x => x.Keyword).MaximumLength(100);
    }
}
