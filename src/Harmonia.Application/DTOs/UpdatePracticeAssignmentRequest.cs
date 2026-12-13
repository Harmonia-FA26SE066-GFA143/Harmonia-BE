using Harmonia.Domain.Enums;

namespace Harmonia.Application.DTOs;

/// <summary>Body of PUT api/practice-assignments/{id}: the text, due date and kind; recipients and materials stay.</summary>
public class UpdatePracticeAssignmentRequest
{
    /// <summary>Null keeps the current kind, so a client that does not know the field leaves it alone.</summary>
    public PracticeKind? Kind { get; set; }

    public string Title { get; set; } = string.Empty;

    public string? Instruction { get; set; }

    public DateTime DueDate { get; set; }
}
