using System.Linq.Expressions;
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

public class RehearsalServiceTests
{
    // Far future: the service compares against the real clock, so a near date makes the tests expire.
    private static readonly DateTime Start = new(2100, 12, 1, 12, 0, 0, DateTimeKind.Utc);

    private readonly IRehearsalRepository _rehearsals = Substitute.For<IRehearsalRepository>();
    private readonly ILiturgicalEventRepository _events = Substitute.For<ILiturgicalEventRepository>();
    private readonly IGenericRepository<WorshipLocation> _locations = Substitute.For<IGenericRepository<WorshipLocation>>();
    private readonly IGenericRepository<Song> _songs = Substitute.For<IGenericRepository<Song>>();
    private readonly IUserRepository _users = Substitute.For<IUserRepository>();
    private readonly INotificationService _notifications = Substitute.For<INotificationService>();
    private readonly IMemberProfileRepository _members = Substitute.For<IMemberProfileRepository>();
    private readonly IChoirScopeService _scope = ChoirScopeFakes.Unrestricted();
    private readonly IRehearsalRecordingRepository _recordings = Substitute.For<IRehearsalRecordingRepository>();
    private readonly IFileStorageService _files = Substitute.For<IFileStorageService>();
    private readonly IRosterService _roster = Substitute.For<IRosterService>();
    private readonly RehearsalService _sut;
    private readonly CancellationToken _ct = TestContext.Current.CancellationToken;
    private readonly List<Rehearsal> _added = [];
    // The Mass is the day after the rehearsals: a rehearsal may not end after the event starts.
    private readonly LiturgicalEvent _event = new()
    {
        Id = Guid.NewGuid(), Status = EventStatus.Published,
        EventDate = new DateOnly(2100, 12, 2), Time = new TimeOnly(8, 0),
    };
    private readonly WorshipLocation _hall = new() { Id = Guid.NewGuid(), Name = "Parish hall", IsActive = true };
    private readonly Song _kyrie = new() { Id = Guid.NewGuid(), Title = "Kyrie" };
    private readonly Song _gloria = new() { Id = Guid.NewGuid(), Title = "Gloria" };
    private readonly Song _retired = new() { Id = Guid.NewGuid(), Title = "Retired", IsActive = false };

    public RehearsalServiceTests()
    {
        _rehearsals.GetChoirConflictsAsync(Arg.Any<Guid?>(), Arg.Any<Guid?>(), Arg.Any<DateTime>(), Arg.Any<DateTime>(),
            Arg.Any<Guid?>(), _ct).Returns([]);
        var mapper = new MapperConfiguration(
                cfg =>
                {
                    cfg.AddProfile<RehearsalProfile>();
                    cfg.AddProfile<RehearsalSongProfile>();
                },
                NullLoggerFactory.Instance)
            .CreateMapper();
        _sut = new RehearsalService(_rehearsals, _events, _locations, _songs, _users, _members, _scope, _notifications, _recordings, _files, _roster, mapper);
        _recordings.GetByRehearsalAsync(default, default).ReturnsForAnyArgs([]);
        _members.ListAsync(default!, default).ReturnsForAnyArgs([]);
        _roster.GetRehearsalConflictsAsync(default, default, default, default, default, default).ReturnsForAnyArgs([]);

        _events.GetByIdAsync(_event.Id, _ct).Returns(_event);
        _locations.GetByIdAsync(_hall.Id, _ct).Returns(_hall);
        _rehearsals.AddAsync(Arg.Do<Rehearsal>(_added.Add), _ct).Returns(Task.CompletedTask);
        _songs.ListAsync(Arg.Any<Expression<Func<Song, bool>>>(), _ct)
            .Returns(call => new[] { _kyrie, _gloria, _retired }.AsQueryable()
                .Where(call.Arg<Expression<Func<Song, bool>>>()).ToList());
    }

    private CreateRehearsalRequest NewRequest(params (Guid SongId, string? Note)[] songs) => new()
    {
        ChoirId = Guid.NewGuid(), EventId = _event.Id, LocationId = _hall.Id, StartTime = Start, EndTime = Start.AddHours(2), Note = "Bring folders",
        Songs = songs.Select(s => new UpdateRehearsalSongRequest { SongId = s.SongId, Note = s.Note }).ToList(),
    };

    [Fact]
    public async Task Create_Valid_StoresRehearsalWithSongsInRequestOrder_Async()
    {
        // An untracked Song attached at save time makes EF insert it again (409 on a real database).
        var songsAtSave = new List<Song?>();
        _rehearsals.When(x => x.SaveChangesAsync(_ct))
            .Do(_ => songsAtSave.AddRange(_added.SelectMany(r => r.Songs).Select(s => s.Song)));

        var result = await _sut.CreateAsync(NewRequest((_gloria.Id, "  slower  "), (_kyrie.Id, " ")), _ct);
        Assert.Equal([null, null], songsAtSave);

        Assert.True(result.IsSuccess);
        var rehearsal = Assert.Single(_added);
        Assert.Equal((_event.Id, _hall.Id, Start, Start.AddHours(2)),
            (rehearsal.EventId, rehearsal.LocationId, rehearsal.StartTime, rehearsal.EndTime));
        await _rehearsals.Received(1).SaveChangesAsync(_ct);

        var dto = result.Value!;
        Assert.Equal(rehearsal.Id, dto.Id);
        Assert.Equal("Parish hall", dto.LocationName);
        Assert.Equal("Bring folders", dto.Note);
        Assert.Equal(
            [(_gloria.Id, 1, "slower"), (_kyrie.Id, 2, null)],
            dto.Songs.Select(s => (s.SongId, s.DisplayOrder, s.Note)));
    }

    [Fact]
    public async Task Create_MembersServingAClashingEvent_AreListed_ButTheRehearsalIsSaved_Async()
    {
        var clash = new RehearsalMemberConflictDto { MemberId = Guid.NewGuid(), FullName = "An", EventId = Guid.NewGuid() };
        _roster.GetRehearsalConflictsAsync(Arg.Any<IReadOnlyCollection<Guid>?>(), _event.Id, _hall.Id, Start, Start.AddHours(2), _ct).Returns([clash]);

        var result = await _sut.CreateAsync(NewRequest(), _ct);

        Assert.True(result.IsSuccess);
        Assert.Single(_added);
        Assert.Same(clash, Assert.Single(result.Value!.MemberConflicts));
    }

    [Fact]
    public async Task Create_WithoutEventLocationOrSongs_Succeeds_AndSkipsConflictCheck_Async()
    {
        var request = new CreateRehearsalRequest { ChoirId = Guid.NewGuid(), StartTime = Start, EndTime = Start.AddHours(1) };

        var result = await _sut.CreateAsync(request, _ct);

        Assert.True(result.IsSuccess);
        Assert.Null(result.Value!.LocationName);
        Assert.Empty(result.Value.Songs);
        await _rehearsals.DidNotReceive().HasConflictAsync(Arg.Any<Guid>(), Arg.Any<DateTime>(), Arg.Any<DateTime>(), Arg.Any<Guid?>(), _ct);
    }

    [Fact]
    public async Task Create_UnknownEvent_ReturnsEventNotFound_Async()
    {
        var request = NewRequest();
        request.EventId = Guid.NewGuid();

        Assert.Equal(ErrorCodes.LiturgicalEventNotFound, (await _sut.CreateAsync(request, _ct)).Code);
    }

    [Fact]
    public async Task Create_CancelledEvent_ReturnsEventCancelled_Async()
    {
        _event.Status = EventStatus.Cancelled;

        Assert.Equal(ErrorCodes.LiturgicalEventCancelled, (await _sut.CreateAsync(NewRequest(), _ct)).Code);
    }

    [Fact]
    public async Task Create_UnknownLocation_ReturnsLookupNotFound_Async()
    {
        var request = NewRequest();
        request.LocationId = Guid.NewGuid();

        Assert.Equal(ErrorCodes.LookupNotFound, (await _sut.CreateAsync(request, _ct)).Code);
    }

    [Fact]
    public async Task Create_InactiveLocation_ReturnsLookupInactive_Async()
    {
        _hall.IsActive = false;

        Assert.Equal(ErrorCodes.LookupInactive, (await _sut.CreateAsync(NewRequest(), _ct)).Code);
    }

    [Fact]
    public async Task Create_LocationBusyAtThatTime_ReturnsTimeConflict_Async()
    {
        _rehearsals.HasConflictAsync(_hall.Id, Start, Start.AddHours(2), null, _ct).Returns(true);

        var result = await _sut.CreateAsync(NewRequest(), _ct);

        Assert.Equal(ErrorCodes.RehearsalTimeConflict, result.Code);
        Assert.Empty(_added);
    }

    [Fact]
    public async Task Create_ChoirBusyAtThatTimeElsewhere_ReturnsChoirTimeConflict_Async()
    {
        var request = NewRequest();
        _rehearsals.GetChoirConflictsAsync(request.ChoirId, null, Start, Start.AddHours(2), null, _ct)
            .Returns([(Existing(Start), new Choir { Name = "St Cecilia" })]);

        var result = await _sut.CreateAsync(request, _ct);

        Assert.Equal(ErrorCodes.RehearsalChoirTimeConflict, result.Code);
        Assert.Equal("St Cecilia", result.Details!["choirName"]);
        Assert.Empty(_added);
    }

    [Fact]
    public async Task Create_Joint_ChecksChoirConflictByEvent_Async()
    {
        var request = NewRequest();
        request.IsJoint = true;
        _rehearsals.GetChoirConflictsAsync(null, _event.Id, Start, Start.AddHours(2), null, _ct)
            .Returns([(Existing(Start), new Choir { Name = "St Cecilia" })]);

        Assert.Equal(ErrorCodes.RehearsalChoirTimeConflict, (await _sut.CreateAsync(request, _ct)).Code);
    }

    [Fact]
    public async Task Update_RescheduledOntoChoirClash_ReturnsChoirTimeConflict_ButNoteEditIsNotChecked_Async()
    {
        var choirId = Guid.NewGuid();
        var rehearsal = Existing(Start.AddDays(1));
        rehearsal.ChoirId = choirId;
        _rehearsals.GetWithDetailsForUpdateAsync(rehearsal.Id, _ct).Returns(rehearsal);
        _rehearsals.GetChoirConflictsAsync(choirId, null, Arg.Any<DateTime>(), Arg.Any<DateTime>(), rehearsal.Id, _ct)
            .Returns([(Existing(Start), new Choir { Name = "St Cecilia" })]);

        Assert.Equal(ErrorCodes.RehearsalChoirTimeConflict, (await _sut.UpdateAsync(rehearsal.Id, UpdateRequest(), _ct)).Code);

        var sameTime = UpdateRequest();
        // No event: the existing slot is after the Mass, which would fail the event check instead.
        (sameTime.EventId, sameTime.StartTime, sameTime.EndTime) = (null, rehearsal.StartTime, rehearsal.EndTime);
        Assert.True((await _sut.UpdateAsync(rehearsal.Id, sameTime, _ct)).IsSuccess);
    }

    [Fact]
    public async Task Create_UnknownSong_ReturnsSongNotFound_Async()
    {
        var result = await _sut.CreateAsync(NewRequest((_kyrie.Id, null), (Guid.NewGuid(), null)), _ct);

        Assert.Equal(ErrorCodes.SongNotFound, result.Code);
        Assert.Empty(_added);
    }

    [Fact]
    public async Task Create_InactiveSong_ReturnsSongInactive_Async()
    {
        var result = await _sut.CreateAsync(NewRequest((_retired.Id, null)), _ct);

        Assert.Equal(ErrorCodes.SongInactive, result.Code);
        await _rehearsals.DidNotReceive().SaveChangesAsync(_ct);
    }

    // ---- Update / Delete (B20) ----

    private Rehearsal Existing(DateTime start, Guid? locationId = null) => new()
    {
        Id = Guid.NewGuid(), StartTime = start, EndTime = start.AddHours(2), LocationId = locationId,
    };

    private UpdateRehearsalRequest UpdateRequest() => new()
    {
        EventId = _event.Id, LocationId = _hall.Id, StartTime = Start, EndTime = Start.AddHours(2), Note = "Moved",
    };

    [Fact]
    public async Task Update_Valid_SavesChecksConflictWithoutItselfAndNotifiesMembers_Async()
    {
        var rehearsal = Existing(Start.AddDays(1));
        _rehearsals.GetWithDetailsForUpdateAsync(rehearsal.Id, _ct).Returns(rehearsal);
        var recipients = new List<Guid> { Guid.NewGuid() };
        _users.GetActiveUserIdsByRolesAsync(
                Arg.Is<IReadOnlyCollection<string>>(r => r.SequenceEqual(new[] { RoleNames.ChoirMember })), _ct)
            .Returns(recipients);

        var result = await _sut.UpdateAsync(rehearsal.Id, UpdateRequest(), _ct);

        Assert.True(result.IsSuccess);
        Assert.Equal((_hall.Id, Start, "Moved"), (rehearsal.LocationId, rehearsal.StartTime, rehearsal.Note));
        Assert.Equal("Parish hall", result.Value!.LocationName);
        await _rehearsals.Received(1).HasConflictAsync(_hall.Id, Start, Start.AddHours(2), rehearsal.Id, _ct);
        await _rehearsals.Received(1).SaveChangesAsync(_ct);
        // Start is 12:00 UTC, i.e. 19:00 at the parish.
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.Type == NotificationType.RehearsalChanged
                && x.ReferenceId == rehearsal.Id && x.RecipientUserIds == recipients
                && x.Content.Contains("19:00 01/12/2100")),
            _ct);
    }

    [Fact]
    public async Task Create_EndingAfterTheEventStarts_ReturnsAfterEvent_AndSavesNothing_Async()
    {
        // The Mass starts 08:00 02/12/2100 at the parish, i.e. 01:00 UTC.
        var request = NewRequest();
        request.StartTime = new DateTime(2100, 12, 2, 0, 0, 0, DateTimeKind.Utc);
        request.EndTime = request.StartTime.AddHours(2);

        var result = await _sut.CreateAsync(request, _ct);

        Assert.Equal(ErrorCodes.RehearsalAfterEvent, result.Code);
        await _rehearsals.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Create_EndingWhenTheEventStarts_Saves_Async()
    {
        var request = NewRequest();
        request.EndTime = new DateTime(2100, 12, 2, 1, 0, 0, DateTimeKind.Utc);

        var result = await _sut.CreateAsync(request, _ct);

        Assert.True(result.IsSuccess);
    }

    [Fact]
    public async Task Update_EndingAfterTheEventStarts_ReturnsAfterEvent_Async()
    {
        var rehearsal = Existing(Start);
        _rehearsals.GetWithDetailsForUpdateAsync(rehearsal.Id, _ct).Returns(rehearsal);
        var request = UpdateRequest();
        request.EndTime = new DateTime(2100, 12, 2, 2, 0, 0, DateTimeKind.Utc);

        var result = await _sut.UpdateAsync(rehearsal.Id, request, _ct);

        Assert.Equal(ErrorCodes.RehearsalAfterEvent, result.Code);
        await _rehearsals.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Update_StartMovedIntoThePast_ReturnsStartInPast_Async()
    {
        var rehearsal = Existing(Start);
        _rehearsals.GetWithDetailsForUpdateAsync(rehearsal.Id, _ct).Returns(rehearsal);
        var request = UpdateRequest();
        request.StartTime = DateTime.UtcNow.AddDays(-1);
        request.EndTime = request.StartTime.AddHours(2);

        var result = await _sut.UpdateAsync(rehearsal.Id, request, _ct);

        Assert.Equal(ErrorCodes.RehearsalStartInPast, result.Code);
        await _rehearsals.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Update_UnderWayKeepingItsStart_Saves_Async()
    {
        var rehearsal = Existing(DateTime.UtcNow.AddHours(-1));
        _rehearsals.GetWithDetailsForUpdateAsync(rehearsal.Id, _ct).Returns(rehearsal);
        var request = UpdateRequest();
        request.StartTime = rehearsal.StartTime;
        request.EndTime = rehearsal.EndTime.AddHours(1);

        var result = await _sut.UpdateAsync(rehearsal.Id, request, _ct);

        Assert.True(result.IsSuccess);
        await _rehearsals.Received(1).SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Create_Valid_NotifiesMembersOfTheNewRehearsal_Async()
    {
        var result = await _sut.CreateAsync(NewRequest(), _ct);

        Assert.True(result.IsSuccess);
        Assert.True(result.Value!.CanManage);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.Type == NotificationType.RehearsalChanged
                && x.ReferenceId == _added[0].Id && x.Content.Contains("19:00 01/12/2100")),
            _ct);
    }

    [Fact]
    public async Task Update_SameTimeAndPlace_SavesWithoutNotifying_Async()
    {
        var rehearsal = Existing(Start, _hall.Id);
        _rehearsals.GetWithDetailsForUpdateAsync(rehearsal.Id, _ct).Returns(rehearsal);

        var result = await _sut.UpdateAsync(rehearsal.Id, UpdateRequest(), _ct);

        Assert.True(result.IsSuccess);
        Assert.Equal("Moved", rehearsal.Note);
        await _rehearsals.Received(1).SaveChangesAsync(_ct);
        await _notifications.DidNotReceiveWithAnyArgs().SendAsync(default!, default);
    }

    [Fact]
    public async Task Search_JointRehearsalLedByAnotherChoir_CannotBeManaged_Async()
    {
        var own = Existing(Start);
        var joint = Existing(Start);
        joint.IsJoint = true;
        joint.EventId = _event.Id;
        _rehearsals.SearchAsync(Arg.Any<SearchRehearsalsRequest>(), Arg.Any<IReadOnlyCollection<Guid>?>(), _ct)
            .Returns(new PagedList<Rehearsal>([own, joint], 1, 20, 2));
        _scope.CheckCanLeadEventAsync(_event.Id, ErrorCodes.RehearsalNotFound, _ct).Returns(ErrorCodes.ChoirNotLead);

        var result = await _sut.SearchAsync(new SearchRehearsalsRequest(), _ct);

        Assert.Equal([true, false], result.Value!.Items.Select(x => x.CanManage));
    }

    [Fact]
    public async Task Update_KeepsLocationRetiredSinceItWasChosen_Async()
    {
        var rehearsal = Existing(Start.AddDays(1), _hall.Id);
        _rehearsals.GetWithDetailsForUpdateAsync(rehearsal.Id, _ct).Returns(rehearsal);
        _hall.IsActive = false;

        Assert.True((await _sut.UpdateAsync(rehearsal.Id, UpdateRequest(), _ct)).IsSuccess);
    }

    [Fact]
    public async Task Update_Ended_ReturnsAlreadyPassed_Async()
    {
        var rehearsal = Existing(DateTime.UtcNow.AddHours(-3));
        _rehearsals.GetWithDetailsForUpdateAsync(rehearsal.Id, _ct).Returns(rehearsal);

        Assert.Equal(ErrorCodes.RehearsalAlreadyPassed, (await _sut.UpdateAsync(rehearsal.Id, UpdateRequest(), _ct)).Code);
        await _rehearsals.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Update_RehearsalOfAnotherDirectorsChoir_ReturnsNotFound_Async()
    {
        var rehearsal = Existing(Start);
        rehearsal.ChoirId = Guid.NewGuid();
        _scope.CanManageChoirAsync(rehearsal.ChoirId, _ct).Returns(false);

        var result = await _sut.UpdateAsync(rehearsal.Id, UpdateRequest(), _ct);

        Assert.Equal(ErrorCodes.RehearsalNotFound, result.Code);
        await _rehearsals.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Create_ChoirRejectedByScope_ReturnsItsCode_AndSavesNothing_Async()
    {
        var request = NewRequest();
        _scope.CheckChoirForNewRecordAsync(request.ChoirId!.Value, request.EventId, _ct).Returns(ErrorCodes.ChoirNotServingEvent);

        var result = await _sut.CreateAsync(request, _ct);

        Assert.Equal(ErrorCodes.ChoirNotServingEvent, result.Code);
        Assert.Empty(_added);
    }

    private CreateRehearsalRequest JointRequest()
    {
        var request = NewRequest();
        request.ChoirId = null;
        request.IsJoint = true;
        return request;
    }

    private Rehearsal ExistingJoint()
    {
        var rehearsal = Existing(Start.AddDays(1));
        rehearsal.IsJoint = true;
        rehearsal.EventId = _event.Id;
        _rehearsals.GetWithDetailsForUpdateAsync(rehearsal.Id, _ct).Returns(rehearsal);
        return rehearsal;
    }

    [Fact]
    public async Task Create_Joint_ByLeadDirector_SavesWithoutChoir_AndWarnsMembersOfEveryServingChoir_Async()
    {
        IReadOnlyCollection<Guid> eventMembers = [Guid.NewGuid(), Guid.NewGuid()];
        _scope.GetEventMemberIdsAsync(_event.Id, _ct).Returns(eventMembers);

        var result = await _sut.CreateAsync(JointRequest(), _ct);

        Assert.True(result.IsSuccess);
        var rehearsal = Assert.Single(_added);
        Assert.True(rehearsal.IsJoint);
        Assert.Null(rehearsal.ChoirId);
        Assert.True(result.Value!.IsJoint);
        await _scope.Received(1).CheckCanLeadEventAsync(_event.Id, ErrorCodes.LiturgicalEventNotFound, _ct);
        await _scope.DidNotReceiveWithAnyArgs().CheckChoirForNewRecordAsync(default, default, default);
        await _roster.Received(1).GetRehearsalConflictsAsync(
            eventMembers, _event.Id, _hall.Id, Start, Start.AddHours(2), _ct);
    }

    [Fact]
    public async Task Create_Joint_ByDirectorOfServingChoirThatDoesNotLead_ReturnsChoirNotLead_Async()
    {
        _scope.CheckCanLeadEventAsync(_event.Id, ErrorCodes.LiturgicalEventNotFound, _ct).Returns(ErrorCodes.ChoirNotLead);

        var result = await _sut.CreateAsync(JointRequest(), _ct);

        Assert.Equal(ErrorCodes.ChoirNotLead, result.Code);
        Assert.Empty(_added);
    }

    [Fact]
    public async Task Update_Joint_ByDirectorOfServingChoirThatDoesNotLead_ReturnsChoirNotLead_Async()
    {
        var rehearsal = ExistingJoint();
        _scope.CheckCanLeadEventAsync(_event.Id, ErrorCodes.RehearsalNotFound, _ct).Returns(ErrorCodes.ChoirNotLead);

        var result = await _sut.UpdateAsync(rehearsal.Id, UpdateRequest(), _ct);

        Assert.Equal(ErrorCodes.ChoirNotLead, result.Code);
        await _rehearsals.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Update_Joint_MovedToAnotherEvent_ReturnsEventLocked_Async()
    {
        var rehearsal = ExistingJoint();
        var request = UpdateRequest();
        request.EventId = Guid.NewGuid();

        var result = await _sut.UpdateAsync(rehearsal.Id, request, _ct);

        Assert.Equal(ErrorCodes.RehearsalJointEventLocked, result.Code);
        await _rehearsals.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Update_Joint_NotifiesMembersOfEveryServingChoir_Async()
    {
        var rehearsal = ExistingJoint();
        var member = new MemberProfile { Id = Guid.NewGuid(), UserId = Guid.NewGuid(), Status = MemberStatus.Active };
        _scope.GetEventMemberIdsAsync(_event.Id, _ct).Returns([member.Id]);
        _members.ListAsync(Arg.Any<Expression<Func<MemberProfile, bool>>>(), _ct)
            .Returns(call => new[] { member }.AsQueryable()
                .Where(call.Arg<Expression<Func<MemberProfile, bool>>>()).ToList());

        Assert.True((await _sut.UpdateAsync(rehearsal.Id, UpdateRequest(), _ct)).IsSuccess);

        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.RecipientUserIds.SequenceEqual(new[] { member.UserId })), _ct);
    }

    [Fact]
    public async Task Update_Unknown_ReturnsNotFound_Async()
    {
        Assert.Equal(ErrorCodes.RehearsalNotFound, (await _sut.UpdateAsync(Guid.NewGuid(), UpdateRequest(), _ct)).Code);
    }

    [Fact]
    public async Task Delete_WithAttendance_ReturnsHasAttendance_Async()
    {
        var rehearsal = Existing(Start);
        rehearsal.Attendances.Add(new RehearsalAttendance { Id = Guid.NewGuid() });
        _rehearsals.GetWithAttendancesForUpdateAsync(rehearsal.Id, _ct).Returns(rehearsal);

        Assert.Equal(ErrorCodes.RehearsalHasAttendance, (await _sut.DeleteAsync(rehearsal.Id, _ct)).Code);
        _rehearsals.DidNotReceive().Remove(Arg.Any<Rehearsal>());
    }

    [Fact]
    public async Task Delete_Upcoming_RemovesAndNotifiesMembers_Async()
    {
        var rehearsal = Existing(Start);
        _rehearsals.GetWithAttendancesForUpdateAsync(rehearsal.Id, _ct).Returns(rehearsal);

        Assert.True((await _sut.DeleteAsync(rehearsal.Id, _ct)).IsSuccess);
        _rehearsals.Received(1).Remove(rehearsal);
        await _rehearsals.Received(1).SaveChangesAsync(_ct);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.Type == NotificationType.RehearsalChanged), _ct);
    }

    [Fact]
    public async Task Delete_Ended_RemovesWithoutNotification_Async()
    {
        var rehearsal = Existing(DateTime.UtcNow.AddHours(-3));
        _rehearsals.GetWithAttendancesForUpdateAsync(rehearsal.Id, _ct).Returns(rehearsal);

        Assert.True((await _sut.DeleteAsync(rehearsal.Id, _ct)).IsSuccess);
        await _notifications.DidNotReceiveWithAnyArgs().SendAsync(default!, default);
    }

    [Fact]
    public async Task Delete_WithRecordings_DeletesTheirFiles_Async()
    {
        var rehearsal = Existing(DateTime.UtcNow.AddHours(-3));
        _rehearsals.GetWithAttendancesForUpdateAsync(rehearsal.Id, _ct).Returns(rehearsal);
        _recordings.GetByRehearsalAsync(rehearsal.Id, _ct)
            .Returns([new RehearsalRecording { AudioPublicId = "a.webm" }, new RehearsalRecording { AudioPublicId = "b.m4a" }]);

        Assert.True((await _sut.DeleteAsync(rehearsal.Id, _ct)).IsSuccess);
        await _files.Received(1).DeleteAsync("a.webm", true, CancellationToken.None);
        await _files.Received(1).DeleteAsync("b.m4a", true, CancellationToken.None);
    }

    [Fact]
    public async Task Delete_Unknown_ReturnsNotFound_Async()
    {
        Assert.Equal(ErrorCodes.RehearsalNotFound, (await _sut.DeleteAsync(Guid.NewGuid(), _ct)).Code);
    }
}
