using AutoMapper;
using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IRepositories;
using Harmonia.Application.Interfaces.IServices;
using Harmonia.Application.Services;
using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;
using NSubstitute;

namespace Harmonia.Application.Tests;

public class MemberProfileServiceTests
{
    private readonly IMemberProfileRepository _members = Substitute.For<IMemberProfileRepository>();
    private readonly ILiturgicalEventRepository _events = Substitute.For<ILiturgicalEventRepository>();
    private readonly IPracticeAssignmentRepository _assignments = Substitute.For<IPracticeAssignmentRepository>();
    private readonly IChoirScopeService _scope = ChoirScopeFakes.Unrestricted();
    private readonly IChoirService _choirService = Substitute.For<IChoirService>();
    private readonly MemberProfileService _sut;
    private readonly CancellationToken _ct = TestContext.Current.CancellationToken;
    private readonly Guid _userId = Guid.NewGuid();
    private readonly MemberProfile _member = new() { Id = Guid.NewGuid(), Status = MemberStatus.Active };
    private readonly SearchMyParticipationHistoryRequest _request = new();

    public MemberProfileServiceTests()
    {
        _sut = new MemberProfileService(_members, _events, _assignments, _scope, _choirService, Substitute.For<IMapper>());
        _members.GetByUserIdAsync(_userId, _ct).Returns(_member);
        _members.GetMembershipHistoryAsync(_member.Id, _ct).Returns([]);
    }

    [Fact]
    public async Task Search_ByEventOutsideTheDirectorsScope_ReturnsEventNotFound_Async()
    {
        var request = new SearchMemberProfilesRequest { EventId = Guid.NewGuid() };
        _scope.CanViewEventAsync(request.EventId.Value, _ct).Returns(false);

        var result = await _sut.SearchAsync(request, _ct);

        Assert.Equal(ErrorCodes.LiturgicalEventNotFound, result.Code);
        await _members.DidNotReceiveWithAnyArgs().SearchAsync(default, default!, default, default);
    }

    [Fact]
    public async Task Search_ByChoirTheDirectorDoesNotLead_ReturnsChoirNotFound_Async()
    {
        _scope.GetDirectedChoirIdsAsync(_ct).Returns([Guid.NewGuid()]);

        var result = await _sut.SearchAsync(new SearchMemberProfilesRequest { ChoirId = Guid.NewGuid() }, _ct);

        Assert.Equal(ErrorCodes.ChoirNotFound, result.Code);
        await _members.DidNotReceiveWithAnyArgs().SearchAsync(default, default!, default, default);
    }

    [Fact]
    public async Task Search_AsDirector_LimitsToDirectedChoirs_ButNotWhenFilteringByEvent_Async()
    {
        IReadOnlyCollection<Guid> directed = [Guid.NewGuid()];
        _scope.GetDirectedChoirIdsAsync(_ct).Returns(directed);
        _members.SearchAsync(default, default!, default, default).ReturnsForAnyArgs(new PagedList<MemberProfile>([], 1, 10, 0));
        var plain = new SearchMemberProfilesRequest();
        var byEvent = new SearchMemberProfilesRequest { EventId = Guid.NewGuid() };
        _scope.CanViewEventAsync(byEvent.EventId.Value, _ct).Returns(true);

        await _sut.SearchAsync(plain, _ct);
        await _sut.SearchAsync(byEvent, _ct);

        await _members.Received(1).SearchAsync(null, plain, directed, _ct);
        await _members.Received(1).SearchAsync(null, byEvent, null, _ct);
    }

    [Fact]
    public async Task GetById_MemberTheDirectorDoesNotManage_ReturnsNotFound_Async()
    {
        var directorId = Guid.NewGuid();
        _members.IsManagedByDirectorAsync(_member.Id, directorId, _ct).Returns(false);

        var result = await _sut.GetByIdAsync(directorId, _member.Id, _ct);

        Assert.Equal(ErrorCodes.MemberNotFound, result.Code);
        await _members.DidNotReceive().GetWithUserAsync(Arg.Any<Guid>(), _ct);
    }

    [Fact]
    public async Task Update_MemberTheDirectorDoesNotManage_ReturnsNotFound_AndSavesNothing_Async()
    {
        var directorId = Guid.NewGuid();
        _members.IsManagedByDirectorAsync(_member.Id, directorId, _ct).Returns(false);

        var result = await _sut.UpdateAsync(
            directorId, _member.Id, new UpdateMemberProfileRequest { Status = MemberStatus.Left }, _ct);

        Assert.Equal(ErrorCodes.MemberNotFound, result.Code);
        await _members.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Update_MemberTheDirectorManages_Saves_Async()
    {
        var directorId = Guid.NewGuid();
        _member.User = new User { Id = _userId, Role = new Role { Name = RoleNames.ChoirMember } };
        _members.IsManagedByDirectorAsync(_member.Id, directorId, _ct).Returns(true);
        _members.GetWithUserAsync(_member.Id, _ct).Returns(_member);

        var result = await _sut.UpdateAsync(
            directorId, _member.Id, new UpdateMemberProfileRequest { Status = MemberStatus.Inactive }, _ct);

        Assert.True(result.IsSuccess);
        Assert.Equal(MemberStatus.Inactive, _member.Status);
        await _members.Received(1).SaveChangesAsync(_ct);
    }

    [Theory]
    [InlineData(MemberStatus.Inactive, "chuyển sang tạm nghỉ")]
    [InlineData(MemberStatus.Left, "đã nghỉ")]
    public async Task Update_ActiveMemberStopsServing_DropsThemFromUpcomingEvents_Async(MemberStatus status, string reason)
    {
        var directorId = Guid.NewGuid();
        _member.User = new User { Id = _userId, FullName = "Anna", Role = new Role { Name = RoleNames.ChoirMember } };
        _members.IsManagedByDirectorAsync(_member.Id, directorId, _ct).Returns(true);
        _members.GetWithUserAsync(_member.Id, _ct).Returns(_member);

        await _sut.UpdateAsync(directorId, _member.Id, new UpdateMemberProfileRequest { Status = status }, _ct);

        await _choirService.Received(1).DropMemberFromUpcomingEventsAsync(_member.Id, "Anna", reason, _ct);
    }

    [Fact]
    public async Task Update_MemberAlreadyNotServing_DoesNotDropAgain_Async()
    {
        var directorId = Guid.NewGuid();
        _member.Status = MemberStatus.Inactive;
        _member.User = new User { Id = _userId, Role = new Role { Name = RoleNames.ChoirMember } };
        _members.IsManagedByDirectorAsync(_member.Id, directorId, _ct).Returns(true);
        _members.GetWithUserAsync(_member.Id, _ct).Returns(_member);

        await _sut.UpdateAsync(directorId, _member.Id, new UpdateMemberProfileRequest { Status = MemberStatus.Left }, _ct);

        await _choirService.DidNotReceiveWithAnyArgs().DropMemberFromUpcomingEventsAsync(default, default, default!, default);
    }

    [Theory]
    [InlineData(RoleNames.ChoirDirector)]
    [InlineData(RoleNames.ParishPriest)]
    public async Task Update_RetainedProfileOfAnotherRole_ReturnsNotActive_AndSavesNothing_Async(string roleName)
    {
        var directorId = Guid.NewGuid();
        _member.Status = MemberStatus.Inactive;
        _member.User = new User { Id = _userId, Role = new Role { Name = roleName } };
        _members.IsManagedByDirectorAsync(_member.Id, directorId, _ct).Returns(true);
        _members.GetWithUserAsync(_member.Id, _ct).Returns(_member);

        var result = await _sut.UpdateAsync(
            directorId, _member.Id, new UpdateMemberProfileRequest { Status = MemberStatus.Active }, _ct);

        Assert.Equal(ErrorCodes.MemberNotActive, result.Code);
        Assert.Equal(MemberStatus.Inactive, _member.Status);
        await _members.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task History_TransferAndReentry_CountOnlySessionsInsideMembershipPeriods_Async()
    {
        var start = DateTime.UtcNow.AddDays(-10);
        var first = new ChoirMembership { ChoirId = Guid.NewGuid() };
        var second = new ChoirMembership { ChoirId = Guid.NewGuid() };
        first.Join(start);
        first.Leave(start.AddHours(1));
        second.Join(start.AddHours(1));
        second.Leave(start.AddHours(2));
        first.Join(start.AddHours(3));
        _members.GetMembershipHistoryAsync(_member.Id, _ct).Returns([first, second]);
        Rehearsal Session(ChoirMembership membership, int hour) =>
            new() { ChoirId = membership.ChoirId, StartTime = start.AddHours(hour) };
        HistoryPage(new LiturgicalEvent
        {
            Rehearsals = [Session(first, -1), Session(first, 0), Session(first, 1), Session(second, 1),
                Session(second, 2), Session(first, 2), Session(first, 3), HeldRehearsal(AttendanceStatus.Late)],
        });
        _assignments.GetForMemberByEventsAsync(_member.Id, Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns([]);
        var history = Assert.Single((await _sut.GetMyHistoryAsync(_userId, _request, _ct)).Value!.Items);
        Assert.Equal((4, 1), (history.RehearsalsHeld, history.RehearsalsAttended));
    }

    private void HistoryPage(params LiturgicalEvent[] events) =>
        _events.GetHistoryForMemberAsync(_member.Id, _request, Arg.Any<DateOnly>(), _ct)
            .Returns(new PagedList<LiturgicalEvent>(events, 1, 20, events.Length));

    private static Rehearsal HeldRehearsal(params AttendanceStatus[] statuses) => new()
    {
        StartTime = DateTime.UtcNow.AddDays(-10),
        Attendances = statuses.Select(s => new RehearsalAttendance { Status = s }).ToList(),
    };

    [Fact]
    public async Task GetMyHistory_BuildsRowPerEvent_Async()
    {
        var tenor = new Skill { Name = "Tenor" };
        var served = new LiturgicalEvent
        {
            Id = Guid.NewGuid(), Title = "Christmas", LiturgicalSeason = new LiturgicalSeason { Name = "Christmas" },
            EventParticipations = [new EventParticipation { Status = ParticipationStatus.Confirmed }],
            ServiceRoster = new ServiceRoster
            {
                Status = RosterStatus.Finalized,
                Assignments = [new RosterAssignment { Skill = tenor }, new RosterAssignment { Skill = tenor }],
            },
            Rehearsals = [HeldRehearsal(AttendanceStatus.Late), HeldRehearsal(AttendanceStatus.Absent), HeldRehearsal()],
        };
        var declined = new LiturgicalEvent
        {
            Id = Guid.NewGuid(),
            EventParticipations = [new EventParticipation { Status = ParticipationStatus.Declined }],
            // Still a draft roster: listed but not served.
            ServiceRoster = new ServiceRoster { Status = RosterStatus.Draft, Assignments = [new RosterAssignment { Skill = tenor }] },
        };
        HistoryPage(served, declined);
        _assignments.GetForMemberByEventsAsync(_member.Id, Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns([
            new PracticeAssignment { EventId = served.Id, Submissions = [new PracticeSubmission { Status = SubmissionStatus.Passed }] },
            new PracticeAssignment { EventId = served.Id, Submissions = [new PracticeSubmission { Status = SubmissionStatus.NeedsRevision }] },
            new PracticeAssignment { EventId = served.Id },
        ]);

        var result = await _sut.GetMyHistoryAsync(_userId, _request, _ct);

        Assert.True(result.IsSuccess);
        var (first, second) = (result.Value!.Items[0], result.Value.Items[1]);
        Assert.Equal("Christmas", first.LiturgicalSeasonName);
        Assert.Equal(ParticipationStatus.Confirmed, first.ParticipationStatus);
        Assert.Equal(["Tenor"], first.ServedSkills);
        Assert.Equal((3, 1), (first.RehearsalsHeld, first.RehearsalsAttended));
        Assert.Equal((3, 1), (first.AssignmentsTotal, first.AssignmentsPassed));
        Assert.Equal(ParticipationStatus.Declined, second.ParticipationStatus);
        Assert.Empty(second.ServedSkills);
        Assert.Equal((0, 0), (second.AssignmentsTotal, second.RehearsalsHeld));
    }

    [Fact]
    public async Task GetMyHistory_QueriesOnlyTheCallersOwnRecords_Async()
    {
        HistoryPage();

        await _sut.GetMyHistoryAsync(_userId, _request, _ct);

        // The member id always comes from the caller's profile, never from the request.
        await _events.Received(1).GetHistoryForMemberAsync(_member.Id, _request, VietnamTime.Today, _ct);
        await _assignments.Received(1).GetForMemberByEventsAsync(_member.Id, Arg.Any<IReadOnlyCollection<Guid>>(), _ct);
    }

    [Fact]
    public async Task GetMyHistory_NoMemberProfile_ReturnsNotFound_Async()
    {
        var result = await _sut.GetMyHistoryAsync(Guid.NewGuid(), _request, _ct);

        Assert.Equal(ErrorCodes.MemberNotFound, result.Code);
        await _events.DidNotReceiveWithAnyArgs().GetHistoryForMemberAsync(default, null!, default, default);
    }
}
