namespace Harmonia.Application.Common.Models;

/// <summary>A member's recent service in one skill, read by the repository for the roster rotation.</summary>
/// <param name="EventCount">Distinct events where the member held an Active line of the skill inside the window.</param>
/// <param name="LastEventDate">Date of the latest of those events.</param>
public record RecentSkillService(Guid MemberId, Guid SkillId, int EventCount, DateOnly LastEventDate);
