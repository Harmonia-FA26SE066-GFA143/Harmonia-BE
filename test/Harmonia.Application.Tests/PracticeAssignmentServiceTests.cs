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

public class PracticeAssignmentServiceTests
{
    private readonly IPracticeAssignmentRepository _assignments = Substitute.For<IPracticeAssignmentRepository>();
    private readonly ILiturgicalEventRepository _events = Substitute.For<ILiturgicalEventRepository>();
    private readonly ISongRepository _songs = Substitute.For<ISongRepository>();
    private readonly IMusicMaterialRepository _materials = Substitute.For<IMusicMaterialRepository>();
    private readonly IGenericRepository<Skill> _skills = Substitute.For<IGenericRepository<Skill>>();
    private readonly IMemberProfileRepository _members = Substitute.For<IMemberProfileRepository>();
    private readonly IMemberSkillRepository _memberSkills = Substitute.For<IMemberSkillRepository>();
    private readonly IPracticeSubmissionRepository _submissions = Substitute.For<IPracticeSubmissionRepository>();
    private readonly INotificationService _notifications = Substitute.For<INotificationService>();
    private readonly IFileStorageService _storage = Substitute.For<IFileStorageService>();
    private readonly ISystemSettingService _settings = Substitute.For<ISystemSettingService>();
    private readonly IChoirScopeService _scope = ChoirScopeFakes.Unrestricted();
    private readonly IPracticeAudioScorer _scorer = Substitute.For<IPracticeAudioScorer>();
    private readonly IPracticeScoreCommentService _comments = Substitute.For<IPracticeScoreCommentService>();
    private readonly IScoreTimelineReader _timeline = Substitute.For<IScoreTimelineReader>();
    private readonly PracticeAssignmentService _sut;
    private readonly CancellationToken _ct = TestContext.Current.CancellationToken;

    private readonly MemberProfile _activeMember = new() { Id = Guid.NewGuid(), UserId = Guid.NewGuid(), Status = MemberStatus.Active };
    private readonly MemberProfile _leftMember = new() { Id = Guid.NewGuid(), UserId = Guid.NewGuid(), Status = MemberStatus.Left };
    private readonly Skill _soprano = new() { Id = Guid.NewGuid(), Name = "Soprano" };

    public PracticeAssignmentServiceTests()
    {
        _assignments.GetVocalSkillsForMemberAsync(Arg.Any<Guid>(), Arg.Any<Guid>(), _ct).Returns([]);
        _assignments.TrySavePassageChangesAsync(Arg.Any<Guid>(), _ct).Returns(true);
        var mapper = new MapperConfiguration(cfg =>
            {
                cfg.AddProfile<PracticeAssignmentProfile>();
                cfg.AddProfile<PracticeSubmissionProfile>();
                cfg.AddProfile<PracticeFeedbackProfile>();
            }, NullLoggerFactory.Instance)
            .CreateMapper();
        _sut = new PracticeAssignmentService(
            _assignments, _events, _songs, _materials, _skills, _members, _memberSkills, _submissions,
            _notifications, _storage, _settings, _scope, _scorer, _comments, _timeline, mapper);
        // Passes the score through; PracticeScoreCommentServiceTests covers the comment.
        _comments.AddCommentAsync(
                Arg.Any<Result<PracticeAudioScoreResponse>>(), Arg.Any<string>(), Arg.Any<string?>(), Arg.Any<CancellationToken>())
            .Returns(call => call.Arg<Result<PracticeAudioScoreResponse>>());

        _storage.UploadAsync(default!, default!, default!, default, default)
            .ReturnsForAnyArgs(Result<FileUploadResponse>.Success(new FileUploadResponse(StoredAudio, "unused")));
        _storage.DeleteAsync(default!, default, default).ReturnsForAnyArgs(Result.Success());
        _storage.GetSignedUrl(Arg.Any<string>()).Returns(call => $"signed:{call.Arg<string>()}");
        _submissions.TryAddAsync(Arg.Any<PracticeSubmission>(), _ct).Returns(true);

        // Run the service's predicate over in-memory rows, so the Active filter is exercised too.
        MemberProfile[] members = [_activeMember, _leftMember];
        _members.ListAsync(Arg.Any<Expression<Func<MemberProfile, bool>>>(), _ct)
            .Returns(ci => members.Where(ci.Arg<Expression<Func<MemberProfile, bool>>>().Compile()).ToList());
        // Both members are in the assignment's choir; the Active filter still drops the one who left.
        _scope.GetChoirMemberIdsAsync(Arg.Any<Guid?>(), _ct).Returns([_activeMember.Id, _leftMember.Id]);
        _skills.ListAsync(Arg.Any<Expression<Func<Skill, bool>>>(), _ct)
            .Returns(ci => new[] { _soprano }.Where(ci.Arg<Expression<Func<Skill, bool>>>().Compile()).ToList());
    }

    private static CreatePracticeAssignmentRequest Request(AssignmentScope scope) => new()
    {
        ChoirId = Guid.NewGuid(),
        Title = "Learn the entrance hymn",
        Scope = scope,
        DueDate = DateTime.UtcNow.AddDays(3),
    };

    private async Task AssertNothingSavedAsync()
    {
        await _assignments.DidNotReceive().AddAsync(Arg.Any<PracticeAssignment>(), Arg.Any<CancellationToken>());
        await _notifications.DidNotReceive().SendAsync(Arg.Any<SendNotificationRequest>(), Arg.Any<CancellationToken>());
    }

    [Fact]
    public async Task Search_ByChoirTheDirectorDoesNotLead_ReturnsChoirNotFound_Async()
    {
        _scope.GetDirectedChoirIdsAsync(_ct).Returns([Guid.NewGuid()]);

        var result = await _sut.SearchAsync(new SearchPracticeAssignmentsRequest { ChoirId = Guid.NewGuid() }, _ct);

        Assert.Equal(ErrorCodes.ChoirNotFound, result.Code);
        await _assignments.DidNotReceiveWithAnyArgs().SearchAsync(default!, default, default);
    }

    [Fact]
    public async Task Create_AllScope_SavesWithoutTargetsAndNotifiesActiveMembers_Async()
    {
        var result = await _sut.CreateAsync(Request(AssignmentScope.All), _ct);

        Assert.True(result.IsSuccess);
        Assert.Empty(result.Value!.SkillIds);
        Assert.Empty(result.Value.MemberIds);
        await _assignments.Received(1).AddAsync(Arg.Is<PracticeAssignment>(x => x.Targets.Count == 0), _ct);
        await _assignments.Received(1).SaveChangesAsync(_ct);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x =>
                x.Type == NotificationType.AssignmentNotice
                && x.ReferenceType == nameof(PracticeAssignment)
                && x.ReferenceId == result.Value.Id
                && x.RecipientUserIds.SequenceEqual(new[] { _activeMember.UserId })),
            _ct);
    }

    [Fact]
    public async Task Create_SavesKind_DefaultsToAny_Async()
    {
        var instrument = Request(AssignmentScope.All);
        instrument.Kind = PracticeKind.Instrument;

        var result = await _sut.CreateAsync(instrument, _ct);
        await _sut.CreateAsync(Request(AssignmentScope.All), _ct);

        Assert.Equal(PracticeKind.Instrument, result.Value!.Kind);
        await _assignments.Received(1).AddAsync(Arg.Is<PracticeAssignment>(x => x.Kind == PracticeKind.Instrument), _ct);
        await _assignments.Received(1).AddAsync(Arg.Is<PracticeAssignment>(x => x.Kind == PracticeKind.Any), _ct);
    }

    [Fact]
    public async Task Create_SkillGroupScope_SavesSkillTargetsAndNotifiesSkillHoldersOfTheChoir_Async()
    {
        var holderUserId = _activeMember.UserId;
        var holderOutsideChoir = Guid.NewGuid();
        _memberSkills.GetActiveMemberUserIdsBySkillsAsync(
                Arg.Is<IReadOnlyCollection<Guid>>(x => x.SequenceEqual(new[] { _soprano.Id })), _ct)
            .Returns([holderUserId, holderOutsideChoir]);
        var request = Request(AssignmentScope.SkillGroup);
        request.SkillIds = [_soprano.Id, _soprano.Id];

        var result = await _sut.CreateAsync(request, _ct);

        Assert.True(result.IsSuccess);
        Assert.Equal([_soprano.Id], result.Value!.SkillIds);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.RecipientUserIds.SequenceEqual(new[] { holderUserId })), _ct);
    }

    [Fact]
    public async Task Create_IndividualScope_SavesMemberTargetsAndNotifiesThem_Async()
    {
        var request = Request(AssignmentScope.Individual);
        request.MemberIds = [_activeMember.Id];

        var result = await _sut.CreateAsync(request, _ct);

        Assert.True(result.IsSuccess);
        Assert.Equal([_activeMember.Id], result.Value!.MemberIds);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.RecipientUserIds.SequenceEqual(new[] { _activeMember.UserId })), _ct);
    }

    [Fact]
    public async Task Create_IndividualScope_MemberOutsideTheChoir_ReturnsMemberNotFound_Async()
    {
        _scope.GetChoirMemberIdsAsync(Arg.Any<Guid?>(), _ct).Returns([_leftMember.Id]);
        var request = Request(AssignmentScope.Individual);
        request.MemberIds = [_activeMember.Id];

        var result = await _sut.CreateAsync(request, _ct);

        Assert.Equal(ErrorCodes.MemberNotFound, result.Code);
        await AssertNothingSavedAsync();
    }

    [Fact]
    public async Task Create_AllScope_ChoirWithoutActiveMembers_ReturnsNoRecipients_Async()
    {
        _scope.GetChoirMemberIdsAsync(Arg.Any<Guid?>(), _ct).Returns([_leftMember.Id]);

        var result = await _sut.CreateAsync(Request(AssignmentScope.All), _ct);

        Assert.Equal(ErrorCodes.PracticeAssignmentNoRecipients, result.Code);
        await AssertNothingSavedAsync();
    }

    [Fact]
    public async Task Create_SkillGroupScope_NoSkillHolderInTheChoir_ReturnsNoRecipients_Async()
    {
        _memberSkills.GetActiveMemberUserIdsBySkillsAsync(Arg.Any<IReadOnlyCollection<Guid>>(), _ct).Returns([Guid.NewGuid()]);
        var request = Request(AssignmentScope.SkillGroup);
        request.SkillIds = [_soprano.Id];

        var result = await _sut.CreateAsync(request, _ct);

        Assert.Equal(ErrorCodes.PracticeAssignmentNoRecipients, result.Code);
        await AssertNothingSavedAsync();
    }

    [Fact]
    public async Task Create_AllScope_NotifiesOnlyActiveMembersOfTheChoir_Async()
    {
        var result = await _sut.CreateAsync(Request(AssignmentScope.All), _ct);

        Assert.True(result.IsSuccess);
        Assert.Equal(1, result.Value!.RecipientCount);
        await _notifications.Received(1).SendAsync(
            Arg.Is<SendNotificationRequest>(x => x.RecipientUserIds.SequenceEqual(new[] { _activeMember.UserId })), _ct);
    }

    // ---- Update / Delete (B59) ----

    private PracticeAssignment Existing()
    {
        var assignment = new PracticeAssignment
        {
            Id = Guid.NewGuid(), ChoirId = Guid.NewGuid(), Title = "Old", Scope = AssignmentScope.All,
            DueDate = DateTime.UtcNow.AddDays(1),
        };
        _assignments.GetForUpdateAsync(assignment.Id, _ct).Returns(assignment);
        return assignment;
    }

    [Fact]
    public async Task Update_ChangesTextAndDueDate_Async()
    {
        var assignment = Existing();
        var due = DateTime.UtcNow.AddDays(5);

        var result = await _sut.UpdateAsync(
            assignment.Id, new UpdatePracticeAssignmentRequest { Title = "New", Instruction = "Bars 1-8", DueDate = due }, _ct);

        Assert.True(result.IsSuccess);
        Assert.Equal(("New", "Bars 1-8", due), (assignment.Title, assignment.Instruction, assignment.DueDate));
        Assert.Null(result.Value!.RecipientCount);
        await _assignments.Received(1).SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Update_PassageWithOneInteractiveMaterial_SavesItsRevision_Async()
    {
        var assignment = Existing();
        var material = new MusicMaterial
        {
            Id = Guid.NewGuid(), MaterialType = MaterialType.InteractiveScore, FileRevision = 4, PlaybackNotesPublicId = "notes.json",
        };
        assignment.Materials.Add(new PracticeAssignmentMaterial { MaterialId = material.Id });
        _materials.ListAsync(Arg.Any<Expression<Func<MusicMaterial, bool>>>(), _ct)
            .Returns(call => new[] { material }.Where(call.Arg<Expression<Func<MusicMaterial, bool>>>().Compile()).ToList());
        _timeline.ReadAsync("signed:notes.json", _ct).Returns(Result<ScoreTimelineMetadata>.Success(new(
            new HashSet<string> { "P1" }, new Dictionary<int, (double, double)> { [2] = (1, 2), [3] = (2, 3) })));
        var request = new UpdatePracticeAssignmentRequest
        {
            Title = "Passage", DueDate = assignment.DueDate, FromMeasure = 2, ToMeasure = 3,
        };

        var result = await _sut.UpdateAsync(assignment.Id, request, _ct);

        Assert.True(result.IsSuccess, result.Code);
        Assert.Equal((2, 3, material.Id, 4),
            (result.Value!.FromMeasure, result.Value.ToMeasure, result.Value.ReferenceMaterialId, result.Value.ReferenceFileRevision));
        await _assignments.Received(1).TrySavePassageChangesAsync(assignment.Id, _ct);
    }

    [Fact]
    public async Task Update_PassageAfterSubmission_ReturnsConflict_Async()
    {
        var assignment = Existing();
        _assignments.HasSubmissionsAsync(assignment.Id, _ct).Returns(true);

        var result = await _sut.UpdateAsync(assignment.Id, new UpdatePracticeAssignmentRequest
        {
            Title = "Passage", DueDate = assignment.DueDate, FromMeasure = 2, ToMeasure = 3,
        }, _ct);

        Assert.Equal(ErrorCodes.PracticeAssignmentHasSubmissions, result.Code);
        await _assignments.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Update_KindLeftOut_KeepsIt_KindSent_ChangesIt_Async()
    {
        var assignment = Existing();
        assignment.Kind = PracticeKind.Vocal;
        var due = assignment.DueDate;

        await _sut.UpdateAsync(assignment.Id, new UpdatePracticeAssignmentRequest { Title = "T", DueDate = due }, _ct);
        Assert.Equal(PracticeKind.Vocal, assignment.Kind);

        await _sut.UpdateAsync(
            assignment.Id, new UpdatePracticeAssignmentRequest { Title = "T", DueDate = due, Kind = PracticeKind.Other }, _ct);
        Assert.Equal(PracticeKind.Other, assignment.Kind);
    }

    /// <summary>A published event two days ahead at 18:00 Vietnam time (11:00 UTC).</summary>
    private LiturgicalEvent EventInTwoDays()
    {
        var liturgicalEvent = new LiturgicalEvent
        {
            Id = Guid.NewGuid(), EventDate = VietnamTime.Today.AddDays(2), Time = new TimeOnly(18, 0),
            Status = EventStatus.Published,
        };
        _events.GetByIdAsync(liturgicalEvent.Id, _ct).Returns(liturgicalEvent);
        return liturgicalEvent;
    }

    private static DateTime StartUtc(LiturgicalEvent e) => VietnamTime.ToUtc(e.EventDate.ToDateTime(e.Time));

    [Fact]
    public async Task Create_DueAfterTheEventStarts_ReturnsDueDateAfterEvent_DueAtTheStartPasses_Async()
    {
        var liturgicalEvent = EventInTwoDays();
        var request = Request(AssignmentScope.All);
        request.EventId = liturgicalEvent.Id;
        request.DueDate = StartUtc(liturgicalEvent).AddMinutes(1);

        Assert.Equal(ErrorCodes.PracticeDueDateAfterEvent, (await _sut.CreateAsync(request, _ct)).Code);
        await AssertNothingSavedAsync();

        request.DueDate = StartUtc(liturgicalEvent);
        Assert.NotEqual(ErrorCodes.PracticeDueDateAfterEvent, (await _sut.CreateAsync(request, _ct)).Code);
    }

    [Fact]
    public async Task Update_MovesDueDatePastTheEvent_ReturnsDueDateAfterEvent_Async()
    {
        var assignment = Existing();
        assignment.EventId = EventInTwoDays().Id;

        var result = await _sut.UpdateAsync(
            assignment.Id, new UpdatePracticeAssignmentRequest { Title = "New", DueDate = DateTime.UtcNow.AddDays(5) }, _ct);

        Assert.Equal(ErrorCodes.PracticeDueDateAfterEvent, result.Code);
        await _assignments.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Update_KeepsAnOlderDueDateAfterTheEvent_StillSaves_Async()
    {
        var assignment = Existing();
        assignment.EventId = EventInTwoDays().Id;
        assignment.DueDate = DateTime.UtcNow.AddDays(5);

        var result = await _sut.UpdateAsync(
            assignment.Id, new UpdatePracticeAssignmentRequest { Title = "Renamed", DueDate = assignment.DueDate }, _ct);

        Assert.True(result.IsSuccess);
        Assert.Equal("Renamed", assignment.Title);
    }

    [Fact]
    public async Task Update_OverdueAssignmentKeepingItsDueDate_CanBeRetitled_Async()
    {
        var assignment = Existing();
        assignment.DueDate = DateTime.UtcNow.AddDays(-2);

        var result = await _sut.UpdateAsync(
            assignment.Id, new UpdatePracticeAssignmentRequest { Title = "Renamed", DueDate = assignment.DueDate }, _ct);

        Assert.True(result.IsSuccess);
        Assert.Equal("Renamed", assignment.Title);
    }

    [Fact]
    public async Task Update_DueDateMovedIntoThePast_ReturnsDueDateInPast_Async()
    {
        var assignment = Existing();

        var result = await _sut.UpdateAsync(
            assignment.Id, new UpdatePracticeAssignmentRequest { Title = "New", DueDate = DateTime.UtcNow.AddDays(-1) }, _ct);

        Assert.Equal(ErrorCodes.PracticeDueDateInPast, result.Code);
        await _assignments.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Update_AssignmentOfAnotherDirectorsChoir_ReturnsNotFound_Async()
    {
        var assignment = Existing();
        _scope.CanManageChoirAsync(assignment.ChoirId, _ct).Returns(false);

        var result = await _sut.UpdateAsync(
            assignment.Id, new UpdatePracticeAssignmentRequest { Title = "New", DueDate = DateTime.UtcNow.AddDays(5) }, _ct);

        Assert.Equal(ErrorCodes.PracticeAssignmentNotFound, result.Code);
        await _assignments.DidNotReceive().SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Delete_NobodySubmitted_RemovesIt_Async()
    {
        var assignment = Existing();

        Assert.True((await _sut.DeleteAsync(assignment.Id, _ct)).IsSuccess);
        _assignments.Received(1).Remove(assignment);
        await _assignments.Received(1).SaveChangesAsync(_ct);
    }

    [Fact]
    public async Task Delete_WithSubmissions_ReturnsHasSubmissions_AndKeepsIt_Async()
    {
        var assignment = Existing();
        _assignments.HasSubmissionsAsync(assignment.Id, _ct).Returns(true);

        Assert.Equal(ErrorCodes.PracticeAssignmentHasSubmissions, (await _sut.DeleteAsync(assignment.Id, _ct)).Code);
        _assignments.DidNotReceive().Remove(Arg.Any<PracticeAssignment>());
    }

    [Fact]
    public async Task Delete_Unknown_ReturnsNotFound_Async()
    {
        Assert.Equal(ErrorCodes.PracticeAssignmentNotFound, (await _sut.DeleteAsync(Guid.NewGuid(), _ct)).Code);
    }

    [Fact]
    public async Task Create_UnknownSkill_ReturnsSkillNotFound_Async()
    {
        var request = Request(AssignmentScope.SkillGroup);
        request.SkillIds = [_soprano.Id, Guid.NewGuid()];

        var result = await _sut.CreateAsync(request, _ct);

        Assert.Equal(ErrorCodes.SkillNotFound, result.Code);
        await AssertNothingSavedAsync();
    }

    [Fact]
    public async Task Create_InactiveSkill_ReturnsSkillInactive_Async()
    {
        _soprano.IsActive = false;
        var request = Request(AssignmentScope.SkillGroup);
        request.SkillIds = [_soprano.Id];

        var result = await _sut.CreateAsync(request, _ct);

        Assert.Equal(ErrorCodes.SkillInactive, result.Code);
        await AssertNothingSavedAsync();
    }

    [Fact]
    public async Task Create_MemberNotActive_ReturnsMemberNotFound_Async()
    {
        var request = Request(AssignmentScope.Individual);
        request.MemberIds = [_activeMember.Id, _leftMember.Id];

        var result = await _sut.CreateAsync(request, _ct);

        Assert.Equal(ErrorCodes.MemberNotFound, result.Code);
        await AssertNothingSavedAsync();
    }

    [Fact]
    public async Task Create_UnknownEvent_ReturnsEventNotFound_Async()
    {
        var request = Request(AssignmentScope.All);
        request.EventId = Guid.NewGuid();

        var result = await _sut.CreateAsync(request, _ct);

        Assert.Equal(ErrorCodes.LiturgicalEventNotFound, result.Code);
        await AssertNothingSavedAsync();
    }

    [Fact]
    public async Task Create_CancelledEvent_ReturnsEventCancelled_Async()
    {
        var cancelled = new LiturgicalEvent { Id = Guid.NewGuid(), Status = EventStatus.Cancelled };
        _events.GetByIdAsync(cancelled.Id, _ct).Returns(cancelled);
        var request = Request(AssignmentScope.All);
        request.EventId = cancelled.Id;

        var result = await _sut.CreateAsync(request, _ct);

        Assert.Equal(ErrorCodes.LiturgicalEventCancelled, result.Code);
        await AssertNothingSavedAsync();
    }

    [Fact]
    public async Task Create_UnknownSong_ReturnsSongNotFound_Async()
    {
        var request = Request(AssignmentScope.All);
        request.SongId = Guid.NewGuid();

        var result = await _sut.CreateAsync(request, _ct);

        Assert.Equal(ErrorCodes.SongNotFound, result.Code);
        await AssertNothingSavedAsync();
    }

    /// <summary>Runs the service's predicate over the given materials, like the database would.</summary>
    private void Materials(params MusicMaterial[] materials) =>
        _materials.ListAsync(Arg.Any<Expression<Func<MusicMaterial, bool>>>(), _ct)
            .Returns(ci => materials.Where(ci.Arg<Expression<Func<MusicMaterial, bool>>>().Compile()).ToList());

    [Fact]
    public async Task Create_MaterialOfAnotherSong_ReturnsMaterialNotFound_Async()
    {
        var song = new Song { Id = Guid.NewGuid(), Title = "Song", IsActive = true };
        var material = new MusicMaterial { Id = Guid.NewGuid(), SongId = Guid.NewGuid(), IsActive = true };
        _songs.GetByIdAsync(song.Id, _ct).Returns(song);
        Materials(material);
        var request = Request(AssignmentScope.All);
        request.SongId = song.Id;
        request.MaterialId = material.Id;

        var result = await _sut.CreateAsync(request, _ct);

        Assert.Equal(ErrorCodes.MaterialNotFound, result.Code);
        await AssertNothingSavedAsync();
    }

    [Fact]
    public async Task Create_SeveralMaterials_AttachesThemInOrder_AndTheFirstFillsMaterialId_Async()
    {
        var song = new Song { Id = Guid.NewGuid(), Title = "Song", IsActive = true };
        var sheet = new MusicMaterial { Id = Guid.NewGuid(), SongId = song.Id, IsActive = true };
        var audio = new MusicMaterial { Id = Guid.NewGuid(), SongId = song.Id, IsActive = true };
        _songs.GetByIdAsync(song.Id, _ct).Returns(song);
        Materials(sheet, audio);
        var request = Request(AssignmentScope.All);
        request.SongId = song.Id;
        request.MaterialIds = [audio.Id, sheet.Id, audio.Id];

        var result = await _sut.CreateAsync(request, _ct);

        Assert.Equal([audio.Id, sheet.Id], result.Value!.MaterialIds);
        Assert.Equal(audio.Id, result.Value.MaterialId);
        await _assignments.Received(1).AddAsync(
            Arg.Is<PracticeAssignment>(x => x.MaterialId == audio.Id
                && x.Materials.OrderBy(m => m.DisplayOrder).Select(m => m.MaterialId).SequenceEqual(new[] { audio.Id, sheet.Id })),
            _ct);
    }

    [Fact]
    public async Task Create_OneOfSeveralMaterialsDeleted_ReturnsMaterialNotFound_Async()
    {
        var sheet = new MusicMaterial { Id = Guid.NewGuid(), SongId = Guid.NewGuid(), IsActive = true };
        var deleted = new MusicMaterial { Id = Guid.NewGuid(), SongId = sheet.SongId, IsActive = false };
        Materials(sheet, deleted);
        var request = Request(AssignmentScope.All);
        request.MaterialIds = [sheet.Id, deleted.Id];

        var result = await _sut.CreateAsync(request, _ct);

        Assert.Equal(ErrorCodes.MaterialNotFound, result.Code);
        await AssertNothingSavedAsync();
    }

    // ---- Member's own assignments (UC-09) ----

    [Fact]
    public async Task GetMine_ReturnsMemberAssignmentsWithNewestSubmission_Async()
    {
        _members.GetByUserIdAsync(_activeMember.UserId, _ct).Returns(_activeMember);
        var request = new SearchMyPracticeAssignmentsRequest();
        var submittedAt = DateTime.UtcNow.AddHours(-1);
        var assignment = new PracticeAssignment
        {
            Id = Guid.NewGuid(),
            Title = "Learn the entrance hymn",
            Song = new Song { Title = "Entrance hymn" },
            Submissions =
            [
                new PracticeSubmission { AttemptNo = 1, Status = SubmissionStatus.NeedsRevision },
                new PracticeSubmission { AttemptNo = 2, Status = SubmissionStatus.Submitted, SubmittedAt = submittedAt },
            ],
        };
        _assignments.GetForMemberAsync(_activeMember.Id, request, _ct)
            .Returns(new PagedList<PracticeAssignment>([assignment], 1, 20, 1));

        var result = await _sut.GetMineAsync(_activeMember.UserId, request, _ct);

        Assert.True(result.IsSuccess);
        var item = Assert.Single(result.Value!.Items);
        Assert.Equal("Entrance hymn", item.SongTitle);
        Assert.Null(item.EventDate);
        Assert.Null(item.EventTime);
        Assert.Null(item.EventTitle);
        Assert.Null(item.MaterialTitle);
        Assert.Null(item.MaterialType);
        Assert.Equal(SubmissionStatus.Submitted, item.LatestSubmissionStatus);
        Assert.Equal(submittedAt, item.LatestSubmittedAt);
    }

    [Fact]
    public async Task GetMyCounts_SplitsByNewestAttemptAndCountsOverdueOnTop_Async()
    {
        _members.GetByUserIdAsync(_activeMember.UserId, _ct).Returns(_activeMember);
        var past = DateTime.UtcNow.AddDays(-1);
        var future = DateTime.UtcNow.AddDays(1);
        _assignments.GetProgressForMemberAsync(_activeMember.Id, _ct).Returns(
        [
            (future, null),
            (past, null),
            (future, SubmissionStatus.Submitted),
            (past, SubmissionStatus.NeedsRevision),
            (past, SubmissionStatus.Passed),
            (future, SubmissionStatus.Passed),
        ]);

        var result = await _sut.GetMyCountsAsync(_activeMember.UserId, _ct);

        Assert.Equal(new MyPracticeAssignmentCountsResponse(
            Total: 6, NotSubmitted: 2, Submitted: 1, NeedsRevision: 1, Passed: 2, Overdue: 2), result.Value);
    }

    [Fact]
    public async Task GetMyCounts_NoMemberProfile_ReturnsMemberNotFound_Async()
    {
        var result = await _sut.GetMyCountsAsync(Guid.NewGuid(), _ct);

        Assert.Equal(ErrorCodes.MemberNotFound, result.Code);
    }

    [Theory]
    [InlineData(-1, null, true)]
    [InlineData(-1, SubmissionStatus.Submitted, true)]
    [InlineData(-1, SubmissionStatus.NeedsRevision, true)]
    [InlineData(-1, SubmissionStatus.Passed, false)]
    [InlineData(1, null, false)]
    [InlineData(1, SubmissionStatus.NeedsRevision, false)]
    public async Task GetMine_IsOverdue_DuePassedWithoutPassedAttempt_Async(
        int dueInDays, SubmissionStatus? latestStatus, bool expected)
    {
        _members.GetByUserIdAsync(_activeMember.UserId, _ct).Returns(_activeMember);
        var request = new SearchMyPracticeAssignmentsRequest();
        var assignment = new PracticeAssignment
        {
            Id = Guid.NewGuid(),
            DueDate = DateTime.UtcNow.AddDays(dueInDays),
            Submissions = latestStatus is { } status ? [new PracticeSubmission { AttemptNo = 1, Status = status }] : [],
        };
        _assignments.GetForMemberAsync(_activeMember.Id, request, _ct)
            .Returns(new PagedList<PracticeAssignment>([assignment], 1, 20, 1));

        var result = await _sut.GetMineAsync(_activeMember.UserId, request, _ct);

        Assert.Equal(expected, Assert.Single(result.Value!.Items).IsOverdue);
    }

    [Theory]
    [InlineData(2, null, false, null)]
    [InlineData(2, SubmissionStatus.NeedsRevision, false, null)]
    [InlineData(2, SubmissionStatus.Passed, false, ErrorCodes.PracticeSubmissionAlreadyPassed)]
    [InlineData(-1, null, false, ErrorCodes.PracticeSubmissionPastDue)]
    [InlineData(-1, SubmissionStatus.NeedsRevision, true, null)]
    [InlineData(-1, SubmissionStatus.Passed, true, ErrorCodes.PracticeSubmissionAlreadyPassed)]
    public async Task GetMineById_CanSubmit_MatchesWhatSubmitWouldReturn_Async(
        int dueInDays, SubmissionStatus? latestStatus, bool allowLate, string? expectedReason)
    {
        var assignment = ReceivedAssignment(
            latestStatus is { } status ? new PracticeSubmission { AttemptNo = 1, Status = status } : null, dueInDays);
        _settings.GetBoolAsync(SystemSettingKeys.PracticeAllowLateSubmission, _ct).Returns(allowLate);

        var dto = (await _sut.GetMineByIdAsync(_activeMember.UserId, assignment.Id, _ct)).Value!;
        var submit = await SubmitAsync(assignment, NewAudio());

        Assert.Equal((expectedReason is null, expectedReason), (dto.CanSubmit, dto.CannotSubmitReason));
        if (expectedReason is null) Assert.True(submit.IsSuccess);
        else Assert.Equal(expectedReason, submit.Code);
    }

    [Fact]
    public async Task GetMine_NoMemberProfile_ReturnsMemberNotFound_Async()
    {
        var result = await _sut.GetMineAsync(Guid.NewGuid(), new SearchMyPracticeAssignmentsRequest(), _ct);

        Assert.Equal(ErrorCodes.MemberNotFound, result.Code);
    }

    [Fact]
    public async Task GetMineById_AssignmentNotReceived_ReturnsPracticeAssignmentNotFound_Async()
    {
        _members.GetByUserIdAsync(_activeMember.UserId, _ct).Returns(_activeMember);

        var result = await _sut.GetMineByIdAsync(_activeMember.UserId, Guid.NewGuid(), _ct);

        Assert.Equal(ErrorCodes.PracticeAssignmentNotFound, result.Code);
    }

    // ---- Submit practice audio (UC-09 / FE-11) ----

    private const string StoredAudio = "harmonia/practice-submissions/stored.m4a";

    private static FileContent NewAudio(string fileName = "take.m4a", long length = 1024) =>
        new(new MemoryStream([1, 2, 3]), fileName, length);

    /// <summary>An assignment the active member receives, with their newest attempt when given.</summary>
    private PracticeAssignment ReceivedAssignment(PracticeSubmission? latest = null, int dueInDays = 2)
    {
        var assignment = new PracticeAssignment
        {
            Id = Guid.NewGuid(),
            DueDate = DateTime.UtcNow.AddDays(dueInDays),
            Submissions = latest is null ? [] : [latest],
        };
        _members.GetByUserIdAsync(_activeMember.UserId, _ct).Returns(_activeMember);
        _assignments.GetByIdForMemberAsync(assignment.Id, _activeMember.Id, _ct).Returns(assignment);
        return assignment;
    }

    private Task<Result<PracticeSubmissionDto>> SubmitAsync(PracticeAssignment assignment, FileContent? file) =>
        _sut.SubmitAsync(_activeMember.UserId, assignment.Id, new CreatePracticeSubmissionRequest { DurationSeconds = 95 }, file, _ct);

    private async Task AssertNothingUploadedAsync() =>
        await _storage.DidNotReceiveWithAnyArgs().UploadAsync(default!, default!, default!, default, default);

    [Fact]
    public async Task Submit_FirstAttempt_UploadsPrivateAudioAndSavesAttemptOne_Async()
    {
        var assignment = ReceivedAssignment();

        var result = await SubmitAsync(assignment, NewAudio());

        Assert.True(result.IsSuccess);
        Assert.Equal(1, result.Value!.AttemptNo);
        Assert.Equal(SubmissionStatus.Submitted, result.Value.Status);
        Assert.Equal(95, result.Value.DurationSeconds);
        Assert.Equal($"signed:{StoredAudio}", result.Value.AudioUrl);
        await _storage.Received(1).UploadAsync(Arg.Any<Stream>(), "take.m4a", "practice-submissions", true, _ct);
        await _submissions.Received(1).TryAddAsync(
            Arg.Is<PracticeSubmission>(x => x.MemberId == _activeMember.Id
                && x.PracticeAssignmentId == assignment.Id
                && x.AudioPublicId == StoredAudio),
            _ct);
    }

    [Fact]
    public async Task Submit_AfterNeedsRevision_SavesNextAttempt_Async()
    {
        var assignment = ReceivedAssignment(new PracticeSubmission { AttemptNo = 2, Status = SubmissionStatus.NeedsRevision });

        var result = await SubmitAsync(assignment, NewAudio());

        Assert.Equal(3, result.Value!.AttemptNo);
    }

    [Fact]
    public async Task Submit_AssignmentNotReceived_ReturnsPracticeAssignmentNotFound_Async()
    {
        _members.GetByUserIdAsync(_activeMember.UserId, _ct).Returns(_activeMember);

        var result = await _sut.SubmitAsync(
            _activeMember.UserId, Guid.NewGuid(), new CreatePracticeSubmissionRequest(), NewAudio(), _ct);

        Assert.Equal(ErrorCodes.PracticeAssignmentNotFound, result.Code);
        await AssertNothingUploadedAsync();
    }

    [Fact]
    public async Task Submit_LatestAttemptPassed_ReturnsAlreadyPassed_Async()
    {
        var assignment = ReceivedAssignment(new PracticeSubmission { AttemptNo = 1, Status = SubmissionStatus.Passed });

        var result = await SubmitAsync(assignment, NewAudio());

        Assert.Equal(ErrorCodes.PracticeSubmissionAlreadyPassed, result.Code);
        await AssertNothingUploadedAsync();
    }

    [Fact]
    public async Task Submit_PastDueDate_ReturnsPastDue_Async()
    {
        var assignment = ReceivedAssignment(dueInDays: -1);

        var result = await SubmitAsync(assignment, NewAudio());

        Assert.Equal(ErrorCodes.PracticeSubmissionPastDue, result.Code);
        await AssertNothingUploadedAsync();
    }

    [Fact]
    public async Task Submit_PastDueDate_IsAcceptedWhenLateSubmissionIsSwitchedOn_Async()
    {
        var assignment = ReceivedAssignment(dueInDays: -1);
        _settings.GetBoolAsync(SystemSettingKeys.PracticeAllowLateSubmission, _ct).Returns(true);

        var result = await SubmitAsync(assignment, NewAudio());

        Assert.NotEqual(ErrorCodes.PracticeSubmissionPastDue, result.Code);
        await _storage.ReceivedWithAnyArgs(1).UploadAsync(default!, default!, default!, default, default);
    }

    [Theory]
    [InlineData(null, 0, ErrorCodes.PracticeAudioRequired)]
    [InlineData("take.m4a", 0, ErrorCodes.PracticeAudioRequired)]
    [InlineData("take.ogg", 1024, ErrorCodes.PracticeAudioTypeNotAllowed)]
    [InlineData("take.MP3.exe", 1024, ErrorCodes.PracticeAudioTypeNotAllowed)]
    [InlineData("take.wav", 104_857_601L, ErrorCodes.PracticeAudioTooLarge)]
    public async Task Submit_InvalidAudio_ReturnsCode_Async(string? fileName, long length, string expectedCode)
    {
        var assignment = ReceivedAssignment();

        var result = await SubmitAsync(assignment, fileName is null ? null : NewAudio(fileName, length));

        Assert.Equal(expectedCode, result.Code);
        await AssertNothingUploadedAsync();
    }

    [Fact]
    public async Task Submit_Exactly100MiB_IsAccepted_Async()
    {
        var result = await SubmitAsync(ReceivedAssignment(), NewAudio("take.wav", 104_857_600L));

        Assert.True(result.IsSuccess);
    }

    [Fact]
    public async Task Submit_UppercaseExtension_IsAccepted_Async()
    {
        var assignment = ReceivedAssignment();

        var result = await SubmitAsync(assignment, NewAudio("TAKE.WAV"));

        Assert.True(result.IsSuccess);
    }

    [Fact]
    public async Task Submit_ConcurrentAttempt_DeletesUploadedAudioAndReturnsConflict_Async()
    {
        var assignment = ReceivedAssignment();
        _submissions.TryAddAsync(Arg.Any<PracticeSubmission>(), _ct).Returns(false);

        var result = await SubmitAsync(assignment, NewAudio());

        Assert.Equal(ErrorCodes.PracticeSubmissionConflict, result.Code);
        await _storage.Received(1).DeleteAsync(StoredAudio, true, CancellationToken.None);
    }

    [Fact]
    public async Task Submit_SaveThrows_DeletesUploadedAudioAndRethrows_Async()
    {
        var assignment = ReceivedAssignment();
        _submissions.TryAddAsync(Arg.Any<PracticeSubmission>(), _ct)
            .Returns<bool>(_ => throw new InvalidOperationException("db down"));

        await Assert.ThrowsAsync<InvalidOperationException>(() => SubmitAsync(assignment, NewAudio()));

        await _storage.Received(1).DeleteAsync(StoredAudio, true, CancellationToken.None);
    }

    [Fact]
    public async Task ScoreMyRecording_PassageReferenceReplaced_ReturnsConflict_Async()
    {
        var assignment = ReceivedAssignment();
        assignment.ReferenceMaterialId = Guid.NewGuid();
        assignment.ReferenceFileRevision = 2;
        assignment.FromMeasure = 3;
        assignment.ToMeasure = 5;
        _assignments.GetScoringReferenceAsync(assignment.Id, assignment.ReferenceMaterialId, _ct).Returns(
            new MusicMaterial { FileRevision = 3, PlaybackNotesPublicId = "replacement.json" });

        var result = await _sut.ScoreMyRecordingAsync(_activeMember.UserId, assignment.Id, NewAudio(), _ct);

        Assert.Equal(ErrorCodes.PracticeReferenceChanged, result.Code);
        await _scorer.DidNotReceiveWithAnyArgs().ScoreAsync(default(Stream)!, default!, default!, default, default!, default);
    }

    [Theory]
    [InlineData(1024L)]
    [InlineData(104_857_600L)]
    public async Task ScoreMyRecording_WithMidiReference_ScoresWithoutStoring_Async(long length)
    {
        var assignment = ReceivedAssignment();
        var expected = new PracticeAudioScoreResponse(90, 92, 85, 100, "Alto");
        _assignments.GetScoringReferenceAsync(assignment.Id, null, _ct).Returns(new MusicMaterial { PlaybackNotesPublicId = "notes.json" });
        _scorer.ScoreAsync(Arg.Any<Stream>(), "take.m4a", "signed:notes.json", false, Arg.Any<IReadOnlyCollection<string>>(), _ct,
            Arg.Is<PracticeScoreReferenceOptions>(r => r.NotesKey.HasValue && r.NotesKey.Value.NotesId == "notes.json"))
            .Returns(Result<PracticeAudioScoreResponse>.Success(expected));

        var result = await _sut.ScoreMyRecordingAsync(_activeMember.UserId, assignment.Id, NewAudio(length: length), _ct);

        Assert.Equal(expected, result.Value);
        await AssertNothingUploadedAsync();
    }

    [Fact]
    public async Task ScoreMyRecording_Singer_PassesTheirVoicePartsToScorer_Async()
    {
        var assignment = ReceivedAssignment();
        var expected = new PracticeAudioScoreResponse(60, 60, 60, 100, "Alto") { MatchedTrackName = "Soprano" };
        List<string> parts = ["Alto", "Soprano"];
        _assignments.GetVocalSkillsForMemberAsync(assignment.Id, _activeMember.Id, _ct).Returns(parts.Select(name => new Skill { Name = name }).ToList());
        _assignments.GetScoringReferenceAsync(assignment.Id, null, _ct).Returns(new MusicMaterial { PlaybackNotesPublicId = "notes.json" });
        _scorer.ScoreAsync(Arg.Any<Stream>(), "take.m4a", "signed:notes.json", false, Arg.Is<IReadOnlyCollection<string>>(x => x.SequenceEqual(parts)), _ct,
            Arg.Is<PracticeScoreReferenceOptions>(r => r.NotesKey.HasValue && r.NotesKey.Value.NotesId == "notes.json"))
            .Returns(Result<PracticeAudioScoreResponse>.Success(expected));

        var result = await _sut.ScoreMyRecordingAsync(_activeMember.UserId, assignment.Id, NewAudio(), _ct);

        Assert.Equal(expected, result.Value);
    }

    [Fact]
    public async Task ScoreMyRecording_Mp4FromMobile_IsScored_Async()
    {
        var assignment = ReceivedAssignment();
        var expected = new PracticeAudioScoreResponse(90, 92, 85, 100, "Alto");
        _assignments.GetScoringReferenceAsync(assignment.Id, null, _ct).Returns(new MusicMaterial { PlaybackNotesPublicId = "notes.json" });
        _scorer.ScoreAsync(Arg.Any<Stream>(), "take.mp4", "signed:notes.json", false, Arg.Any<IReadOnlyCollection<string>>(), _ct,
            Arg.Is<PracticeScoreReferenceOptions>(r => r.NotesKey.HasValue && r.NotesKey.Value.NotesId == "notes.json"))
            .Returns(Result<PracticeAudioScoreResponse>.Success(expected));

        var result = await _sut.ScoreMyRecordingAsync(_activeMember.UserId, assignment.Id, NewAudio("take.mp4"), _ct);

        Assert.Equal(expected, result.Value);
    }

    [Fact]
    public async Task ScoreMyRecording_InstrumentOnly_ScoresChords_Async()
    {
        var assignment = ReceivedAssignment();
        var expected = new PracticeAudioScoreResponse(75, null, 70, 100, null)
        {
            RecordingKind = PracticeAudioScoreResponse.Instrument, ChordScore = 78,
        };
        _assignments.IsInstrumentOnlyForMemberAsync(assignment.Id, _activeMember.Id, _ct).Returns(true);
        _assignments.GetScoringReferenceAsync(assignment.Id, null, _ct).Returns(new MusicMaterial { PlaybackNotesPublicId = "notes.json" });
        _scorer.ScoreAsync(Arg.Any<Stream>(), "take.m4a", "signed:notes.json", true, Arg.Is<IReadOnlyCollection<string>>(x => x.Count == 0), _ct,
            Arg.Is<PracticeScoreReferenceOptions>(r => r.NotesKey.HasValue && r.NotesKey.Value.NotesId == "notes.json"))
            .Returns(Result<PracticeAudioScoreResponse>.Success(expected));

        var result = await _sut.ScoreMyRecordingAsync(_activeMember.UserId, assignment.Id, NewAudio(), _ct);

        Assert.Equal(expected, result.Value);
        await _assignments.DidNotReceiveWithAnyArgs().GetVocalSkillsForMemberAsync(default, default, default);
    }

    [Fact]
    public async Task ScoreMyRecording_KindOther_ReturnsNotApplicableWithoutScoring_Async()
    {
        var assignment = ReceivedAssignment();
        assignment.Kind = PracticeKind.Other;

        var result = await _sut.ScoreMyRecordingAsync(_activeMember.UserId, assignment.Id, NewAudio(), _ct);

        Assert.Equal(ErrorCodes.PracticeScoringNotApplicable, result.Code);
        await _scorer.DidNotReceiveWithAnyArgs().ScoreAsync(default(Stream)!, default!, default!, default, default!, default);
    }

    [Theory]
    [InlineData(PracticeKind.Vocal, false)]
    [InlineData(PracticeKind.Instrument, true)]
    public async Task ScoreMyRecording_KindChosen_WinsOverSkills_AndPassesAssignmentTextToAi_Async(PracticeKind kind, bool asInstrument)
    {
        var assignment = ReceivedAssignment();
        assignment.Kind = kind;
        assignment.Title = "Kyrie";
        assignment.Instruction = "Mind the refrain";
        var expected = new PracticeAudioScoreResponse(80, 80, 80, 100, "Alto");
        _assignments.IsInstrumentOnlyForMemberAsync(assignment.Id, _activeMember.Id, _ct).Returns(!asInstrument);
        _assignments.GetScoringReferenceAsync(assignment.Id, null, _ct).Returns(new MusicMaterial { PlaybackNotesPublicId = "notes.json" });
        _scorer.ScoreAsync(Arg.Any<Stream>(), "take.m4a", "signed:notes.json", asInstrument, Arg.Any<IReadOnlyCollection<string>>(), _ct,
            Arg.Is<PracticeScoreReferenceOptions>(r => r.NotesKey.HasValue && r.NotesKey.Value.NotesId == "notes.json"))
            .Returns(Result<PracticeAudioScoreResponse>.Success(expected));

        var result = await _sut.ScoreMyRecordingAsync(_activeMember.UserId, assignment.Id, NewAudio(), _ct);

        Assert.Equal(expected, result.Value);
        await _assignments.DidNotReceiveWithAnyArgs().IsInstrumentOnlyForMemberAsync(default, default, default);
        await _comments.Received(1).AddCommentAsync(
            Arg.Any<Result<PracticeAudioScoreResponse>>(), "Kyrie", "Mind the refrain", _ct);
    }

    [Fact]
    public async Task ScoreMyRecording_NoMidiReference_ReturnsReferenceMissing_Async()
    {
        var assignment = ReceivedAssignment();
        _assignments.GetScoringReferenceAsync(assignment.Id, null, _ct).Returns((MusicMaterial?)null);

        var result = await _sut.ScoreMyRecordingAsync(_activeMember.UserId, assignment.Id, NewAudio(), _ct);

        Assert.Equal(ErrorCodes.PracticeReferenceMissing, result.Code);
    }

    [Fact]
    public async Task ScoreMyRecording_AssignmentNotReceived_ReturnsNotFound_Async()
    {
        _members.GetByUserIdAsync(_activeMember.UserId, _ct).Returns(_activeMember);

        var result = await _sut.ScoreMyRecordingAsync(_activeMember.UserId, Guid.NewGuid(), NewAudio(), _ct);

        Assert.Equal(ErrorCodes.PracticeAssignmentNotFound, result.Code);
    }

    [Fact]
    public async Task ScoreMyRecording_DisallowedExtension_ReturnsTypeNotAllowed_Async()
    {
        var assignment = ReceivedAssignment();

        var result = await _sut.ScoreMyRecordingAsync(_activeMember.UserId, assignment.Id, NewAudio("take.ogg"), _ct);

        Assert.Equal(ErrorCodes.PracticeAudioTypeNotAllowed, result.Code);
    }
}
