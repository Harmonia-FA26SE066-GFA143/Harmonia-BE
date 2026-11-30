using FluentValidation;
using Harmonia.Application.DTOs;

namespace Harmonia.Application.Validators;

public class CancelLiturgicalEventRequestValidator : AbstractValidator<CancelLiturgicalEventRequest>
{
    public CancelLiturgicalEventRequestValidator()
    {
        RuleFor(x => x.Reason).MaximumLength(500);
    }
}
