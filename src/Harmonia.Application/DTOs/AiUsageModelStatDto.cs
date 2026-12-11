namespace Harmonia.Application.DTOs;

/// <summary>The totals of <see cref="AiUsageStatDto"/> for one model.</summary>
public class AiUsageModelStatDto
{
    public string Model { get; set; } = string.Empty;

    public int CallCount { get; set; }

    public int FailedCount { get; set; }

    public long InputTokens { get; set; }

    public long OutputTokens { get; set; }

    public decimal EstimatedCostUsd { get; set; }
}
