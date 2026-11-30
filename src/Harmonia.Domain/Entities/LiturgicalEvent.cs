using Harmonia.Domain.Common;
using Harmonia.Domain.Enums;

namespace Harmonia.Domain.Entities;

public class LiturgicalEvent : BaseAuditableEntity
{
    public DateOnly EventDate { get; set; }

    // Pre-filled with the active season covering EventDate when none is picked; the priest may change it.
    public Guid? LiturgicalSeasonId { get; set; }

    public TimeOnly Time { get; set; }

    public Guid? MassTypeId { get; set; }

    public Guid? CeremonyTypeId { get; set; }

    public Guid? CategoryId { get; set; }

    public Guid LocationId { get; set; }

    public string? Title { get; set; }

    public string? SpecialRequirements { get; set; }

    public EventStatus Status { get; set; }

    public DateTime? PublishedAt { get; set; }

    /// <summary>Set when the event is cancelled; the reason is optional.</summary>
    public DateTime? CancelledAt { get; set; }

    public string? CancelReason { get; set; }

    public LiturgicalSeason? LiturgicalSeason { get; set; }

    public MassType? MassType { get; set; }

    public CeremonyType? CeremonyType { get; set; }

    public EventCategory? Category { get; set; }

    public WorshipLocation Location { get; set; } = null!;

    /// <summary>
    /// The song list is late: its due date (event date minus SongList.LeadDays) has passed, the event is still ahead and
    /// not cancelled, and no version is approved yet. Only shown and used to flag a late submission; nothing is blocked.
    /// </summary>
    public static bool IsSongListOverdue(
        DateOnly eventDate, EventStatus status, int leadDays, SongListStatus? latestSongListStatus, DateOnly today) =>
        status != EventStatus.Cancelled && eventDate >= today && eventDate.AddDays(-leadDays) < today
        && latestSongListStatus != SongListStatus.Approved;

    public ICollection<LiturgicalEventChoir> EventChoirs { get; set; } = [];

    public ICollection<SongList> SongLists { get; set; } = [];

    public ICollection<EventParticipation> EventParticipations { get; set; } = [];

    public ICollection<EventPersonnelRequirement> PersonnelRequirements { get; set; } = [];

    public ServiceRoster? ServiceRoster { get; set; }

    public ICollection<Rehearsal> Rehearsals { get; set; } = [];

    public ICollection<PracticeAssignment> PracticeAssignments { get; set; } = [];

    public ICollection<DirectorNote> DirectorNotes { get; set; } = [];
}
