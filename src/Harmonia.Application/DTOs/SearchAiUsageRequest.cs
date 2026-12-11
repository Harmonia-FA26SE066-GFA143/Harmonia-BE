using Harmonia.Application.Common.Models;
using Harmonia.Domain.Enums;

namespace Harmonia.Application.DTOs;

/// <summary>
/// Query string of GET api/reports/ai-usage-logs (paged, <see cref="GroupBy"/> ignored) and
/// GET api/reports/ai-usage (grouped, paging ignored). Dates are Vietnam calendar days.
/// </summary>
public class SearchAiUsageRequest : PagingRequest
{
    public ReportPeriod GroupBy { get; set; } = ReportPeriod.Month;

    /// <summary>Required, inclusive.</summary>
    public DateOnly? FromDate { get; set; }

    /// <summary>Required, inclusive, at most <c>MaxDays</c> of the validator after <see cref="FromDate"/>.</summary>
    public DateOnly? ToDate { get; set; }

    /// <summary>Exact model id, e.g. "gemini-2.5-flash"; empty for every model.</summary>
    public string? Model { get; set; }

    /// <summary>Only calls made for this feature; null for every feature.</summary>
    public AiFeature? Feature { get; set; }
}
