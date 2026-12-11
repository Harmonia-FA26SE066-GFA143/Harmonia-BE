using System.Linq.Expressions;
using AutoMapper;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IRepositories;
using Harmonia.Application.Interfaces.IServices;
using Harmonia.Application.Mappings;
using Harmonia.Application.Services;
using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;
using Microsoft.Extensions.Logging.Abstractions;
using NSubstitute;

namespace Harmonia.Application.Tests;

public class SongListServiceTests
{
    private readonly ISystemSettingService _settings = Substitute.For<ISystemSettingService>();
    private readonly ISongListRepository _songLists = Substitute.For<ISongListRepository>();
    private readonly ILiturgicalEventRepository _events = Substitute.For<ILiturgicalEventRepository>();
    private readonly IGenericRepository<Song> _songs = Substitute.For<IGenericRepository<Song>>();
    private readonly IGenericRepository<LiturgicalSlot> _slots = Substitute.For<IGenericRepository<LiturgicalSlot>>();
    private readonly IUserRepository _users = Substitute.For<IUserRepository>();
    private readonly INotificationService _notifications = Substitute.For<INotificationService>();
    private readonly SongListService _sut;
    private readonly CancellationToken _ct = TestContext.Current.CancellationToken;
    private readonly Guid _eventId = Guid.NewGuid();
    private readonly Guid _directorId = Guid.NewGuid();
    private readonly Guid _priestId = Guid.NewGuid();
    private readonly Guid _songId = Guid.NewGuid();
    private readonly Guid _slotId = Guid.NewGuid();
    private readonly List<Song> _songRows = [];
    private readonly List<LiturgicalSlot> _slotRows = [];
    private readonly LiturgicalEvent _event;
    private readonly List<SongListItem> _addedItems = [];

    public SongListServiceTests()
    {
        var mapper = new MapperConfiguration(
                cfg =>
                {
                    cfg.AddProfile<SongListProfile>();
                    cfg.AddProfile<SongListItemProfile>();
                    cfg.AddProfile<SongListReviewProfile>();
                },
                NullLoggerFactory.Instance)
            .CreateMapper();
        _sut = new SongListService(_songLists, _events, _songs, _slots, _users, _notifications, ChoirScopeFakes.Unrestricted(), _settings, mapper);

        // Upcoming: a song list of a past event is locked.
        _event = new LiturgicalEvent
        {
            Id = _eventId, Status = EventStatus.Published, EventDate = VietnamTime.Today.AddDays(7), Time = new TimeOnly(9, 0),
        };
        _events.GetByIdAsync(_eventId, _ct).Returns(_event);
        // Run the service's predicate over in-memory rows, so a missing id really is missing.
        _songRows.Add(new Song { Id = _songId, IsActive = true });
        _slotRows.Add(new LiturgicalSlot { Id = _slotId, IsActive = true });
        _songs.ListAsync(Arg.Any<Expression<Func<Song, bool>>>(), _ct)
            .Returns(ci => _songRows.Where(ci.Arg<Expression<Func<Song, bool>>>().Compile()).ToList());
        _slots.ListAsync(Arg.Any<Expression<Func<LiturgicalSlot, bool>>>(), _ct)
            .Returns(ci => _slotRows.Where(ci.Arg<Expression<Func<LiturgicalSlot, bool>>>().Compile()).ToList());
        _songLists.AddItemsAsync(Arg.Do<IEnumerable<SongListItem>>(items => _addedItems.AddRange(items)), _ct)
            .Returns(Task.CompletedTask);
        _users.GetActiveUserIdsByRolesAsync(
                Arg.Is<IReadOnlyCollection<string>>(r => r.SequenceEqual(new[] { RoleNames.ParishPriest })), _ct)
            .Returns([_priestId]);
        _songLists.GetItemsWithRequirementsAsync(Arg.Any<Guid>(), _ct).Returns([]);
        _songLists.GetSongDefaultRequirementsAsync(Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns([]);
        _songLists.GetSlotDefaultRequirementsAsync(Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns([]);
        _songLists.GetWholeServiceRequirementsAsync(_eventId, _ct).Returns(new Dictionary<Guid, int>());
        _songLists.GetSongInstrumentRequirementsAsync(Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns(new Dictionary<Guid, int>());
    }

    private CreateSongListRequest NewCreateRequest() => new() { EventId = _eventId, Items = [NewItem()] };

    private UpdateSongListItemRequest NewItem() => new() { SongId = _songId, SlotId = _slotId, DisplayOrder = 1 };

    /// <summary>Registers a list as both the row with this id and the latest version of its event.</summary>
    private SongList Existing(SongListStatus status, int version = 1, bool hasItems = true)
    {
        var songList = new SongList
        {
            Id = Guid.NewGuid(), EventId = _eventId, Version = version, Status = status, ProposedBy = _directorId,
        };
        if (hasItems)
        {
            songList.Items.Add(new SongListItem { SongListId = songList.Id, SongId = _songId, SlotId = _slotId });
        }

        _songLists.GetByIdAsync(songList.Id, _ct).Returns(songList);
        _songLists.GetByIdWithDetailsAsync(songList.Id, _ct).Returns(songList);
        _songLists.GetLatestVersionAsync(_eventId, _ct).Returns(songList);
        return songList;
    }

    // ---- Read ----

    [Fact]
    public async Task GetApprovedForEvent_PublishedEvent_ReturnsList_Async()
    {
        var approved = new SongList { Id = Guid.NewGuid(), EventId = _eventId, Status = SongListStatus.Approved };
        _songLists.GetApprovedForEventAsync(_eventId, _ct).Returns(approved);

        var result = await _sut.GetApprovedForEventAsync(_eventId, _ct);

        Assert.Equal(approved.Id, result.Value!.Id);
    }

    [Theory]
    [InlineData(EventStatus.Cancelled)]
    [InlineData(EventStatus.Draft)]
    public async Task GetApprovedForEvent_EventNotPublished_ReturnsNotFound_Async(EventStatus status)
    {
        _event.Status = status;
        _songLists.GetApprovedForEventAsync(_eventId, _ct)
            .Returns(new SongList { Id = Guid.NewGuid(), EventId = _eventId, Status = SongListStatus.Approved });

        var result = await _sut.GetApprovedForEventAsync(_eventId, _ct);

        Assert.Equal(ErrorCodes.SongListNotFound, result.Code);
    }

    [Fact]
    public async Task GetApprovedForEvent_EventMissing_ReturnsNotFound_Async()
    {
        var result = await _sut.GetApprovedForEventAsync(Guid.NewGuid(), _ct);

        Assert.Equal(ErrorCodes.SongListNotFound, result.Code);
    }

    [Fact]
    public async Task GetApprovedForEvent_None_ReturnsNotFound_Async()
    {
        var result = await _sut.GetApprovedForEventAsync(_eventId, _ct);

        Assert.Equal(ErrorCodes.SongListNotFound, result.Code);
    }

    [Fact]
    public async Task GetById_Missing_ReturnsNotFound_Async()
    {
        var result = await _sut.GetByIdAsync(Guid.NewGuid(), includeDraft: true, _ct);

        Assert.Equal(ErrorCodes.SongListNotFound, result.Code);
    }

    [Theory]
    [InlineData(true, true)]
    [InlineData(false, false)]
    public async Task GetById_Draft_OnlyWithIncludeDraft_Async(bool includeDraft, bool found)
    {
        var draft = new SongList { Id = Guid.NewGuid(), EventId = _eventId, Status = SongListStatus.Draft };
        _songLists.GetByIdWithDetailsAsync(draft.Id, _ct).Returns(draft);

        var result = await _sut.GetByIdAsync(draft.Id, includeDraft, _ct);

        Assert.Equal(found, result.IsSuccess);
        if (!found) Assert.Equal(ErrorCodes.SongListNotFound, result.Code);
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public async Task GetVersionsForEvent_ReturnsVersionsWithOrderedItemsAndReviews_Async(bool includeDraft)
    {
        var newer = new SongList
        {
            Id = Guid.NewGuid(), EventId = _eventId, Version = 2,
            Items = [new SongListItem { DisplayOrder = 2 }, new SongListItem { DisplayOrder = 1 }],
            Reviews =
            [
                new SongListReview { ReviewedAt = new DateTime(2026, 10, 2) },
                new SongListReview { ReviewedAt = new DateTime(2026, 10, 1) },
            ],
        };
        var older = new SongList { Id = Guid.NewGuid(), EventId = _eventId, Version = 1 };
        _songLists.GetVersionsWithDetailsAsync(_eventId, includeDraft, _ct).Returns([newer, older]);

        var result = await _sut.GetVersionsForEventAsync(_eventId, includeDraft, _ct);

        var versions = result.Value!;
        Assert.Equal([newer.Id, older.Id], versions.Select(v => v.Id));
        Assert.Equal([1, 2], versions[0].Items.Select(i => i.DisplayOrder));
        Assert.Equal([new DateTime(2026, 10, 1), new DateTime(2026, 10, 2)], versions[0].Reviews.Select(r => r.ReviewedAt));
    }

    [Fact]
    public async Task GetVersionsForEvent_EventMissing_ReturnsNotFound_Async()
    {
        var result = await _sut.GetVersionsForEventAsync(Guid.NewGuid(), includeDraft: true, _ct);

        Assert.Equal(ErrorCodes.SongListNotFound, result.Code);
    }

    [Fact]
    public async Task GetVersionsForEvent_OutOfChoirScope_ReturnsNotFound_Async()
    {
        var scope = ChoirScopeFakes.Unrestricted();
        scope.CanViewEventAsync(_eventId, _ct).Returns(false);
        var mapper = new MapperConfiguration(cfg => cfg.AddProfile<SongListProfile>(), NullLoggerFactory.Instance).CreateMapper();
        var sut = new SongListService(_songLists, _events, _songs, _slots, _users, _notifications, scope, _settings, mapper);

        var result = await sut.GetVersionsForEventAsync(_eventId, includeDraft: true, _ct);

        Assert.Equal(ErrorCodes.SongListNotFound, result.Code);
        await _songLists.DidNotReceive().GetVersionsWithDetailsAsync(Arg.Any<Guid>(), Arg.Any<bool>(), _ct);
    }

    [Fact]
    public async Task GetPending_ReturnsSubmittedListsOfOpenEventsOnly_Async()
    {
        var open = Pending(EventStatus.Published, 3);
        _songLists.GetByStatusAsync(SongListStatus.Submitted, _ct)
            .Returns([Pending(EventStatus.Cancelled, 3), open, Pending(EventStatus.Published, -1)]);

        var result = await _sut.GetPendingAsync(_ct);

        Assert.Equal(open.Id, Assert.Single(result.Value!).Id);

        static SongList Pending(EventStatus status, int daysAhead) => new()
        {
            Id = Guid.NewGuid(), Status = SongListStatus.Submitted,
            LiturgicalEvent = new LiturgicalEvent { Status = status, EventDate = VietnamTime.Today.AddDays(daysAhead) },
        };
    }

    // ---- Create ----

    [Fact]
    public async Task Create_DirectorOfAServingChoirThatDoesNotLead_ReturnsNotLead_AndSavesNothing_Async()
    {
        var scope = ChoirScopeFakes.Unrestricted();
        scope.CheckCanLeadEventAsync(_eventId, Arg.Any<string>(), _ct).Returns(ErrorCodes.ChoirNotLead);
        var sut = new SongListService(
            _songLists, _events, _songs, _slots, _users, _notifications, scope, _settings, Substitute.For<AutoMapper.IMapper>());

        var result = await sut.CreateAsync(NewCreateRequest(), _directorId, _ct);

        Assert.Equal(ErrorCodes.ChoirNotLead, result.Code);
        await _songLists.DidNotReceive().AddAsync(Arg.Any<SongList>(), _ct);
    }

    [Fact]
    public async Task Create_StoresTheLeadChoir_Async()
    {
        var leadChoirId = Guid.NewGuid();
        var scope = ChoirScopeFakes.Unrestricted();
        scope.GetLeadChoirIdAsync(_eventId, _ct).Returns(leadChoirId);
        var sut = new SongListService(
            _songLists, _events, _songs, _slots, _users, _notifications, scope, _settings, Substitute.For<AutoMapper.IMapper>());
        SongList? added = null;
        _songLists.AddAsync(Arg.Do<SongList>(s => added = s), _ct).Returns(Task.CompletedTask);

        await sut.CreateAsync(NewCreateRequest(), _directorId, _ct);

        Assert.Equal(leadChoirId, added!.ChoirId);
    }

    [Fact]
    public async Task Create_FirstVersion_StoresDraftWithItems_Async()
    {
        SongList? added = null;
        _songLists.AddAsync(Arg.Do<SongList>(s => added = s), _ct).Returns(Task.CompletedTask);
        _songLists.GetByIdWithDetailsAsync(Arg.Any<Guid>(), _ct).Returns(_ => added);

        var result = await _sut.CreateAsync(NewCreateRequest(), _directorId, _ct);

        Assert.True(result.IsSuccess);
        Assert.NotNull(added);
        Assert.Equal(1, added.Version);
        Assert.Equal(SongListStatus.Draft, added.Status);
        Assert.Equal(_directorId, added.ProposedBy);
        Assert.Null(added.PreviousVersionId);
        var item = Assert.Single(added.Items);
        Assert.Equal(_songId, item.SongId);
        Assert.Equal(_slotId, item.SlotId);
        // List and items go in one save, so a failure cannot leave an empty draft behind.
        await _songLists.Received(1).SaveChangesAsync(_ct);
        await _songLists.DidNotReceiveWithAnyArgs().AddItemsAsync(default!, default);
    }

    [Theory]
    [InlineData(SongListStatus.Rejected)]
    [InlineData(SongListStatus.NeedsRevision)]
    public async Task Create_AfterRejectedOrNeedsRevision_StoresNextVersionLinkedToPrevious_Async(SongListStatus previousStatus)
    {
        var previous = Existing(previousStatus, version: 2);
        SongList? added = null;
        _songLists.AddAsync(Arg.Do<SongList>(s => added = s), _ct).Returns(Task.CompletedTask);

        var result = await _sut.CreateAsync(NewCreateRequest(), _directorId, _ct);

        Assert.True(result.IsSuccess);
        Assert.Equal(3, added!.Version);
        Assert.Equal(previous.Id, added.PreviousVersionId);
    }

    [Theory]
    [InlineData(SongListStatus.Approved, ErrorCodes.SongListEventHasApprovedVersion)]
    [InlineData(SongListStatus.Draft, ErrorCodes.SongListCannotBeRevised)]
    [InlineData(SongListStatus.Submitted, ErrorCodes.SongListCannotBeRevised)]
    public async Task Create_LatestVersionStillOpenOrApproved_ReturnsCode_Async(SongListStatus latestStatus, string expectedCode)
    {
        Existing(latestStatus);

        var result = await _sut.CreateAsync(NewCreateRequest(), _directorId, _ct);

        Assert.Equal(expectedCode, result.Code);
        await _songLists.DidNotReceiveWithAnyArgs().AddAsync(default!, default);
    }

    [Fact]
    public async Task Create_EventMissing_ReturnsEventNotFound_Async()
    {
        var request = NewCreateRequest();
        request.EventId = Guid.NewGuid();

        var result = await _sut.CreateAsync(request, _directorId, _ct);

        Assert.Equal(ErrorCodes.LiturgicalEventNotFound, result.Code);
    }

    [Theory]
    [InlineData(EventStatus.Cancelled, ErrorCodes.LiturgicalEventCancelled)]
    [InlineData(EventStatus.Draft, ErrorCodes.LiturgicalEventNotPublished)]
    public async Task Create_EventNotPublished_ReturnsCode_Async(EventStatus status, string expectedCode)
    {
        _event.Status = status;

        var result = await _sut.CreateAsync(NewCreateRequest(), _directorId, _ct);

        Assert.Equal(expectedCode, result.Code);
    }

    [Fact]
    public async Task Create_SongMissing_ReturnsSongNotFound_Async()
    {
        var request = NewCreateRequest();
        request.Items[0].SongId = Guid.NewGuid();

        var result = await _sut.CreateAsync(request, _directorId, _ct);

        Assert.Equal(ErrorCodes.SongNotFound, result.Code);
        await _songLists.DidNotReceiveWithAnyArgs().AddAsync(default!, default);
    }

    [Fact]
    public async Task Create_SongInactive_ReturnsSongInactive_Async()
    {
        _songRows[0].IsActive = false;

        var result = await _sut.CreateAsync(NewCreateRequest(), _directorId, _ct);

        Assert.Equal(ErrorCodes.SongInactive, result.Code);
    }

    [Fact]
    public async Task Create_SlotMissing_ReturnsSlotNotFound_Async()
    {
        var request = NewCreateRequest();
        request.Items[0].SlotId = Guid.NewGuid();

        var result = await _sut.CreateAsync(request, _directorId, _ct);

        Assert.Equal(ErrorCodes.SlotNotFound, result.Code);
    }

    [Fact]
    public async Task Create_SlotInactive_ReturnsLookupInactive_Async()
    {
        _slotRows[0].IsActive = false;

        var result = await _sut.CreateAsync(NewCreateRequest(), _directorId, _ct);

        Assert.Equal(ErrorCodes.LookupInactive, result.Code);
    }

    // ---- UpdateItems ----

    [Fact]
    public async Task UpdateItems_Draft_ReplacesItems_Async()
    {
        var songList = Existing(SongListStatus.Draft);
        List<SongListItem> old = [new SongListItem { SongListId = songList.Id }];
        _songLists.GetItemsAsync(songList.Id, _ct).Returns(old);

        var result = await _sut.UpdateItemsAsync(songList.Id, new UpdateSongListItemsRequest { Items = [NewItem()] }, _ct);

        Assert.True(result.IsSuccess);
        await _songLists.Received(1).RemoveItemsAsync(old, _ct);
        Assert.Equal(songList.Id, Assert.Single(_addedItems).SongListId);
        await _songLists.Received(1).SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task UpdateItems_Missing_ReturnsNotFound_Async()
    {
        var result = await _sut.UpdateItemsAsync(Guid.NewGuid(), new UpdateSongListItemsRequest { Items = [NewItem()] }, _ct);

        Assert.Equal(ErrorCodes.SongListNotFound, result.Code);
    }

    [Fact]
    public async Task UpdateItems_OlderVersion_ReturnsNotLatestVersion_Async()
    {
        var older = Existing(SongListStatus.Rejected);
        Existing(SongListStatus.Draft, version: 2);

        var result = await _sut.UpdateItemsAsync(older.Id, new UpdateSongListItemsRequest { Items = [NewItem()] }, _ct);

        Assert.Equal(ErrorCodes.SongListNotLatestVersion, result.Code);
    }

    [Fact]
    public async Task UpdateItems_NotDraft_ReturnsNotEditable_Async()
    {
        var songList = Existing(SongListStatus.Submitted);

        var result = await _sut.UpdateItemsAsync(songList.Id, new UpdateSongListItemsRequest { Items = [NewItem()] }, _ct);

        Assert.Equal(ErrorCodes.SongListNotEditable, result.Code);
        await _songLists.DidNotReceiveWithAnyArgs().RemoveItemsAsync(default!, default);
    }

    // ---- Submit ----

    [Fact]
    public async Task Submit_Draft_MarksSubmitted_AndNotifiesParishPriests_Async()
    {
        var songList = Existing(SongListStatus.Draft, version: 2);

        var result = await _sut.SubmitAsync(songList.Id, _ct);

        Assert.Equal(SongListStatus.Submitted, result.Value!.Status);
        Assert.NotNull(songList.SubmittedAt);
        await _songLists.Received(1).SaveChangesAsync(_ct);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(r => r.Type == NotificationType.SongListSubmitted
                && r.RecipientUserIds.SequenceEqual(new[] { _priestId })
                && r.Content.Contains("phiên bản 2")
                && r.ReferenceType == nameof(SongList) && r.ReferenceId == songList.Id),
            _ct);
    }

    [Fact]
    public async Task Submit_AfterDueDate_MarksTheNoticeUrgent_Async()
    {
        _settings.GetIntAsync(SystemSettingKeys.SongListLeadDays, _ct).Returns(7);
        _event.EventDate = VietnamTime.Today.AddDays(3);
        var songList = Existing(SongListStatus.Draft);

        await _sut.SubmitAsync(songList.Id, _ct);

        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(r => r.Title.Contains("gấp") && r.Content.Contains("còn 3 ngày")), _ct);
    }

    [Fact]
    public async Task Submit_NoActiveParishPriest_StillSubmits_WithoutNotification_Async()
    {
        _users.GetActiveUserIdsByRolesAsync(Arg.Any<IReadOnlyCollection<string>>(), _ct).Returns([]);
        var songList = Existing(SongListStatus.Draft);

        var result = await _sut.SubmitAsync(songList.Id, _ct);

        Assert.True(result.IsSuccess);
        await _notifications.DidNotReceiveWithAnyArgs().SendAsync(default!, default);
    }

    [Theory]
    [InlineData(SongListStatus.Submitted, ErrorCodes.SongListAlreadySubmitted)]
    [InlineData(SongListStatus.Approved, ErrorCodes.SongListNotEditable)]
    [InlineData(SongListStatus.Rejected, ErrorCodes.SongListNotEditable)]
    public async Task Submit_NotDraft_ReturnsCode_Async(SongListStatus status, string expectedCode)
    {
        var songList = Existing(status);

        var result = await _sut.SubmitAsync(songList.Id, _ct);

        Assert.Equal(expectedCode, result.Code);
        await _notifications.DidNotReceiveWithAnyArgs().SendAsync(default!, default);
    }

    [Fact]
    public async Task Submit_NoItems_ReturnsEmpty_Async()
    {
        var songList = Existing(SongListStatus.Draft, hasItems: false);

        var result = await _sut.SubmitAsync(songList.Id, _ct);

        Assert.Equal(ErrorCodes.SongListEmpty, result.Code);
        Assert.Equal(SongListStatus.Draft, songList.Status);
    }

    [Fact]
    public async Task Submit_OlderVersion_ReturnsNotLatestVersion_Async()
    {
        var older = Existing(SongListStatus.Draft);
        Existing(SongListStatus.Draft, version: 2);

        var result = await _sut.SubmitAsync(older.Id, _ct);

        Assert.Equal(ErrorCodes.SongListNotLatestVersion, result.Code);
    }

    // ---- Review ----

    [Theory]
    [InlineData(ReviewDecision.Approve, SongListStatus.Approved, "đã được duyệt")]
    [InlineData(ReviewDecision.Reject, SongListStatus.Rejected, "đã bị từ chối")]
    [InlineData(ReviewDecision.RequestRevision, SongListStatus.NeedsRevision, "cần chỉnh sửa")]
    public async Task Review_Submitted_SetsStatus_StoresReview_AndNotifiesProposer_Async(
        ReviewDecision decision, SongListStatus expectedStatus, string expectedWording)
    {
        var songList = Existing(SongListStatus.Submitted);
        SongListReview? review = null;
        _songLists.AddReviewAsync(Arg.Do<SongListReview>(r => review = r), _ct).Returns(Task.CompletedTask);

        var result = await _sut.ReviewAsync(
            songList.Id, new ReviewSongListRequest { Decision = decision, Notes = "note" }, _priestId, _ct);

        Assert.Equal(expectedStatus, result.Value!.Status);
        Assert.NotNull(songList.DecidedAt);
        Assert.Equal(songList.Id, review!.SongListId);
        Assert.Equal(_priestId, review.ReviewerId);
        Assert.Equal(decision, review.Decision);
        Assert.Equal("note", review.Notes);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(r => r.Type == NotificationType.SongListDecision
                && r.RecipientUserIds.SequenceEqual(new[] { _directorId })
                && r.Content.Contains(expectedWording)
                && r.ReferenceId == songList.Id),
            _ct);
    }

    [Theory]
    [InlineData(SongListStatus.Draft)]
    [InlineData(SongListStatus.Approved)]
    public async Task Review_NotSubmitted_ReturnsNotSubmitted_Async(SongListStatus status)
    {
        var songList = Existing(status);

        var result = await _sut.ReviewAsync(
            songList.Id, new ReviewSongListRequest { Decision = ReviewDecision.Approve }, _priestId, _ct);

        Assert.Equal(ErrorCodes.SongListNotSubmitted, result.Code);
        Assert.Equal(status, songList.Status);
        await _songLists.DidNotReceiveWithAnyArgs().AddReviewAsync(default!, default);
    }

    // ---- Closed event ----

    [Theory]
    [InlineData(true, ErrorCodes.LiturgicalEventCancelled)]
    [InlineData(false, ErrorCodes.LiturgicalEventAlreadyPassed)]
    public async Task EveryWrite_CancelledOrPassedEvent_ReturnsItsCode_AndChangesNothing_Async(bool cancelled, string code)
    {
        if (cancelled) _event.Status = EventStatus.Cancelled;
        else _event.EventDate = VietnamTime.Today.AddDays(-1);
        var draft = Existing(SongListStatus.Draft);

        var create = await _sut.CreateAsync(NewCreateRequest(), _directorId, _ct);
        var update = await _sut.UpdateItemsAsync(draft.Id, new UpdateSongListItemsRequest(), _ct);
        var submit = await _sut.SubmitAsync(draft.Id, _ct);
        var submitted = Existing(SongListStatus.Submitted);
        var review = await _sut.ReviewAsync(
            submitted.Id, new ReviewSongListRequest { Decision = ReviewDecision.Approve }, _priestId, _ct);

        Assert.Equal([code, code, code, code], new[] { create.Code, update.Code, submit.Code, review.Code });
        Assert.Equal((SongListStatus.Draft, SongListStatus.Submitted), (draft.Status, submitted.Status));
        await _songLists.DidNotReceiveWithAnyArgs().SaveChangesAsync(default);
    }

    [Fact]
    public async Task Review_Missing_ReturnsNotFound_Async()
    {
        var result = await _sut.ReviewAsync(
            Guid.NewGuid(), new ReviewSongListRequest { Decision = ReviewDecision.Approve }, _priestId, _ct);

        Assert.Equal(ErrorCodes.SongListNotFound, result.Code);
    }

    // ---- Pre-filled personnel requirements ----

    private readonly Guid _solo = Guid.NewGuid(), _psalmist = Guid.NewGuid(), _organ = Guid.NewGuid();

    [Fact]
    public async Task Create_NewSong_GetsLibraryAndSlotDefaults_LargerCountWins_SkipsWholeServiceSkills_Async()
    {
        SongList? added = null;
        _songLists.AddAsync(Arg.Do<SongList>(s => added = s), _ct).Returns(Task.CompletedTask);
        _songLists.GetByIdWithDetailsAsync(Arg.Any<Guid>(), _ct).Returns(_ => added);
        _songLists.GetSongDefaultRequirementsAsync(Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns([(_songId, _solo, 1), (_songId, _organ, 1)]);
        _songLists.GetSlotDefaultRequirementsAsync(Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns([(_slotId, _psalmist, 1), (_slotId, _solo, 2)]);
        _songLists.GetWholeServiceRequirementsAsync(_eventId, _ct).Returns(new Dictionary<Guid, int> { [_organ] = 1, [_solo] = 1 });

        await _sut.CreateAsync(NewCreateRequest(), _directorId, _ct);

        var item = Assert.Single(added!.Items);
        Assert.Equal(
            [(_psalmist, 1), (_solo, 2)],
            item.PersonnelRequirements.Select(x => (x.SkillId, x.RequiredCount)).OrderBy(x => x.Item2).ToList());
        Assert.All(item.PersonnelRequirements, x => Assert.Equal(item.Id, x.SongListItemId));
    }

    [Fact]
    public async Task UpdateItems_SameSongInSameSlot_KeepsWhatTheDirectorLeft_EvenNothing_Async()
    {
        var songList = Existing(SongListStatus.Draft);
        var earlier = new SongListItem { SongId = _songId, SlotId = _slotId };
        earlier.PersonnelRequirements.Add(new SongPersonnelRequirement { SkillId = _solo, RequiredCount = 3 });
        var removedAll = new SongListItem { SongId = Guid.NewGuid(), SlotId = _slotId };
        _songLists.GetItemsWithRequirementsAsync(songList.Id, _ct).Returns([earlier, removedAll]);
        _songLists.GetItemsAsync(songList.Id, _ct).Returns([]);
        _songRows.Add(new Song { Id = removedAll.SongId, IsActive = true });
        _songLists.GetSlotDefaultRequirementsAsync(Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns([(_slotId, _psalmist, 1)]);

        await _sut.UpdateItemsAsync(songList.Id, new UpdateSongListItemsRequest
        {
            Items = [NewItem(), new() { SongId = removedAll.SongId, SlotId = _slotId, DisplayOrder = 2 }],
        }, _ct);

        Assert.Equal([(_solo, 3)], _addedItems.Single(x => x.SongId == _songId).PersonnelRequirements.Select(x => (x.SkillId, x.RequiredCount)));
        Assert.Empty(_addedItems.Single(x => x.SongId == removedAll.SongId).PersonnelRequirements);
        await _songLists.DidNotReceive().GetSlotDefaultRequirementsAsync(Arg.Any<IReadOnlyCollection<Guid>>(), _ct);
    }

    [Fact]
    public async Task Create_SongsNeedInstruments_AddsMissingWholeServiceRequirements_Async()
    {
        var guitar = Guid.NewGuid();
        List<EventPersonnelRequirement> addedRequirements = [];
        _songLists.AddWholeServiceRequirementsAsync(Arg.Do<IEnumerable<EventPersonnelRequirement>>(x => addedRequirements.AddRange(x)), _ct)
            .Returns(Task.CompletedTask);
        _songLists.GetSongInstrumentRequirementsAsync(Arg.Any<IReadOnlyCollection<Guid>>(), _ct)
            .Returns(new Dictionary<Guid, int> { [_organ] = 1, [guitar] = 2 });

        await _sut.CreateAsync(NewCreateRequest(), _directorId, _ct);

        var requirement = Assert.Single(addedRequirements.Where(x => x.SkillId == guitar));
        Assert.Equal((_eventId, 2), (requirement.EventId, requirement.RequiredCount));
        Assert.Contains(addedRequirements, x => x.SkillId == _organ);
    }

    [Fact]
    public async Task Create_InstrumentAlreadyRequiredForWholeService_KeepsDirectorCount_Async()
    {
        _songLists.GetWholeServiceRequirementsAsync(_eventId, _ct).Returns(new Dictionary<Guid, int> { [_organ] = 1 });
        _songLists.GetSongInstrumentRequirementsAsync(Arg.Any<IReadOnlyCollection<Guid>>(), _ct)
            .Returns(new Dictionary<Guid, int> { [_organ] = 3 });

        await _sut.CreateAsync(NewCreateRequest(), _directorId, _ct);

        await _songLists.DidNotReceive().AddWholeServiceRequirementsAsync(Arg.Any<IEnumerable<EventPersonnelRequirement>>(), _ct);
    }
}
