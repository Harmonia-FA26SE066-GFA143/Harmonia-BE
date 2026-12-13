using Harmonia.Domain.Enums;

namespace Harmonia.Application.DTOs;

/// <summary>An assignment as the receiving member sees it, with the member's own newest submission.</summary>
public class PracticeAssignmentDetailDto
{
    public int? FromMeasure { get; set; }

    public int? ToMeasure { get; set; }

    public Guid? ReferenceMaterialId { get; set; }

    public int? ReferenceFileRevision { get; set; }

    public Guid Id { get; set; }

    public string Title { get; set; } = string.Empty;

    public string? Instruction { get; set; }

    public AssignmentScope Scope { get; set; }

    public PracticeKind Kind { get; set; }

    public DateTime DueDate { get; set; }

    public Guid? EventId { get; set; }

    public DateOnly? EventDate { get; set; }

    public TimeOnly? EventTime { get; set; }

    public string? EventTitle { get; set; }

    public Guid? SongId { get; set; }

    public string? SongTitle { get; set; }

    /// <summary>The first of <see cref="Materials"/>, for clients that show one material.</summary>
    public Guid? MaterialId { get; set; }

    public string? MaterialTitle { get; set; }

    public MaterialType? MaterialType { get; set; }

    /// <summary>Every attached material in the order the director chose; empty when none.</summary>
    public List<PracticeAssignmentMaterialDto> Materials { get; set; } = [];

    /// <summary>Null when the member has not submitted yet.</summary>
    public SubmissionStatus? LatestSubmissionStatus { get; set; }

    public DateTime? LatestSubmittedAt { get; set; }

    /// <summary>
    /// The due date has passed without a Passed attempt: never submitted, or the newest attempt is still
    /// Submitted or NeedsRevision. Computed on read; no submission row is ever stored as Overdue.
    /// </summary>
    public bool IsOverdue { get; set; }

    /// <summary>
    /// Whether POST {id}/submissions would accept a recording now: false once the newest attempt is Passed,
    /// or after the due date while the Admin does not allow late submissions.
    /// </summary>
    public bool CanSubmit { get; set; }

    /// <summary>The error code POST {id}/submissions would return; null when <see cref="CanSubmit"/> is true.</summary>
    public string? CannotSubmitReason { get; set; }
}
