using Harmonia.Domain.Enums;

namespace Harmonia.Application.DTOs;

/// <summary>One call to the AI model, for the Admin's AI usage report.</summary>
public class AiUsageLogDto
{
    public Guid Id { get; set; }

    public AiFeature Feature { get; set; }

    public DateTime CreatedAt { get; set; }

    public string Model { get; set; } = string.Empty;

    public int InputTokens { get; set; }

    /// <summary>Thinking tokens included.</summary>
    public int OutputTokens { get; set; }

    /// <summary>Estimated paid-tier price in USD; null when the model has no known price.</summary>
    public decimal? EstimatedCostUsd { get; set; }

    public bool IsSuccess { get; set; }

    /// <summary>Set when <see cref="IsSuccess"/> is false: a code from docs/error-codes.md.</summary>
    public string? ErrorCode { get; set; }

    public Guid? UserId { get; set; }

    public string? UserFullName { get; set; }
}
