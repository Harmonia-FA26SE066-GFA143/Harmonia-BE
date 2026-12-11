namespace Harmonia.Application.DTOs;

/// <summary>Body of POST api/choir-join-requests/bulk-approve: Pending requests to accept in one go.</summary>
public class ApproveChoirJoinRequestsRequest
{
    public List<Guid> Ids { get; set; } = [];
}
