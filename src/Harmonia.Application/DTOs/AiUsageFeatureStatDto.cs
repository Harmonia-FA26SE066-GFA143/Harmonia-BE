using Harmonia.Domain.Enums;

namespace Harmonia.Application.DTOs;

/// <summary>The totals of <see cref="AiUsageStatDto"/> for one feature.</summary>
public class AiUsageFeatureStatDto
{
    public AiFeature Feature { get; set; }

    public int CallCount { get; set; }

    public int FailedCount { get; set; }

    public long InputTokens { get; set; }

    public long OutputTokens { get; set; }

    public decimal EstimatedCostUsd { get; set; }
}
