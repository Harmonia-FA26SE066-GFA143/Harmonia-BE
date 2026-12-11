using FluentValidation;
using Harmonia.Application.DTOs;

namespace Harmonia.Application.Validators;

public class ApproveChoirJoinRequestsRequestValidator : AbstractValidator<ApproveChoirJoinRequestsRequest>
{
    public ApproveChoirJoinRequestsRequestValidator()
    {
        // One page of the pending list; each id costs a choir move and a notification.
        RuleFor(x => x.Ids).NotEmpty().Must(x => x.Count <= 50).WithMessage("At most 50 ids.");
    }
}
