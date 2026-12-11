using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IRepositories;
using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;
using Harmonia.Infrastructure.Data;
using Microsoft.EntityFrameworkCore;

namespace Harmonia.Infrastructure.Repositories;

public class AiUsageLogRepository(HarmoniaDbContext dbContext)
    : GenericRepository<AiUsageLog>(dbContext), IAiUsageLogRepository
{
    public async Task<PagedList<AiUsageLog>> GetPageAsync(SearchAiUsageRequest request, CancellationToken cancellationToken)
    {
        var query = Filter(request);

        var totalCount = await query.CountAsync(cancellationToken);

        var items = await query
            .Include(x => x.User)
            .OrderByDescending(x => x.CreatedAt)
            .ThenBy(x => x.Id)
            .Skip((request.PageNumber - 1) * request.PageSize)
            .Take(request.PageSize)
            .ToListAsync(cancellationToken);

        return new PagedList<AiUsageLog>(items, request.PageNumber, request.PageSize, totalCount);
    }

    // shortcut: groups in memory; fine for the few hundred calls a parish makes a year, move to a GROUP BY if it grows.
    public Task<List<AiUsageLog>> ListAsync(SearchAiUsageRequest request, CancellationToken cancellationToken) =>
        Filter(request).ToListAsync(cancellationToken);

    // The validator makes both dates required.
    private IQueryable<AiUsageLog> Filter(SearchAiUsageRequest request)
    {
        var from = VietnamTime.StartOfDayUtc(request.FromDate!.Value);
        var to = VietnamTime.StartOfDayUtc(request.ToDate!.Value.AddDays(1));
        var query = DbContext.AiUsageLogs.AsNoTracking().Where(x => x.CreatedAt >= from && x.CreatedAt < to);
        if (request.Feature is { } feature) query = query.Where(x => x.Feature == feature);
        return string.IsNullOrWhiteSpace(request.Model) ? query : query.Where(x => x.Model == request.Model);
    }
}
