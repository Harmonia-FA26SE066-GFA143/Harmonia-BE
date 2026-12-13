using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IRepositories;
using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;
using Harmonia.Infrastructure.Data;
using Microsoft.EntityFrameworkCore;
using System;
using System.Collections.Generic;
using System.Linq.Expressions;
using System.Threading;
using System.Threading.Tasks;

namespace Harmonia.Infrastructure.Repositories;

public class RehearsalRepository(HarmoniaDbContext dbContext)
    : GenericRepository<Rehearsal>(dbContext), IRehearsalRepository
{
    /// <summary>
    /// Rehearsals of the given choirs (no filter when null): a joint rehearsal through its event's choirs, any other
    /// through its ChoirId, plus those with no choir at all.
    /// </summary>
    private static Expression<Func<Rehearsal, bool>> InChoirs(IReadOnlyCollection<Guid>? choirIds) =>
        choirIds is null
            ? x => true
            : x => x.IsJoint
                ? x.LiturgicalEvent != null && x.LiturgicalEvent.EventChoirs.Any(c => choirIds.Contains(c.ChoirId))
                : x.ChoirId == null || choirIds.Contains(x.ChoirId.Value);

    public Task<List<Rehearsal>> GetUpcomingAsync(
        DateTime fromTime, IReadOnlyCollection<Guid>? choirIds, CancellationToken cancellationToken) =>
        DbContext.Rehearsals
            .Include(x => x.Location)
            .Include(x => x.Songs).ThenInclude(s => s.Song)
            .Where(x => x.EndTime >= fromTime)
            .Where(InChoirs(choirIds))
            .Where(x => x.LiturgicalEvent == null || x.LiturgicalEvent.Status == EventStatus.Published)
            .OrderBy(x => x.StartTime)
            .AsSplitQuery()
            .ToListAsync(cancellationToken);

    public Task<List<Rehearsal>> GetStartingBetweenAsync(
        DateOnly fromDate, DateOnly toDate, IReadOnlyCollection<Guid>? choirIds, CancellationToken cancellationToken)
    {
        // Dates are parish dates; StartTime is stored in UTC.
        var from = VietnamTime.StartOfDayUtc(fromDate);
        var before = VietnamTime.StartOfDayUtc(toDate.AddDays(1));

        return DbContext.Rehearsals
            .AsNoTracking()
            .Include(x => x.Location)
            .Include(x => x.Songs).ThenInclude(s => s.Song)
            .Where(x => x.StartTime >= from && x.StartTime < before)
            .Where(InChoirs(choirIds))
            .Where(x => x.LiturgicalEvent == null || x.LiturgicalEvent.Status == EventStatus.Published)
            .OrderBy(x => x.StartTime)
            .AsSplitQuery()
            .ToListAsync(cancellationToken);
    }

    public Task<Rehearsal?> GetVisibleForMemberAsync(
        Guid id, Guid memberId, IReadOnlyCollection<Guid>? choirIds, CancellationToken cancellationToken) =>
        DbContext.Rehearsals
            .AsNoTracking()
            .Include(x => x.Location)
            .Include(x => x.Songs).ThenInclude(s => s.Song)
            .Include(x => x.Attendances.Where(a => a.MemberId == memberId))
            .Where(InChoirs(choirIds))
            .AsSplitQuery()
            .FirstOrDefaultAsync(
                x => x.Id == id
                    && (x.LiturgicalEvent == null || x.LiturgicalEvent.Status == EventStatus.Published),
                cancellationToken);

    public async Task<PagedList<Rehearsal>> SearchAsync(
        SearchRehearsalsRequest filter, IReadOnlyCollection<Guid>? choirIds, CancellationToken cancellationToken)
    {
        var query = DbContext.Rehearsals.AsNoTracking();

        query = query.Where(InChoirs(choirIds))
            .Where(x => x.LiturgicalEvent == null || x.LiturgicalEvent.Status != EventStatus.Cancelled);

        if (filter.EventId is { } eventId)
        {
            query = query.Where(x => x.EventId == eventId);
        }

        // Dates are parish dates; StartTime is stored in UTC.
        if (filter.FromDate is { } fromDate)
        {
            var from = VietnamTime.StartOfDayUtc(fromDate);
            query = query.Where(x => x.StartTime >= from);
        }

        if (filter.ToDate is { } toDate)
        {
            var before = VietnamTime.StartOfDayUtc(toDate.AddDays(1));
            query = query.Where(x => x.StartTime < before);
        }

        var totalCount = await query.CountAsync(cancellationToken);

        var items = await query
            .Include(x => x.Location)
            .Include(x => x.Songs).ThenInclude(s => s.Song)
            .AsSplitQuery()
            .OrderByDescending(x => x.StartTime)
            .ThenBy(x => x.Id)
            .Skip((filter.PageNumber - 1) * filter.PageSize)
            .Take(filter.PageSize)
            .ToListAsync(cancellationToken);

        return new PagedList<Rehearsal>(items, filter.PageNumber, filter.PageSize, totalCount);
    }

    public Task<Rehearsal?> GetWithDetailsForUpdateAsync(Guid id, CancellationToken cancellationToken) =>
        DbContext.Rehearsals
            .Include(x => x.Location)
            .Include(x => x.Songs).ThenInclude(s => s.Song)
            .AsSplitQuery()
            .FirstOrDefaultAsync(x => x.Id == id, cancellationToken);

    public Task<Rehearsal?> GetWithSongsForUpdateAsync(Guid id, CancellationToken cancellationToken) =>
        DbContext.Rehearsals
            .Include(x => x.Songs)
            .FirstOrDefaultAsync(x => x.Id == id, cancellationToken);

    public Task<List<RehearsalSong>> GetSongsAsync(Guid rehearsalId, CancellationToken cancellationToken) =>
        DbContext.RehearsalSongs
            .AsNoTracking()
            .Include(x => x.Song)
            .Where(x => x.RehearsalId == rehearsalId)
            .OrderBy(x => x.DisplayOrder)
            .ToListAsync(cancellationToken);

    public Task<List<Rehearsal>> GetByEventWithAttendancesAsync(Guid eventId, CancellationToken cancellationToken) =>
        DbContext.Rehearsals
            .AsNoTracking()
            .Where(x => x.EventId == eventId)
            .Include(x => x.Attendances)
            .ToListAsync(cancellationToken);

    public Task<Rehearsal?> GetWithAttendancesForUpdateAsync(Guid id, CancellationToken cancellationToken) =>
        DbContext.Rehearsals
            .Include(x => x.Attendances)
            .FirstOrDefaultAsync(x => x.Id == id, cancellationToken);

    public async Task<bool> TrySaveAttendancesAsync(Rehearsal rehearsal, CancellationToken cancellationToken)
    {
        DbContext.ChangeTracker.DetectChanges();
        var added = rehearsal.Attendances.Where(a => DbContext.Entry(a).State == EntityState.Added).ToList();

        try
        {
            await DbContext.SaveChangesAsync(cancellationToken);
            return true;
        }
        catch (DbUpdateException) when (added.Count > 0)
        {
            // Only a row another request inserted for one of our new members means the unique
            // (RehearsalId, MemberId) index fired; checking for it keeps this provider-neutral.
            var addedMemberIds = added.Select(a => a.MemberId).ToList();
            if (await DbContext.RehearsalAttendances.AsNoTracking().AnyAsync(
                    x => x.RehearsalId == rehearsal.Id && addedMemberIds.Contains(x.MemberId), cancellationToken))
            {
                return false;
            }

            throw;
        }
    }

    public Task<bool> HasConflictAsync(
        Guid locationId, DateTime start, DateTime end, Guid? excludeId, CancellationToken cancellationToken) =>
        DbContext.Rehearsals.AsNoTracking().AnyAsync(
            x => x.LocationId == locationId && x.StartTime < end && start < x.EndTime && x.Id != excludeId,
            cancellationToken);

    public async Task<List<(Rehearsal Rehearsal, Choir Choir)>> GetChoirConflictsAsync(
        Guid? choirId, Guid? jointEventId, DateTime start, DateTime end, Guid? excludeId,
        CancellationToken cancellationToken)
    {
        List<Guid> choirIds = choirId is { } id
            ? [id]
            : jointEventId is { } eventId
                ? await DbContext.LiturgicalEventChoirs.AsNoTracking()
                    .Where(x => x.EventId == eventId).Select(x => x.ChoirId).ToListAsync(cancellationToken)
                : [];
        if (choirIds.Count == 0)
        {
            return [];
        }

        var conflicts = await (
            from choir in DbContext.Choirs.AsNoTracking()
            where choirIds.Contains(choir.Id)
            from rehearsal in DbContext.Rehearsals.AsNoTracking()
            where rehearsal.StartTime < end && start < rehearsal.EndTime && rehearsal.Id != excludeId
                && (rehearsal.ChoirId == choir.Id || (rehearsal.IsJoint && DbContext.LiturgicalEventChoirs.Any(
                    c => c.EventId == rehearsal.EventId && c.ChoirId == choir.Id)))
            orderby rehearsal.StartTime, rehearsal.Id, choir.Name, choir.Id
            select new { Rehearsal = rehearsal, Choir = choir }).ToListAsync(cancellationToken);

        return conflicts.Select(x => (x.Rehearsal, x.Choir)).ToList();
    }

    public async Task<List<(Guid ChoirId, Rehearsal Joint, Rehearsal Conflict)>> GetAddedChoirConflictsAsync(
        Guid eventId, IReadOnlyCollection<Guid> addedIds, DateTime now, CancellationToken cancellationToken)
    {
        var rows = await (
            from joint in DbContext.Rehearsals.AsNoTracking()
            where joint.EventId == eventId && joint.IsJoint && joint.EndTime > now
            from choir in DbContext.Choirs.AsNoTracking()
            where addedIds.Contains(choir.Id)
            from other in DbContext.Rehearsals.AsNoTracking()
            where other.Id != joint.Id && other.StartTime < joint.EndTime && joint.StartTime < other.EndTime
                && (other.ChoirId == choir.Id || (other.IsJoint && DbContext.LiturgicalEventChoirs.Any(
                    c => c.EventId == other.EventId && c.ChoirId == choir.Id)))
            orderby joint.StartTime, joint.Id, other.StartTime, other.Id
            select new { ChoirId = choir.Id, Joint = joint, Conflict = other }).ToListAsync(cancellationToken);
        return rows.Select(x => (x.ChoirId, x.Joint, x.Conflict)).ToList();
    }

    public Task<bool> HasEndingAfterAsync(Guid eventId, DateTime utc, CancellationToken cancellationToken) =>
        DbContext.Rehearsals.AnyAsync(x => x.EventId == eventId && x.EndTime > utc, cancellationToken);

    public Task<List<Rehearsal>> GetOverlappingAsync(
        DateTime fromUtc, DateTime toUtc, CancellationToken cancellationToken) =>
        DbContext.Rehearsals.AsNoTracking()
            .Where(x => x.StartTime < toUtc && fromUtc < x.EndTime)
            .ToListAsync(cancellationToken);
}
