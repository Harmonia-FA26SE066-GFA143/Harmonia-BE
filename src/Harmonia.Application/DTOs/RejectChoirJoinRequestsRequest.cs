namespace Harmonia.Application.DTOs;

/// <summary>Body of POST api/choir-join-requests/bulk-reject: Pending requests to decline, each with its own reason.</summary>
public class RejectChoirJoinRequestsRequest
{
    public List<RejectChoirJoinRequestItem> Items { get; set; } = [];
}
