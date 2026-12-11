namespace Harmonia.Application.DTOs;

/// <summary>Answer of a bulk approve or reject: each request is answered on its own, so some may fail while others pass.</summary>
public class ReviewChoirJoinRequestsResponse
{
    public List<ChoirJoinRequestDto> Succeeded { get; set; } = [];

    public List<ChoirJoinRequestFailureDto> Failed { get; set; } = [];
}
