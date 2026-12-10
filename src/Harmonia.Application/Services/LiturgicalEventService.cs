using AutoMapper;
using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IRepositories;
using Harmonia.Application.Interfaces.IServices;
using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;

namespace Harmonia.Application.Services;

public class LiturgicalEventService(
    ILiturgicalEventRepository liturgicalEventRepository,
    IUserRepository userRepository,
    IGenericRepository<Choir> choirRepository,
    INotificationService notificationService,
    ILookupService lookupService,
    IChoirScopeService choirScope,
    ISystemSettingService systemSettingService,
    ICurrentUserService currentUser,
    IRosterService rosterService,
    IEventParticipationRepository participationRepository,
    IServiceRosterRepository rosterRepository,
    IRehearsalRepository rehearsalRepository,
    IPracticeAssignmentRepository practiceAssignmentRepository,
    IMapper mapper) : ILiturgicalEventService
{
    public async Task<Result<PagedList<LiturgicalEventListItemDto>>> SearchAsync(
        SearchLiturgicalEventsRequest request, bool includeDrafts, CancellationToken cancellationToken)
    {
        var choirIds = await choirScope.GetDirectedChoirIdsAsync(cancellationToken);
        var page = await liturgicalEventRepository.SearchAsync(
            request, includeDrafts, choirIds, currentUser.UserId, cancellationToken);
        var leadDays = await systemSettingService.GetIntAsync(SystemSettingKeys.SongListLeadDays, cancellationToken);

        var items = mapper.Map<List<LiturgicalEventListItemDto>>(page.Items);
        var today = VietnamTime.Today;
        var ledEventIds = await choirScope.GetLedEventIdsAsync(items.Select(x => x.Id).ToList(), cancellationToken);
        foreach (var item in items)
        {
            item.CanLead = ledEventIds.Contains(item.Id);
            item.SongListDueDate = item.EventDate.AddDays(-leadDays);
            item.IsSongListOverdue = LiturgicalEvent.IsSongListOverdue(
                item.EventDate, item.Status, leadDays, item.LatestSongListStatus, today);
        }

        return Result<PagedList<LiturgicalEventListItemDto>>.Success(new PagedList<LiturgicalEventListItemDto>(
            items, page.PageNumber, page.PageSize, page.TotalCount));
    }

    public async Task<Result<LiturgicalEventDto>> GetByIdAsync(Guid id, CancellationToken cancellationToken)
    {
        var liturgicalEvent = await liturgicalEventRepository.GetWithCatalogsAsync(id, cancellationToken);
        if (liturgicalEvent is null)
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.LiturgicalEventNotFound);
        }

        // Same visibility as the event list: drafts are the priest's, and a director sees only their choirs' events.
        if (await choirScope.GetDirectedChoirIdsAsync(cancellationToken) is not null
            && (liturgicalEvent.Status == EventStatus.Draft || !await choirScope.CanViewEventAsync(id, cancellationToken)))
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.LiturgicalEventNotFound);
        }

        return Result<LiturgicalEventDto>.Success(mapper.Map<LiturgicalEventDto>(liturgicalEvent));
    }

    public async Task<Result<LiturgicalEventDto>> CreateAsync(
        CreateLiturgicalEventRequest request, CancellationToken cancellationToken)
    {
        if (HasPassed(request.EventDate, request.Time))
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.LiturgicalEventAlreadyPassed);
        }

        // Same rule as events generated from Mass schedules: no season picked → the season of that day in the calendar.
        var seasonId = request.LiturgicalSeasonId
            ?? await lookupService.FindLiturgicalSeasonIdAsync(request.EventDate, request.Time, cancellationToken);

        var catalogs = await lookupService.CheckEventCatalogsAsync(
            request.EventDate, request.Time, seasonId, request.MassTypeId, request.CeremonyTypeId,
            request.CategoryId, request.LocationId, null, cancellationToken);
        if (!catalogs.IsSuccess)
        {
            return Result<LiturgicalEventDto>.Failure(catalogs.Code!);
        }

        var choirIds = request.ChoirIds.Distinct().ToList();
        var choirs = await choirRepository.ListAsync(x => choirIds.Contains(x.Id), cancellationToken);
        if (choirs.Count != choirIds.Count)
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.ChoirNotFound);
        }

        if (choirs.Any(x => !x.IsActive))
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.ChoirInactive);
        }

        if (await liturgicalEventRepository.ExistsBySlotAsync(
                request.EventDate, request.Time, request.LocationId, null, cancellationToken))
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.LiturgicalEventSlotTaken);
        }

        var eventId = Guid.NewGuid();
        var liturgicalEvent = new LiturgicalEvent
        {
            Id = eventId,
            EventDate = request.EventDate,
            Time = request.Time,
            LiturgicalSeasonId = seasonId,
            MassTypeId = request.MassTypeId,
            CeremonyTypeId = request.CeremonyTypeId,
            CategoryId = request.CategoryId,
            LocationId = request.LocationId,
            Title = request.Title,
            SpecialRequirements = request.SpecialRequirements,
            Status = request.IsPublished ? EventStatus.Published : EventStatus.Draft,
            PublishedAt = request.IsPublished ? DateTime.UtcNow : null,
            EventChoirs = choirIds.Select(choirId => new LiturgicalEventChoir
            {
                Id = Guid.NewGuid(), EventId = eventId, ChoirId = choirId, IsLead = choirId == request.LeadChoirId,
            }).ToList(),
        };

        // Checked before saving so a refused publish leaves no stray Draft behind.
        var unpublishable = request.IsPublished ? CheckPublishFields(liturgicalEvent) : null;
        if (unpublishable is not null)
        {
            return Result<LiturgicalEventDto>.Failure(unpublishable);
        }

        await liturgicalEventRepository.AddAsync(liturgicalEvent, cancellationToken);
        await liturgicalEventRepository.SaveChangesAsync(cancellationToken);

        if (request.IsPublished)
        {
            await NotifyPublishedAsync(liturgicalEvent, cancellationToken);
        }

        // Reload so the location and catalog names are filled; the new event carries their ids only.
        var created = await liturgicalEventRepository.GetWithCatalogsAsync(liturgicalEvent.Id, cancellationToken);
        return Result<LiturgicalEventDto>.Success(mapper.Map<LiturgicalEventDto>(created!));
    }

    public async Task<Result<LiturgicalEventDto>> UpdateAsync(
        Guid id, UpdateLiturgicalEventRequest request, CancellationToken cancellationToken)
    {
        var liturgicalEvent = await liturgicalEventRepository.GetWithCatalogsAsync(id, cancellationToken);
        if (liturgicalEvent is null)
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.LiturgicalEventNotFound);
        }

        if (liturgicalEvent.Status == EventStatus.Cancelled)
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.LiturgicalEventCancelled);
        }

        // A celebrated Mass is history; a Draft whose date slipped by was never held and may still be moved forward.
        var isPublished = liturgicalEvent.Status == EventStatus.Published;
        if (HasPassed(request.EventDate, request.Time)
            || (isPublished && HasPassed(liturgicalEvent.EventDate, liturgicalEvent.Time)))
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.LiturgicalEventAlreadyPassed);
        }

        // Publishing needs a season, so an edit may not take it away; events published before that rule may stay without.
        if (isPublished && liturgicalEvent.LiturgicalSeasonId is not null && request.LiturgicalSeasonId is null)
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.LiturgicalEventSeasonRequired);
        }

        var catalogs = await lookupService.CheckEventCatalogsAsync(
            request.EventDate, request.Time, request.LiturgicalSeasonId, request.MassTypeId, request.CeremonyTypeId,
            request.CategoryId, request.LocationId, liturgicalEvent, cancellationToken);
        if (!catalogs.IsSuccess)
        {
            return Result<LiturgicalEventDto>.Failure(catalogs.Code!);
        }

        if (await liturgicalEventRepository.ExistsBySlotAsync(
                request.EventDate, request.Time, request.LocationId, id, cancellationToken))
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.LiturgicalEventSlotTaken);
        }

        // A rehearsal prepares the Mass, so moving the Mass earlier may not leave one ending after it.
        var newStart = request.EventDate.ToDateTime(request.Time);
        if (newStart < liturgicalEvent.EventDate.ToDateTime(liturgicalEvent.Time)
            && await rehearsalRepository.HasEndingAfterAsync(id, VietnamTime.ToUtc(newStart), cancellationToken))
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.RehearsalAfterEvent);
        }

        var dateChanged = liturgicalEvent.EventDate != request.EventDate;
        var rescheduled = isPublished
            && (dateChanged || liturgicalEvent.Time != request.Time || liturgicalEvent.LocationId != request.LocationId);
        if (rescheduled && await rosterService.HasAssignedMemberTimeConflictAsync(
                id, request.EventDate, request.Time, request.LocationId, cancellationToken))
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.RosterMemberTimeConflict);
        }

        var previousLabel = $"{liturgicalEvent.EventDate:dd/MM/yyyy} lúc {liturgicalEvent.Time:HH:mm} tại {liturgicalEvent.Location?.Name}";
        if (isPublished && dateChanged)
        {
            await ResetForNewDateAsync(id, cancellationToken);
        }

        liturgicalEvent.EventDate = request.EventDate;
        liturgicalEvent.Time = request.Time;
        liturgicalEvent.LiturgicalSeasonId = request.LiturgicalSeasonId;
        liturgicalEvent.MassTypeId = request.MassTypeId;
        liturgicalEvent.CeremonyTypeId = request.CeremonyTypeId;
        liturgicalEvent.CategoryId = request.CategoryId;
        liturgicalEvent.LocationId = request.LocationId;
        liturgicalEvent.Title = request.Title;
        liturgicalEvent.SpecialRequirements = request.SpecialRequirements;
        await liturgicalEventRepository.SaveChangesAsync(cancellationToken);

        // Reload so the location and catalog names follow changed ids.
        var updated = await liturgicalEventRepository.GetWithCatalogsAsync(id, cancellationToken);
        if (rescheduled)
        {
            var reconfirm = dateChanged ? " Vui lòng xác nhận tham gia lại." : string.Empty;
            await NotifyDirectorsAndMembersAsync(
                updated!,
                NotificationType.EventRescheduled,
                "Sự kiện đã đổi thời gian hoặc địa điểm",
                $"Sự kiện ngày {previousLabel} chuyển sang ngày {updated!.EventDate:dd/MM/yyyy} lúc {updated.Time:HH:mm} tại {updated.Location?.Name}.{reconfirm}",
                cancellationToken);
        }

        return Result<LiturgicalEventDto>.Success(mapper.Map<LiturgicalEventDto>(updated));
    }

    /// <summary>
    /// A new date voids every answer, so members are asked again and a finalized roster reopens; its lines stay, and
    /// finalizing again needs the members to confirm the new date. Saved with the caller's change.
    /// </summary>
    private async Task ResetForNewDateAsync(Guid eventId, CancellationToken cancellationToken)
    {
        foreach (var participation in await participationRepository.GetRespondedForUpdateAsync(eventId, cancellationToken))
        {
            participation.Status = ParticipationStatus.Invited;
            participation.RespondedAt = null;
        }

        var roster = (await rosterRepository.GetEventWithRosterAsync(eventId, cancellationToken))?.ServiceRoster;
        if (roster is { Status: RosterStatus.Finalized })
        {
            roster.Status = RosterStatus.Draft;
            roster.FinalizedAt = null;
            roster.FinalizedBy = null;
        }

        if (roster is not null)
        {
            roster.WholeServiceFinalizedAt = null;
        }
    }

    public async Task<Result<LiturgicalEventDto>> PublishAsync(Guid id, CancellationToken cancellationToken)
    {
        var liturgicalEvent = await liturgicalEventRepository.GetWithCatalogsAsync(id, cancellationToken);
        if (liturgicalEvent is null)
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.LiturgicalEventNotFound);
        }

        if (liturgicalEvent.Status == EventStatus.Published)
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.LiturgicalEventAlreadyPublished);
        }

        if (liturgicalEvent.Status == EventStatus.Cancelled)
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.LiturgicalEventCancelled);
        }

        // A draft saved before its day was synced (or before the season existed) gets its season now; saved only on success.
        liturgicalEvent.LiturgicalSeasonId ??= await lookupService.FindLiturgicalSeasonIdAsync(
            liturgicalEvent.EventDate, liturgicalEvent.Time, cancellationToken);

        var incomplete = await CheckPublishableAsync(liturgicalEvent, cancellationToken);
        if (incomplete is not null)
        {
            return Result<LiturgicalEventDto>.Failure(incomplete);
        }

        liturgicalEvent.Status = EventStatus.Published;
        liturgicalEvent.PublishedAt = DateTime.UtcNow;
        await liturgicalEventRepository.SaveChangesAsync(cancellationToken);
        await NotifyPublishedAsync(liturgicalEvent, cancellationToken);

        return Result<LiturgicalEventDto>.Success(mapper.Map<LiturgicalEventDto>(liturgicalEvent));
    }

    private async Task NotifyPublishedAsync(LiturgicalEvent liturgicalEvent, CancellationToken cancellationToken)
    {
        await NotifyDirectorsAndMembersAsync(
            liturgicalEvent,
            NotificationType.EventPublished,
            "Sự kiện mới được công bố",
            $"Sự kiện ngày {liturgicalEvent.EventDate:dd/MM/yyyy} lúc {liturgicalEvent.Time:HH:mm} đã được công bố.",
            cancellationToken);
        await NotifyAssignedDirectorsAsync(liturgicalEvent, cancellationToken);
    }

    public async Task<Result<LiturgicalEventDto>> CancelAsync(
        Guid id, CancelLiturgicalEventRequest request, CancellationToken cancellationToken)
    {
        var liturgicalEvent = await liturgicalEventRepository.GetWithCatalogsAsync(id, cancellationToken);
        if (liturgicalEvent is null)
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.LiturgicalEventNotFound);
        }

        if (liturgicalEvent.Status == EventStatus.Cancelled)
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.LiturgicalEventCancelled);
        }

        if (HasPassed(liturgicalEvent.EventDate, liturgicalEvent.Time))
        {
            return Result<LiturgicalEventDto>.Failure(ErrorCodes.LiturgicalEventAlreadyPassed);
        }

        var wasPublished = liturgicalEvent.Status == EventStatus.Published;
        liturgicalEvent.Status = EventStatus.Cancelled;
        liturgicalEvent.CancelledAt = DateTime.UtcNow;
        liturgicalEvent.CancelReason = string.IsNullOrWhiteSpace(request.Reason) ? null : request.Reason.Trim();

        // Rehearsals not yet started and assignments nobody answered would be stuck on a locked event; the event's
        // cancel notice covers them. Started rehearsals, ones with attendance or recordings (attendance opens before the
        // start) and answered assignments stay as history.
        var now = DateTime.UtcNow;
        foreach (var rehearsal in await rehearsalRepository.ListAsync(
                     x => x.EventId == id && x.StartTime > now && !x.Attendances.Any() && !x.Recordings.Any(),
                     cancellationToken))
        {
            rehearsalRepository.Remove(rehearsal);
        }

        foreach (var assignment in await practiceAssignmentRepository.ListAsync(
                     x => x.EventId == id && !x.Submissions.Any(), cancellationToken))
        {
            practiceAssignmentRepository.Remove(assignment);
        }

        await liturgicalEventRepository.SaveChangesAsync(cancellationToken);

        // A Draft was never shown to anyone, so only a published event needs a notice.
        if (wasPublished)
        {
            await NotifyDirectorsAndMembersAsync(
                liturgicalEvent,
                NotificationType.EventCancelled,
                "Sự kiện đã bị huỷ",
                $"Sự kiện ngày {liturgicalEvent.EventDate:dd/MM/yyyy} lúc {liturgicalEvent.Time:HH:mm} đã bị huỷ."
                + (liturgicalEvent.CancelReason is { } reason ? $" Lý do: {reason}" : string.Empty),
                cancellationToken);
        }

        return Result<LiturgicalEventDto>.Success(mapper.Map<LiturgicalEventDto>(liturgicalEvent));
    }

    /// <summary>
    /// A published event must be complete and still valid: not past, with a type, a season and a lead choir, every
    /// catalog active (a row switched off since the last save no longer passes) and the date + time + location still free.
    /// </summary>
    /// <summary>Publish rules a Draft may break but a published event may not; shared with create-and-publish.</summary>
    private static string? CheckPublishFields(LiturgicalEvent liturgicalEvent)
    {
        if (HasPassed(liturgicalEvent.EventDate, liturgicalEvent.Time)) return ErrorCodes.LiturgicalEventAlreadyPassed;
        if (liturgicalEvent.MassTypeId is null && liturgicalEvent.CeremonyTypeId is null)
        {
            return ErrorCodes.LiturgicalEventTypeRequired;
        }

        return liturgicalEvent.LiturgicalSeasonId is null ? ErrorCodes.LiturgicalEventSeasonRequired : null;
    }

    // Event date and time are parish wall-clock values stored without a zone.
    private static bool HasPassed(DateOnly eventDate, TimeOnly time) => eventDate.ToDateTime(time) <= VietnamTime.Now;

    private async Task<string?> CheckPublishableAsync(LiturgicalEvent liturgicalEvent, CancellationToken cancellationToken)
    {
        var fields = CheckPublishFields(liturgicalEvent);
        if (fields is not null) return fields;

        // Generated drafts have no choir yet, and only a lead choir may plan a published event.
        if (await choirScope.GetLeadChoirIdAsync(liturgicalEvent.Id, cancellationToken) is null)
        {
            return ErrorCodes.LiturgicalEventChoirRequired;
        }

        // A choir switched off after it was picked would be notified and asked to serve.
        var servingChoirs = await choirRepository.ListAsync(
            x => x.EventChoirs.Any(e => e.EventId == liturgicalEvent.Id), cancellationToken);
        if (servingChoirs.Any(x => !x.IsActive))
        {
            return ErrorCodes.ChoirInactive;
        }

        var catalogs = await lookupService.CheckEventCatalogsAsync(
            liturgicalEvent.EventDate, liturgicalEvent.Time, liturgicalEvent.LiturgicalSeasonId, liturgicalEvent.MassTypeId,
            liturgicalEvent.CeremonyTypeId, liturgicalEvent.CategoryId, liturgicalEvent.LocationId, null,
            cancellationToken);
        if (!catalogs.IsSuccess) return catalogs.Code;

        return await liturgicalEventRepository.ExistsBySlotAsync(
                liturgicalEvent.EventDate, liturgicalEvent.Time, liturgicalEvent.LocationId, liturgicalEvent.Id,
                cancellationToken)
            ? ErrorCodes.LiturgicalEventSlotTaken
            : null;
    }

    /// <summary>
    /// Tells each serving choir's director whether the choir leads or serves. Sent on publish, not when choirs are
    /// picked: a Draft's choirs may still change.
    /// </summary>
    private async Task NotifyAssignedDirectorsAsync(LiturgicalEvent liturgicalEvent, CancellationToken cancellationToken)
    {
        var leadId = await choirScope.GetLeadChoirIdAsync(liturgicalEvent.Id, cancellationToken);
        var choirs = await choirRepository.ListAsync(
            x => x.EventChoirs.Any(e => e.EventId == liturgicalEvent.Id), cancellationToken);

        foreach (var choir in choirs.Where(x => x.DirectorId is not null))
        {
            var role = choir.Id == leadId ? "phụ trách" : "phục vụ";
            await notificationService.SendAsync(
                new SendNotificationRequest(
                    Type: NotificationType.EventChoirChanged,
                    Title: $"Ca đoàn được giao {role} sự kiện",
                    Content: $"Ca đoàn {choir.Name} được giao {role} sự kiện ngày {liturgicalEvent.EventDate:dd/MM/yyyy} lúc {liturgicalEvent.Time:HH:mm}.",
                    RecipientUserIds: [choir.DirectorId!.Value],
                    ReferenceType: nameof(LiturgicalEvent),
                    ReferenceId: liturgicalEvent.Id),
                cancellationToken);
        }
    }

    private async Task NotifyDirectorsAndMembersAsync(
        LiturgicalEvent liturgicalEvent, NotificationType type, string title, string content, CancellationToken cancellationToken)
    {
        // An event with choirs concerns only them (D8); one without stays a parish-wide announcement.
        var recipientUserIds = await userRepository.GetActiveUserIdsOfEventChoirsAsync(liturgicalEvent.Id, cancellationToken)
            ?? await userRepository.GetActiveUserIdsByRolesAsync(
                [RoleNames.ChoirDirector, RoleNames.ChoirMember], cancellationToken);

        await notificationService.SendAsync(
            new SendNotificationRequest(
                Type: type,
                Title: title,
                Content: content,
                RecipientUserIds: recipientUserIds,
                ReferenceType: nameof(LiturgicalEvent),
                ReferenceId: liturgicalEvent.Id),
            cancellationToken);
    }
}
