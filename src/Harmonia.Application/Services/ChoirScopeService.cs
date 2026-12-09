using Harmonia.Application.Interfaces.IRepositories;
using Harmonia.Application.Interfaces.IServices;
using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;

namespace Harmonia.Application.Services;

public class ChoirScopeService(
    IGenericRepository<Choir> choirRepository,
    IGenericRepository<ChoirMembership> membershipRepository,
    IGenericRepository<LiturgicalEventChoir> eventChoirRepository,
    ICurrentUserService currentUser) : IChoirScopeService
{
    private bool IsDirector => currentUser.RoleName == RoleNames.ChoirDirector;

    public async Task<IReadOnlyCollection<Guid>?> GetDirectedChoirIdsAsync(CancellationToken cancellationToken)
    {
        if (!IsDirector)
        {
            return null;
        }

        var userId = currentUser.UserId;
        return (await choirRepository.ListAsync(x => x.DirectorId == userId, cancellationToken))
            .Select(x => x.Id)
            .ToList();
    }

    public async Task<bool> CanManageChoirAsync(Guid? choirId, CancellationToken cancellationToken) =>
        choirId is null
        || await GetDirectedChoirIdsAsync(cancellationToken) is not { } mine
        || mine.Contains(choirId.Value);

    public async Task<string?> CheckChoirForNewRecordAsync(
        Guid choirId, Guid? eventId, CancellationToken cancellationToken)
    {
        var choir = await choirRepository.GetByIdAsync(choirId, cancellationToken);
        if (choir is null || !await CanManageChoirAsync(choirId, cancellationToken))
        {
            return ErrorCodes.ChoirNotFound;
        }

        if (!choir.IsActive)
        {
            return ErrorCodes.ChoirInactive;
        }

        if (eventId is null)
        {
            return null;
        }

        var eventChoirs = await eventChoirRepository.ListAsync(x => x.EventId == eventId, cancellationToken);
        return eventChoirs.Count == 0 || eventChoirs.Any(x => x.ChoirId == choirId)
            ? null
            : ErrorCodes.ChoirNotServingEvent;
    }

    public async Task<bool> CanViewEventAsync(Guid eventId, CancellationToken cancellationToken)
    {
        if (await GetDirectedChoirIdsAsync(cancellationToken) is not { } mine)
        {
            return true;
        }

        var eventChoirs = await eventChoirRepository.ListAsync(x => x.EventId == eventId, cancellationToken);
        return eventChoirs.Count == 0 || eventChoirs.Any(x => IsDirectedBy(x, mine));
    }

    public async Task<bool> CanLeadEventAsync(Guid eventId, CancellationToken cancellationToken)
    {
        if (await GetDirectedChoirIdsAsync(cancellationToken) is not { } mine)
        {
            return true;
        }

        return IsLedBy(await eventChoirRepository.ListAsync(x => x.EventId == eventId, cancellationToken), mine);
    }

    public async Task<IReadOnlyCollection<Guid>> GetLedEventIdsAsync(
        IReadOnlyCollection<Guid> eventIds, CancellationToken cancellationToken)
    {
        if (await GetDirectedChoirIdsAsync(cancellationToken) is not { } mine)
        {
            return [];
        }

        return (await eventChoirRepository.ListAsync(x => eventIds.Contains(x.EventId), cancellationToken))
            .GroupBy(x => x.EventId)
            .Where(g => IsLedBy(g.ToList(), mine))
            .Select(g => g.Key)
            .ToHashSet();
    }

    private bool IsLedBy(List<LiturgicalEventChoir> eventChoirs, IReadOnlyCollection<Guid> mine)
    {
        var leads = eventChoirs.Where(x => x.IsLead).ToList();
        return (leads.Count > 0 ? leads : eventChoirs).Any(x => IsDirectedBy(x, mine));
    }

    /// <summary>The caller directs the choir, or stands in for its director at this event.</summary>
    private bool IsDirectedBy(LiturgicalEventChoir eventChoir, IReadOnlyCollection<Guid> mine) =>
        mine.Contains(eventChoir.ChoirId) || eventChoir.SubstituteDirectorId == currentUser.UserId;

    public async Task<string?> CheckCanLeadEventAsync(
        Guid eventId, string notFoundCode, CancellationToken cancellationToken)
    {
        if (await CanLeadEventAsync(eventId, cancellationToken))
        {
            return null;
        }

        return await CanViewEventAsync(eventId, cancellationToken) ? ErrorCodes.ChoirNotLead : notFoundCode;
    }

    public async Task<Guid?> GetLeadChoirIdAsync(Guid eventId, CancellationToken cancellationToken) =>
        (await GetLeadRowAsync(eventId, cancellationToken))?.ChoirId;

    public async Task<IReadOnlyCollection<Guid>> GetLeadDirectorUserIdsAsync(
        Guid eventId, CancellationToken cancellationToken)
    {
        if (await GetLeadRowAsync(eventId, cancellationToken) is not { } lead)
        {
            return [];
        }

        var directorId = (await choirRepository.GetByIdAsync(lead.ChoirId, cancellationToken))?.DirectorId;
        return new[] { directorId, lead.SubstituteDirectorId }.OfType<Guid>().Distinct().ToList();
    }

    private async Task<LiturgicalEventChoir?> GetLeadRowAsync(Guid eventId, CancellationToken cancellationToken)
    {
        var eventChoirs = await eventChoirRepository.ListAsync(x => x.EventId == eventId, cancellationToken);

        return eventChoirs.FirstOrDefault(x => x.IsLead) ?? (eventChoirs.Count == 1 ? eventChoirs[0] : null);
    }

    public async Task<IReadOnlyCollection<Guid>?> GetEventMemberIdsAsync(
        Guid eventId, CancellationToken cancellationToken)
    {
        var choirIds = (await eventChoirRepository.ListAsync(x => x.EventId == eventId, cancellationToken))
            .Select(x => x.ChoirId)
            .ToList();
        if (choirIds.Count == 0)
        {
            return null;
        }

        return (await membershipRepository.ListAsync(x => choirIds.Contains(x.ChoirId) && x.IsActive, cancellationToken))
            .Select(x => x.MemberId)
            .Distinct()
            .ToList();
    }

    public async Task<IReadOnlyCollection<Guid>?> GetChoirMemberIdsAsync(
        Guid? choirId, CancellationToken cancellationToken) =>
        choirId is null
            ? null
            : (await membershipRepository.ListAsync(x => x.ChoirId == choirId && x.IsActive, cancellationToken))
                .Select(x => x.MemberId)
                .ToList();

    public async Task<IReadOnlyCollection<Guid>> GetMemberChoirIdsAsync(
        Guid memberId, CancellationToken cancellationToken) =>
        (await membershipRepository.ListAsync(x => x.MemberId == memberId && x.IsActive, cancellationToken))
            .Select(x => x.ChoirId)
            .ToList();
}
