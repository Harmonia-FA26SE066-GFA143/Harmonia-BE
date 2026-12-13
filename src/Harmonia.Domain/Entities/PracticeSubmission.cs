using Harmonia.Domain.Common;
using Harmonia.Domain.Enums;

namespace Harmonia.Domain.Entities;

public class PracticeSubmission : BaseEntity
{
    public Guid PracticeAssignmentId { get; set; }

    public Guid MemberId { get; set; }

    /// <summary>Private file: serve through IFileStorageService.GetSignedUrl, never as a stored URL.</summary>
    public string AudioPublicId { get; set; } = string.Empty;

    public int? DurationSeconds { get; set; }

    public int AttemptNo { get; set; }

    public DateTime SubmittedAt { get; set; }

    public DateTime? ScoredAt { get; set; }

    public Guid? ScoreMaterialId { get; set; }

    public int? ScoreFileRevision { get; set; }

    public Guid? ScoreVoiceSkillId { get; set; }

    /// <summary>Reference measures and issues for this attempt, without audio or member details.</summary>
    public string? ScoreAnalysisJson { get; set; }

    public SubmissionStatus Status { get; set; }

    public PracticeAssignment PracticeAssignment { get; set; } = null!;

    public MemberProfile Member { get; set; } = null!;

    public ICollection<PracticeFeedback> Feedbacks { get; set; } = [];
}
