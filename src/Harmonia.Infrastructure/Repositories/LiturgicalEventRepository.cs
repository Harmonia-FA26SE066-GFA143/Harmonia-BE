using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IRepositories;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;
using Harmonia.Infrastructure.Data;
using Microsoft.EntityFrameworkCore;
using System;
using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;

namespace Harmonia.Infrastructure.Repositories;

public class LiturgicalEventRepository(HarmoniaDbContext dbContext)
    : GenericRepository<LiturgicalEvent>(dbContext), ILiturgicalEventRepository
{
    public Task<bool> ExistsBySlotAsync(
        DateOnly eventDate, TimeOnly time, Guid locationId, Guid? excludeId, CancellationToken cancellationToken) =>
        DbContext.LiturgicalEvents.AnyAsync(
            x => x.EventDate == eventDate && x.Time == time && x.LocationId == locationId && x.Id != excludeId
                && x.Status != EventStatus.Cancelled,
            cancellationToken);

    public Task<List<LiturgicalEvent>> GetUpcomingPublishedAsync(
        DateOnly fromDate, CancellationToken cancellationToken) =>
        DbContext.LiturgicalEvents
            .Include(x => x.Location)
            .Where(x => x.EventDate >= fromDate && x.Status == EventStatus.Published)
            .OrderBy(x => x.EventDate)
            .ThenBy(x => x.Time)
            .ToListAsync(cancellationToken);

    public Task<List<LiturgicalEvent>> GetUpcomingAssignedToMemberAsync(
        Guid memberId, DateOnly fromDate, CancellationToken cancellationToken) =>
        DbContext.LiturgicalEvents
            .AsNoTracking()
            .Where(x => x.Status == EventStatus.Published && x.EventDate >= fromDate
                && x.ServiceRoster != null && x.ServiceRoster.Status == RosterStatus.Finalized
                && x.ServiceRoster.Assignments.Any(a => a.MemberId == memberId
                    && a.Status == RosterAssignmentStatus.Active && a.NotifiedAt != null))
            .Include(x => x.Location)
            .Include(x => x.ServiceRoster!.Assignments.Where(a => a.MemberId == memberId
                    && a.Status == RosterAssignmentStatus.Active && a.NotifiedAt != null))
                .ThenInclude(x => x.Skill)
            .Include(x => x.ServiceRoster!.Assignments.Where(a => a.MemberId == memberId
                    && a.Status == RosterAssignmentStatus.Active && a.NotifiedAt != null))
                .ThenInclude(x => x.SongListItem!.Song)
            .OrderBy(x => x.EventDate)
            .ThenBy(x => x.Time)
            .AsSplitQuery()
            .ToListAsync(cancellationToken);

    public Task<LiturgicalEvent?> GetPublishedForMemberAsync(Guid id, Guid memberId, CancellationToken cancellationToken) =>
        DbContext.LiturgicalEvents
            .AsNoTracking()
            .Include(x => x.Location)
            .Include(x => x.LiturgicalSeason)
            .Include(x => x.MassType)
            .Include(x => x.CeremonyType)
            .Include(x => x.EventParticipations.Where(p => p.MemberId == memberId))
            .Include(x => x.ServiceRoster!.Assignments.Where(a => a.MemberId == memberId
                    && a.Status == RosterAssignmentStatus.Active && a.NotifiedAt != null))
                .ThenInclude(x => x.Skill)
            .Include(x => x.ServiceRoster!.Assignments.Where(a => a.MemberId == memberId
                    && a.Status == RosterAssignmentStatus.Active && a.NotifiedAt != null))
                .ThenInclude(x => x.SongListItem!.Song)
            .Include(x => x.Rehearsals).ThenInclude(x => x.Location)
            .Include(x => x.Rehearsals).ThenInclude(x => x.Songs).ThenInclude(x => x.Song)
            .Include(x => x.Rehearsals).ThenInclude(x => x.Attendances.Where(a => a.MemberId == memberId))
            .AsSplitQuery()
            .FirstOrDefaultAsync(x => x.Id == id && x.Status == EventStatus.Published, cancellationToken);

    public async Task<PagedList<LiturgicalEvent>> SearchAsync(
        SearchLiturgicalEventsRequest filter, bool includeDrafts, IReadOnlyCollection<Guid>? choirIds,
        Guid? substituteDirectorId, CancellationToken cancellationToken)
    {
        var query = DbContext.LiturgicalEvents.AsNoTracking();

        if (choirIds is not null)
        {
            query = query.Where(x => !x.EventChoirs.Any()
                || x.EventChoirs.Any(c => choirIds.Contains(c.ChoirId) || c.SubstituteDirectorId == substituteDirectorId));
        }

        if (!includeDrafts)
        {
            // A cancelled Draft was never published, so it stays hidden like any Draft.
            query = query.Where(x => x.Status != EventStatus.Draft
                && !(x.Status == EventStatus.Cancelled && x.PublishedAt == null));
        }

        if (filter.FromDate is { } fromDate)
        {
            query = query.Where(x => x.EventDate >= fromDate);
        }

        if (filter.ToDate is { } toDate)
        {
            query = query.Where(x => x.EventDate <= toDate);
        }

        if (filter.Status is { } status)
        {
            query = query.Where(x => x.Status == status);
        }

        var totalCount = await query.CountAsync(cancellationToken);

        var items = await query
            .Include(x => x.Location)
            .Include(x => x.LiturgicalSeason)
            .Include(x => x.MassType)
            .Include(x => x.CeremonyType)
            .Include(x => x.Category)
            .Include(x => x.SongLists)
            .AsSplitQuery()
            .OrderBy(x => x.EventDate)
            .ThenBy(x => x.Time)
            .ThenBy(x => x.Id)
            .Skip((filter.PageNumber - 1) * filter.PageSize)
            .Take(filter.PageSize)
            .ToListAsync(cancellationToken);

        return new PagedList<LiturgicalEvent>(items, filter.PageNumber, filter.PageSize, totalCount);
    }

    public Task<LiturgicalEvent?> GetWithCatalogsAsync(Guid id, CancellationToken cancellationToken) =>
        DbContext.LiturgicalEvents
            .Include(x => x.Location)
            .Include(x => x.LiturgicalSeason)
            .Include(x => x.MassType)
            .Include(x => x.CeremonyType)
            .Include(x => x.Category)
            .FirstOrDefaultAsync(x => x.Id == id, cancellationToken);

    public Task<LiturgicalEvent?> GetWithPreparationAsync(Guid id, CancellationToken cancellationToken) =>
        DbContext.LiturgicalEvents
            .AsNoTracking()
            .Include(x => x.SongLists)
            .Include(x => x.EventParticipations)
            .Include(x => x.Rehearsals)
            .Include(x => x.ServiceRoster!.Assignments)
            .AsSplitQuery()
            .FirstOrDefaultAsync(x => x.Id == id, cancellationToken);

    public async Task<PagedList<LiturgicalEvent>> GetHistoryForMemberAsync(
        Guid memberId, SearchMyParticipationHistoryRequest filter, DateOnly today, CancellationToken cancellationToken)
    {
        var query = DbContext.LiturgicalEvents
            .AsNoTracking()
            .Where(x => x.Status == EventStatus.Published && x.EventDate < today)
            .Where(x => x.EventParticipations.Any(p => p.MemberId == memberId)
                || (x.ServiceRoster != null && x.ServiceRoster.Status == RosterStatus.Finalized
                    && x.ServiceRoster.Assignments.Any(a => a.MemberId == memberId && a.Status == RosterAssignmentStatus.Active)));

        if (filter.LiturgicalSeasonId is { } seasonId)
        {
            query = query.Where(x => x.LiturgicalSeasonId == seasonId);
        }

        if (filter.FromDate is { } fromDate)
        {
            query = query.Where(x => x.EventDate >= fromDate);
        }

        if (filter.ToDate is { } toDate)
        {
            query = query.Where(x => x.EventDate <= toDate);
        }

        var totalCount = await query.CountAsync(cancellationToken);

        var items = await query
            .Include(x => x.LiturgicalSeason)
            .Include(x => x.EventParticipations.Where(p => p.MemberId == memberId))
            .Include(x => x.ServiceRoster!.Assignments.Where(a => a.MemberId == memberId && a.Status == RosterAssignmentStatus.Active))
                .ThenInclude(x => x.Skill)
            .Include(x => x.Rehearsals).ThenInclude(x => x.Attendances.Where(a => a.MemberId == memberId))
            .OrderByDescending(x => x.EventDate)
            .ThenByDescending(x => x.Time)
            .ThenBy(x => x.Id)
            .Skip((filter.PageNumber - 1) * filter.PageSize)
            .Take(filter.PageSize)
            .AsSplitQuery()
            .ToListAsync(cancellationToken);

        return new PagedList<LiturgicalEvent>(items, filter.PageNumber, filter.PageSize, totalCount);
    }

    public async Task<PagedList<LiturgicalEvent>> GetServiceHistoryAsync(
        SearchReportsRequest filter, DateOnly today, CancellationToken cancellationToken)
    {
        var query = DbContext.LiturgicalEvents
            .AsNoTracking()
            .Where(x => x.Status == EventStatus.Published && x.EventDate < today);

        if (filter.EventId is { } eventId)
        {
            query = query.Where(x => x.Id == eventId);
        }

        if (filter.LiturgicalSeasonId is { } seasonId)
        {
            query = query.Where(x => x.LiturgicalSeasonId == seasonId);
        }

        if (filter.FromDate is { } fromDate)
        {
            query = query.Where(x => x.EventDate >= fromDate);
        }

        if (filter.ToDate is { } toDate)
        {
            query = query.Where(x => x.EventDate <= toDate);
        }

        var totalCount = await query.CountAsync(cancellationToken);

        var items = await query
            .Include(x => x.LiturgicalSeason)
            .Include(x => x.Location)
            .Include(x => x.SongLists.Where(s => s.Status == SongListStatus.Approved)).ThenInclude(x => x.Items)
            .Include(x => x.EventParticipations)
            .Include(x => x.ServiceRoster!.Assignments)
            .Include(x => x.Rehearsals).ThenInclude(x => x.Attendances)
            .OrderByDescending(x => x.EventDate)
            .ThenByDescending(x => x.Time)
            .ThenBy(x => x.Id)
            .Skip((filter.PageNumber - 1) * filter.PageSize)
            .Take(filter.PageSize)
            .AsSplitQuery()
            .ToListAsync(cancellationToken);

        return new PagedList<LiturgicalEvent>(items, filter.PageNumber, filter.PageSize, totalCount);
    }
}
