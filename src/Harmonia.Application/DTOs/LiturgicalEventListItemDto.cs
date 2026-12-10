using Harmonia.Domain.Enums;

namespace Harmonia.Application.DTOs;

/// <summary>Row of GET api/liturgical-events: the event plus the song list state a list page shows.</summary>
public class LiturgicalEventListItemDto : LiturgicalEventDto
{
    /// <summary>Status of the newest song list version; null when the event has none yet.</summary>
    public SongListStatus? LatestSongListStatus { get; set; }

    /// <summary>EventDate minus the SongList.LeadDays setting; a reminder for the Choir Director, not enforced.</summary>
    public DateOnly SongListDueDate { get; set; }

    /// <summary>See <c>LiturgicalEvent.IsSongListOverdue</c>.</summary>
    public bool IsSongListOverdue { get; set; }

    /// <summary>The calling Choir Director (or substitute) plans this event for its lead choir; false for other roles.</summary>
    public bool CanLead { get; set; }
}
