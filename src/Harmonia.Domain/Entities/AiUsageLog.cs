using Harmonia.Domain.Common;
using Harmonia.Domain.Enums;

namespace Harmonia.Domain.Entities;

/// <summary>
/// One call to the AI model (lyrics extraction, practice score comment), with the tokens it used and what it would
/// cost on the paid tier. Written once, never changed: the Admin's AI usage reports read these rows.
/// </summary>
public class AiUsageLog : BaseEntity
{
    public AiFeature Feature { get; set; }

    /// <summary>Model that answered, the fallback model when the main one was overloaded.</summary>
    public string Model { get; set; } = string.Empty;

    /// <summary>Prompt tokens, the uploaded sheet included.</summary>
    public int InputTokens { get; set; }

    /// <summary>Answer tokens, thinking tokens included: both are billed at the output price.</summary>
    public int OutputTokens { get; set; }

    /// <summary>Paid-tier price at the time of the call (<see cref="AiModelPricing"/>); null when the model has no known price.</summary>
    public decimal? EstimatedCostUsd { get; set; }

    public bool IsSuccess { get; set; }

    /// <summary>Set when <see cref="IsSuccess"/> is false: a code from ErrorCodes.</summary>
    public string? ErrorCode { get; set; }

    /// <summary>Who triggered the call; null when unknown.</summary>
    public Guid? UserId { get; set; }

    public DateTime CreatedAt { get; set; }

    public User? User { get; set; }
}
