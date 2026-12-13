using FluentValidation;
using Harmonia.Application.DTOs;
using Harmonia.Domain.Common;

namespace Harmonia.Application.Validators;

public class UpdatePracticeAssignmentRequestValidator : AbstractValidator<UpdatePracticeAssignmentRequest>
{
    public UpdatePracticeAssignmentRequestValidator()
    {
        RuleFor(x => x.Title).NotEmpty().MaximumLength(200);
        RuleFor(x => x.Instruction).MaximumLength(1000);
        RuleFor(x => x.DueDate).NotEmpty();
        RuleFor(x => x.Kind).IsInEnum();
        RuleFor(x => x).Must(x => (x.FromMeasure is null && x.ToMeasure is null && x.ReferenceMaterialId is null)
            || (!x.ClearPassage && x.FromMeasure is >= 1 && x.ToMeasure is { } to && to >= x.FromMeasure))
            .WithErrorCode(ErrorCodes.PracticePassageInvalid);
    }
}
