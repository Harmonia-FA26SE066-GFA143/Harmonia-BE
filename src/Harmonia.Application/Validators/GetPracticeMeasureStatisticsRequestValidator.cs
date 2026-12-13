using FluentValidation;
using Harmonia.Application.DTOs;
using Harmonia.Domain.Common;

namespace Harmonia.Application.Validators;

public class GetPracticeMeasureStatisticsRequestValidator : AbstractValidator<GetPracticeMeasureStatisticsRequest>
{
    public GetPracticeMeasureStatisticsRequestValidator()
    {
        RuleFor(x => x.SkillId).NotEmpty().WithErrorCode(ErrorCodes.ValidationFailed);
        RuleFor(x => x.AssignmentId).NotEqual(Guid.Empty).WithErrorCode(ErrorCodes.ValidationFailed);
        RuleFor(x => x.SongId).NotEqual(Guid.Empty).WithErrorCode(ErrorCodes.ValidationFailed);
        RuleFor(x => x.MaterialId).NotEqual(Guid.Empty).WithErrorCode(ErrorCodes.ValidationFailed);
        RuleFor(x => x).Must(x => x.AssignmentId.HasValue
                ? x.SongId == null && x.MaterialId == null && x.FileRevision == null
                : x.SongId.HasValue && x.MaterialId.HasValue && x.FileRevision > 0)
            .WithErrorCode(ErrorCodes.ValidationFailed);
    }
}
