using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Domain.Entities;

namespace Harmonia.Application.Interfaces.IServices;

/// <summary>Service roster of an event (UC-25 / FE-36).</summary>
public interface IRosterService
{
    /// <summary>
    /// Suggests who serves the event's whole-service requirements (organist, conductor...) and each song / skill of its
    /// approved song list, from members with the approved skill who confirmed participation. Whole-service ones work
    /// before the song list is approved. Replaces the previous suggested assignments, keeps the manual ones and counts
    /// them as filled. Uses AI when available and rules otherwise, spreading lines across members; slots that still
    /// lack people come back as shortages.
    /// </summary>
    Task<Result<RosterSuggestionResponse>> SuggestAsync(SuggestServiceRosterRequest request, CancellationToken cancellationToken);

    /// <summary>
    /// Whole-service requirements and song / skill requirements of the event's approved song list that the current
    /// roster does not fully staff (UC-25a / FE-37). A song requirement of a skill the event needs for the whole
    /// service is covered by that line and never listed. Every existing assignment counts as filled; with no roster yet, every
    /// requirement is a shortage.
    /// </summary>
    Task<Result<List<RosterShortageDto>>> GetShortagesAsync(Guid eventId, CancellationToken cancellationToken);

    /// <summary>
    /// Current roster of the event with its Active assignments and shortages, so a saved roster can be reopened.
    /// Shortages are empty when the event no longer has an approved song list.
    /// </summary>
    Task<Result<ServiceRosterDto>> GetByEventAsync(Guid eventId, CancellationToken cancellationToken);

    /// <summary>
    /// Manually assigns a member to a song / skill requirement of the event's approved song list (UC-25b / FE-38).
    /// The member needs a Confirmed or Unsure participation but not the approved skill (the line is then flagged through
    /// HasApprovedSkill); the requirement's count may be exceeded.
    /// Creates a Draft roster when the event has none yet. Like every manual edit, allowed on a finalized roster (which
    /// stays Finalized) until the service starts.
    /// </summary>
    Task<Result<RosterAssignmentDto>> AddAssignmentAsync(CreateRosterAssignmentRequest request, CancellationToken cancellationToken);

    /// <summary>
    /// Replaces the member of an Active assignment (UC-25b / FE-38): the old line is kept as Replaced and linked
    /// to a new Manual line for the same song and skill. A member already notified of the old line is told they lost it.
    /// Returns the new line.
    /// </summary>
    Task<Result<RosterAssignmentDto>> ReplaceAssignmentAsync(
        Guid assignmentId, ReplaceRosterAssignmentRequest request, CancellationToken cancellationToken);

    /// <summary>Deletes an Active assignment (UC-25b / FE-38); a member already notified of it is told they lost it.</summary>
    Task<Result> RemoveAssignmentAsync(Guid assignmentId, CancellationToken cancellationToken);

    /// <summary>
    /// Locks the whole-service lines (organist, conductor) before the song list is ready, so they can be notified early.
    /// Every such line must still be eligible, as in finalization. Afterwards suggestions leave those lines
    /// alone; the director can still edit them by hand until the service starts.
    /// </summary>
    Task<Result<ServiceRosterDto>> FinalizeWholeServiceAsync(Guid rosterId, CancellationToken cancellationToken);

    /// <summary>Sets the role note of an Active assignment ("Narrator", "verse 2"); blank clears it.</summary>
    Task<Result<RosterAssignmentDto>> UpdateNoteAsync(
        Guid assignmentId, UpdateRosterAssignmentNoteRequest request, CancellationToken cancellationToken);

    /// <summary>
    /// Finalizes the roster, which stops suggestions but not manual edits, once the event's song list is approved (UC-26 / FE-39). Every Active assignment must still
    /// hold an Active member with the approved skill and a confirmed participation; shortages do not block and come
    /// back in the result.
    /// </summary>
    Task<Result<ServiceRosterDto>> FinalizeAsync(Guid rosterId, CancellationToken cancellationToken);

    /// <summary>
    /// Takes a finalized roster back to Draft on the lead director's request (B58), clearing both the full and the
    /// whole-service lock, and tells the members already notified of a line that it may change.
    /// </summary>
    Task<Result> ReopenAsync(Guid rosterId, CancellationToken cancellationToken);

    /// <summary>
    /// Whether a member with an active line on this event's roster serves another event near the given date and time;
    /// used before an event is moved.
    /// </summary>
    Task<bool> HasAssignedMemberTimeConflictAsync(
        Guid eventId, DateOnly date, TimeOnly time, Guid locationId, CancellationToken cancellationToken);

    /// <summary>The given members who serve another event near this event's date and time.</summary>
    Task<IReadOnlyCollection<Guid>> GetMembersServingNearAsync(
        LiturgicalEvent liturgicalEvent, IReadOnlyCollection<Guid> memberIds, CancellationToken cancellationToken);

    /// <summary>
    /// The rehearsal's <paramref name="memberIds"/> (every member when null) with an Active roster line on an event, other
    /// than <paramref name="eventId"/>, whose time clashes with a rehearsal at [startUtc, endUtc) and
    /// <paramref name="locationId"/>. An event is taken to last Roster.EventOverlapMinutes, widened on both sides by
    /// Roster.DifferentLocationExtraMinutes when held elsewhere.
    /// </summary>
    Task<List<RehearsalMemberConflictDto>> GetRehearsalConflictsAsync(
        IReadOnlyCollection<Guid>? memberIds, Guid? eventId, Guid? locationId, DateTime startUtc, DateTime endUtc,
        CancellationToken cancellationToken);

    /// <summary>
    /// Sends each selected member one notification listing their lines on the finalized roster and stamps
    /// those lines' NotifiedAt (UC-27 / FE-40).
    /// </summary>
    Task<Result> SendNotificationsAsync(
        Guid rosterId, SendRosterNotificationsRequest request, CancellationToken cancellationToken);
}
