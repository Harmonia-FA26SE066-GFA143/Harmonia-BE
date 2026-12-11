namespace Harmonia.Application.DTOs;

/// <summary>One request of a bulk reject and the reason the member is told.</summary>
public class RejectChoirJoinRequestItem
{
    public Guid Id { get; set; }

    public string? Reason { get; set; }
}
