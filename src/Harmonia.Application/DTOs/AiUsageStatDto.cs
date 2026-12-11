namespace Harmonia.Application.DTOs;

/// <summary>
/// AI calls of one period (week, month or year, Vietnam time), with the same totals split by model and by feature. Calls of a
/// model with no known price add 0 to <see cref="EstimatedCostUsd"/>.
/// </summary>
public class AiUsageStatDto
{
    /// <summary>First day of the period, clipped to the requested range.</summary>
    public DateOnly PeriodStart { get; set; }

    /// <summary>Last day of the period, clipped to the requested range.</summary>
    public DateOnly PeriodEnd { get; set; }

    public int CallCount { get; set; }

    public int FailedCount { get; set; }

    public long InputTokens { get; set; }

    public long OutputTokens { get; set; }

    public decimal EstimatedCostUsd { get; set; }

    /// <summary>One row per model used in the period, most expensive first; empty for a period without calls.</summary>
    public List<AiUsageModelStatDto> ByModel { get; set; } = [];

    /// <summary>One row per feature used in the period, most expensive first; empty for a period without calls.</summary>
    public List<AiUsageFeatureStatDto> ByFeature { get; set; } = [];
}
