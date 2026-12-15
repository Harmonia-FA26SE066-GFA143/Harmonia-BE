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

public class RosterServiceTests
{
    private readonly IChoirScopeService _scope = ChoirScopeFakes.Unrestricted();
    private readonly IServiceRosterRepository _repository = Substitute.For<IServiceRosterRepository>();
    private readonly ICurrentUserService _currentUser = Substitute.For<ICurrentUserService>();
    private readonly INotificationService _notifications = Substitute.For<INotificationService>();
    private readonly ISystemSettingService _settings = Substitute.For<ISystemSettingService>();
    private readonly IRehearsalRepository _rehearsals = Substitute.For<IRehearsalRepository>();
    private readonly RosterService _sut;
    private readonly CancellationToken _ct = TestContext.Current.CancellationToken;

    private readonly Guid _directorId = Guid.NewGuid();
    private readonly Skill _soprano = new() { Id = Guid.NewGuid(), Name = "Soprano" };
    private readonly Skill _guitar = new() { Id = Guid.NewGuid(), Name = "Guitar" };
    private readonly Guid _an = Guid.NewGuid(), _binh = Guid.NewGuid(), _chi = Guid.NewGuid();

    private readonly LiturgicalEvent _event;
    private readonly SongList _songList;
    private readonly SongListItem _entrance;

    public RosterServiceTests()
    {
        var mapper = new MapperConfiguration(cfg =>
        {
            cfg.AddProfile<RosterAssignmentProfile>();
            cfg.AddProfile<ServiceRosterProfile>();
        }, NullLoggerFactory.Instance).CreateMapper();
        _currentUser.UserId.Returns(_directorId);
        _sut = new RosterService(_repository, _currentUser, _notifications, _settings, _scope, _rehearsals, mapper);
        _settings.GetIntAsync(SystemSettingKeys.RosterRecentServiceDays, _ct).Returns(60);

        _event = new LiturgicalEvent
        {
            Id = Guid.NewGuid(),
            EventDate = VietnamTime.Today.AddDays(3),
            Status = EventStatus.Published,
        };
        _entrance = new SongListItem { Id = Guid.NewGuid(), Song = new Song { Title = "Nhap le" } };
        _entrance.PersonnelRequirements.Add(new SongPersonnelRequirement { SkillId = _soprano.Id, Skill = _soprano, RequiredCount = 2 });
        _entrance.PersonnelRequirements.Add(new SongPersonnelRequirement { SkillId = _guitar.Id, Skill = _guitar, RequiredCount = 1 });
        _songList = new SongList { EventId = _event.Id, Status = SongListStatus.Approved, Items = [_entrance] };

        _repository.GetEventWithRosterAsync(_event.Id, _ct).Returns(_event);
        _rehearsals.GetOverlappingAsync(default, default, default).ReturnsForAnyArgs([]);
        _repository.GetActiveLinesBetweenAsync(default, default, default).ReturnsForAnyArgs([]);
        _repository.GetApprovedSongListAsync(_event.Id, _ct).Returns(_songList);
        _repository.GetCandidateSkillsAsync(_event.Id, Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns(
        [
            new MemberSkill { MemberId = _an, SkillId = _soprano.Id },
            new MemberSkill { MemberId = _binh, SkillId = _soprano.Id },
            new MemberSkill { MemberId = _chi, SkillId = _soprano.Id },
            new MemberSkill { MemberId = _an, SkillId = _guitar.Id },
        ]);
        // Binh sang soprano longest ago, then Chi, then An, so the rotation ranks the sopranos Binh, Chi, An.
        var today = VietnamTime.Today;
        _repository.GetRecentSkillServicesAsync(
                Arg.Any<IReadOnlyCollection<Guid>>(), Arg.Any<IReadOnlyCollection<Guid>>(), Arg.Any<DateOnly>(), Arg.Any<DateOnly>(), _ct)
            .Returns(
            [
                new RecentSkillService(_an, _soprano.Id, 5, today.AddDays(-7)),
                new RecentSkillService(_chi, _soprano.Id, 3, today.AddDays(-14)),
                new RecentSkillService(_binh, _soprano.Id, 1, today.AddDays(-30)),
                new RecentSkillService(_an, _guitar.Id, 2, today.AddDays(-7)),
            ]);
        _repository.GetAssignmentsAsync(Arg.Any<Guid>(), _ct).Returns([]);
        _repository.GetMembersServingNearAsync(default!, default, default, default, default, default, default, default, default)
            .ReturnsForAnyArgs(new List<Guid>());
    }

    /// <summary>
    /// The member holds a line on another event of the same date starting at <paramref name="start"/>, at the same place
    /// unless <paramref name="elsewhere"/>.
    /// </summary>
    private void ServesAnotherEventAt(Guid memberId, TimeOnly start, bool elsewhere = false) =>
        _repository.GetMembersServingNearAsync(
                Arg.Any<IReadOnlyCollection<Guid>>(), _event.Id, _event.EventDate, Arg.Any<TimeOnly>(), Arg.Any<TimeOnly>(),
                _event.LocationId, Arg.Any<TimeOnly>(), Arg.Any<TimeOnly>(), _ct)
            .Returns(call => call.ArgAt<IReadOnlyCollection<Guid>>(0).Contains(memberId)
                && call.ArgAt<TimeOnly>(elsewhere ? 6 : 3) <= start && start <= call.ArgAt<TimeOnly>(elsewhere ? 7 : 4)
                    ? new List<Guid> { memberId }
                    : new List<Guid>());

    private ServiceRoster ExistingRoster(RosterStatus status = RosterStatus.Draft)
    {
        _event.ServiceRoster = new ServiceRoster { Id = Guid.NewGuid(), EventId = _event.Id, Status = status };
        return _event.ServiceRoster;
    }

    private Task<Result<RosterSuggestionResponse>> SuggestAsync() =>
        _sut.SuggestAsync(new SuggestServiceRosterRequest { EventId = _event.Id }, _ct);

    [Fact]
    public async Task Suggest_PicksLeastRecentlyServedMembers_SavesThemAsSuggested_Async()
    {
        var roster = ExistingRoster();

        var result = await SuggestAsync();

        Assert.True(result.IsSuccess);
        Assert.Empty(result.Value!.Shortages);
        Assert.Equal(RosterStatus.Suggested, roster.Status);
        Assert.Equal(_directorId, roster.GeneratedBy);
        Assert.All(roster.Assignments, x => Assert.Equal(AssignmentSource.Suggested, x.Source));
        Assert.Equal([_binh, _chi], roster.Assignments.Where(x => x.SkillId == _soprano.Id).Select(x => x.MemberId));
        Assert.Equal([_an], roster.Assignments.Where(x => x.SkillId == _guitar.Id).Select(x => x.MemberId));
        await _repository.Received(1).SaveChangesAsync(_ct);
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task Suggest_MemberWithTwoVoiceParts_CountsOnePartAndReportsShortage_Async(bool hasLegacyLines)
    {
        var roster = ExistingRoster();
        _soprano.CategoryId = SkillCategoryIds.Vocal;
        var alto = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Alto" };
        _entrance.PersonnelRequirements.Clear();
        _entrance.PersonnelRequirements.Add(new SongPersonnelRequirement { SkillId = _soprano.Id, Skill = _soprano, RequiredCount = 1 });
        _entrance.PersonnelRequirements.Add(new SongPersonnelRequirement { SkillId = alto.Id, Skill = alto, RequiredCount = 1 });
        _repository.GetCandidateSkillsAsync(_event.Id, Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns(
            [new MemberSkill { MemberId = _an, SkillId = _soprano.Id }, new MemberSkill { MemberId = _an, SkillId = alto.Id }]);
        if (hasLegacyLines)
        {
            roster.Assignments.Add(new RosterAssignment
            {
                MemberId = _an, SongListItemId = _entrance.Id, SkillId = _soprano.Id, Skill = _soprano,
                Source = AssignmentSource.Manual, Status = RosterAssignmentStatus.Active,
            });
            roster.Assignments.Add(new RosterAssignment
            {
                MemberId = _an, SongListItemId = _entrance.Id, SkillId = alto.Id, Skill = alto,
                Source = AssignmentSource.Manual, Status = RosterAssignmentStatus.Active,
            });
        }

        var result = await SuggestAsync();

        Assert.True(result.IsSuccess);
        Assert.Equal(hasLegacyLines ? 2 : 1, roster.Assignments.Count);
        Assert.All(roster.Assignments, assignment => Assert.Equal(_an, assignment.MemberId));
        Assert.Equal(0, Assert.Single(result.Value!.Shortages).AssignedCount);
        Assert.Equal(0, Assert.Single((await _sut.GetShortagesAsync(_event.Id, _ct)).Value!).AssignedCount);
    }

    [Fact]
    public async Task AddAssignment_MemberSingsAnotherPartInSameSong_ReturnsVocalConflict_Async()
    {
        _soprano.CategoryId = SkillCategoryIds.Vocal;
        var existing = SopranoLine(_an);
        existing.Skill = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Alto" };
        existing.SkillId = existing.Skill.Id;
        RosterWith(RosterStatus.Suggested, existing);
        MemberIs(_an);

        Assert.Equal(ErrorCodes.RosterAssignmentVocalConflict, (await AddAsync(_an)).Code);
        await _repository.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Suggest_MovesHigherPriorityPickToAvoidLowerTierShortage_Async()
    {
        var roster = ExistingRoster();
        _soprano.CategoryId = SkillCategoryIds.Vocal;
        var alto = new Skill { Id = Guid.NewGuid(), Name = "Alto", CategoryId = SkillCategoryIds.Vocal };
        _entrance.PersonnelRequirements.Clear();
        foreach (var skill in new[] { alto, _soprano })
            _entrance.PersonnelRequirements.Add(new SongPersonnelRequirement { SkillId = skill.Id, Skill = skill, RequiredCount = 1 });
        var first = new[] { _an, _binh }.Min();
        _repository.GetCandidateSkillsAsync(_event.Id, Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns(
        [
            new MemberSkill { MemberId = _an, SkillId = alto.Id },
            new MemberSkill { MemberId = _binh, SkillId = alto.Id },
            new MemberSkill { MemberId = first, SkillId = _soprano.Id },
        ]);

        var result = await SuggestAsync();

        Assert.Empty(result.Value!.Shortages);
        Assert.Equal(first, Assert.Single(roster.Assignments, a => a.SkillId == _soprano.Id).MemberId);
        Assert.NotEqual(first, Assert.Single(roster.Assignments, a => a.SkillId == alto.Id).MemberId);
    }

    [Fact]
    public async Task Suggest_LowVoiceWithFewestCandidates_FillsFirstWithoutTakingTwoParts_Async()
    {
        var roster = ExistingRoster();
        _soprano.CategoryId = SkillCategoryIds.Vocal;
        var alto = new Skill { Id = Guid.NewGuid(), Name = "Alto", CategoryId = SkillCategoryIds.Vocal };
        var bass = new Skill { Id = Guid.NewGuid(), Name = "Bass", CategoryId = SkillCategoryIds.Vocal };
        _entrance.PersonnelRequirements.Clear();
        foreach (var skill in new[] { _soprano, alto, bass })
            _entrance.PersonnelRequirements.Add(new SongPersonnelRequirement { SkillId = skill.Id, Skill = skill, RequiredCount = 1 });
        _repository.GetCandidateSkillsAsync(_event.Id, Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns(
        [
            new MemberSkill { MemberId = _an, SkillId = bass.Id },
            new MemberSkill { MemberId = _an, SkillId = alto.Id },
            new MemberSkill { MemberId = _an, SkillId = _soprano.Id },
            new MemberSkill { MemberId = _binh, SkillId = alto.Id },
        ]);

        var result = await SuggestAsync();

        Assert.True(result.IsSuccess, result.Code);
        Assert.Equal(_an, Assert.Single(roster.Assignments, a => a.SkillId == bass.Id).MemberId);
        Assert.Equal(_binh, Assert.Single(roster.Assignments, a => a.SkillId == alto.Id).MemberId);
        Assert.Equal(_soprano.Id, Assert.Single(result.Value!.Shortages).SkillId);
    }

    [Fact]
    public async Task Suggest_InstrumentRequiredOnASong_IsStaffedPerSong_Async()
    {
        var roster = ExistingRoster();
        _guitar.CategoryId = SkillCategoryIds.Instrument;

        var result = await SuggestAsync();

        Assert.Contains(roster.Assignments, x => x.SkillId == _guitar.Id && x.SongListItemId == _entrance.Id);
        Assert.DoesNotContain(result.Value!.Shortages, x => x.SkillId == _guitar.Id);
    }

    [Fact]
    public async Task Suggest_CountsRecentServicesOverTheConfiguredDays_Async()
    {
        ExistingRoster();
        _settings.GetIntAsync(SystemSettingKeys.RosterRecentServiceDays, _ct).Returns(30);

        await SuggestAsync();

        await _repository.Received(1).GetRecentSkillServicesAsync(
            Arg.Any<IReadOnlyCollection<Guid>>(), Arg.Any<IReadOnlyCollection<Guid>>(),
            _event.EventDate.AddDays(-30), _event.EventDate, _ct);
    }

    [Fact]
    public async Task Suggest_RotatesByLastServiceOfTheSkill_NotByCount_Async()
    {
        var roster = ExistingRoster();
        _entrance.PersonnelRequirements.Single(x => x.SkillId == _soprano.Id).RequiredCount = 1;
        _entrance.PersonnelRequirements.Remove(_entrance.PersonnelRequirements.Single(x => x.SkillId == _guitar.Id));
        var today = VietnamTime.Today;
        _repository.GetRecentSkillServicesAsync(
                Arg.Any<IReadOnlyCollection<Guid>>(), Arg.Any<IReadOnlyCollection<Guid>>(), Arg.Any<DateOnly>(), Arg.Any<DateOnly>(), _ct)
            .Returns(
            [
                // Binh served fewer times but just last week; Chi served more but longer ago; An only played guitar.
                new RecentSkillService(_binh, _soprano.Id, 1, today.AddDays(-7)),
                new RecentSkillService(_chi, _soprano.Id, 4, today.AddDays(-40)),
                new RecentSkillService(_an, _guitar.Id, 6, today.AddDays(-1)),
            ]);
        _repository.GetCandidateSkillsAsync(_event.Id, Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns(
        [
            new MemberSkill { MemberId = _binh, SkillId = _soprano.Id },
            new MemberSkill { MemberId = _chi, SkillId = _soprano.Id },
            new MemberSkill { MemberId = _an, SkillId = _soprano.Id },
            new MemberSkill { MemberId = _an, SkillId = _guitar.Id },
        ]);

        await SuggestAsync();

        // An never sang soprano in the window, so the guitar history does not hold them back.
        Assert.Equal(_an, Assert.Single(roster.Assignments, x => x.SkillId == _soprano.Id).MemberId);
    }

    [Fact]
    public async Task Suggest_EveryoneServedTheSkill_PicksTheLongestWaiting_Async()
    {
        var roster = ExistingRoster();
        _entrance.PersonnelRequirements.Single(x => x.SkillId == _soprano.Id).RequiredCount = 1;
        var today = VietnamTime.Today;
        _repository.GetRecentSkillServicesAsync(
                Arg.Any<IReadOnlyCollection<Guid>>(), Arg.Any<IReadOnlyCollection<Guid>>(), Arg.Any<DateOnly>(), Arg.Any<DateOnly>(), _ct)
            .Returns(
            [
                new RecentSkillService(_an, _soprano.Id, 1, today.AddDays(-7)),
                new RecentSkillService(_binh, _soprano.Id, 1, today.AddDays(-7)),
                new RecentSkillService(_chi, _soprano.Id, 4, today.AddDays(-40)),
            ]);

        await SuggestAsync();

        Assert.Equal(_chi, Assert.Single(roster.Assignments, x => x.SkillId == _soprano.Id).MemberId);
    }

    [Fact]
    public async Task Suggest_NotEnoughCandidates_ReturnsShortage_Async()
    {
        ExistingRoster();
        _entrance.PersonnelRequirements.First(x => x.SkillId == _guitar.Id).RequiredCount = 3;

        var result = await SuggestAsync();

        var shortage = Assert.Single(result.Value!.Shortages);
        Assert.Equal(_guitar.Id, shortage.SkillId);
        Assert.Equal("Nhap le", shortage.SongTitle);
        Assert.Equal(3, shortage.RequiredCount);
        Assert.Equal(1, shortage.AssignedCount);
    }

    [Fact]
    public async Task Suggest_MemberServingAnotherEventNearby_IsNotPicked_Async()
    {
        var roster = ExistingRoster();
        ServesAnotherEventAt(_binh, _event.Time);

        var result = await SuggestAsync();

        Assert.True(result.IsSuccess);
        Assert.DoesNotContain(_binh, roster.Assignments.Select(x => x.MemberId));
        Assert.Equal([_chi, _an], roster.Assignments.Where(x => x.SkillId == _soprano.Id).Select(x => x.MemberId));
    }

    /// <summary>
    /// The member's choir rehearses from <paramref name="startHour"/> for an hour on the event's day (parish time),
    /// for another event unless <paramref name="forThisEvent"/>.
    /// </summary>
    private void RehearsesAt(Guid memberId, int startHour, bool forThisEvent = false)
    {
        var choirId = Guid.NewGuid();
        var start = VietnamTime.ToUtc(_event.EventDate.ToDateTime(new TimeOnly(startHour, 0)));
        _rehearsals.GetOverlappingAsync(default, default, default).ReturnsForAnyArgs(
        [
            new Rehearsal
            {
                Id = Guid.NewGuid(), ChoirId = choirId, EventId = forThisEvent ? _event.Id : null,
                StartTime = start, EndTime = start.AddHours(1),
            },
        ]);
        _scope.GetChoirMemberIdsAsync(choirId, _ct).Returns([memberId]);
    }

    [Fact]
    public async Task Suggest_MemberWhoseChoirRehearsesAtTheSameTime_IsNotPicked_Async()
    {
        _event.Time = new TimeOnly(9, 0);
        var roster = ExistingRoster();
        RehearsesAt(_binh, 9);

        var result = await SuggestAsync();

        Assert.True(result.IsSuccess);
        Assert.DoesNotContain(_binh, roster.Assignments.Select(x => x.MemberId));
    }

    [Fact]
    public async Task Suggest_ReplacesOldSuggestionsAndKeepsManualOnes_Async()
    {
        var roster = ExistingRoster(RosterStatus.Suggested);
        var manual = new RosterAssignment { MemberId = _chi, SkillId = _soprano.Id, SongListItemId = _entrance.Id, Source = AssignmentSource.Manual };
        var oldSuggestion = new RosterAssignment { MemberId = Guid.NewGuid(), SkillId = _guitar.Id, SongListItemId = _entrance.Id, Source = AssignmentSource.Suggested };
        roster.Assignments.Add(manual);
        roster.Assignments.Add(oldSuggestion);

        await SuggestAsync();

        Assert.Contains(manual, roster.Assignments);
        Assert.DoesNotContain(oldSuggestion, roster.Assignments);
        // Chi already fills one soprano place by hand, so only one more is picked and Chi is not a candidate again.
        Assert.Equal([_chi, _binh], roster.Assignments.Where(x => x.SkillId == _soprano.Id).Select(x => x.MemberId));
    }

    [Fact]
    public async Task Suggest_NoRosterYet_CreatesOne_Async()
    {
        ServiceRoster? added = null;
        await _repository.AddAsync(Arg.Do<ServiceRoster>(x => added = x), _ct);

        var result = await SuggestAsync();

        Assert.NotNull(added);
        Assert.Equal(_event.Id, added.EventId);
        Assert.Equal(added.Id, result.Value!.RosterId);
        Assert.Equal(3, added.Assignments.Count);
    }

    [Fact]
    public async Task Suggest_MissingEvent_ReturnsEventNotFound_Async()
    {
        var result = await _sut.SuggestAsync(new SuggestServiceRosterRequest { EventId = Guid.NewGuid() }, _ct);

        Assert.Equal(ErrorCodes.LiturgicalEventNotFound, result.Code);
    }

    [Fact]
    public async Task Suggest_CancelledEvent_ReturnsEventCancelled_Async()
    {
        _event.Status = EventStatus.Cancelled;

        Assert.Equal(ErrorCodes.LiturgicalEventCancelled, (await SuggestAsync()).Code);
    }

    [Fact]
    public async Task Suggest_PastEvent_ReturnsEventAlreadyPassed_Async()
    {
        _event.EventDate = VietnamTime.Today.AddDays(-1);

        Assert.Equal(ErrorCodes.LiturgicalEventAlreadyPassed, (await SuggestAsync()).Code);
    }

    [Fact]
    public async Task Suggest_NoApprovedSongList_ReturnsSongListNotApproved_Async()
    {
        _repository.GetApprovedSongListAsync(_event.Id, _ct).Returns((SongList?)null);

        Assert.Equal(ErrorCodes.RosterSongListNotApproved, (await SuggestAsync()).Code);
    }

    [Fact]
    public async Task Suggest_NoPersonnelRequirement_ReturnsNoPersonnelRequirement_Async()
    {
        _entrance.PersonnelRequirements.Clear();

        Assert.Equal(ErrorCodes.RosterNoPersonnelRequirement, (await SuggestAsync()).Code);
    }

    [Fact]
    public async Task Suggest_FinalizedRoster_ReturnsRosterAlreadyFinalized_Async()
    {
        ExistingRoster(RosterStatus.Finalized);

        var result = await SuggestAsync();

        Assert.Equal(ErrorCodes.RosterAlreadyFinalized, result.Code);
        await _repository.DidNotReceiveWithAnyArgs().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task GetShortages_PartlyStaffedRoster_ReturnsOnlyUnfilledRequirements_Async()
    {
        var roster = ExistingRoster(RosterStatus.Suggested);
        roster.Assignments.Add(new RosterAssignment { MemberId = _binh, SkillId = _soprano.Id, SongListItemId = _entrance.Id });
        roster.Assignments.Add(new RosterAssignment { MemberId = _an, SkillId = _guitar.Id, SongListItemId = _entrance.Id });

        var result = await _sut.GetShortagesAsync(_event.Id, _ct);

        var shortage = Assert.Single(result.Value!);
        Assert.Equal(_soprano.Id, shortage.SkillId);
        Assert.Equal(2, shortage.RequiredCount);
        Assert.Equal(1, shortage.AssignedCount);
    }

    [Fact]
    public async Task GetShortages_NoRosterYet_ReturnsEveryRequirement_Async()
    {
        var result = await _sut.GetShortagesAsync(_event.Id, _ct);

        Assert.Equal(2, result.Value!.Count);
        Assert.All(result.Value, x => Assert.Equal(0, x.AssignedCount));
    }

    [Fact]
    public async Task GetShortages_MissingEvent_ReturnsEventNotFound_Async()
    {
        var result = await _sut.GetShortagesAsync(Guid.NewGuid(), _ct);

        Assert.Equal(ErrorCodes.LiturgicalEventNotFound, result.Code);
    }

    [Fact]
    public async Task GetShortages_NothingToStaff_ReturnsEmpty_Async()
    {
        _repository.GetApprovedSongListAsync(_event.Id, _ct).Returns((SongList?)null);

        var result = await _sut.GetShortagesAsync(_event.Id, _ct);

        Assert.True(result.IsSuccess);
        Assert.Empty(result.Value!);
    }

    [Fact]
    public async Task GetByEvent_SavedRoster_ReturnsAssignmentsAndShortages_Async()
    {
        var roster = ExistingRoster(RosterStatus.Suggested);
        _repository.GetAssignmentsAsync(roster.Id, _ct).Returns(
        [
            new RosterAssignment { Id = Guid.NewGuid(), MemberId = _an, SkillId = _guitar.Id, SongListItemId = _entrance.Id },
        ]);

        var result = await _sut.GetByEventAsync(_event.Id, _ct);

        Assert.Equal(roster.Id, result.Value!.Id);
        Assert.Equal(RosterStatus.Suggested, result.Value.Status);
        Assert.Single(result.Value.Assignments);
        Assert.Equal(_soprano.Id, Assert.Single(result.Value.Shortages).SkillId);
    }

    [Fact]
    public async Task GetByEvent_NoRosterYet_ReturnsRosterNotFound_Async()
    {
        Assert.Equal(ErrorCodes.RosterNotFound, (await _sut.GetByEventAsync(_event.Id, _ct)).Code);
    }

    [Fact]
    public async Task GetByEvent_NoApprovedSongList_ReturnsRosterWithoutShortages_Async()
    {
        ExistingRoster();
        _repository.GetApprovedSongListAsync(_event.Id, _ct).Returns((SongList?)null);

        var result = await _sut.GetByEventAsync(_event.Id, _ct);

        Assert.True(result.IsSuccess);
        Assert.Empty(result.Value!.Shortages);
    }

    [Fact]
    public async Task Suggest_KeepsReplacedLinesAndDoesNotPickReplacedMemberAgain_Async()
    {
        var roster = ExistingRoster(RosterStatus.Suggested);
        var replaced = new RosterAssignment
        {
            MemberId = _binh, SkillId = _soprano.Id, SongListItemId = _entrance.Id,
            Source = AssignmentSource.Suggested, Status = RosterAssignmentStatus.Replaced,
        };
        roster.Assignments.Add(replaced);

        await SuggestAsync();

        Assert.Contains(replaced, roster.Assignments);
        Assert.Equal([_chi, _an], roster.Assignments
            .Where(x => x.SkillId == _soprano.Id && x.Status == RosterAssignmentStatus.Active).Select(x => x.MemberId));
    }

    // --- Manual adjustment (UC-25b) ---

    private void MemberIs(Guid memberId, bool confirmed = true, MemberStatus status = MemberStatus.Active, Gender? gender = null)
    {
        var member = new MemberProfile { Id = memberId, Status = status, User = new User { Gender = gender } };
        if (confirmed) member.EventParticipations.Add(new EventParticipation { MemberId = memberId, EventId = _event.Id });
        _repository.GetMemberForAssignmentAsync(memberId, _event.Id, _ct).Returns(member);
    }

    /// <summary>Existing roster, reachable by assignment id like the repository does, returning its Active lines as DTO source.</summary>
    private ServiceRoster RosterWith(RosterStatus status, params RosterAssignment[] assignments)
    {
        var roster = ExistingRoster(status);
        roster.LiturgicalEvent = _event;
        foreach (var a in assignments)
        {
            a.Id = a.Id == Guid.Empty ? Guid.NewGuid() : a.Id;
            a.RosterId = roster.Id;
            roster.Assignments.Add(a);
            _repository.GetRosterByAssignmentAsync(a.Id, _ct).Returns(roster);
        }

        _repository.GetAssignmentsAsync(roster.Id, _ct)
            .Returns(_ => roster.Assignments.Where(x => x.Status == RosterAssignmentStatus.Active).ToList());
        return roster;
    }

    private RosterAssignment SopranoLine(Guid memberId) =>
        new() { MemberId = memberId, SkillId = _soprano.Id, SongListItemId = _entrance.Id, Source = AssignmentSource.Suggested };

    private Task<Result<RosterAssignmentDto>> AddAsync(Guid memberId, Guid? skillId = null) =>
        _sut.AddAssignmentAsync(new CreateRosterAssignmentRequest
        {
            EventId = _event.Id, SongListItemId = _entrance.Id, SkillId = skillId ?? _soprano.Id, MemberId = memberId,
        }, _ct);

    [Theory]
    [InlineData(8, false, true)] // 08:00–09:00 rehearsal touches a 09:00 Mass held for its first minute
    [InlineData(8, true, false)] // a warm-up for this very Mass is no clash
    [InlineData(7, false, false)]
    public async Task AddAssignment_ChoirRehearsingAtTheEventTime_IsAddedButFlagged_Async(
        int rehearsalStartHour, bool forThisEvent, bool flagged)
    {
        _event.Time = new TimeOnly(8, 30);
        RosterWith(RosterStatus.Suggested);
        MemberIs(_an);
        RehearsesAt(_an, rehearsalStartHour, forThisEvent);

        var result = await AddAsync(_an);

        Assert.True(result.IsSuccess);
        Assert.Equal(flagged, result.Value!.HasRehearsalConflict);
    }

    [Theory]
    [InlineData(10, false, 0, true)] // inside the 120 minutes the Mass is taken to last
    [InlineData(11, false, 0, false)]
    [InlineData(11, true, 30, true)] // held elsewhere: 30 minutes of travel reach the 11:00 start
    public async Task GetRehearsalConflicts_ListsAssignedChoirMembersOfClashingEvents_Async(
        int rehearsalStartHour, bool elsewhere, int travelMinutes, bool listed)
    {
        _event.Time = new TimeOnly(9, 0);
        _event.LocationId = Guid.NewGuid();
        _settings.GetIntAsync(SystemSettingKeys.RosterEventOverlapMinutes, _ct).Returns(120);
        _settings.GetIntAsync(SystemSettingKeys.RosterDifferentLocationExtraMinutes, _ct).Returns(travelMinutes);
        var roster = new ServiceRoster { Id = Guid.NewGuid(), EventId = _event.Id, LiturgicalEvent = _event };
        RosterAssignment Line(Guid memberId) => new()
        {
            MemberId = memberId, Roster = roster, Member = new MemberProfile { User = new User { FullName = "x" } },
        };
        // Chi serves too but is not in the rehearsing choir.
        _repository.GetActiveLinesBetweenAsync(default, default, default).ReturnsForAnyArgs([Line(_an), Line(_an), Line(_chi)]);
        var start = VietnamTime.ToUtc(_event.EventDate.ToDateTime(new TimeOnly(rehearsalStartHour, 0)));

        var conflicts = await _sut.GetRehearsalConflictsAsync(
            [_an], null, elsewhere ? Guid.NewGuid() : _event.LocationId, start, start.AddHours(1), _ct);

        Assert.Equal(listed ? [(_an, _event.Id)] : [], conflicts.Select(x => (x.MemberId, x.EventId)));
    }

    [Fact]
    public async Task AddAssignment_EligibleMember_AddsManualLine_Async()
    {
        var roster = RosterWith(RosterStatus.Suggested);
        MemberIs(_an);

        var result = await AddAsync(_an);

        var line = Assert.Single(roster.Assignments);
        Assert.Equal(AssignmentSource.Manual, line.Source);
        Assert.Equal(RosterAssignmentStatus.Active, line.Status);
        Assert.Equal(line.Id, result.Value!.Id);
        await _repository.Received(1).SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task AddAssignment_BeyondRequiredCount_IsAllowed_Async()
    {
        RosterWith(RosterStatus.Suggested, SopranoLine(_binh), SopranoLine(_chi));
        MemberIs(_an);

        Assert.True((await AddAsync(_an)).IsSuccess);
    }

    [Fact]
    public async Task AddAssignment_NoRosterYet_CreatesDraftRoster_Async()
    {
        ServiceRoster? added = null;
        await _repository.AddAsync(Arg.Do<ServiceRoster>(x => added = x), _ct);
        _repository.GetAssignmentsAsync(Arg.Any<Guid>(), _ct).Returns(_ => added!.Assignments.ToList());
        MemberIs(_an);

        var result = await AddAsync(_an);

        Assert.True(result.IsSuccess);
        Assert.Equal(RosterStatus.Draft, added!.Status);
        Assert.Single(added.Assignments);
    }

    [Fact]
    public async Task AddAssignment_SkillNotRequiredBySong_ReturnsPersonnelRequirementNotFound_Async()
    {
        MemberIs(_an);

        Assert.Equal(ErrorCodes.PersonnelRequirementNotFound, (await AddAsync(_an, Guid.NewGuid())).Code);
    }

    [Fact]
    public async Task AddAssignment_MemberWithoutTheSkill_IsAddedButFlagged_Async()
    {
        var roster = RosterWith(RosterStatus.Draft);
        MemberIs(_an);

        var result = await AddAsync(_an);

        Assert.True(result.IsSuccess);
        Assert.False(result.Value!.HasApprovedSkill);
        Assert.Equal(_an, Assert.Single(roster.Assignments).MemberId);
    }

    [Theory]
    [InlineData(Gender.Male, ErrorCodes.MemberSkillGenderMismatch)]
    [InlineData(null, ErrorCodes.MemberSkillGenderRequired)]
    public async Task AddAssignment_MemberNotFittingSkillGender_IsRejected_Async(Gender? memberGender, string code)
    {
        RosterWith(RosterStatus.Suggested);
        MemberIs(_an, gender: memberGender);
        _repository.GetSkillGenderAsync(_soprano.Id, _ct).Returns(Gender.Female);

        var result = await AddAsync(_an);

        Assert.Equal(code, result.Code);
    }

    [Fact]
    public async Task AddAssignment_InstrumentOnASong_IsAllowed_Async()
    {
        RosterWith(RosterStatus.Suggested);
        MemberIs(_an);
        _guitar.CategoryId = SkillCategoryIds.Instrument;

        var result = await AddAsync(_an, _guitar.Id);

        Assert.True(result.IsSuccess);
    }

    [Fact]
    public async Task AddAssignment_ParticipationNotConfirmed_ReturnsNotConfirmed_Async()
    {
        MemberIs(_an, confirmed: false);

        Assert.Equal(ErrorCodes.RosterAssignmentMemberNotConfirmed, (await AddAsync(_an)).Code);
    }

    [Fact]
    public async Task AddAssignment_MemberAlreadyHoldsSlot_ReturnsDuplicate_Async()
    {
        RosterWith(RosterStatus.Suggested, SopranoLine(_an));
        MemberIs(_an);

        Assert.Equal(ErrorCodes.RosterAssignmentDuplicate, (await AddAsync(_an)).Code);
    }

    [Theory]
    [InlineData(7, 120, false)] // exactly the window apart: two Masses back to back are fine
    [InlineData(7, 121, true)]
    [InlineData(9, 0, true)] // 0 still refuses the same start
    [InlineData(8, 0, false)]
    public async Task AddAssignment_MemberServingAnotherEventNearby_ReturnsTimeConflict_Async(
        int otherStartHour, int overlapMinutes, bool conflict)
    {
        _event.Time = new TimeOnly(9, 0);
        _settings.GetIntAsync(SystemSettingKeys.RosterEventOverlapMinutes, _ct).Returns(overlapMinutes);
        RosterWith(RosterStatus.Suggested);
        ServesAnotherEventAt(_an, new TimeOnly(otherStartHour, 0));
        MemberIs(_an);

        var result = await AddAsync(_an);

        Assert.Equal(conflict ? ErrorCodes.RosterMemberTimeConflict : null, result.Code);
    }

    [Theory]
    [InlineData(0, false)]
    [InlineData(30, true)] // 120 + 30: a Mass elsewhere two hours earlier leaves no time to travel
    public async Task AddAssignment_MemberServingEventElsewhere_AddsTravelMinutes_Async(int extraMinutes, bool conflict)
    {
        _event.Time = new TimeOnly(9, 0);
        _settings.GetIntAsync(SystemSettingKeys.RosterEventOverlapMinutes, _ct).Returns(120);
        _settings.GetIntAsync(SystemSettingKeys.RosterDifferentLocationExtraMinutes, _ct).Returns(extraMinutes);
        RosterWith(RosterStatus.Suggested);
        ServesAnotherEventAt(_an, new TimeOnly(7, 0), elsewhere: true);
        MemberIs(_an);

        var result = await AddAsync(_an);

        Assert.Equal(conflict ? ErrorCodes.RosterMemberTimeConflict : null, result.Code);
    }

    [Fact]
    public async Task ManualEdits_FinalizedRoster_AreAllowedAndKeepItFinalized_Async()
    {
        var line = SopranoLine(_binh);
        var roster = RosterWith(RosterStatus.Finalized, line);
        MemberIs(_an);

        var added = await AddAsync(_an);
        var noted = await _sut.UpdateNoteAsync(line.Id, new UpdateRosterAssignmentNoteRequest { Note = "verse 2" }, _ct);
        var removed = await _sut.RemoveAssignmentAsync(line.Id, _ct);

        Assert.True(added.IsSuccess && noted.IsSuccess && removed.IsSuccess);
        Assert.Equal(_an, Assert.Single(roster.Assignments).MemberId);
        Assert.Equal(RosterStatus.Finalized, roster.Status);
        // Binh was never told of the line, so there is nothing to take back.
        await _notifications.DidNotReceiveWithAnyArgs().SendAsync(default!, _ct);
    }

    [Fact]
    public async Task ManualEdits_ServiceStartedToday_ReturnEventAlreadyPassed_ButFinalizeStaysOpen_Async()
    {
        var line = SopranoLineFor(_binh);
        var roster = RosterWith(RosterStatus.Suggested, line);
        _repository.GetRosterWithEventAsync(roster.Id, _ct).Returns(roster);
        _repository.GetRosterForNotificationAsync(roster.Id, _ct).Returns(roster);
        _repository.GetAssignmentsWithEligibilityAsync(roster.Id, _event.Id, _ct).Returns([line]);
        _event.EventDate = VietnamTime.Today;
        _event.Time = TimeOnly.MinValue;
        MemberIs(_an);

        string?[] codes =
        [
            (await SuggestAsync()).Code,
            (await AddAsync(_an)).Code,
            (await _sut.ReplaceAssignmentAsync(line.Id, new ReplaceRosterAssignmentRequest { MemberId = _an }, _ct)).Code,
            (await _sut.UpdateNoteAsync(line.Id, new UpdateRosterAssignmentNoteRequest(), _ct)).Code,
            (await _sut.RemoveAssignmentAsync(line.Id, _ct)).Code,
        ];
        var finalized = await _sut.FinalizeAsync(roster.Id, _ct);
        var notified = await _sut.SendNotificationsAsync(roster.Id, new SendRosterNotificationsRequest(), _ct);
        var reopened = await _sut.ReopenAsync(roster.Id, _ct);

        Assert.All(codes, x => Assert.Equal(ErrorCodes.LiturgicalEventAlreadyPassed, x));
        Assert.True(finalized.IsSuccess);
        Assert.NotEqual(ErrorCodes.LiturgicalEventAlreadyPassed, notified.Code);
        Assert.Equal(ErrorCodes.LiturgicalEventAlreadyPassed, reopened.Code);
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public async Task RemoveOrReplace_NotifiedMember_IsToldTheyLostTheLine_Async(bool replace)
    {
        var line = NotifiableLine(_binh, notifiedAt: DateTime.UtcNow.AddDays(-1));
        RosterWith(RosterStatus.Finalized, line);
        MemberIs(_an);

        var code = replace
            ? (await _sut.ReplaceAssignmentAsync(line.Id, new ReplaceRosterAssignmentRequest { MemberId = _an }, _ct)).Code
            : (await _sut.RemoveAssignmentAsync(line.Id, _ct)).Code;

        Assert.Null(code);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.Type == NotificationType.AssignmentNotice
                && x.RecipientUserIds.Single() == line.Member.UserId && x.Content.Contains("Soprano - Nhap le")),
            _ct);
    }

    [Fact]
    public async Task AddAssignment_MissingEvent_ReturnsEventNotFound_Async()
    {
        var result = await _sut.AddAssignmentAsync(new CreateRosterAssignmentRequest { EventId = Guid.NewGuid() }, _ct);

        Assert.Equal(ErrorCodes.LiturgicalEventNotFound, result.Code);
    }

    [Fact]
    public async Task ReplaceAssignment_KeepsOldLineAsReplacedAndLinksNewOne_Async()
    {
        var old = SopranoLine(_binh);
        var roster = RosterWith(RosterStatus.Suggested, old);
        MemberIs(_an);

        var result = await _sut.ReplaceAssignmentAsync(old.Id, new ReplaceRosterAssignmentRequest { MemberId = _an }, _ct);

        var replacement = Assert.Single(roster.Assignments, x => x.Status == RosterAssignmentStatus.Active);
        Assert.Equal(_an, replacement.MemberId);
        Assert.Equal(AssignmentSource.Manual, replacement.Source);
        Assert.Equal((old.SkillId, old.SongListItemId), (replacement.SkillId, replacement.SongListItemId));
        Assert.Equal(RosterAssignmentStatus.Replaced, old.Status);
        Assert.Same(replacement, old.ReplacedByAssignment);
        Assert.Equal(replacement.Id, result.Value!.Id);
    }

    [Fact]
    public async Task ReplaceAssignment_MemberServingAnotherEventNearby_ReturnsTimeConflictAndKeepsOldLine_Async()
    {
        var old = SopranoLine(_binh);
        RosterWith(RosterStatus.Suggested, old);
        ServesAnotherEventAt(_an, _event.Time);
        MemberIs(_an);

        var result = await _sut.ReplaceAssignmentAsync(old.Id, new ReplaceRosterAssignmentRequest { MemberId = _an }, _ct);

        Assert.Equal(ErrorCodes.RosterMemberTimeConflict, result.Code);
        Assert.Equal(RosterAssignmentStatus.Active, old.Status);
        await _repository.DidNotReceiveWithAnyArgs().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task ReplaceAssignment_FinalizedRoster_ReplacesTheLine_Async()
    {
        var old = SopranoLine(_binh);
        var roster = RosterWith(RosterStatus.Finalized, old);
        MemberIs(_an);

        var result = await _sut.ReplaceAssignmentAsync(old.Id, new ReplaceRosterAssignmentRequest { MemberId = _an }, _ct);

        Assert.True(result.IsSuccess);
        Assert.Equal(RosterAssignmentStatus.Replaced, old.Status);
        Assert.Equal(_an, roster.Assignments.Single(x => x.Status == RosterAssignmentStatus.Active).MemberId);
    }

    [Fact]
    public async Task ReplaceAssignment_AlreadyReplacedLine_ReturnsAssignmentNotFound_Async()
    {
        var old = SopranoLine(_binh);
        old.Status = RosterAssignmentStatus.Replaced;
        RosterWith(RosterStatus.Suggested, old);
        MemberIs(_an);

        var result = await _sut.ReplaceAssignmentAsync(old.Id, new ReplaceRosterAssignmentRequest { MemberId = _an }, _ct);

        Assert.Equal(ErrorCodes.RosterAssignmentNotFound, result.Code);
    }

    [Fact]
    public async Task ReplaceAssignment_InactiveMember_ReturnsMemberNotActive_Async()
    {
        var old = SopranoLine(_binh);
        RosterWith(RosterStatus.Suggested, old);
        MemberIs(_an, status: MemberStatus.Inactive);

        var result = await _sut.ReplaceAssignmentAsync(old.Id, new ReplaceRosterAssignmentRequest { MemberId = _an }, _ct);

        Assert.Equal(ErrorCodes.MemberNotActive, result.Code);
        Assert.Equal(RosterAssignmentStatus.Active, old.Status);
    }

    [Fact]
    public async Task RemoveAssignment_ActiveLine_RemovesIt_Async()
    {
        var line = SopranoLine(_binh);
        var roster = RosterWith(RosterStatus.Suggested, line);

        var result = await _sut.RemoveAssignmentAsync(line.Id, _ct);

        Assert.True(result.IsSuccess);
        Assert.Empty(roster.Assignments);
        await _repository.Received(1).SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task RemoveAssignment_Missing_ReturnsAssignmentNotFound_Async()
    {
        Assert.Equal(ErrorCodes.RosterAssignmentNotFound, (await _sut.RemoveAssignmentAsync(Guid.NewGuid(), _ct)).Code);
    }

    [Fact]
    public async Task RemoveAssignment_PastEvent_ReturnsEventAlreadyPassed_Async()
    {
        var line = SopranoLine(_binh);
        RosterWith(RosterStatus.Suggested, line);
        _event.EventDate = VietnamTime.Today.AddDays(-1);

        Assert.Equal(ErrorCodes.LiturgicalEventAlreadyPassed, (await _sut.RemoveAssignmentAsync(line.Id, _ct)).Code);
    }

    // --- Finalize (UC-26) ---

    /// <summary>Soprano line whose member is loaded the way GetAssignmentsWithEligibilityAsync loads it.</summary>
    private RosterAssignment SopranoLineFor(
        Guid memberId, MemberStatus status = MemberStatus.Active, bool skillApproved = true, bool confirmed = true)
    {
        var member = new MemberProfile { Id = memberId, Status = status, User = new User { FullName = "Member" } };
        if (skillApproved) member.MemberSkills.Add(new MemberSkill { MemberId = memberId, SkillId = _soprano.Id });
        if (confirmed) member.EventParticipations.Add(new EventParticipation { MemberId = memberId, EventId = _event.Id });

        var line = SopranoLine(memberId);
        line.Id = Guid.NewGuid();
        line.Member = member;
        line.Skill = _soprano;
        return line;
    }

    private ServiceRoster FinalizableRoster(RosterStatus status, params RosterAssignment[] lines)
    {
        var roster = ExistingRoster(status);
        roster.LiturgicalEvent = _event;
        _repository.GetRosterWithEventAsync(roster.Id, _ct).Returns(roster);
        _repository.GetAssignmentsWithEligibilityAsync(roster.Id, _event.Id, _ct).Returns(lines.ToList());
        return roster;
    }

    [Fact]
    public async Task Finalize_EligibleLinesWithShortage_LocksRosterAndReturnsShortage_Async()
    {
        var roster = FinalizableRoster(RosterStatus.Suggested, SopranoLineFor(_an), SopranoLineFor(_binh));

        var result = await _sut.FinalizeAsync(roster.Id, _ct);

        Assert.True(result.IsSuccess);
        Assert.Equal(RosterStatus.Finalized, roster.Status);
        Assert.Equal(_directorId, roster.FinalizedBy);
        Assert.NotNull(roster.FinalizedAt);
        Assert.Equal(RosterStatus.Finalized, result.Value!.Status);
        Assert.Equal(2, result.Value.Assignments.Count);
        var shortage = Assert.Single(result.Value.Shortages);
        Assert.Equal(_guitar.Id, shortage.SkillId);
        await _repository.Received(1).SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Finalize_NotifiesMembersNotToldYet_AndReturnsTheirStampedLines_Async()
    {
        var told = NotifiableLine(_an, notifiedAt: DateTime.UtcNow.AddDays(-1));
        var newcomer = NotifiableLine(_binh);
        var roster = FinalizableRoster(RosterStatus.Suggested, told, newcomer);
        foreach (var line in new[] { told, newcomer }) roster.Assignments.Add(line);
        _repository.GetRosterForNotificationAsync(roster.Id, _ct).Returns(roster);

        var result = await _sut.FinalizeAsync(roster.Id, _ct);

        Assert.True(result.IsSuccess);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.Type == NotificationType.AssignmentNotice
                && x.RecipientUserIds.Single() == newcomer.Member.UserId),
            _ct);
        Assert.All(result.Value!.Assignments, x => Assert.NotNull(x.NotifiedAt));
    }

    [Fact]
    public async Task Finalize_MissingRoster_ReturnsRosterNotFound_Async()
    {
        Assert.Equal(ErrorCodes.RosterNotFound, (await _sut.FinalizeAsync(Guid.NewGuid(), _ct)).Code);
    }

    [Fact]
    public async Task Finalize_AlreadyFinalized_ReturnsRosterAlreadyFinalized_Async()
    {
        var roster = FinalizableRoster(RosterStatus.Finalized, SopranoLineFor(_an));

        Assert.Equal(ErrorCodes.RosterAlreadyFinalized, (await _sut.FinalizeAsync(roster.Id, _ct)).Code);
    }

    [Fact]
    public async Task Finalize_PastEvent_ReturnsEventAlreadyPassed_Async()
    {
        var roster = FinalizableRoster(RosterStatus.Suggested, SopranoLineFor(_an));
        _event.EventDate = VietnamTime.Today.AddDays(-1);

        Assert.Equal(ErrorCodes.LiturgicalEventAlreadyPassed, (await _sut.FinalizeAsync(roster.Id, _ct)).Code);
    }

    [Fact]
    public async Task Finalize_NoApprovedSongList_ReturnsSongListNotApproved_Async()
    {
        var roster = FinalizableRoster(RosterStatus.Suggested, SopranoLineFor(_an));
        _repository.GetApprovedSongListAsync(_event.Id, _ct).Returns((SongList?)null);

        Assert.Equal(ErrorCodes.RosterSongListNotApproved, (await _sut.FinalizeAsync(roster.Id, _ct)).Code);
    }

    [Theory]
    [InlineData(MemberStatus.Inactive, true, true, ErrorCodes.MemberNotActive)]
    [InlineData(MemberStatus.Active, false, true, ErrorCodes.RosterAssignmentMemberSkillNotApproved)]
    [InlineData(MemberStatus.Active, true, false, ErrorCodes.RosterAssignmentMemberNotConfirmed)]
    public async Task Finalize_LineNoLongerEligible_ReturnsItsCodeAndKeepsRosterOpen_Async(
        MemberStatus status, bool skillApproved, bool confirmed, string expectedCode)
    {
        var invalid = SopranoLineFor(_binh, status, skillApproved, confirmed);
        var roster = FinalizableRoster(RosterStatus.Suggested, SopranoLineFor(_an), invalid);

        var result = await _sut.FinalizeAsync(roster.Id, _ct);

        Assert.Equal(expectedCode, result.Code);
        Assert.Contains(invalid.Id.ToString(), result.Message);
        Assert.Equal(invalid.Id.ToString(), result.Details!["assignmentId"]);
        Assert.Equal(RosterStatus.Suggested, roster.Status);
        await _repository.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Finalize_ManualLineWithoutTheSkill_LocksRosterAndFlagsTheLine_Async()
    {
        var handPicked = SopranoLineFor(_binh, skillApproved: false);
        handPicked.Source = AssignmentSource.Manual;
        var roster = FinalizableRoster(RosterStatus.Suggested, SopranoLineFor(_an), handPicked);

        var result = await _sut.FinalizeAsync(roster.Id, _ct);

        Assert.Equal(RosterStatus.Finalized, roster.Status);
        Assert.Equal([true, false], result.Value!.Assignments.Select(x => x.HasApprovedSkill));
    }

    [Fact]
    public async Task Finalize_MemberLeftTheServingChoirs_ReturnsMemberNotFoundAndKeepsRosterOpen_Async()
    {
        var leaver = SopranoLineFor(_binh);
        var roster = FinalizableRoster(RosterStatus.Suggested, SopranoLineFor(_an), leaver);
        _scope.GetEventMemberIdsAsync(_event.Id, _ct).Returns(new[] { _an });

        var result = await _sut.FinalizeAsync(roster.Id, _ct);

        Assert.Equal(ErrorCodes.MemberNotFound, result.Code);
        Assert.Contains(leaver.Id.ToString(), result.Message);
        Assert.Equal(RosterStatus.Suggested, roster.Status);
    }

    // --- Assignment notifications (UC-27) ---

    /// <summary>Soprano line on the entrance song, loaded the way GetRosterForNotificationAsync loads it.</summary>
    private RosterAssignment NotifiableLine(Guid memberId, DateTime? notifiedAt = null)
    {
        var line = SopranoLineFor(memberId);
        line.Member.UserId = Guid.NewGuid();
        line.SongListItem = _entrance;
        line.NotifiedAt = notifiedAt;
        return line;
    }

    private ServiceRoster NotifiableRoster(RosterStatus status, params RosterAssignment[] lines)
    {
        var roster = ExistingRoster(status);
        roster.LiturgicalEvent = _event;
        foreach (var line in lines) roster.Assignments.Add(line);
        _repository.GetRosterForNotificationAsync(roster.Id, _ct).Returns(roster);
        return roster;
    }

    private Task<Result> NotifyAsync(ServiceRoster roster, params Guid[] memberIds) =>
        _sut.SendNotificationsAsync(roster.Id, new SendRosterNotificationsRequest { MemberIds = [.. memberIds] }, _ct);

    [Fact]
    public async Task SendNotifications_SelectedMember_NotifiesOnlyThemAndStampsTheirLines_Async()
    {
        var an = NotifiableLine(_an);
        var binh = NotifiableLine(_binh);
        var roster = NotifiableRoster(RosterStatus.Finalized, an, binh);

        var result = await NotifyAsync(roster, _an);

        Assert.True(result.IsSuccess);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.Type == NotificationType.AssignmentNotice
                && x.RecipientUserIds.Single() == an.Member.UserId
                && x.Content.Contains("Soprano - Nhap le")
                && x.ReferenceId == _event.Id),
            _ct);
        Assert.NotNull(an.NotifiedAt);
        Assert.Null(binh.NotifiedAt);
        await _repository.Received(1).SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task SendNotifications_NoSelection_NotifiesOnlyMembersNotNotifiedYet_Async()
    {
        var an = NotifiableLine(_an, notifiedAt: DateTime.UtcNow.AddDays(-1));
        var binh = NotifiableLine(_binh);
        var roster = NotifiableRoster(RosterStatus.Finalized, an, binh);

        var result = await NotifyAsync(roster);

        Assert.True(result.IsSuccess);
        await _notifications.Received(1).SendAsync(Arg.Any<SendNotificationRequest>(), _ct);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.RecipientUserIds.Single() == binh.Member.UserId), _ct);
        Assert.NotNull(binh.NotifiedAt);
    }

    [Fact]
    public async Task SendNotifications_RosterNotFinalized_ReturnsRosterNotFinalized_Async()
    {
        var roster = NotifiableRoster(RosterStatus.Suggested, NotifiableLine(_an));

        Assert.Equal(ErrorCodes.RosterNotFinalized, (await NotifyAsync(roster, _an)).Code);
        await _notifications.DidNotReceive().SendAsync(Arg.Any<SendNotificationRequest>(), _ct);
    }

    [Fact]
    public async Task SendNotifications_MissingRoster_ReturnsRosterNotFound_Async()
    {
        var result = await _sut.SendNotificationsAsync(Guid.NewGuid(), new SendRosterNotificationsRequest(), _ct);

        Assert.Equal(ErrorCodes.RosterNotFound, result.Code);
    }

    [Fact]
    public async Task SendNotifications_MemberNotOnRoster_ReturnsAssignmentNotFoundAndSendsNothing_Async()
    {
        var roster = NotifiableRoster(RosterStatus.Finalized, NotifiableLine(_an));

        Assert.Equal(ErrorCodes.RosterAssignmentNotFound, (await NotifyAsync(roster, _an, _chi)).Code);
        await _notifications.DidNotReceive().SendAsync(Arg.Any<SendNotificationRequest>(), _ct);
    }

    [Fact]
    public async Task SendNotifications_PastEvent_ReturnsEventAlreadyPassed_Async()
    {
        var roster = NotifiableRoster(RosterStatus.Finalized, NotifiableLine(_an));
        _event.EventDate = VietnamTime.Today.AddDays(-1);

        Assert.Equal(ErrorCodes.LiturgicalEventAlreadyPassed, (await NotifyAsync(roster, _an)).Code);
    }

    // --- Reopen a finalized roster (B58) ---

    [Fact]
    public async Task Reopen_Finalized_GoesBackToDraft_ClearsBothLocks_AndTellsOnlyNotifiedMembers_Async()
    {
        var an = NotifiableLine(_an, notifiedAt: DateTime.UtcNow.AddDays(-1));
        var binh = NotifiableLine(_binh);
        var roster = NotifiableRoster(RosterStatus.Finalized, an, binh);
        roster.FinalizedAt = roster.WholeServiceFinalizedAt = DateTime.UtcNow.AddDays(-1);
        roster.FinalizedBy = Guid.NewGuid();

        var result = await _sut.ReopenAsync(roster.Id, _ct);

        Assert.True(result.IsSuccess);
        Assert.Equal(
            (RosterStatus.Draft, (DateTime?)null, (Guid?)null, (DateTime?)null),
            (roster.Status, roster.FinalizedAt, roster.FinalizedBy, roster.WholeServiceFinalizedAt));
        Assert.NotNull(an.NotifiedAt);
        await _repository.Received(1).SaveChangesAsync(_ct);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.Type == NotificationType.AssignmentNotice
                && x.RecipientUserIds.Single() == an.Member.UserId && x.ReferenceId == _event.Id),
            _ct);
    }

    [Fact]
    public async Task Reopen_OnlyWholeServiceLocked_ClearsThatLock_Async()
    {
        var roster = NotifiableRoster(RosterStatus.Draft, NotifiableLine(_an));
        roster.WholeServiceFinalizedAt = DateTime.UtcNow;

        Assert.True((await _sut.ReopenAsync(roster.Id, _ct)).IsSuccess);
        Assert.Null(roster.WholeServiceFinalizedAt);
        await _notifications.DidNotReceive().SendAsync(Arg.Any<SendNotificationRequest>(), _ct);
    }

    [Fact]
    public async Task Reopen_NotFinalized_ReturnsRosterNotFinalized_Async()
    {
        var roster = NotifiableRoster(RosterStatus.Suggested, NotifiableLine(_an));

        Assert.Equal(ErrorCodes.RosterNotFinalized, (await _sut.ReopenAsync(roster.Id, _ct)).Code);
        await _repository.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Reopen_NotTheLeadChoir_ReturnsScopeError_Async()
    {
        var roster = NotifiableRoster(RosterStatus.Finalized, NotifiableLine(_an));
        _scope.CheckCanLeadEventAsync(_event.Id, ErrorCodes.RosterNotFound, _ct).Returns(ErrorCodes.ChoirNotLead);

        Assert.Equal(ErrorCodes.ChoirNotLead, (await _sut.ReopenAsync(roster.Id, _ct)).Code);
        Assert.Equal(RosterStatus.Finalized, roster.Status);
    }

    [Fact]
    public async Task Reopen_CancelledEvent_ReturnsEventCancelled_Async()
    {
        var roster = NotifiableRoster(RosterStatus.Finalized, NotifiableLine(_an));
        _event.Status = EventStatus.Cancelled;

        Assert.Equal(ErrorCodes.LiturgicalEventCancelled, (await _sut.ReopenAsync(roster.Id, _ct)).Code);
        Assert.Equal(RosterStatus.Finalized, roster.Status);
    }

    // ---- Whole-service requirements (organist, conductor...) ----

    [Fact]
    public async Task WholeServiceVocal_CanBeAddedAndFinalized_Async()
    {
        _soprano.CategoryId = SkillCategoryIds.Vocal;
        _event.PersonnelRequirements.Add(new() { SkillId = _soprano.Id, Skill = _soprano, RequiredCount = 1 });
        MemberIs(_an);
        RosterWith(RosterStatus.Draft);
        Assert.True((await _sut.AddAssignmentAsync(new()
            { EventId = _event.Id, SkillId = _soprano.Id, MemberId = _an }, _ct)).IsSuccess);
        var line = SopranoLineFor(_an);
        line.SongListItemId = null;
        var roster = FinalizableRoster(RosterStatus.Draft, line);
        Assert.True((await _sut.FinalizeWholeServiceAsync(roster.Id, _ct)).IsSuccess);
        Assert.True((await _sut.FinalizeAsync(roster.Id, _ct)).IsSuccess);
    }

    [Theory]
    [InlineData(true, true)]
    [InlineData(false, true)]
    [InlineData(true, false)]
    [InlineData(false, false)]
    public async Task SameCategory_OverlappingScopes_BlockedBothWays_Async(bool wholeFirst, bool vocal)
    {
        _soprano.CategoryId = _guitar.CategoryId = vocal ? SkillCategoryIds.Vocal : SkillCategoryIds.Instrument;
        _event.PersonnelRequirements.Add(new() { SkillId = _guitar.Id, Skill = _guitar, RequiredCount = 1 });
        var line = SopranoLineFor(_an);
        if (wholeFirst) line.SongListItemId = null;
        RosterWith(RosterStatus.Draft, line);
        MemberIs(_an);
        var result = await _sut.AddAssignmentAsync(new() { EventId = _event.Id, MemberId = _an,
            SkillId = _guitar.Id, SongListItemId = wholeFirst ? _entrance.Id : null }, _ct);
        Assert.Equal(vocal ? ErrorCodes.RosterAssignmentVocalConflict : ErrorCodes.RosterAssignmentInstrumentConflict, result.Code);
        await _repository.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task ManualInstrumentWithWholeServiceVocal_WarnsOnBothLines_Async()
    {
        _soprano.CategoryId = SkillCategoryIds.Vocal;
        _guitar.CategoryId = SkillCategoryIds.Instrument;
        var line = SopranoLineFor(_an);
        line.SongListItemId = null;
        var roster = RosterWith(RosterStatus.Draft, line);
        // The repository includes the skill on every returned row.
        _repository.GetAssignmentsAsync(roster.Id, _ct).Returns(_ =>
        {
            roster.Assignments.Single(a => a.SkillId == _guitar.Id).Skill = _guitar;
            return roster.Assignments.ToList();
        });
        MemberIs(_an);
        Assert.True((await AddAsync(_an, _guitar.Id)).Value!.HasRoleConflict);
        Assert.All((await _sut.GetByEventAsync(_event.Id, _ct)).Value!.Assignments, a => Assert.True(a.HasRoleConflict));
    }

    [Fact]
    public async Task Suggest_WholeVocalCoversSongsAndBlocksInstrument_Async()
    {
        _soprano.CategoryId = SkillCategoryIds.Vocal;
        _guitar.CategoryId = SkillCategoryIds.Instrument;
        var roster = ExistingRoster();
        _event.PersonnelRequirements.Add(new() { SkillId = _soprano.Id, Skill = _soprano, RequiredCount = 3 });
        var result = await SuggestAsync();
        Assert.Equal(3, roster.Assignments.Count);
        Assert.All(roster.Assignments, a => Assert.Null(a.SongListItemId));
        Assert.Equal(_guitar.Id, Assert.Single(result.Value!.Shortages).SkillId);
    }

    [Fact]
    public async Task Shortage_UsesActualWholeServiceCount_Async()
    {
        _event.PersonnelRequirements.Add(new() { SkillId = _soprano.Id, Skill = _soprano, RequiredCount = 5 });
        _entrance.PersonnelRequirements.Single(x => x.SkillId == _soprano.Id).RequiredCount = 6;
        ExistingRoster();
        var result = await SuggestAsync();
        var shortage = Assert.Single(result.Value!.Shortages, x => x.SongListItemId == _entrance.Id);
        Assert.Equal(3, shortage.RequiredCount - shortage.AssignedCount);
        Assert.Equal(3, Assert.Single((await _sut.GetShortagesAsync(_event.Id, _ct)).Value!,
            x => x.SongListItemId == _entrance.Id).RequiredCount);
    }

    [Fact]
    public async Task WholeVocalAndDifferentSongPart_BlockReplacementAndBothFinalizations_Async()
    {
        _soprano.CategoryId = SkillCategoryIds.Vocal;
        _event.PersonnelRequirements.Add(new() { SkillId = _soprano.Id, Skill = _soprano, RequiredCount = 1 });
        var whole = SopranoLineFor(_an);
        whole.SongListItemId = null;
        var part = SopranoLineFor(_binh);
        part.Skill = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Alto" };
        part.SkillId = part.Skill.Id;
        part.Source = AssignmentSource.Manual;
        RosterWith(RosterStatus.Draft, whole, part);
        MemberIs(_an);
        var replace = await _sut.ReplaceAssignmentAsync(part.Id, new() { MemberId = _an }, _ct);
        Assert.Equal(ErrorCodes.RosterAssignmentVocalConflict, replace.Code);
        Assert.Equal(RosterAssignmentStatus.Active, part.Status);

        part.MemberId = _an;
        part.Member = whole.Member;
        var roster = FinalizableRoster(RosterStatus.Draft, part, whole);
        Assert.Equal(ErrorCodes.RosterAssignmentVocalConflict, (await _sut.FinalizeWholeServiceAsync(roster.Id, _ct)).Code);
        Assert.Equal(ErrorCodes.RosterAssignmentVocalConflict, (await _sut.FinalizeAsync(roster.Id, _ct)).Code);
        await _repository.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Suggest_InstrumentAndVoiceShareOnePositionPerMemberPerSong_Async()
    {
        _guitar.CategoryId = SkillCategoryIds.Instrument;
        _soprano.CategoryId = SkillCategoryIds.Vocal;
        var second = new SongListItem { Id = Guid.NewGuid(), Song = new Song { Title = "Second hymn" } };
        second.PersonnelRequirements.Add(new() { SkillId = _soprano.Id, Skill = _soprano, RequiredCount = 1 });
        _songList.Items.Add(second);
        _repository.GetCandidateSkillsAsync(_event.Id, Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns(
            [new MemberSkill { MemberId = _an, SkillId = _guitar.Id }, new MemberSkill { MemberId = _an, SkillId = _soprano.Id }]);
        var roster = ExistingRoster();
        await SuggestAsync();
        Assert.Equal(_guitar.Id, Assert.Single(roster.Assignments, a => a.SongListItemId == _entrance.Id).SkillId);
        Assert.Equal(_soprano.Id, Assert.Single(roster.Assignments, a => a.SongListItemId == second.Id).SkillId);
    }

    [Fact]
    public async Task Suggest_WholeServiceLoadCountsEveryApprovedSong_Async()
    {
        var roster = ExistingRoster();
        _songList.Items.Add(new SongListItem { Id = Guid.NewGuid() });
        _entrance.PersonnelRequirements.Clear();
        _entrance.PersonnelRequirements.Add(new() { SkillId = _soprano.Id, Skill = _soprano, RequiredCount = 1 });
        roster.Assignments.Add(new() { MemberId = _binh, SkillId = _guitar.Id, Source = AssignmentSource.Manual });
        roster.Assignments.Add(new() { MemberId = _an, SkillId = _guitar.Id, Source = AssignmentSource.Manual,
            SongListItemId = _entrance.Id });
        _repository.GetCandidateSkillsAsync(_event.Id, Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns(
            [new MemberSkill { MemberId = _an, SkillId = _soprano.Id }, new MemberSkill { MemberId = _binh, SkillId = _soprano.Id }]);
        await SuggestAsync();
        Assert.Equal(_an, Assert.Single(roster.Assignments, a => a.SkillId == _soprano.Id).MemberId);
    }

    private void EventNeedsGuitar() =>
        _event.PersonnelRequirements.Add(new EventPersonnelRequirement { SkillId = _guitar.Id, Skill = _guitar, RequiredCount = 1 });

    [Fact]
    public async Task Suggest_WholeServiceRequirementWithoutApprovedSongList_StaffsItWithoutASong_Async()
    {
        var roster = ExistingRoster();
        EventNeedsGuitar();
        _repository.GetApprovedSongListAsync(_event.Id, _ct).Returns((SongList?)null);

        var result = await SuggestAsync();

        Assert.True(result.IsSuccess);
        var line = Assert.Single(roster.Assignments);
        Assert.Equal((_an, _guitar.Id, (Guid?)null), (line.MemberId, line.SkillId, line.SongListItemId));
    }

    [Fact]
    public async Task Suggest_SongRequirementOfAWholeServiceSkill_IsCoveredByTheWholeServiceLine_Async()
    {
        var roster = ExistingRoster();
        EventNeedsGuitar();

        var result = await SuggestAsync();

        // The entrance song also asks for a guitar, but the whole-service guitarist plays it.
        Assert.Null(Assert.Single(roster.Assignments, x => x.SkillId == _guitar.Id).SongListItemId);
        Assert.DoesNotContain(result.Value!.Shortages, x => x.SkillId == _guitar.Id);
    }

    [Fact]
    public async Task Suggest_MemberOnAManualSongLine_IsNotPickedForTheWholeServiceOfThatSkill_Async()
    {
        var roster = ExistingRoster();
        EventNeedsGuitar();
        _repository.GetCandidateSkillsAsync(_event.Id, Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns(
        [
            new MemberSkill { MemberId = _an, SkillId = _guitar.Id },
            new MemberSkill { MemberId = _binh, SkillId = _guitar.Id },
        ]);
        // Added by hand before the whole-service guitar was required.
        roster.Assignments.Add(new RosterAssignment
        {
            Id = Guid.NewGuid(), RosterId = roster.Id, MemberId = _an, SkillId = _guitar.Id, SongListItemId = _entrance.Id,
            Source = AssignmentSource.Manual,
        });

        await SuggestAsync();

        Assert.Equal(_binh, Assert.Single(roster.Assignments, x => x.SkillId == _guitar.Id && x.SongListItemId == null).MemberId);
    }

    [Fact]
    public async Task Suggest_ByRules_SpreadsSongLinesAcrossMembers_Async()
    {
        var roster = ExistingRoster();
        _entrance.PersonnelRequirements.Remove(_entrance.PersonnelRequirements.Single(x => x.SkillId == _guitar.Id));
        var offertory = new SongListItem { Id = Guid.NewGuid(), DisplayOrder = 1, Song = new Song { Title = "Dang le" } };
        offertory.PersonnelRequirements.Add(new SongPersonnelRequirement { SkillId = _soprano.Id, Skill = _soprano, RequiredCount = 1 });
        _songList.Items.Add(offertory);

        await SuggestAsync();

        // Binh and Chi already sing the entrance, so the offertory goes to An despite more recent services.
        Assert.Equal(_an, Assert.Single(roster.Assignments, x => x.SongListItemId == offertory.Id).MemberId);
    }

    [Fact]
    public async Task GetShortages_NoApprovedSongListButWholeServiceRequirement_ReturnsItsShortage_Async()
    {
        EventNeedsGuitar();
        _repository.GetApprovedSongListAsync(_event.Id, _ct).Returns((SongList?)null);

        var result = await _sut.GetShortagesAsync(_event.Id, _ct);

        var shortage = Assert.Single(result.Value!);
        Assert.Equal((_guitar.Id, (Guid?)null, 0), (shortage.SkillId, shortage.SongListItemId, shortage.AssignedCount));
    }

    [Fact]
    public async Task AddAssignment_WholeServiceLine_NeedsEventRequirementAndKeepsNote_Async()
    {
        var roster = RosterWith(RosterStatus.Suggested);
        MemberIs(_an);
        var request = new CreateRosterAssignmentRequest { EventId = _event.Id, SkillId = _guitar.Id, MemberId = _an, Note = "  intro  " };

        var missing = await _sut.AddAssignmentAsync(request, _ct);
        EventNeedsGuitar();
        var added = await _sut.AddAssignmentAsync(request, _ct);

        Assert.Equal(ErrorCodes.PersonnelRequirementNotFound, missing.Code);
        Assert.True(added.IsSuccess);
        var line = Assert.Single(roster.Assignments);
        Assert.Equal(((Guid?)null, "intro"), (line.SongListItemId, line.Note));
    }

    [Fact]
    public async Task UpdateNote_And_Replace_KeepOrClearTheRoleNote_Async()
    {
        var line = SopranoLine(_an);
        var roster = RosterWith(RosterStatus.Suggested, line);
        MemberIs(_binh);

        await _sut.UpdateNoteAsync(line.Id, new UpdateRosterAssignmentNoteRequest { Note = "Narrator" }, _ct);
        await _sut.ReplaceAssignmentAsync(line.Id, new ReplaceRosterAssignmentRequest { MemberId = _binh }, _ct);
        var replacement = roster.Assignments.Single(x => x.Status == RosterAssignmentStatus.Active);
        var keptNote = replacement.Note;
        _repository.GetRosterByAssignmentAsync(replacement.Id, _ct).Returns(roster);
        await _sut.UpdateNoteAsync(replacement.Id, new UpdateRosterAssignmentNoteRequest { Note = " " }, _ct);

        Assert.Equal(("Narrator", "Narrator"), (line.Note, keptNote));
        Assert.Null(replacement.Note);
    }

    // ---- Whole-service lines finalized ahead of the song list ----

    private RosterAssignment GuitarWholeServiceLine(Guid memberId)
    {
        var line = SopranoLineFor(memberId);
        line.SkillId = _guitar.Id;
        line.Skill = _guitar;
        line.SongListItemId = null;
        line.Member.MemberSkills.Add(new MemberSkill { MemberId = memberId, SkillId = _guitar.Id });
        return line;
    }

    [Fact]
    public async Task FinalizeWholeService_ChecksOnlyWholeServiceLines_ThenLocksThem_Async()
    {
        EventNeedsGuitar();
        var guitarist = GuitarWholeServiceLine(_an);
        var roster = FinalizableRoster(RosterStatus.Suggested, guitarist, SopranoLineFor(_binh, confirmed: false));
        roster.Assignments.Add(guitarist);
        _repository.GetRosterByAssignmentAsync(guitarist.Id, _ct).Returns(roster);

        var result = await _sut.FinalizeWholeServiceAsync(roster.Id, _ct);
        var again = await _sut.FinalizeWholeServiceAsync(roster.Id, _ct);
        var remove = await _sut.RemoveAssignmentAsync(guitarist.Id, _ct);

        // Finalizing early does not stop the director from removing the line by hand.
        // Binh's song line is no longer valid, but only the whole-service lines are checked at this step.
        Assert.True(result.IsSuccess);
        Assert.NotNull(roster.WholeServiceFinalizedAt);
        Assert.Equal(RosterStatus.Suggested, roster.Status);
        Assert.Equal(ErrorCodes.RosterAlreadyFinalized, again.Code);
        Assert.True(remove.IsSuccess);
    }

    [Fact]
    public async Task FinalizeWholeService_NoWholeServiceRequirement_ReturnsNoPersonnelRequirement_Async()
    {
        var roster = FinalizableRoster(RosterStatus.Suggested);

        Assert.Equal(ErrorCodes.RosterNoPersonnelRequirement, (await _sut.FinalizeWholeServiceAsync(roster.Id, _ct)).Code);
    }

    [Fact]
    public async Task Suggest_AfterWholeServiceFinalized_KeepsTheLockedLineAndPicksNoOther_Async()
    {
        EventNeedsGuitar();
        var roster = ExistingRoster();
        roster.WholeServiceFinalizedAt = DateTime.UtcNow;
        var locked = new RosterAssignment { Id = Guid.NewGuid(), MemberId = _chi, SkillId = _guitar.Id, Source = AssignmentSource.Suggested };
        roster.Assignments.Add(locked);

        await SuggestAsync();

        Assert.Same(locked, Assert.Single(roster.Assignments, x => x.SkillId == _guitar.Id));
    }

    [Fact]
    public async Task SendNotifications_OnlyWholeServiceFinalized_NotifiesOnlyWholeServiceLines_Async()
    {
        var guitarist = NotifiableLine(_an);
        guitarist.SongListItemId = null;
        guitarist.SongListItem = null;
        guitarist.SkillId = _guitar.Id;
        guitarist.Skill = _guitar;
        var soprano = NotifiableLine(_binh);
        var roster = NotifiableRoster(RosterStatus.Suggested, guitarist, soprano);
        var beforeLock = await NotifyAsync(roster);
        roster.WholeServiceFinalizedAt = DateTime.UtcNow;

        var result = await NotifyAsync(roster);

        Assert.Equal(ErrorCodes.RosterNotFinalized, beforeLock.Code);
        Assert.True(result.IsSuccess);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.RecipientUserIds.Single() == guitarist.Member.UserId && x.Content.Contains("Guitar (cả buổi lễ)")),
            _ct);
        Assert.Null(soprano.NotifiedAt);
    }

    // ---- Song needing more of a whole-service skill ----

    [Fact]
    public async Task Suggest_SongNeedsMoreThanWholeService_StaffsOnlyTheRestWithAnotherMember_Async()
    {
        var roster = ExistingRoster();
        EventNeedsGuitar();
        _entrance.PersonnelRequirements.Single(x => x.SkillId == _guitar.Id).RequiredCount = 2;
        _repository.GetCandidateSkillsAsync(_event.Id, Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns(
        [
            new MemberSkill { MemberId = _an, SkillId = _guitar.Id },
            new MemberSkill { MemberId = _binh, SkillId = _guitar.Id },
        ]);

        var result = await SuggestAsync();

        // Binh (fewer recent services) plays guitar for the whole service; the song's second guitar must be someone else.
        Assert.Equal(_binh, Assert.Single(roster.Assignments, x => x.SkillId == _guitar.Id && x.SongListItemId == null).MemberId);
        Assert.Equal(_an, Assert.Single(roster.Assignments, x => x.SkillId == _guitar.Id && x.SongListItemId == _entrance.Id).MemberId);
        Assert.DoesNotContain(result.Value!.Shortages, x => x.SkillId == _guitar.Id);
    }

    [Fact]
    public async Task Suggest_SongNeedsMoreThanWholeService_NobodyElse_ReportsTheRestShort_Async()
    {
        ExistingRoster();
        EventNeedsGuitar();
        _entrance.PersonnelRequirements.Single(x => x.SkillId == _guitar.Id).RequiredCount = 2;

        var result = await SuggestAsync();

        // Only An plays guitar and already holds the whole service, so the song is one short, not two.
        var shortage = Assert.Single(result.Value!.Shortages, x => x.SkillId == _guitar.Id);
        Assert.Equal((_entrance.Id, 1, 0), (shortage.SongListItemId!.Value, shortage.RequiredCount, shortage.AssignedCount));
    }

    [Fact]
    public async Task ReplaceAssignment_WholeServiceLineAfterEarlyFinalization_IsAllowed_Async()
    {
        EventNeedsGuitar();
        var guitarist = GuitarWholeServiceLine(_an);
        var roster = FinalizableRoster(RosterStatus.Suggested, guitarist);
        roster.Assignments.Add(guitarist);
        _repository.GetRosterByAssignmentAsync(guitarist.Id, _ct).Returns(roster);
        _repository.GetAssignmentsAsync(roster.Id, _ct)
            .Returns(_ => roster.Assignments.Where(x => x.Status == RosterAssignmentStatus.Active).ToList());
        await _sut.FinalizeWholeServiceAsync(roster.Id, _ct);
        MemberIs(_binh);

        var result = await _sut.ReplaceAssignmentAsync(guitarist.Id, new ReplaceRosterAssignmentRequest { MemberId = _binh }, _ct);

        Assert.True(result.IsSuccess);
        var replacement = roster.Assignments.Single(x => x.Status == RosterAssignmentStatus.Active);
        Assert.Equal((_binh, (Guid?)null, (DateTime?)null), (replacement.MemberId, replacement.SongListItemId, replacement.NotifiedAt));
    }

    [Fact]
    public async Task AddAssignment_SameSkillWholeServiceAndSong_ReturnsDuplicateBothWays_Async()
    {
        EventNeedsGuitar();
        var wholeService = new RosterAssignment { MemberId = _an, SkillId = _guitar.Id, Source = AssignmentSource.Manual };
        var songLine = new RosterAssignment { MemberId = _binh, SkillId = _guitar.Id, SongListItemId = _entrance.Id, Source = AssignmentSource.Manual };
        RosterWith(RosterStatus.Suggested, wholeService, songLine);
        MemberIs(_an);
        MemberIs(_binh);

        var anOnSong = await _sut.AddAssignmentAsync(new CreateRosterAssignmentRequest
        {
            EventId = _event.Id, SongListItemId = _entrance.Id, SkillId = _guitar.Id, MemberId = _an,
        }, _ct);
        var binhOnWholeService = await _sut.AddAssignmentAsync(new CreateRosterAssignmentRequest
        {
            EventId = _event.Id, SkillId = _guitar.Id, MemberId = _binh,
        }, _ct);

        Assert.Equal(
            [ErrorCodes.RosterAssignmentDuplicate, ErrorCodes.RosterAssignmentDuplicate],
            new[] { anOnSong.Code, binhOnWholeService.Code });
    }
}
