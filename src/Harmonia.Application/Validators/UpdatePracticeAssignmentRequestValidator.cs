using FluentValidation;
using Harmonia.Application.DTOs;

namespace Harmonia.Application.Validators;

public class UpdatePracticeAssignmentRequestValidator : AbstractValidator<UpdatePracticeAssignmentRequest>
{
    public UpdatePracticeAssignmentRequestValidator()
    {
        RuleFor(x => x.Title).NotEmpty().MaximumLength(200);
        RuleFor(x => x.Instruction).MaximumLength(1000);
        RuleFor(x => x.DueDate).NotEmpty();
        RuleFor(x => x.Kind).IsInEnum();
    }
}
