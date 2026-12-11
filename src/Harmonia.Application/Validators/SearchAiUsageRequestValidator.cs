using FluentValidation;
using Harmonia.Application.DTOs;
using Harmonia.Domain.Common;

namespace Harmonia.Application.Validators;

public class SearchAiUsageRequestValidator : AbstractValidator<SearchAiUsageRequest>
{
    public SearchAiUsageRequestValidator()
    {
        RuleFor(x => x.GroupBy).IsInEnum();
        RuleFor(x => x.FromDate).NotNull().WithErrorCode(ErrorCodes.ReportDateRangeInvalid);
        RuleFor(x => x.ToDate)
            .NotNull()
            .Must((request, toDate) => request.FromDate is not { } from
                || (from <= toDate && toDate.Value.DayNumber - from.DayNumber < SearchActivityTrendRequestValidator.MaxDays))
            .WithErrorCode(ErrorCodes.ReportDateRangeInvalid);
        RuleFor(x => x.Model).MaximumLength(100);
        RuleFor(x => x.Feature).IsInEnum();
    }
}
