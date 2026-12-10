using AutoMapper;
using Harmonia.Application.Common.Models;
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

public class LiturgicalEventServiceTests
{
    private readonly ILiturgicalEventRepository _repository = Substitute.For<ILiturgicalEventRepository>();
    private readonly IUserRepository _users = Substitute.For<IUserRepository>();
    private readonly INotificationService _notifications = Substitute.For<INotificationService>();
    private readonly ILookupService _lookups = Substitute.For<ILookupService>();
    private readonly ISystemSettingService _settings = Substitute.For<ISystemSettingService>();
    private readonly IGenericRepository<Choir> _choirs = Substitute.For<IGenericRepository<Choir>>();
    private readonly IChoirScopeService _scope = ChoirScopeFakes.Unrestricted();
    private readonly IRosterService _roster = Substitute.For<IRosterService>();
    private readonly IEventParticipationRepository _participations = Substitute.For<IEventParticipationRepository>();
    private readonly IServiceRosterRepository _rosters = Substitute.For<IServiceRosterRepository>();
    private readonly IRehearsalRepository _rehearsals = Substitute.For<IRehearsalRepository>();
    private readonly IPracticeAssignmentRepository _assignments = Substitute.For<IPracticeAssignmentRepository>();
    private readonly Choir _choir = new() { Id = Guid.NewGuid(), Name = "Cecilia", IsActive = true };
    private readonly LiturgicalEventService _sut;
    private readonly CancellationToken _ct = TestContext.Current.CancellationToken;

    private readonly LiturgicalEvent _event = new()
    {
        Id = Guid.NewGuid(),
        EventDate = VietnamTime.Today.AddDays(3),
        Time = new TimeOnly(8, 0),
        LocationId = Guid.NewGuid(),
        Location = new WorshipLocation { Name = "Main church" },
        MassTypeId = Guid.NewGuid(),
        Status = EventStatus.Published,
    };

    public LiturgicalEventServiceTests()
    {
        var mapper = new MapperConfiguration(cfg => cfg.AddProfile<LiturgicalEventProfile>(), NullLoggerFactory.Instance)
            .CreateMapper();
        _sut = new LiturgicalEventService(
            _repository, _users, _choirs, _notifications, _lookups, _scope, _settings, Substitute.For<ICurrentUserService>(),
            _roster, _participations, _rosters, _rehearsals, _assignments, mapper);
        _lookups.CheckEventCatalogsAsync(default, default, default, default, default, default, default, default, default)
            .ReturnsForAnyArgs(Result.Success());
        _choirs.ListAsync(default!, default).ReturnsForAnyArgs([_choir]);
        // A reload after CreateAsync returns the event just added, as the tracked context would.
        _repository.GetWithCatalogsAsync(Arg.Any<Guid>(), _ct).Returns(call => _repository.ReceivedCalls()
            .Where(c => c.GetMethodInfo().Name == nameof(ILiturgicalEventRepository.AddAsync))
            .Select(c => (LiturgicalEvent)c.GetArguments()[0]!)
            .LastOrDefault(x => x.Id == call.Arg<Guid>()));
        _repository.GetWithCatalogsAsync(_event.Id, _ct).Returns(_event);
        _participations.GetRespondedForUpdateAsync(Arg.Any<Guid>(), _ct).Returns([]);
        _rehearsals.ListAsync(default!, default).ReturnsForAnyArgs([]);
        _assignments.ListAsync(default!, default).ReturnsForAnyArgs([]);
    }

    [Fact]
    public async Task Search_SetsSongListDueDateFromLeadDaysSetting_Async()
    {
        _settings.GetIntAsync(SystemSettingKeys.SongListLeadDays, _ct).Returns(7);
        _repository.SearchAsync(Arg.Any<SearchLiturgicalEventsRequest>(), true, null, Arg.Any<Guid?>(), _ct)
            .Returns(new PagedList<LiturgicalEvent>([_event], 1, 20, 1));

        var result = await _sut.SearchAsync(new SearchLiturgicalEventsRequest(), includeDrafts: true, _ct);

        Assert.Equal(_event.EventDate.AddDays(-7), Assert.Single(result.Value!.Items).SongListDueDate);
    }

    [Theory]
    [InlineData(null, true)]
    [InlineData(SongListStatus.Submitted, true)]
    [InlineData(SongListStatus.Approved, false)]
    public async Task Search_PastSongListDueDate_FlagsOverdueUntilApproved_Async(SongListStatus? latest, bool expected)
    {
        // The event is 3 days away and lists are due 7 days before, so the due date has passed.
        _settings.GetIntAsync(SystemSettingKeys.SongListLeadDays, _ct).Returns(7);
        _event.SongLists = latest is { } status ? [new SongList { Id = Guid.NewGuid(), Version = 1, Status = status }] : [];
        _repository.SearchAsync(Arg.Any<SearchLiturgicalEventsRequest>(), true, null, Arg.Any<Guid?>(), _ct)
            .Returns(new PagedList<LiturgicalEvent>([_event], 1, 20, 1));

        var result = await _sut.SearchAsync(new SearchLiturgicalEventsRequest(), includeDrafts: true, _ct);

        var item = Assert.Single(result.Value!.Items);
        Assert.Equal((latest, expected), (item.LatestSongListStatus, item.IsSongListOverdue));
    }

    private UpdateLiturgicalEventRequest UpdateRequest(Guid? locationId = null) => new()
    {
        EventDate = _event.EventDate.AddDays(1),
        Time = new TimeOnly(9, 30),
        LocationId = locationId ?? _event.LocationId,
        MassTypeId = _event.MassTypeId,
        Title = "Updated",
    };

    [Fact]
    public async Task Update_PublishedEvent_ChangesFieldsAndChecksSlotExcludingItself_Async()
    {
        var request = UpdateRequest();

        var result = await _sut.UpdateAsync(_event.Id, request, _ct);

        Assert.True(result.IsSuccess);
        Assert.Equal(request.EventDate, _event.EventDate);
        Assert.Equal("Updated", result.Value!.Title);
        Assert.Equal(EventStatus.Published, _event.Status);
        await _repository.Received(1).ExistsBySlotAsync(request.EventDate, request.Time, request.LocationId, _event.Id, _ct);
        await _repository.Received(1).SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Update_MovedEarlierBeforeARehearsalEnds_ReturnsRehearsalAfterEvent_Async()
    {
        var request = UpdateRequest();
        request.EventDate = _event.EventDate.AddDays(-1);
        var newStartUtc = VietnamTime.ToUtc(request.EventDate.ToDateTime(request.Time));
        _rehearsals.HasEndingAfterAsync(_event.Id, newStartUtc, _ct).Returns(true);

        var result = await _sut.UpdateAsync(_event.Id, request, _ct);

        Assert.Equal(ErrorCodes.RehearsalAfterEvent, result.Code);
        await _repository.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Update_MovedLater_DoesNotCheckRehearsals_Async()
    {
        _rehearsals.HasEndingAfterAsync(default, default, default).ReturnsForAnyArgs(true);

        var result = await _sut.UpdateAsync(_event.Id, UpdateRequest(), _ct);

        Assert.True(result.IsSuccess);
        await _rehearsals.DidNotReceiveWithAnyArgs().HasEndingAfterAsync(default, default, default);
    }

    [Fact]
    public async Task Update_PublishedEventMovedToAnotherDate_ResetsAnswers_ReopensRoster_AndNotifies_Async()
    {
        var confirmed = new EventParticipation { Id = Guid.NewGuid(), Status = ParticipationStatus.Confirmed, RespondedAt = DateTime.UtcNow };
        _participations.GetRespondedForUpdateAsync(_event.Id, _ct).Returns([confirmed]);
        var roster = new ServiceRoster
        {
            Id = Guid.NewGuid(), Status = RosterStatus.Finalized, FinalizedAt = DateTime.UtcNow, WholeServiceFinalizedAt = DateTime.UtcNow,
        };
        _rosters.GetEventWithRosterAsync(_event.Id, _ct).Returns(new LiturgicalEvent { Id = _event.Id, ServiceRoster = roster });

        var result = await _sut.UpdateAsync(_event.Id, UpdateRequest(), _ct);

        Assert.True(result.IsSuccess);
        Assert.Equal((ParticipationStatus.Invited, null), (confirmed.Status, confirmed.RespondedAt));
        Assert.Equal((RosterStatus.Draft, null, null), (roster.Status, roster.FinalizedAt, roster.WholeServiceFinalizedAt));
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(r => r.Type == NotificationType.EventRescheduled), _ct);
    }

    [Fact]
    public async Task Update_PublishedEventMovedToAnotherTimeSameDay_KeepsAnswers_AndNotifies_Async()
    {
        var request = UpdateRequest();
        request.EventDate = _event.EventDate;

        var result = await _sut.UpdateAsync(_event.Id, request, _ct);

        Assert.True(result.IsSuccess);
        await _participations.DidNotReceive().GetRespondedForUpdateAsync(Arg.Any<Guid>(), Arg.Any<CancellationToken>());
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(r => r.Type == NotificationType.EventRescheduled), _ct);
    }

    [Fact]
    public async Task Update_PublishedEventMovedOntoAssignedMembersOtherEvent_ReturnsTimeConflict_AndSavesNothing_Async()
    {
        var request = UpdateRequest();
        _roster.HasAssignedMemberTimeConflictAsync(_event.Id, request.EventDate, request.Time, request.LocationId, _ct).Returns(true);

        var result = await _sut.UpdateAsync(_event.Id, request, _ct);

        Assert.Equal(ErrorCodes.RosterMemberTimeConflict, result.Code);
        await _repository.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Update_DraftEventMoved_SendsNothing_Async()
    {
        _event.Status = EventStatus.Draft;

        var result = await _sut.UpdateAsync(_event.Id, UpdateRequest(), _ct);

        Assert.True(result.IsSuccess);
        await _roster.DidNotReceiveWithAnyArgs().HasAssignedMemberTimeConflictAsync(default, default, default, default, default);
        await _notifications.DidNotReceiveWithAnyArgs().SendAsync(default!, default);
    }

    [Fact]
    public async Task Create_CatalogCheckFails_ReturnsItsCode_AndAddsNothing_Async()
    {
        var request = new CreateLiturgicalEventRequest
        {
            EventDate = _event.EventDate, Time = _event.Time, LocationId = Guid.NewGuid(), MassTypeId = Guid.NewGuid(),
            LiturgicalSeasonId = Guid.NewGuid(), CeremonyTypeId = Guid.NewGuid(), CategoryId = Guid.NewGuid(),
            ChoirIds = [_choir.Id], LeadChoirId = _choir.Id,
        };
        _lookups.CheckEventCatalogsAsync(
                request.EventDate, request.Time, request.LiturgicalSeasonId, request.MassTypeId, request.CeremonyTypeId,
                request.CategoryId, request.LocationId, null, _ct)
            .Returns(Result.Failure(ErrorCodes.LookupInactive));

        var result = await _sut.CreateAsync(request, _ct);

        Assert.Equal(ErrorCodes.LookupInactive, result.Code);
        await _repository.DidNotReceiveWithAnyArgs().AddAsync(default!, default);
    }

    [Fact]
    public async Task Create_NoSeasonPicked_UsesSeasonCoveringTheDate_Async()
    {
        var advent = Guid.NewGuid();
        var request = new CreateLiturgicalEventRequest
        {
            EventDate = _event.EventDate, Time = _event.Time, LocationId = Guid.NewGuid(), MassTypeId = Guid.NewGuid(),
            ChoirIds = [_choir.Id], LeadChoirId = _choir.Id,
        };
        _lookups.FindLiturgicalSeasonIdAsync(request.EventDate, request.Time, _ct).Returns(advent);

        var result = await _sut.CreateAsync(request, _ct);

        Assert.Equal(advent, result.Value!.LiturgicalSeasonId);
        await _lookups.Received(1).CheckEventCatalogsAsync(
            request.EventDate, request.Time, advent, request.MassTypeId, null, null, request.LocationId, null, _ct);
    }

    private CreateLiturgicalEventRequest CreateRequestWithChoirs(params Guid[] choirIds) => new()
    {
        EventDate = _event.EventDate, Time = _event.Time, LocationId = Guid.NewGuid(), MassTypeId = Guid.NewGuid(),
        ChoirIds = [.. choirIds], LeadChoirId = choirIds[0],
    };

    [Fact]
    public async Task Create_SavesServingChoirsAndMarksTheLead_Async()
    {
        var second = new Choir { Id = Guid.NewGuid(), Name = "Second", IsActive = true };
        _choirs.ListAsync(default!, default).ReturnsForAnyArgs([_choir, second]);
        LiturgicalEvent? added = null;
        await _repository.AddAsync(Arg.Do<LiturgicalEvent>(x => added = x), _ct);

        var result = await _sut.CreateAsync(CreateRequestWithChoirs(second.Id, _choir.Id), _ct);

        Assert.True(result.IsSuccess);
        Assert.Equal(2, added!.EventChoirs.Count);
        Assert.All(added.EventChoirs, x => Assert.Equal(added.Id, x.EventId));
        Assert.Equal(second.Id, Assert.Single(added.EventChoirs, x => x.IsLead).ChoirId);
    }

    [Fact]
    public async Task Create_IsPublished_SavesPublished_AndNotifies_Async()
    {
        var request = CreateRequestWithChoirs(_choir.Id);
        request.IsPublished = true;
        request.LiturgicalSeasonId = Guid.NewGuid();

        var result = await _sut.CreateAsync(request, _ct);

        Assert.Equal(EventStatus.Published, result.Value!.Status);
        await _repository.Received(1).AddAsync(
            Arg.Is<LiturgicalEvent>(x => x.Status == EventStatus.Published && x.PublishedAt != null), _ct);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.Type == NotificationType.EventPublished), _ct);
    }

    [Fact]
    public async Task Create_IsPublishedWithoutMassOrCeremonyType_ReturnsTypeRequired_AndAddsNothing_Async()
    {
        var request = CreateRequestWithChoirs(_choir.Id);
        request.IsPublished = true;
        request.LiturgicalSeasonId = Guid.NewGuid();
        request.MassTypeId = null;

        Assert.Equal(ErrorCodes.LiturgicalEventTypeRequired, (await _sut.CreateAsync(request, _ct)).Code);
        await _repository.DidNotReceiveWithAnyArgs().AddAsync(default!, default);
        await _notifications.DidNotReceiveWithAnyArgs().SendAsync(default!, default);
    }

    [Fact]
    public async Task Create_UnknownChoir_ReturnsChoirNotFound_AndAddsNothing_Async()
    {
        var result = await _sut.CreateAsync(CreateRequestWithChoirs(_choir.Id, Guid.NewGuid()), _ct);

        Assert.Equal(ErrorCodes.ChoirNotFound, result.Code);
        await _repository.DidNotReceiveWithAnyArgs().AddAsync(default!, default);
    }

    [Fact]
    public async Task Create_InactiveChoir_ReturnsChoirInactive_AndAddsNothing_Async()
    {
        _choir.IsActive = false;

        var result = await _sut.CreateAsync(CreateRequestWithChoirs(_choir.Id), _ct);

        Assert.Equal(ErrorCodes.ChoirInactive, result.Code);
        await _repository.DidNotReceiveWithAnyArgs().AddAsync(default!, default);
    }

    [Fact]
    public async Task Update_CatalogCheckFails_ReturnsItsCode_AndIsGivenTheCurrentEvent_Async()
    {
        var request = UpdateRequest();
        _lookups.CheckEventCatalogsAsync(
                request.EventDate, request.Time, request.LiturgicalSeasonId, request.MassTypeId, request.CeremonyTypeId,
                request.CategoryId, request.LocationId, _event, _ct)
            .Returns(Result.Failure(ErrorCodes.LiturgicalEventDateOutsideLiturgicalSeason));

        var result = await _sut.UpdateAsync(_event.Id, request, _ct);

        Assert.Equal(ErrorCodes.LiturgicalEventDateOutsideLiturgicalSeason, result.Code);
        await _repository.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Update_SlotTakenByAnotherEvent_ReturnsSlotTaken_Async()
    {
        _repository.ExistsBySlotAsync(Arg.Any<DateOnly>(), Arg.Any<TimeOnly>(), Arg.Any<Guid>(), _event.Id, _ct).Returns(true);

        var result = await _sut.UpdateAsync(_event.Id, UpdateRequest(), _ct);

        Assert.Equal(ErrorCodes.LiturgicalEventSlotTaken, result.Code);
        await _repository.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Update_CancelledEvent_ReturnsEventCancelled_Async()
    {
        _event.Status = EventStatus.Cancelled;

        Assert.Equal(ErrorCodes.LiturgicalEventCancelled, (await _sut.UpdateAsync(_event.Id, UpdateRequest(), _ct)).Code);
    }

    [Fact]
    public async Task Update_MissingEvent_ReturnsEventNotFound_Async()
    {
        Assert.Equal(ErrorCodes.LiturgicalEventNotFound, (await _sut.UpdateAsync(Guid.NewGuid(), UpdateRequest(), _ct)).Code);
    }

    [Fact]
    public async Task Cancel_PublishedEvent_CancelsAndNotifiesDirectorsAndMembers_Async()
    {
        var recipients = new List<Guid> { Guid.NewGuid() };
        _users.GetActiveUserIdsByRolesAsync(Arg.Any<IReadOnlyCollection<string>>(), _ct).Returns(recipients);

        var result = await _sut.CancelAsync(_event.Id, new CancelLiturgicalEventRequest(), _ct);

        Assert.Equal(EventStatus.Cancelled, result.Value!.Status);
        await _repository.Received(1).SaveChangesAsync(_ct);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.Type == NotificationType.EventCancelled
                && x.ReferenceId == _event.Id && x.RecipientUserIds == recipients),
            _ct);
    }

    [Fact]
    public async Task Cancel_WithReason_StoresItAndPutsItInTheNotice_Async()
    {
        var result = await _sut.CancelAsync(_event.Id, new CancelLiturgicalEventRequest { Reason = "  Mưa bão  " }, _ct);

        Assert.Equal("Mưa bão", result.Value!.CancelReason);
        Assert.NotNull(result.Value.CancelledAt);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.Content.EndsWith(" Lý do: Mưa bão")), _ct);
    }

    [Fact]
    public async Task GetById_DirectorOfAServingChoir_ReadsACancelledEvent_Async()
    {
        _event.Status = EventStatus.Cancelled;
        _scope.GetDirectedChoirIdsAsync(_ct).Returns([_choir.Id]);
        _scope.CanViewEventAsync(_event.Id, _ct).Returns(true);

        var result = await _sut.GetByIdAsync(_event.Id, _ct);

        Assert.Equal(EventStatus.Cancelled, result.Value!.Status);
    }

    [Fact]
    public async Task GetById_CarriesCatalogNames_EvenOfEntriesSwitchedOff_Async()
    {
        _scope.GetDirectedChoirIdsAsync(_ct).Returns((IReadOnlyCollection<Guid>?)null);
        _event.LiturgicalSeason = new LiturgicalSeason { Name = "Mùa Vọng", IsActive = false };
        _event.MassType = new MassType { Name = "Lễ Giỗ", IsActive = false };
        _event.CeremonyType = new CeremonyType { Name = "An táng" };
        _event.Category = new EventCategory { Name = "Nghi thức" };

        var result = await _sut.GetByIdAsync(_event.Id, _ct);

        Assert.Equal(
            ("Mùa Vọng", "Lễ Giỗ", "An táng", "Nghi thức"),
            (result.Value!.LiturgicalSeasonName, result.Value.MassTypeName, result.Value.CeremonyTypeName, result.Value.CategoryName));
    }

    [Theory]
    [InlineData(EventStatus.Draft, true)]
    [InlineData(EventStatus.Published, false)]
    public async Task GetById_DirectorOnADraftOrAnotherChoirsEvent_ReturnsNotFound_Async(EventStatus status, bool canView)
    {
        _event.Status = status;
        _scope.GetDirectedChoirIdsAsync(_ct).Returns([_choir.Id]);
        _scope.CanViewEventAsync(_event.Id, _ct).Returns(canView);

        Assert.Equal(ErrorCodes.LiturgicalEventNotFound, (await _sut.GetByIdAsync(_event.Id, _ct)).Code);
    }

    [Fact]
    public async Task Cancel_EventWithChoirs_NotifiesOnlyTheirPeople_Async()
    {
        var choirPeople = new List<Guid> { Guid.NewGuid() };
        _users.GetActiveUserIdsOfEventChoirsAsync(_event.Id, _ct).Returns(choirPeople);

        await _sut.CancelAsync(_event.Id, new CancelLiturgicalEventRequest(), _ct);

        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.RecipientUserIds == choirPeople), _ct);
        await _users.DidNotReceiveWithAnyArgs().GetActiveUserIdsByRolesAsync(default!, default);
    }

    [Fact]
    public async Task Cancel_DraftEvent_CancelsWithoutNotification_Async()
    {
        _event.Status = EventStatus.Draft;

        var result = await _sut.CancelAsync(_event.Id, new CancelLiturgicalEventRequest(), _ct);

        Assert.Equal(EventStatus.Cancelled, result.Value!.Status);
        await _notifications.DidNotReceiveWithAnyArgs().SendAsync(default!, default);
    }

    [Fact]
    public async Task Cancel_AlreadyCancelled_ReturnsEventCancelled_Async()
    {
        _event.Status = EventStatus.Cancelled;

        Assert.Equal(ErrorCodes.LiturgicalEventCancelled, (await _sut.CancelAsync(_event.Id, new CancelLiturgicalEventRequest(), _ct)).Code);
    }

    [Fact]
    public async Task Cancel_PastEvent_ReturnsEventAlreadyPassed_Async()
    {
        _event.EventDate = VietnamTime.Today.AddDays(-1);

        Assert.Equal(ErrorCodes.LiturgicalEventAlreadyPassed, (await _sut.CancelAsync(_event.Id, new CancelLiturgicalEventRequest(), _ct)).Code);
        await _repository.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Cancel_EventStartedEarlierToday_ReturnsEventAlreadyPassed_Async()
    {
        var started = VietnamTime.Now.AddMinutes(-1);
        _event.EventDate = DateOnly.FromDateTime(started);
        _event.Time = TimeOnly.FromDateTime(started);

        Assert.Equal(ErrorCodes.LiturgicalEventAlreadyPassed, (await _sut.CancelAsync(_event.Id, new CancelLiturgicalEventRequest(), _ct)).Code);
        await _repository.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Cancel_RemovesUpcomingRehearsalsAndUnansweredAssignments_Async()
    {
        var rehearsal = new Rehearsal { Id = Guid.NewGuid(), EventId = _event.Id };
        var assignment = new PracticeAssignment { Id = Guid.NewGuid(), EventId = _event.Id };
        _rehearsals.ListAsync(default!, default).ReturnsForAnyArgs([rehearsal]);
        _assignments.ListAsync(default!, default).ReturnsForAnyArgs([assignment]);

        var result = await _sut.CancelAsync(_event.Id, new CancelLiturgicalEventRequest(), _ct);

        Assert.True(result.IsSuccess);
        _rehearsals.Received(1).Remove(rehearsal);
        _assignments.Received(1).Remove(assignment);
        await _repository.Received(1).SaveChangesAsync(_ct);
    }

    private void DraftReadyToPublish()
    {
        _event.Status = EventStatus.Draft;
        _event.LiturgicalSeasonId = Guid.NewGuid();
        _scope.GetLeadChoirIdAsync(_event.Id, _ct).Returns(_choir.Id);
    }

    [Fact]
    public async Task Publish_WithoutLeadChoir_ReturnsChoirRequired_AndStaysDraft_Async()
    {
        DraftReadyToPublish();
        _scope.GetLeadChoirIdAsync(_event.Id, _ct).Returns((Guid?)null);

        Assert.Equal(ErrorCodes.LiturgicalEventChoirRequired, (await _sut.PublishAsync(_event.Id, _ct)).Code);
        Assert.Equal(EventStatus.Draft, _event.Status);
        await _repository.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Publish_CompleteDraft_ChecksCatalogsAsNewAndSlot_ThenPublishes_Async()
    {
        DraftReadyToPublish();

        var result = await _sut.PublishAsync(_event.Id, _ct);

        Assert.Equal(EventStatus.Published, result.Value!.Status);
        Assert.Equal("Main church", result.Value.LocationName);
        // current = null: a catalog switched off since the last save no longer passes.
        await _lookups.Received(1).CheckEventCatalogsAsync(
            _event.EventDate, _event.Time, _event.LiturgicalSeasonId, _event.MassTypeId, _event.CeremonyTypeId,
            _event.CategoryId, _event.LocationId, null, _ct);
        await _repository.Received(1).ExistsBySlotAsync(_event.EventDate, _event.Time, _event.LocationId, _event.Id, _ct);
    }

    [Fact]
    public async Task Publish_ServingChoirSwitchedOff_ReturnsChoirInactive_AndStaysDraft_Async()
    {
        DraftReadyToPublish();
        var serving = new Choir { Id = Guid.NewGuid(), Name = "Gioan", IsActive = false };
        _choirs.ListAsync(default!, default).ReturnsForAnyArgs([_choir, serving]);

        Assert.Equal(ErrorCodes.ChoirInactive, (await _sut.PublishAsync(_event.Id, _ct)).Code);
        Assert.Equal(EventStatus.Draft, _event.Status);
        await _repository.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Publish_NotifiesEachChoirDirectorOfTheirRole_Async()
    {
        DraftReadyToPublish();
        _choir.DirectorId = Guid.NewGuid();
        var serving = new Choir { Id = Guid.NewGuid(), Name = "Gioan", IsActive = true, DirectorId = Guid.NewGuid() };
        _choirs.ListAsync(default!, default).ReturnsForAnyArgs([_choir, serving]);

        await _sut.PublishAsync(_event.Id, _ct);

        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.Type == NotificationType.EventChoirChanged
                && x.Title == "Ca đoàn được giao phụ trách sự kiện" && x.RecipientUserIds.Single() == _choir.DirectorId),
            _ct);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.Type == NotificationType.EventChoirChanged
                && x.Title == "Ca đoàn được giao phục vụ sự kiện" && x.RecipientUserIds.Single() == serving.DirectorId),
            _ct);
    }

    [Fact]
    public async Task Publish_WithoutSeason_ReturnsSeasonRequired_AndStaysDraft_Async()
    {
        DraftReadyToPublish();
        _event.LiturgicalSeasonId = null;

        Assert.Equal(ErrorCodes.LiturgicalEventSeasonRequired, (await _sut.PublishAsync(_event.Id, _ct)).Code);
        Assert.Equal(EventStatus.Draft, _event.Status);
        await _repository.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Publish_WithoutSeason_TakesTheSeasonOfItsDay_ThenPublishes_Async()
    {
        DraftReadyToPublish();
        _event.LiturgicalSeasonId = null;
        var advent = Guid.NewGuid();
        _lookups.FindLiturgicalSeasonIdAsync(_event.EventDate, _event.Time, _ct).Returns(advent);

        Assert.True((await _sut.PublishAsync(_event.Id, _ct)).IsSuccess);
        Assert.Equal(advent, _event.LiturgicalSeasonId);
        Assert.Equal(EventStatus.Published, _event.Status);
    }

    [Fact]
    public async Task Publish_WithoutMassOrCeremonyType_ReturnsTypeRequired_Async()
    {
        DraftReadyToPublish();
        _event.MassTypeId = null;

        Assert.Equal(ErrorCodes.LiturgicalEventTypeRequired, (await _sut.PublishAsync(_event.Id, _ct)).Code);
    }

    [Fact]
    public async Task Publish_PastDraft_ReturnsAlreadyPassed_Async()
    {
        DraftReadyToPublish();
        _event.EventDate = VietnamTime.Today.AddDays(-1);

        Assert.Equal(ErrorCodes.LiturgicalEventAlreadyPassed, (await _sut.PublishAsync(_event.Id, _ct)).Code);
    }

    [Fact]
    public async Task Publish_DraftWhoseTimeHasPassed_ReturnsAlreadyPassed_Async()
    {
        DraftReadyToPublish();
        var past = VietnamTime.Now.AddMinutes(-1);
        (_event.EventDate, _event.Time) = (DateOnly.FromDateTime(past), TimeOnly.FromDateTime(past));

        Assert.Equal(ErrorCodes.LiturgicalEventAlreadyPassed, (await _sut.PublishAsync(_event.Id, _ct)).Code);
    }

    [Fact]
    public async Task Create_DraftWhoseTimeHasPassed_ReturnsAlreadyPassed_AndAddsNothing_Async()
    {
        var past = VietnamTime.Now.AddMinutes(-1);
        var request = new CreateLiturgicalEventRequest
        {
            EventDate = DateOnly.FromDateTime(past), Time = TimeOnly.FromDateTime(past), LocationId = Guid.NewGuid(),
            MassTypeId = Guid.NewGuid(), ChoirIds = [_choir.Id], LeadChoirId = _choir.Id,
        };

        Assert.Equal(ErrorCodes.LiturgicalEventAlreadyPassed, (await _sut.CreateAsync(request, _ct)).Code);
        await _repository.DidNotReceiveWithAnyArgs().AddAsync(default!, default);
    }

    [Fact]
    public async Task Update_DraftMovedToPastTime_ReturnsAlreadyPassed_AndSavesNothing_Async()
    {
        _event.Status = EventStatus.Draft;
        var request = UpdateRequest();
        request.EventDate = VietnamTime.Today.AddDays(-1);

        Assert.Equal(ErrorCodes.LiturgicalEventAlreadyPassed, (await _sut.UpdateAsync(_event.Id, request, _ct)).Code);
        await _repository.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Publish_InactiveCatalog_ReturnsItsCode_Async()
    {
        DraftReadyToPublish();
        _lookups.CheckEventCatalogsAsync(default, default, default, default, default, default, default, default, default)
            .ReturnsForAnyArgs(Result.Failure(ErrorCodes.LookupInactive));

        Assert.Equal(ErrorCodes.LookupInactive, (await _sut.PublishAsync(_event.Id, _ct)).Code);
        Assert.Equal(EventStatus.Draft, _event.Status);
    }

    [Fact]
    public async Task Publish_SlotTaken_ReturnsSlotTaken_Async()
    {
        DraftReadyToPublish();
        _repository.ExistsBySlotAsync(_event.EventDate, _event.Time, _event.LocationId, _event.Id, _ct).Returns(true);

        Assert.Equal(ErrorCodes.LiturgicalEventSlotTaken, (await _sut.PublishAsync(_event.Id, _ct)).Code);
    }

    [Fact]
    public async Task Update_PublishedEventAlreadyHeld_ReturnsAlreadyPassed_AndSavesNothing_Async()
    {
        var request = UpdateRequest();
        _event.EventDate = VietnamTime.Today.AddDays(-1);

        var result = await _sut.UpdateAsync(_event.Id, request, _ct);

        Assert.Equal(ErrorCodes.LiturgicalEventAlreadyPassed, result.Code);
        await _repository.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Update_PastDraftMovedForward_Succeeds_Async()
    {
        var request = UpdateRequest();
        _event.Status = EventStatus.Draft;
        _event.EventDate = VietnamTime.Today.AddDays(-1);

        Assert.True((await _sut.UpdateAsync(_event.Id, request, _ct)).IsSuccess);
    }

    [Theory]
    [InlineData(EventStatus.Published, ErrorCodes.LiturgicalEventSeasonRequired)]
    [InlineData(EventStatus.Draft, null)]
    public async Task Update_RemovingTheSeason_IsRefusedOncePublished_Async(EventStatus status, string? expected)
    {
        _event.Status = status;
        _event.LiturgicalSeasonId = Guid.NewGuid();

        var result = await _sut.UpdateAsync(_event.Id, UpdateRequest(), _ct);

        Assert.Equal(expected, result.Code);
    }

    [Fact]
    public async Task Cancel_KeepsRehearsalsWithAttendanceOrRecordings_Async()
    {
        var soon = DateTime.UtcNow.AddMinutes(10);
        var plain = new Rehearsal { Id = Guid.NewGuid(), EventId = _event.Id, StartTime = soon };
        var attended = new Rehearsal { Id = Guid.NewGuid(), EventId = _event.Id, StartTime = soon, Attendances = [new RehearsalAttendance()] };
        var recorded = new Rehearsal { Id = Guid.NewGuid(), EventId = _event.Id, StartTime = soon, Recordings = [new RehearsalRecording()] };
        _rehearsals.ListAsync(default!, default).ReturnsForAnyArgs(call =>
            new[] { plain, attended, recorded }
                .Where(call.Arg<System.Linq.Expressions.Expression<Func<Rehearsal, bool>>>().Compile()).ToList());

        await _sut.CancelAsync(_event.Id, new CancelLiturgicalEventRequest(), _ct);

        _rehearsals.Received(1).Remove(plain);
        _rehearsals.DidNotReceive().Remove(attended);
        _rehearsals.DidNotReceive().Remove(recorded);
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public async Task Search_SetsCanLeadFromTheChoirScope_Async(bool leads)
    {
        _scope.GetLedEventIdsAsync(Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns(leads ? [_event.Id] : Array.Empty<Guid>());
        _repository.SearchAsync(Arg.Any<SearchLiturgicalEventsRequest>(), true, null, Arg.Any<Guid?>(), _ct)
            .Returns(new PagedList<LiturgicalEvent>([_event], 1, 20, 1));

        var result = await _sut.SearchAsync(new SearchLiturgicalEventsRequest(), includeDrafts: true, _ct);

        Assert.Equal(leads, Assert.Single(result.Value!.Items).CanLead);
    }
}
