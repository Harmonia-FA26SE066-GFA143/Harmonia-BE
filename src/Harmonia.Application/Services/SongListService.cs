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

public class SongListService(
    ISongListRepository songListRepository,
    ILiturgicalEventRepository liturgicalEventRepository,
    IGenericRepository<Song> songRepository,
    IGenericRepository<LiturgicalSlot> slotRepository,
    IUserRepository userRepository,
    INotificationService notificationService,
    IChoirScopeService choirScope,
    ISystemSettingService systemSettingService,
    IMapper mapper) : ISongListService
{
    public async Task<Result<SongListDto>> GetApprovedForEventAsync(Guid eventId, CancellationToken cancellationToken)
    {
        // Every role can call this, so a list must not outlive the visibility of its event (e.g. cancelled later).
        var liturgicalEvent = await liturgicalEventRepository.GetByIdAsync(eventId, cancellationToken);
        if (liturgicalEvent is null || liturgicalEvent.Status != EventStatus.Published)
        {
            return Result<SongListDto>.Failure(ErrorCodes.SongListNotFound);
        }

        var songList = await songListRepository.GetApprovedForEventAsync(eventId, cancellationToken);

        return songList is null
            ? Result<SongListDto>.Failure(ErrorCodes.SongListNotFound)
            : Result<SongListDto>.Success(mapper.Map<SongListDto>(songList));
    }

    public async Task<Result<SongListDto>> GetLatestForEventAsync(
        Guid eventId, bool includeDraft, CancellationToken cancellationToken)
    {
        var songList = await choirScope.CanViewEventAsync(eventId, cancellationToken)
            ? await songListRepository.GetLatestWithDetailsAsync(eventId, includeDraft, cancellationToken)
            : null;

        return songList is null
            ? Result<SongListDto>.Failure(ErrorCodes.SongListNotFound)
            : Result<SongListDto>.Success(mapper.Map<SongListDto>(songList));
    }

    public async Task<Result<SongListDto>> GetByIdAsync(Guid id, bool includeDraft, CancellationToken cancellationToken)
    {
        var songList = await songListRepository.GetByIdWithDetailsAsync(id, cancellationToken);
        if (songList is not null && !await choirScope.CanViewEventAsync(songList.EventId, cancellationToken))
        {
            songList = null;
        }

        return songList is null || (!includeDraft && songList.Status == SongListStatus.Draft)
            ? Result<SongListDto>.Failure(ErrorCodes.SongListNotFound)
            : Result<SongListDto>.Success(mapper.Map<SongListDto>(songList));
    }

    public async Task<Result<List<SongListDto>>> GetVersionsForEventAsync(
        Guid eventId, bool includeDraft, CancellationToken cancellationToken)
    {
        if (await liturgicalEventRepository.GetByIdAsync(eventId, cancellationToken) is null
            || !await choirScope.CanViewEventAsync(eventId, cancellationToken))
        {
            return Result<List<SongListDto>>.Failure(ErrorCodes.SongListNotFound);
        }

        var versions = await songListRepository.GetVersionsWithDetailsAsync(eventId, includeDraft, cancellationToken);
        return Result<List<SongListDto>>.Success(mapper.Map<List<SongListDto>>(versions));
    }

    public async Task<Result<List<SongListDto>>> GetPendingAsync(CancellationToken cancellationToken)
    {
        // Lists of a closed event can no longer be reviewed, so they would sit in the queue forever.
        var pending = (await songListRepository.GetByStatusAsync(SongListStatus.Submitted, cancellationToken))
            .Where(x => EventClosedCode(x.LiturgicalEvent) is null);

        return Result<List<SongListDto>>.Success(mapper.Map<List<SongListDto>>(pending));
    }

    public async Task<Result<SongListDto>> CreateAsync(
        CreateSongListRequest request, Guid proposedBy, CancellationToken cancellationToken)
    {
        var liturgicalEvent = await liturgicalEventRepository.GetByIdAsync(request.EventId, cancellationToken);
        if (liturgicalEvent is null)
        {
            return Result<SongListDto>.Failure(ErrorCodes.LiturgicalEventNotFound);
        }

        if (await choirScope.CheckCanLeadEventAsync(
                request.EventId, ErrorCodes.LiturgicalEventNotFound, cancellationToken) is { } scopeError)
        {
            return Result<SongListDto>.Failure(scopeError);
        }

        if (EventClosedCode(liturgicalEvent) is { } closedError)
        {
            return Result<SongListDto>.Failure(closedError);
        }

        // Only the Parish Priest sees a Draft event; every other role sees it once it is published.
        if (liturgicalEvent.Status != EventStatus.Published)
        {
            return Result<SongListDto>.Failure(ErrorCodes.LiturgicalEventNotPublished);
        }

        var latest = await songListRepository.GetLatestVersionAsync(request.EventId, cancellationToken);

        if (latest is not null)
        {
            if (latest.Status == SongListStatus.Approved)
            {
                return Result<SongListDto>.Failure(ErrorCodes.SongListEventHasApprovedVersion);
            }

            if (latest.Status != SongListStatus.Rejected && latest.Status != SongListStatus.NeedsRevision)
            {
                return Result<SongListDto>.Failure(ErrorCodes.SongListCannotBeRevised);
            }
        }

        var itemsError = await ValidateItemReferencesAsync(request.Items, cancellationToken);
        if (itemsError is not null)
        {
            return Result<SongListDto>.Failure(itemsError);
        }

        var songList = new SongList
        {
            Id = Guid.NewGuid(),
            EventId = request.EventId,
            ChoirId = await choirScope.GetLeadChoirIdAsync(request.EventId, cancellationToken),
            Version = (latest?.Version ?? 0) + 1,
            Status = SongListStatus.Draft,
            ProposedBy = proposedBy,
            PreviousVersionId = latest?.Id,
            // Saved together with the list: one transaction, so a failure cannot leave an empty draft behind.
            Items = request.Items.Select(i => new SongListItem
            {
                Id = Guid.NewGuid(),
                SongId = i.SongId,
                SlotId = i.SlotId,
                DisplayOrder = i.DisplayOrder,
                Note = i.Note,
            }).ToList(),
        };

        var earlierItems = latest is null ? [] : await songListRepository.GetItemsWithRequirementsAsync(latest.Id, cancellationToken);
        await FillPersonnelRequirementsAsync(request.EventId, songList.Items, earlierItems, cancellationToken);

        await songListRepository.AddAsync(songList, cancellationToken);
        await songListRepository.SaveChangesAsync(cancellationToken);

        var created = await songListRepository.GetByIdWithDetailsAsync(songList.Id, cancellationToken);
        return Result<SongListDto>.Success(mapper.Map<SongListDto>(created));
    }

    public async Task<Result<SongListDto>> UpdateItemsAsync(
        Guid id, UpdateSongListItemsRequest request, CancellationToken cancellationToken)
    {
        var songList = await songListRepository.GetByIdAsync(id, cancellationToken);
        if (songList is null)
        {
            return Result<SongListDto>.Failure(ErrorCodes.SongListNotFound);
        }

        if (await choirScope.CheckCanLeadEventAsync(
                songList.EventId, ErrorCodes.SongListNotFound, cancellationToken) is { } scopeError)
        {
            return Result<SongListDto>.Failure(scopeError);
        }

        if (await EventClosedCodeAsync(songList.EventId, cancellationToken) is { } closedError)
        {
            return Result<SongListDto>.Failure(closedError);
        }

        var latest = await songListRepository.GetLatestVersionAsync(songList.EventId, cancellationToken);
        if (latest is null || latest.Id != songList.Id)
        {
            return Result<SongListDto>.Failure(ErrorCodes.SongListNotLatestVersion);
        }

        if (songList.Status != SongListStatus.Draft)
        {
            return Result<SongListDto>.Failure(ErrorCodes.SongListNotEditable);
        }

        var itemsError = await ValidateItemReferencesAsync(request.Items, cancellationToken);
        if (itemsError is not null)
        {
            return Result<SongListDto>.Failure(itemsError);
        }

        // Items are recreated, so their requirements are read first and carried over to the same song in the same slot.
        var earlierItems = await songListRepository.GetItemsWithRequirementsAsync(id, cancellationToken);
        var existingItems = await songListRepository.GetItemsAsync(id, cancellationToken);
        await songListRepository.RemoveItemsAsync(existingItems, cancellationToken);

        var newItems = request.Items.Select(i => new SongListItem
        {
            Id = Guid.NewGuid(),
            SongListId = id,
            SongId = i.SongId,
            SlotId = i.SlotId,
            DisplayOrder = i.DisplayOrder,
            Note = i.Note,
        }).ToList();
        await FillPersonnelRequirementsAsync(songList.EventId, newItems, earlierItems, cancellationToken);

        await songListRepository.AddItemsAsync(newItems, cancellationToken);
        await songListRepository.SaveChangesAsync(cancellationToken);

        var updated = await songListRepository.GetByIdWithDetailsAsync(id, cancellationToken);
        return Result<SongListDto>.Success(mapper.Map<SongListDto>(updated));
    }

    public async Task<Result<SongListDto>> SubmitAsync(Guid id, CancellationToken cancellationToken)
    {
        var songList = await songListRepository.GetByIdWithDetailsAsync(id, cancellationToken);
        if (songList is null)
        {
            return Result<SongListDto>.Failure(ErrorCodes.SongListNotFound);
        }

        if (await choirScope.CheckCanLeadEventAsync(
                songList.EventId, ErrorCodes.SongListNotFound, cancellationToken) is { } scopeError)
        {
            return Result<SongListDto>.Failure(scopeError);
        }

        if (await EventClosedCodeAsync(songList.EventId, cancellationToken) is { } closedError)
        {
            return Result<SongListDto>.Failure(closedError);
        }

        var latest = await songListRepository.GetLatestVersionAsync(songList.EventId, cancellationToken);
        if (latest is null || latest.Id != songList.Id)
        {
            return Result<SongListDto>.Failure(ErrorCodes.SongListNotLatestVersion);
        }

        if (songList.Status == SongListStatus.Submitted)
        {
            return Result<SongListDto>.Failure(ErrorCodes.SongListAlreadySubmitted);
        }

        if (songList.Status != SongListStatus.Draft)
        {
            return Result<SongListDto>.Failure(ErrorCodes.SongListNotEditable);
        }

        if (songList.Items.Count == 0)
        {
            return Result<SongListDto>.Failure(ErrorCodes.SongListEmpty);
        }

        songList.Status = SongListStatus.Submitted;
        songList.SubmittedAt = DateTime.UtcNow;
        await songListRepository.SaveChangesAsync(cancellationToken);

        var parishPriestIds = await userRepository.GetActiveUserIdsByRolesAsync(
            [RoleNames.ParishPriest], cancellationToken);

        if (parishPriestIds.Count > 0)
        {
            // Submitted after the due date: the priest is told how close the event is, since nothing else reminds them.
            var liturgicalEvent = await liturgicalEventRepository.GetByIdAsync(songList.EventId, cancellationToken);
            var leadDays = await systemSettingService.GetIntAsync(SystemSettingKeys.SongListLeadDays, cancellationToken);
            var today = VietnamTime.Today;
            var isLate = liturgicalEvent is not null && LiturgicalEvent.IsSongListOverdue(
                liturgicalEvent.EventDate, liturgicalEvent.Status, leadDays, songList.Status, today);
            await notificationService.SendAsync(
                new SendNotificationRequest(
                    Type: NotificationType.SongListSubmitted,
                    Title: isLate ? "Danh sách bài hát chờ duyệt (gấp)" : "Danh sách bài hát chờ duyệt",
                    Content: isLate
                        ? $"Danh sách bài hát phiên bản {songList.Version} đã được gửi duyệt; lễ ngày {liturgicalEvent!.EventDate:dd/MM/yyyy} chỉ còn {liturgicalEvent.EventDate.DayNumber - today.DayNumber} ngày."
                        : $"Danh sách bài hát phiên bản {songList.Version} đã được gửi duyệt.",
                    RecipientUserIds: parishPriestIds,
                    ReferenceType: nameof(SongList),
                    ReferenceId: songList.Id),
                cancellationToken);
        }

        return Result<SongListDto>.Success(mapper.Map<SongListDto>(songList));
    }

    public async Task<Result<SongListDto>> ReviewAsync(
        Guid id, ReviewSongListRequest request, Guid reviewerId, CancellationToken cancellationToken)
    {
        var songList = await songListRepository.GetByIdWithDetailsAsync(id, cancellationToken);
        if (songList is null)
        {
            return Result<SongListDto>.Failure(ErrorCodes.SongListNotFound);
        }

        if (songList.Status != SongListStatus.Submitted)
        {
            return Result<SongListDto>.Failure(ErrorCodes.SongListNotSubmitted);
        }

        if (await EventClosedCodeAsync(songList.EventId, cancellationToken) is { } closedError)
        {
            return Result<SongListDto>.Failure(closedError);
        }

        songList.Status = request.Decision switch
        {
            ReviewDecision.Approve => SongListStatus.Approved,
            ReviewDecision.Reject => SongListStatus.Rejected,
            ReviewDecision.RequestRevision => SongListStatus.NeedsRevision,
            _ => songList.Status,
        };
        songList.DecidedAt = DateTime.UtcNow;

        var review = new SongListReview
        {
            Id = Guid.NewGuid(),
            SongListId = songList.Id,
            ReviewerId = reviewerId,
            Decision = request.Decision,
            Notes = request.Notes,
            ReviewedAt = DateTime.UtcNow,
        };
        await songListRepository.AddReviewAsync(review, cancellationToken);
        await songListRepository.SaveChangesAsync(cancellationToken);

        var decisionText = request.Decision switch
        {
            ReviewDecision.Approve => "đã được duyệt",
            ReviewDecision.Reject => "đã bị từ chối",
            ReviewDecision.RequestRevision => "cần chỉnh sửa",
            _ => "đã được xét duyệt",
        };

        await notificationService.SendAsync(
            new SendNotificationRequest(
                Type: NotificationType.SongListDecision,
                Title: "Danh sách bài hát đã được xét duyệt",
                Content: $"Danh sách bài hát phiên bản {songList.Version} {decisionText}.",
                RecipientUserIds: [songList.ProposedBy],
                ReferenceType: nameof(SongList),
                ReferenceId: songList.Id),
            cancellationToken);

        var result = await songListRepository.GetByIdWithDetailsAsync(id, cancellationToken);
        return Result<SongListDto>.Success(mapper.Map<SongListDto>(result));
    }

    /// <summary>
    /// Pre-fills who each new item needs, so a choral song needs nobody and a psalm gets its psalmist without typing.
    /// The same song in the same slot of the earlier version (or of this draft before the edit) keeps the requirements
    /// the director left there, even none. Otherwise: the song's mandatory library requirements outside the Vocal parts,
    /// plus the slot's defaults, the larger count winning; a skill the event staffs for the whole service is added only
    /// when the song needs more people than the service has. Mandatory instruments of the songs become whole-service
    /// requirements of the event, so the roster shows their slots ready to fill; only skills the event lacks are added,
    /// never touching a count the director set.
    /// </summary>
    private async Task FillPersonnelRequirementsAsync(
        Guid eventId, ICollection<SongListItem> items, List<SongListItem> earlierItems, CancellationToken cancellationToken)
    {
        if (items.Count > 0)
        {
            var instruments = await songListRepository.GetSongInstrumentRequirementsAsync(
                items.Select(x => x.SongId).Distinct().ToList(), cancellationToken);
            var current = await songListRepository.GetWholeServiceRequirementsAsync(eventId, cancellationToken);
            var missing = instruments.Where(x => !current.ContainsKey(x.Key)).ToList();
            if (missing.Count > 0)
                await songListRepository.AddWholeServiceRequirementsAsync(
                    missing.Select(x => new EventPersonnelRequirement { EventId = eventId, SkillId = x.Key, RequiredCount = x.Value }),
                    cancellationToken);
        }

        var earlier = earlierItems.GroupBy(x => (x.SongId, x.SlotId)).ToDictionary(g => g.Key, g => g.First().PersonnelRequirements);
        var fresh = items.Where(x => !earlier.ContainsKey((x.SongId, x.SlotId))).ToList();

        foreach (var item in items.Where(x => earlier.ContainsKey((x.SongId, x.SlotId))))
        {
            foreach (var requirement in earlier[(item.SongId, item.SlotId)])
                item.PersonnelRequirements.Add(NewRequirement(item.Id, requirement.SkillId, requirement.RequiredCount));
        }

        if (fresh.Count == 0) return;

        var bySong = (await songListRepository.GetSongDefaultRequirementsAsync(
            fresh.Select(x => x.SongId).Distinct().ToList(), cancellationToken)).ToLookup(x => x.SongId, x => (x.SkillId, x.RequiredCount));
        var bySlot = (await songListRepository.GetSlotDefaultRequirementsAsync(
            fresh.Select(x => x.SlotId).Distinct().ToList(), cancellationToken)).ToLookup(x => x.SlotId, x => (x.SkillId, x.RequiredCount));
        var wholeService = await songListRepository.GetWholeServiceRequirementsAsync(eventId, cancellationToken);

        foreach (var item in fresh)
        {
            foreach (var skill in bySong[item.SongId].Concat(bySlot[item.SlotId]).GroupBy(x => x.SkillId))
            {
                var count = skill.Max(x => x.RequiredCount);
                if (count > wholeService.GetValueOrDefault(skill.Key))
                    item.PersonnelRequirements.Add(NewRequirement(item.Id, skill.Key, count));
            }
        }
    }

    private static SongPersonnelRequirement NewRequirement(Guid itemId, Guid skillId, int requiredCount) =>
        new() { Id = Guid.NewGuid(), SongListItemId = itemId, SkillId = skillId, RequiredCount = requiredCount };

    private async Task<string?> ValidateItemReferencesAsync(
        List<UpdateSongListItemRequest> items, CancellationToken cancellationToken)
    {
        var songIds = items.Select(i => i.SongId).Distinct().ToList();
        var songs = await songRepository.ListAsync(x => songIds.Contains(x.Id), cancellationToken);
        if (songs.Count != songIds.Count) return ErrorCodes.SongNotFound;
        if (songs.Any(x => !x.IsActive)) return ErrorCodes.SongInactive;

        var slotIds = items.Select(i => i.SlotId).Distinct().ToList();
        var slots = await slotRepository.ListAsync(x => slotIds.Contains(x.Id), cancellationToken);
        if (slots.Count != slotIds.Count) return ErrorCodes.SlotNotFound;
        return slots.Any(x => !x.IsActive) ? ErrorCodes.LookupInactive : null;
    }

    /// <summary>
    /// A song list of a cancelled event, or of one whose Mass has begun, can no longer be proposed, edited, submitted
    /// or reviewed; null while the event is open.
    /// </summary>
    private async Task<string?> EventClosedCodeAsync(Guid eventId, CancellationToken cancellationToken) =>
        await liturgicalEventRepository.GetByIdAsync(eventId, cancellationToken) is { } liturgicalEvent
            ? EventClosedCode(liturgicalEvent)
            : ErrorCodes.LiturgicalEventNotFound;

    // Event date and time are parish wall-clock values stored without a zone, as in LiturgicalEventService.
    private static string? EventClosedCode(LiturgicalEvent liturgicalEvent)
    {
        if (liturgicalEvent.Status == EventStatus.Cancelled) return ErrorCodes.LiturgicalEventCancelled;
        return liturgicalEvent.EventDate.ToDateTime(liturgicalEvent.Time) <= VietnamTime.Now
            ? ErrorCodes.LiturgicalEventAlreadyPassed
            : null;
    }
}
