using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;

namespace Harmonia.Application.Services;

internal static class RosterAssignmentPolicy
{
    public static bool IsMusical(Skill? skill) =>
        skill?.CategoryId == SkillCategoryIds.Vocal || skill?.CategoryId == SkillCategoryIds.Instrument;

    private static bool Overlaps(Guid? first, Guid? second) =>
        first is null || second is null || first == second;

    public static string? Conflict(RosterAssignment existing, Guid? songId, Guid skillId, Skill? skill)
    {
        if (!Overlaps(existing.SongListItemId, songId)) return null;
        if (existing.SkillId == skillId) return ErrorCodes.RosterAssignmentDuplicate;
        if (skill == null || !IsMusical(skill) || existing.Skill?.CategoryId != skill.CategoryId) return null;
        return skill.CategoryId == SkillCategoryIds.Vocal
            ? ErrorCodes.RosterAssignmentVocalConflict
            : ErrorCodes.RosterAssignmentInstrumentConflict;
    }

    public static bool HasRoleConflict(RosterAssignment first, RosterAssignment second) =>
        first.MemberId == second.MemberId && Overlaps(first.SongListItemId, second.SongListItemId)
        && IsMusical(first.Skill) && IsMusical(second.Skill) && first.Skill.CategoryId != second.Skill.CategoryId;

    public static bool BlocksSuggestion(RosterAssignment existing, Guid? songId, Guid skillId, Skill skill) =>
        Overlaps(existing.SongListItemId, songId)
        && (existing.SkillId == skillId || IsMusical(existing.Skill) && IsMusical(skill));
}
