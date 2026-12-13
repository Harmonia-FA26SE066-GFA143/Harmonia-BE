using Harmonia.Application.Common.Models;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;

namespace Harmonia.Application.Interfaces.IRepositories;

public interface IMemberSkillRepository : IGenericRepository<MemberSkill>
{
    /// <summary>Read-only, with <see cref="Skill.Category"/> loaded.</summary>
    Task<Skill?> GetSkillWithCategoryAsync(Guid skillId, CancellationToken cancellationToken);

    /// <summary>
    /// True when the member already holds a Pending or Approved declaration of the skill.
    /// Rejected rows are history and do not block a new declaration.
    /// </summary>
    Task<bool> HasActiveDeclarationAsync(Guid memberId, Guid skillId, CancellationToken cancellationToken);

    /// <summary>
    /// Inserts the declaration and saves. Returns false when a concurrent request inserted a
    /// Pending or Approved declaration of the same skill first, so the unique index rejected this one.
    /// </summary>
    Task<bool> TryAddAsync(MemberSkill memberSkill, CancellationToken cancellationToken);

    /// <summary>Read-only, with <see cref="MemberSkill.Skill"/> and its Category loaded.</summary>
    Task<MemberSkill?> GetWithSkillAsync(Guid id, CancellationToken cancellationToken);

    /// <summary>
    /// Read-only page of the member's declarations, rejected history included, newest first,
    /// with <see cref="MemberSkill.Skill"/> and its Category loaded. A null status returns every status.
    /// </summary>
    Task<PagedList<MemberSkill>> GetByMemberAsync(
        Guid memberId, ApprovalStatus? status, PagingRequest paging, CancellationToken cancellationToken);

    /// <summary>
    /// Read-only page of Pending declarations of members the Choir Director manages (see
    /// <see cref="IMemberProfileRepository.IsManagedByDirectorAsync"/>), oldest first, with <see cref="MemberSkill.Skill"/>
    /// and its Category, and <see cref="MemberSkill.Member"/> and its User loaded.
    /// </summary>
    Task<PagedList<MemberSkill>> GetPendingAsync(
        Guid directorUserId, PagingRequest paging, CancellationToken cancellationToken);

    /// <summary>
    /// Tracked, with <see cref="MemberSkill.Skill"/> and its Category, and <see cref="MemberSkill.Member"/>
    /// and its User loaded.
    /// </summary>
    Task<MemberSkill?> GetForReviewAsync(Guid id, CancellationToken cancellationToken);

    /// <summary>
    /// Saves a review of a row loaded by <see cref="GetForReviewAsync"/>. Returns false when another
    /// request changed the status or evidence after it was read, so nothing is saved.
    /// </summary>
    Task<bool> TrySaveReviewAsync(MemberSkill memberSkill, CancellationToken cancellationToken);

    /// <summary>Distinct user ids of active members holding an approved declaration of any of the skills.</summary>
    Task<List<Guid>> GetActiveMemberUserIdsBySkillsAsync(
        IReadOnlyCollection<Guid> skillIds, CancellationToken cancellationToken);
}
