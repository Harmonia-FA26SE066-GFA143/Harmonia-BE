using FluentValidation;
using Harmonia.Application.DTOs;
using Harmonia.Domain.Common;

namespace Harmonia.Application.Validators;

public class RejectChoirJoinRequestsRequestValidator : AbstractValidator<RejectChoirJoinRequestsRequest>
{
    public RejectChoirJoinRequestsRequestValidator()
    {
        RuleFor(x => x.Items).NotEmpty().Must(x => x.Count <= 50).WithMessage("At most 50 items.");
        // Only the director or the Admin calls this, and they always answer a member's request, which needs a reason.
        RuleForEach(x => x.Items).ChildRules(item =>
        {
            item.RuleFor(x => x.Reason)
                .Must(x => !string.IsNullOrWhiteSpace(x))
                .WithErrorCode(ErrorCodes.ChoirJoinRequestRejectReasonRequired)
                .MaximumLength(500);
        });
    }
}
