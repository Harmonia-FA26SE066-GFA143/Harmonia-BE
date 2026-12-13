using FluentValidation;
using Harmonia.Application.DTOs;
using Harmonia.Domain.Common;

namespace Harmonia.Application.Validators;

public class UpdateMusicMaterialRequestValidator : AbstractValidator<UpdateMusicMaterialRequest>
{
    public UpdateMusicMaterialRequestValidator()
    {
        RuleFor(x => x.Title).NotEmpty().MaximumLength(200);
        RuleFor(x => x.LyricsText).MaximumLength(UploadMusicMaterialRequestValidator.MaxLyricsTextLength);
        RuleFor(x => x.TrackVoiceParts).Must(x => x is null || x.Count <= 128)
            .WithErrorCode(ErrorCodes.MaterialTrackVoicePartsInvalid);
        RuleFor(x => x.FileRevision).NotNull().GreaterThan(0).When(x => x.TrackVoiceParts is not null)
            .WithErrorCode(ErrorCodes.MaterialTrackVoicePartsInvalid);
        RuleForEach(x => x.TrackVoiceParts).NotNull().WithErrorCode(ErrorCodes.MaterialTrackVoicePartsInvalid);
        RuleForEach(x => x.TrackVoiceParts).ChildRules(mapping =>
        {
            mapping.RuleFor(x => x.PartId).NotEmpty().MaximumLength(100).WithErrorCode(ErrorCodes.MaterialTrackVoicePartsInvalid);
            mapping.RuleFor(x => x.SkillId).NotEmpty().WithErrorCode(ErrorCodes.MaterialTrackVoicePartsInvalid);
        });
    }
}
