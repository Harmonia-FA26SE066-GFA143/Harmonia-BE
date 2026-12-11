namespace Harmonia.Application.DTOs;

/// <summary>A request a bulk answer could not act on, with the error code a single answer would return.</summary>
public class ChoirJoinRequestFailureDto
{
    public Guid Id { get; set; }

    public string Code { get; set; } = string.Empty;
}
