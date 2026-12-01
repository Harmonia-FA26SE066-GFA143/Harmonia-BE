namespace Harmonia.Application.DTOs;

/// <summary>Body of PATCH api/liturgical-events/{id}/cancel; the body itself may be left out.</summary>
public class CancelLiturgicalEventRequest
{
    /// <summary>Shown to the choirs in the cancel notice and on the event.</summary>
    public string? Reason { get; set; }
}
