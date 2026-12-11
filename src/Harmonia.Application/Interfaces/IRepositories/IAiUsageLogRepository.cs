using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Domain.Entities;

namespace Harmonia.Application.Interfaces.IRepositories;

public interface IAiUsageLogRepository : IGenericRepository<AiUsageLog>
{
    /// <summary>Read-only page of the calls in the request's date range (and model), newest first, with <see cref="AiUsageLog.User"/> loaded.</summary>
    Task<PagedList<AiUsageLog>> GetPageAsync(SearchAiUsageRequest request, CancellationToken cancellationToken);

    /// <summary>Read-only: every call in the request's date range (and model), without paging, for the grouped report.</summary>
    Task<List<AiUsageLog>> ListAsync(SearchAiUsageRequest request, CancellationToken cancellationToken);
}
