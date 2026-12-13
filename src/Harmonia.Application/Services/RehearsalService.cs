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
using System.Globalization;
using System.Threading;
using System.Threading.Tasks;

namespace Harmonia.Application.Services;

public class RehearsalService(
    IRehearsalRepository rehearsalRepository,
    ILiturgicalEventRepository liturgicalEventRepository,
    IGenericRepository<WorshipLocation> locationRepository,
    IGenericRepository<Song> songRepository,
    IUserRepository userRepository,
    IMemberProfileRepository memberProfileRepository,
    IChoirScopeService choirScope,
    INotificationService notificationService,
    IRehearsalRecordingRepository recordingRepository,
    IFileStorageService fileStorageService,
    IRosterService rosterService,
    IMapper mapper) : IRehearsalService
{
    private static Result<RehearsalDto> ChoirConflict((Rehearsal Rehearsal, Choir Choir) conflict) =>
        Result<RehearsalDto>.Failure(ErrorCodes.RehearsalChoirTimeConflict, details: new Dictionary<string, string>
        {
            ["choirName"] = conflict.Choir.Name,
            ["startTime"] = DateTime.SpecifyKind(conflict.Rehearsal.StartTime, DateTimeKind.Utc).ToString("O"),
            ["endTime"] = DateTime.SpecifyKind(conflict.Rehearsal.EndTime, DateTimeKind.Utc).ToString("O"),
        });

    public async Task<Result<PagedList<RehearsalDto>>> SearchAsync(
        SearchRehearsalsRequest request, CancellationToken cancellationToken)
    {
        var choirIds = await choirScope.GetDirectedChoirIdsAsync(cancellationToken);
        var page = await rehearsalRepository.SearchAsync(request, choirIds, cancellationToken);
        var items = mapper.Map<List<RehearsalDto>>(page.Items);
        for (var i = 0; i < items.Count; i++)
        {
            items[i].CanManage = await choirScope.CheckCanManageRehearsalAsync(page.Items[i], cancellationToken) is null;
        }

        return Result<PagedList<RehearsalDto>>.Success(new PagedList<RehearsalDto>(
            items, page.PageNumber, page.PageSize, page.TotalCount));
    }

    public async Task<Result<RehearsalDto>> CreateAsync(
        CreateRehearsalRequest request, CancellationToken cancellationToken)
    {
        if (await CheckEventAsync(request.EventId, request.EndTime, cancellationToken) is { } eventError)
        {
            return Result<RehearsalDto>.Failure(eventError);
        }

        // A joint rehearsal belongs to the event's choirs, so only the lead director plans it; the validator makes
        // EventId set for it and ChoirId set otherwise.
        var choirError = request.IsJoint
            ? await choirScope.CheckCanLeadEventAsync(
                request.EventId!.Value, ErrorCodes.LiturgicalEventNotFound, cancellationToken)
            : await choirScope.CheckChoirForNewRecordAsync(request.ChoirId!.Value, request.EventId, cancellationToken);
        if (choirError is not null)
        {
            return Result<RehearsalDto>.Failure(choirError);
        }

        var (location, locationError) = await CheckLocationAsync(
            request.LocationId, null, request.StartTime, request.EndTime, null, cancellationToken);
        if (locationError is not null)
        {
            return Result<RehearsalDto>.Failure(locationError);
        }

        // A choir cannot be at two rehearsals at once, whatever the location.
        var choirConflicts = await rehearsalRepository.GetChoirConflictsAsync(
                request.IsJoint ? null : request.ChoirId, request.IsJoint ? request.EventId : null,
                request.StartTime, request.EndTime, null, cancellationToken);
        if (choirConflicts.Count > 0)
        {
            return ChoirConflict(choirConflicts[0]);
        }

        var songIds = request.Songs.Select(i => i.SongId).ToList();
        var songs = await songRepository.ListAsync(x => songIds.Contains(x.Id), cancellationToken);
        if (songs.Count != songIds.Count)
        {
            return Result<RehearsalDto>.Failure(ErrorCodes.SongNotFound);
        }

        if (songs.Any(song => !song.IsActive))
        {
            return Result<RehearsalDto>.Failure(ErrorCodes.SongInactive);
        }

        var rehearsalSongs = request.Songs
            .Select((item, index) => new RehearsalSong
            {
                Id = Guid.NewGuid(),
                SongId = item.SongId,
                DisplayOrder = index + 1,
                Note = string.IsNullOrWhiteSpace(item.Note) ? null : item.Note.Trim(),
            })
            .ToList();

        var rehearsal = new Rehearsal
        {
            Id = Guid.NewGuid(),
            ChoirId = request.IsJoint ? null : request.ChoirId,
            IsJoint = request.IsJoint,
            EventId = request.EventId,
            LocationId = request.LocationId,
            Location = location,
            StartTime = request.StartTime,
            EndTime = request.EndTime,
            Note = request.Note,
            Songs = rehearsalSongs,
        };

        await rehearsalRepository.AddAsync(rehearsal, cancellationToken);
        await rehearsalRepository.SaveChangesAsync(cancellationToken);

        // Songs come from an untracked query; attached before saving, EF would insert them again as new rows.
        var songsById = songs.ToDictionary(song => song.Id);
        foreach (var rehearsalSong in rehearsalSongs)
        {
            rehearsalSong.Song = songsById[rehearsalSong.SongId];
        }

        await NotifyMembersAsync(
            "Buổi tập mới",
            $"Có buổi tập lúc {FormatTime(rehearsal.StartTime)}" + (location is null ? "." : $" tại {location.Name}."),
            nameof(Rehearsal),
            rehearsal.Id,
            await choirScope.GetRehearsalMemberIdsAsync(rehearsal, cancellationToken),
            cancellationToken);

        return Result<RehearsalDto>.Success(await ToDtoWithConflictsAsync(rehearsal, cancellationToken));
    }

    public async Task<Result<RehearsalDto>> UpdateAsync(
        Guid id, UpdateRehearsalRequest request, CancellationToken cancellationToken)
    {
        var rehearsal = await rehearsalRepository.GetWithDetailsForUpdateAsync(id, cancellationToken);
        if (rehearsal is null)
        {
            return Result<RehearsalDto>.Failure(ErrorCodes.RehearsalNotFound);
        }

        if (await choirScope.CheckCanManageRehearsalAsync(rehearsal, cancellationToken) is { } scopeError)
        {
            return Result<RehearsalDto>.Failure(scopeError);
        }

        if (rehearsal.EndTime < DateTime.UtcNow)
        {
            return Result<RehearsalDto>.Failure(ErrorCodes.RehearsalAlreadyPassed);
        }

        // Its members and managers come from the event, so moving it would hand it to other choirs.
        if (rehearsal.IsJoint && request.EventId != rehearsal.EventId)
        {
            return Result<RehearsalDto>.Failure(ErrorCodes.RehearsalJointEventLocked);
        }

        // Mirrors the create rule; a session under way keeps its saved start.
        if (request.StartTime != rehearsal.StartTime && request.StartTime <= DateTime.UtcNow)
        {
            return Result<RehearsalDto>.Failure(ErrorCodes.RehearsalStartInPast);
        }

        if (await CheckEventAsync(request.EventId, request.EndTime, cancellationToken) is { } eventError)
        {
            return Result<RehearsalDto>.Failure(eventError);
        }

        // Moving the rehearsal to another event must keep it on an event its choir serves.
        if (rehearsal.ChoirId is { } choirId && request.EventId != rehearsal.EventId
            && await choirScope.CheckChoirForNewRecordAsync(choirId, request.EventId, cancellationToken) is { } choirError)
        {
            return Result<RehearsalDto>.Failure(choirError);
        }

        var (location, locationError) = await CheckLocationAsync(
            request.LocationId, rehearsal.LocationId, request.StartTime, request.EndTime, rehearsal.Id, cancellationToken);
        if (locationError is not null)
        {
            return Result<RehearsalDto>.Failure(locationError);
        }

        // Checked only on a time change, so a note edit is not blocked by a clash saved before this rule.
        var isRescheduled = rehearsal.StartTime != request.StartTime || rehearsal.EndTime != request.EndTime;
        if (isRescheduled)
        {
            var choirConflicts = await rehearsalRepository.GetChoirConflictsAsync(
                rehearsal.ChoirId, rehearsal.IsJoint ? rehearsal.EventId : null,
                request.StartTime, request.EndTime, rehearsal.Id, cancellationToken);
            if (choirConflicts.Count > 0) return ChoirConflict(choirConflicts[0]);
        }

        // Members only need to hear about a new time or place, not a note or program edit.
        var isTimeOrPlaceChanged = isRescheduled || rehearsal.LocationId != request.LocationId;

        rehearsal.EventId = request.EventId;
        rehearsal.LocationId = request.LocationId;
        rehearsal.Location = location;
        rehearsal.StartTime = request.StartTime;
        rehearsal.EndTime = request.EndTime;
        rehearsal.Note = request.Note;
        await rehearsalRepository.SaveChangesAsync(cancellationToken);

        if (isTimeOrPlaceChanged)
        {
            await NotifyMembersAsync(
                "Buổi tập đã thay đổi",
                $"Buổi tập đã được cập nhật, bắt đầu lúc {FormatTime(rehearsal.StartTime)}"
                    + (location is null ? "." : $" tại {location.Name}."),
                nameof(Rehearsal),
                rehearsal.Id,
                await choirScope.GetRehearsalMemberIdsAsync(rehearsal, cancellationToken),
                cancellationToken);
        }

        return Result<RehearsalDto>.Success(await ToDtoWithConflictsAsync(rehearsal, cancellationToken));
    }

    /// <summary>Maps the rehearsal and lists its members serving a clashing event, so the director can adjust.</summary>
    private async Task<RehearsalDto> ToDtoWithConflictsAsync(Rehearsal rehearsal, CancellationToken cancellationToken)
    {
        var dto = mapper.Map<RehearsalDto>(rehearsal);
        // Create and update already passed the manage check, so the caller manages it.
        dto.CanManage = true;
        dto.MemberConflicts = await rosterService.GetRehearsalConflictsAsync(
            await choirScope.GetRehearsalMemberIdsAsync(rehearsal, cancellationToken),
            rehearsal.EventId, rehearsal.LocationId, rehearsal.StartTime, rehearsal.EndTime, cancellationToken);
        return dto;
    }

    public async Task<Result> DeleteAsync(Guid id, CancellationToken cancellationToken)
    {
        var rehearsal = await rehearsalRepository.GetWithAttendancesForUpdateAsync(id, cancellationToken);
        if (rehearsal is null)
        {
            return Result.Failure(ErrorCodes.RehearsalNotFound);
        }

        if (await choirScope.CheckCanManageRehearsalAsync(rehearsal, cancellationToken) is { } scopeError)
        {
            return Result.Failure(scopeError);
        }

        // Rows cascade with the rehearsal, so a recorded attendance would be lost silently.
        if (rehearsal.Attendances.Count > 0)
        {
            return Result.Failure(ErrorCodes.RehearsalHasAttendance);
        }

        // Recording rows cascade with the rehearsal; their files in storage do not.
        var recordings = await recordingRepository.GetByRehearsalAsync(id, cancellationToken);

        rehearsalRepository.Remove(rehearsal);
        await rehearsalRepository.SaveChangesAsync(cancellationToken);

        foreach (var recording in recordings)
            await fileStorageService.DeleteAsync(recording.AudioPublicId, isPrivate: true, CancellationToken.None);

        // Nobody needs to hear that a rehearsal already over was removed.
        if (rehearsal.EndTime >= DateTime.UtcNow)
        {
            await NotifyMembersAsync(
                "Buổi tập đã bị huỷ",
                $"Buổi tập lúc {FormatTime(rehearsal.StartTime)} đã bị huỷ.",
                rehearsal.EventId is null ? null : nameof(LiturgicalEvent),
                rehearsal.EventId,
                await choirScope.GetRehearsalMemberIdsAsync(rehearsal, cancellationToken),
                cancellationToken);
        }

        return Result.Success();
    }

    /// <summary>
    /// Loads the location and checks it can host [start, end). An inactive location is accepted only when it is
    /// <paramref name="currentLocationId"/>, so an edit is not blocked by a location retired after it was chosen.
    /// </summary>
    private async Task<(WorshipLocation? Location, string? Error)> CheckLocationAsync(
        Guid? locationId, Guid? currentLocationId, DateTime start, DateTime end, Guid? excludeId,
        CancellationToken cancellationToken)
    {
        if (locationId is null)
        {
            return (null, null);
        }

        var location = await locationRepository.GetByIdAsync(locationId.Value, cancellationToken);
        if (location is null)
        {
            return (null, ErrorCodes.LookupNotFound);
        }

        if (!location.IsActive && location.Id != currentLocationId)
        {
            return (null, ErrorCodes.LookupInactive);
        }

        return await rehearsalRepository.HasConflictAsync(location.Id, start, end, excludeId, cancellationToken)
            ? (null, ErrorCodes.RehearsalTimeConflict)
            : (location, null);
    }

    /// <summary>
    /// Tells the rehearsal's members (<see cref="ChoirScopeServiceExtensions.GetRehearsalMemberIdsAsync"/>), or every
    /// member when <paramref name="memberIds"/> is null.
    /// </summary>
    private async Task NotifyMembersAsync(
        string title, string content, string? referenceType, Guid? referenceId, IReadOnlyCollection<Guid>? memberIds,
        CancellationToken cancellationToken)
    {
        List<Guid> recipientUserIds;
        if (memberIds is not null)
        {
            recipientUserIds = (await memberProfileRepository.ListAsync(
                    x => memberIds.Contains(x.Id) && x.Status == MemberStatus.Active, cancellationToken))
                .Select(x => x.UserId)
                .ToList();
        }
        else
        {
            recipientUserIds = await userRepository.GetActiveUserIdsByRolesAsync([RoleNames.ChoirMember], cancellationToken);
        }

        await notificationService.SendAsync(
            new SendNotificationRequest(
                NotificationType.RehearsalChanged, title, content, recipientUserIds, referenceType, referenceId),
            cancellationToken);
    }

    private static string FormatTime(DateTime utc) =>
        string.Create(CultureInfo.InvariantCulture, $"{VietnamTime.FromUtc(utc):HH:mm dd/MM/yyyy}");

    /// <summary>
    /// Error code when the linked event is missing or cancelled, or the rehearsal ends after the event starts;
    /// null when there is no event or it is usable.
    /// </summary>
    private async Task<string?> CheckEventAsync(Guid? eventId, DateTime endTime, CancellationToken cancellationToken)
    {
        if (eventId is null)
        {
            return null;
        }

        var liturgicalEvent = await liturgicalEventRepository.GetByIdAsync(eventId.Value, cancellationToken);
        if (liturgicalEvent is null)
        {
            return ErrorCodes.LiturgicalEventNotFound;
        }

        if (liturgicalEvent.Status == EventStatus.Cancelled)
        {
            return ErrorCodes.LiturgicalEventCancelled;
        }

        return endTime > VietnamTime.ToUtc(liturgicalEvent.EventDate.ToDateTime(liturgicalEvent.Time))
            ? ErrorCodes.RehearsalAfterEvent
            : null;
    }
}
