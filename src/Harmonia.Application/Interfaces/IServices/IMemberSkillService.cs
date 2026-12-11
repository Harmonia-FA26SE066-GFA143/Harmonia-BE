using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Domain.Enums;

namespace Harmonia.Application.Interfaces.IServices;

/// <summary>Skills declared by choir members and their approval (UC-03 / FE-03, FE-04).</summary>
public interface IMemberSkillService
{
    /// <summary>
    /// The calling member declares several skills at once, each starting as Pending until the Choir Director reviews it;
    /// the directors who may review them get one notification (D9).
    /// Each skill is checked on its own and a failing one lands in Failed with its skill id, without holding back the
    /// others. A skill that was rejected before can be declared again: the rejected row stays as history and a new
    /// Pending row is added. A Pending or Approved declaration of the same skill fails with MEMBER_SKILL_ALREADY_DECLARED.
    /// No profile fails the whole call with MEMBER_NOT_FOUND, an inactive member with MEMBER_NOT_ACTIVE.
    /// </summary>
    Task<Result<DeclareMemberSkillsResponse>> DeclareAsync(
        Guid userId, DeclareMemberSkillRequest request, CancellationToken cancellationToken);

    /// <summary>
    /// The calling member's declarations with their status, rejected history included, newest first.
    /// A null status returns every status.
    /// </summary>
    Task<Result<PagedList<MemberSkillDto>>> GetMineAsync(
        Guid userId, ApprovalStatus? status, PagingRequest paging, CancellationToken cancellationToken);

    /// <summary>
    /// One declaration of the calling member. Another member's declaration fails with
    /// MEMBER_SKILL_NOT_FOUND, so its existence stays hidden.
    /// </summary>
    Task<Result<MemberSkillDto>> GetMineByIdAsync(Guid userId, Guid id, CancellationToken cancellationToken);

    /// <summary>
    /// The calling member attaches a voice (.mp3, .m4a, .wav, max 20 MB) or clip (.mp4, .mov, max 100 MB) to their
    /// own Pending declaration, replacing any earlier one. A declaration that is no longer Pending fails with
    /// MEMBER_SKILL_ALREADY_REVIEWED; another member's fails with MEMBER_SKILL_NOT_FOUND.
    /// </summary>
    Task<Result<MemberSkillDto>> UploadEvidenceAsync(
        Guid userId, Guid id, FileContent? file, CancellationToken cancellationToken);

    /// <summary>
    /// Pending declarations of the members the Choir Director manages (D8), oldest first, for them to review (UC-19).
    /// </summary>
    Task<Result<PagedList<MemberSkillDetailDto>>> GetPendingAsync(
        Guid directorUserId, PagingRequest paging, CancellationToken cancellationToken);

    /// <summary>
    /// The Choir Director approves a Pending declaration and the member is notified. A declaration that
    /// is no longer Pending fails with MEMBER_SKILL_ALREADY_REVIEWED; one of a member the director does not
    /// manage (D8) fails with MEMBER_SKILL_NOT_FOUND.
    /// </summary>
    Task<Result<MemberSkillDetailDto>> ApproveAsync(Guid directorUserId, Guid id, CancellationToken cancellationToken);

    /// <summary>
    /// Approves each Pending declaration on its own, as <see cref="ApproveAsync"/> does; the response lists the rows
    /// approved and, for the others, the error code a single approve would have returned.
    /// </summary>
    Task<Result<ApproveMemberSkillsResponse>> ApproveManyAsync(
        Guid directorUserId, ApproveMemberSkillsRequest request, CancellationToken cancellationToken);

    /// <summary>
    /// The Choir Director records a skill for a member they manage (D8), Approved at once, and the member is notified.
    /// Same rules as declaring: active member and skill, matching gender, no Pending or Approved row of that skill.
    /// A member outside the director's scope fails with MEMBER_NOT_FOUND.
    /// </summary>
    Task<Result<MemberSkillDetailDto>> AssignAsync(
        Guid directorUserId, AssignMemberSkillRequest request, CancellationToken cancellationToken);

    /// <summary>
    /// The Choir Director rejects a Pending declaration with a reason and the member is notified.
    /// A declaration that is no longer Pending fails with MEMBER_SKILL_ALREADY_REVIEWED; one of a member the
    /// director does not manage (D8) fails with MEMBER_SKILL_NOT_FOUND.
    /// </summary>
    Task<Result<MemberSkillDetailDto>> RejectAsync(
        Guid directorUserId, Guid id, RejectMemberSkillRequest request, CancellationToken cancellationToken);

    /// <summary>
    /// Withdraws an Approved skill: the row becomes Revoked, the member's lines for it on upcoming rosters go and
    /// finalized rosters reopen. Not Approved → MEMBER_SKILL_NOT_APPROVED; outside the director's members → not found.
    /// </summary>
    Task<Result<MemberSkillDetailDto>> RevokeAsync(
        Guid directorUserId, Guid id, RevokeMemberSkillRequest request, CancellationToken cancellationToken);
}
