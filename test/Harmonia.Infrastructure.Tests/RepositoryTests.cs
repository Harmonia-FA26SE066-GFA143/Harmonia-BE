using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;
using Harmonia.Infrastructure.Repositories;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;

namespace Harmonia.Infrastructure.Tests;

public sealed class RepositoryTests : IDisposable
{
    private readonly TestDb _db = new();
    private readonly CancellationToken _ct = TestContext.Current.CancellationToken;

    public void Dispose() => _db.Dispose();

    // ---- UserRepository ----

    [Fact]
    public async Task GetByEmailAsync_LoadsRole_Async()
    {
        await _db.AddUserAsync("a@test.com", RoleNames.ChoirDirector, cancellationToken: _ct);
        await using var context = _db.NewContext();

        var user = await new UserRepository(context).GetByEmailAsync("a@test.com", _ct);

        Assert.NotNull(user);
        Assert.Equal(RoleNames.ChoirDirector, user.Role.Name);
    }

    [Fact]
    public async Task GetByEmailAsync_Unknown_ReturnsNull_Async()
    {
        await using var context = _db.NewContext();

        Assert.Null(await new UserRepository(context).GetByEmailAsync("nobody@test.com", _ct));
    }

    [Fact]
    public async Task GetRefreshTokenByHashAsync_LoadsUserAndRole_Async()
    {
        var user = await _db.AddUserAsync("a@test.com", cancellationToken: _ct);
        await using (var seed = _db.NewContext())
        {
            seed.RefreshTokens.Add(NewRefreshToken(user.Id, "h1"));
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var token = await new UserRepository(context).GetRefreshTokenByHashAsync("h1", _ct);

        Assert.NotNull(token);
        Assert.Equal(user.Id, token.User.Id);
        Assert.Equal(RoleNames.ChoirMember, token.User.Role.Name);
    }

    [Fact]
    public async Task RevokeAllRefreshTokensAsync_RevokesOnlyThatUsersActiveTokens_Async()
    {
        var user = await _db.AddUserAsync("a@test.com", cancellationToken: _ct);
        var other = await _db.AddUserAsync("b@test.com", cancellationToken: _ct);
        var alreadyRevokedAt = DateTime.UtcNow.AddDays(-2);
        await using (var seed = _db.NewContext())
        {
            seed.RefreshTokens.AddRange(
                NewRefreshToken(user.Id, "u1"),
                NewRefreshToken(user.Id, "u2"),
                NewRefreshToken(user.Id, "u3", revokedAt: alreadyRevokedAt),
                NewRefreshToken(other.Id, "o1"));
            await seed.SaveChangesAsync(_ct);
        }

        await using (var context = _db.NewContext())
        {
            var repository = new UserRepository(context);
            await repository.RevokeAllRefreshTokensAsync(user.Id, _ct);
            await repository.SaveChangesAsync(_ct);
        }

        await using var verify = _db.NewContext();
        var tokens = await verify.RefreshTokens.ToDictionaryAsync(t => t.TokenHash, _ct);
        Assert.NotNull(tokens["u1"].RevokedAt);
        Assert.NotNull(tokens["u2"].RevokedAt);
        Assert.Equal(alreadyRevokedAt, tokens["u3"].RevokedAt);
        Assert.Null(tokens["o1"].RevokedAt);
    }

    [Fact]
    public async Task RemoveUnusedPasswordResetTokensAsync_KeepsUsedAndOtherUsersTokens_Async()
    {
        var user = await _db.AddUserAsync("a@test.com", cancellationToken: _ct);
        var other = await _db.AddUserAsync("b@test.com", cancellationToken: _ct);
        await using (var seed = _db.NewContext())
        {
            seed.PasswordResetTokens.AddRange(
                NewResetToken(user.Id, "unused1"),
                NewResetToken(user.Id, "unused2"),
                NewResetToken(user.Id, "used", usedAt: DateTime.UtcNow.AddHours(-1)),
                NewResetToken(other.Id, "other"));
            await seed.SaveChangesAsync(_ct);
        }

        await using (var context = _db.NewContext())
        {
            var repository = new UserRepository(context);
            await repository.RemoveUnusedPasswordResetTokensAsync(user.Id, _ct);
            await repository.SaveChangesAsync(_ct);
        }

        await using var verify = _db.NewContext();
        var remaining = await verify.PasswordResetTokens.Select(t => t.TokenHash).OrderBy(h => h).ToListAsync(_ct);
        Assert.Equal(["other", "used"], remaining);
    }

    [Fact]
    public async Task GetPasswordResetTokenByHashAsync_LoadsUser_Async()
    {
        var user = await _db.AddUserAsync("a@test.com", cancellationToken: _ct);
        await using (var seed = _db.NewContext())
        {
            seed.PasswordResetTokens.Add(NewResetToken(user.Id, "r1"));
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var token = await new UserRepository(context).GetPasswordResetTokenByHashAsync("r1", _ct);

        Assert.NotNull(token);
        Assert.Equal("a@test.com", token.User.Email);
    }

    [Fact]
    public async Task Users_EmailIsUnique_Async()
    {
        await _db.AddUserAsync("a@test.com", cancellationToken: _ct);

        await Assert.ThrowsAsync<DbUpdateException>(() => _db.AddUserAsync("a@test.com", cancellationToken: _ct));
    }

    // ---- NotificationRepository ----

    [Fact]
    public async Task GetForUserAsync_ReturnsOnlyOwnRowsNewestFirstAndPaged_Async()
    {
        var user = await _db.AddUserAsync("a@test.com", cancellationToken: _ct);
        var other = await _db.AddUserAsync("b@test.com", cancellationToken: _ct);
        var start = new DateTime(2026, 9, 1, 0, 0, 0, DateTimeKind.Utc);
        await using (var seed = _db.NewContext())
        {
            for (var i = 0; i < 5; i++)
            {
                seed.Notifications.Add(NewNotification($"mine-{i}", start.AddHours(i), user.Id));
            }

            seed.Notifications.Add(NewNotification("theirs", start.AddDays(1), other.Id));
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var page = await new NotificationRepository(context)
            .GetForUserAsync(user.Id, null, new PagingRequest { PageNumber = 2, PageSize = 2 }, _ct);

        Assert.Equal(5, page.TotalCount);
        Assert.Equal(["mine-2", "mine-1"], page.Items.Select(r => r.Notification.Title));
        Assert.All(page.Items, r => Assert.Equal(user.Id, r.UserId));
    }

    [Fact]
    public async Task GetForUserAsync_FiltersByReadState_Async()
    {
        var user = await _db.AddUserAsync("a@test.com", cancellationToken: _ct);
        await using (var seed = _db.NewContext())
        {
            seed.Notifications.AddRange(
                NewNotification("read", DateTime.UtcNow, user.Id, isRead: true),
                NewNotification("unread", DateTime.UtcNow, user.Id));
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var repository = new NotificationRepository(context);

        Assert.Equal("unread", Assert.Single((await repository.GetForUserAsync(user.Id, false, new PagingRequest(), _ct)).Items).Notification.Title);
        Assert.Equal("read", Assert.Single((await repository.GetForUserAsync(user.Id, true, new PagingRequest(), _ct)).Items).Notification.Title);
    }

    [Fact]
    public async Task MarkAllAsReadAsync_MarksOnlyTheUsersUnreadRows_Async()
    {
        var user = await _db.AddUserAsync("a@test.com", cancellationToken: _ct);
        var other = await _db.AddUserAsync("b@test.com", cancellationToken: _ct);
        var earlier = new DateTime(2026, 9, 1, 0, 0, 0, DateTimeKind.Utc);
        await using (var seed = _db.NewContext())
        {
            var alreadyRead = NewNotification("old", DateTime.UtcNow, user.Id, isRead: true);
            alreadyRead.Recipients.Single().ReadAt = earlier;
            seed.Notifications.AddRange(
                alreadyRead,
                NewNotification("a", DateTime.UtcNow, user.Id),
                NewNotification("b", DateTime.UtcNow, user.Id),
                NewNotification("theirs", DateTime.UtcNow, other.Id));
            await seed.SaveChangesAsync(_ct);
        }

        var readAt = new DateTime(2026, 10, 9, 0, 0, 0, DateTimeKind.Utc);
        await using (var context = _db.NewContext())
            await new NotificationRepository(context).MarkAllAsReadAsync(user.Id, readAt, _ct);

        await using var check = _db.NewContext();
        var rows = await check.NotificationRecipients.Include(x => x.Notification).ToListAsync(_ct);
        Assert.All(rows.Where(r => r.UserId == user.Id), r => Assert.True(r.IsRead));
        Assert.Equal(earlier, rows.Single(r => r.Notification.Title == "old").ReadAt);
        Assert.Equal(readAt, rows.Single(r => r.Notification.Title == "a").ReadAt);
        Assert.False(rows.Single(r => r.UserId == other.Id).IsRead);
    }

    [Fact]
    public async Task GetRecipientAsync_AnotherUsersNotification_ReturnsNull_Async()
    {
        var owner = await _db.AddUserAsync("a@test.com", cancellationToken: _ct);
        var stranger = await _db.AddUserAsync("b@test.com", cancellationToken: _ct);
        var notification = NewNotification("n", DateTime.UtcNow, owner.Id);
        await using (var seed = _db.NewContext())
        {
            seed.Notifications.Add(notification);
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var repository = new NotificationRepository(context);

        Assert.Null(await repository.GetRecipientAsync(notification.Id, stranger.Id, _ct));
        Assert.NotNull(await repository.GetRecipientAsync(notification.Id, owner.Id, _ct));
    }

    [Fact]
    public async Task CountUnreadAsync_CountsOnlyOwnUnread_Async()
    {
        var user = await _db.AddUserAsync("a@test.com", cancellationToken: _ct);
        var other = await _db.AddUserAsync("b@test.com", cancellationToken: _ct);
        await using (var seed = _db.NewContext())
        {
            seed.Notifications.AddRange(
                NewNotification("1", DateTime.UtcNow, user.Id),
                NewNotification("2", DateTime.UtcNow, user.Id),
                NewNotification("3", DateTime.UtcNow, user.Id, isRead: true),
                NewNotification("4", DateTime.UtcNow, other.Id));
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();

        Assert.Equal(2, await new NotificationRepository(context).CountUnreadAsync(user.Id, _ct));
    }

    // ---- MusicMaterialRepository.GetActiveForMemberAsync ----

    [Fact]
    public async Task GetActiveForMember_NoFilter_ReturnsGeneralAndApprovedSkillMaterialsOrdered_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);

        var page = await SearchMaterialsAsync(seed.MemberId, null, new SearchMusicMaterialsRequest(), _ct);

        // Excluded: Bass (skill pending), inactive material, material of an inactive song.
        Assert.Equal(["Guitar chords", "General sheet", "Alto audio"], page.Items.Select(m => m.Title));
        Assert.Equal(3, page.TotalCount);
        Assert.NotNull(page.Items.Single(m => m.Title == "Alto audio").TargetSkill);
    }

    [Theory]
    [InlineData("Hoa Binh", new[] { "General sheet", "Alto audio" })]
    [InlineData("Guitar", new[] { "Guitar chords" })]
    [InlineData("nothing matches", new string[0])]
    public async Task GetActiveForMember_Keyword_MatchesSongOrMaterialTitle_Async(string keyword, string[] expected)
    {
        var seed = await SeedMaterialsAsync(_ct);

        var page = await SearchMaterialsAsync(seed.MemberId, keyword, new SearchMusicMaterialsRequest(), _ct);

        Assert.Equal(expected, page.Items.Select(m => m.Title));
    }

    [Fact]
    public async Task GetActiveForMember_SkillId_ReturnsOnlyMaterialsTargetedAtThatSkill_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);

        var page = await SearchMaterialsAsync(seed.MemberId, null, new SearchMusicMaterialsRequest { SkillId = seed.AltoId }, _ct);

        Assert.Equal(["Alto audio"], page.Items.Select(m => m.Title));
    }

    [Fact]
    public async Task GetActiveForMember_SkillNotApproved_ReturnsNothing_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);

        var page = await SearchMaterialsAsync(seed.MemberId, null, new SearchMusicMaterialsRequest { SkillId = seed.BassId }, _ct);

        Assert.Empty(page.Items);
        Assert.Equal(0, page.TotalCount);
    }

    [Fact]
    public async Task GetActiveForMember_LiturgicalSeasonId_ReturnsMaterialsOfSongsClassifiedInThatSeason_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);

        var page = await SearchMaterialsAsync(
            seed.MemberId, null, new SearchMusicMaterialsRequest { LiturgicalSeasonId = seed.SeasonId }, _ct);

        Assert.Equal(["General sheet", "Alto audio"], page.Items.Select(m => m.Title));
    }

    [Fact]
    public async Task GetActiveForMember_MaterialType_ReturnsOnlyThatType_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);

        var page = await SearchMaterialsAsync(
            seed.MemberId, null, new SearchMusicMaterialsRequest { MaterialType = MaterialType.SheetMusic }, _ct);

        Assert.Equal(["Guitar chords", "General sheet"], page.Items.Select(m => m.Title));
    }

    [Fact]
    public async Task GetActiveForMember_FiltersCombineWithAnd_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);

        var page = await SearchMaterialsAsync(seed.MemberId, "Hoa Binh", new SearchMusicMaterialsRequest
        {
            SongId = seed.KinhHoaBinhId,
            MaterialType = MaterialType.SampleAudio,
        }, _ct);

        Assert.Equal(["Alto audio"], page.Items.Select(m => m.Title));
    }

    [Fact]
    public async Task GetActiveForMember_Paging_CountsWholeResultAndSkips_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);

        var page = await SearchMaterialsAsync(
            seed.MemberId, null, new SearchMusicMaterialsRequest { PageNumber = 2, PageSize = 2 }, _ct);

        Assert.Equal(3, page.TotalCount);
        Assert.Equal(["Alto audio"], page.Items.Select(m => m.Title));
    }

    [Theory]
    [InlineData("General sheet", true)]
    [InlineData("Alto audio", true)]
    [InlineData("Bass audio", false)]
    [InlineData("Deleted lyrics", false)]
    [InlineData("Old lyrics", false)]
    public async Task IsVisibleToMember_MatchesTheMineListScope_Async(string title, bool expected)
    {
        var seed = await SeedMaterialsAsync(_ct);
        await using var context = _db.NewContext();
        var materialId = await context.MusicMaterials.Where(m => m.Title == title).Select(m => m.Id).SingleAsync(_ct);

        Assert.Equal(expected, await new MusicMaterialRepository(context).IsVisibleToMemberAsync(materialId, seed.MemberId, _ct));
    }

    [Fact]
    public async Task IsVisibleToMember_UnknownMaterial_ReturnsFalse_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);
        await using var context = _db.NewContext();

        Assert.False(await new MusicMaterialRepository(context).IsVisibleToMemberAsync(Guid.NewGuid(), seed.MemberId, _ct));
    }

    [Fact]
    public async Task GetActiveForMember_LoadsOnlyTheMembersOwnLearningProgress_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);
        var binh = await AddMemberAsync("Binh", MemberStatus.Active, [seed.AltoId], _ct);
        var altoAudio = await MaterialIdAsync("Alto audio", _ct);
        await AddProgressAsync(seed.MemberId, altoAudio, LearningStatus.NeedsPractice, _ct);
        await AddProgressAsync(binh, altoAudio, LearningStatus.Learned, _ct);
        await AddProgressAsync(binh, await MaterialIdAsync("General sheet", _ct), LearningStatus.Learned, _ct);

        var page = await SearchMaterialsAsync(seed.MemberId, null, new SearchMusicMaterialsRequest(), _ct);

        var progressByTitle = page.Items.ToDictionary(m => m.Title, m => m.LearningProgresses.Select(p => p.Status).ToArray());
        Assert.Equal([LearningStatus.NeedsPractice], progressByTitle["Alto audio"]);
        Assert.Empty(progressByTitle["General sheet"]);
        Assert.Empty(progressByTitle["Guitar chords"]);
    }

    [Theory]
    [InlineData(LearningStatus.NotStarted, new[] { "Guitar chords", "General sheet" })]
    [InlineData(LearningStatus.NeedsPractice, new[] { "Alto audio" })]
    [InlineData(LearningStatus.Learned, new string[0])]
    public async Task GetActiveForMember_LearningStatus_FiltersByTheMembersOwnStatus_Async(
        LearningStatus status, string[] expected)
    {
        var seed = await SeedMaterialsAsync(_ct);
        var binh = await AddMemberAsync("Binh", MemberStatus.Active, [seed.AltoId], _ct);
        var altoAudio = await MaterialIdAsync("Alto audio", _ct);
        await AddProgressAsync(seed.MemberId, altoAudio, LearningStatus.NeedsPractice, _ct);
        // Another member's progress must not count for this member.
        await AddProgressAsync(binh, await MaterialIdAsync("General sheet", _ct), LearningStatus.Learned, _ct);

        var page = await SearchMaterialsAsync(
            seed.MemberId, null, new SearchMusicMaterialsRequest { LearningStatus = status }, _ct);

        Assert.Equal(expected, page.Items.Select(m => m.Title));
        Assert.Equal(expected.Length, page.TotalCount);
    }

    // ---- MemberProfileRepository.GetLearnersOfMaterialAsync ----

    [Fact]
    public async Task GetLearnersOfMaterial_MaterialForEveryone_ReturnsActiveMembersByName_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);
        await AddMemberAsync("An", MemberStatus.Active, [], _ct);
        await AddMemberAsync("Cuong", MemberStatus.Inactive, [], _ct);
        await AddMemberAsync("Dung", MemberStatus.Left, [], _ct);

        var page = await GetLearnersAsync(
            await MaterialIdAsync("General sheet", _ct), null, new SearchMaterialLearningProgressRequest(), _ct);

        Assert.Equal(["An", "Member"], page.Items.Select(m => m.User.FullName));
        Assert.Equal(2, page.TotalCount);
    }

    [Fact]
    public async Task GetLearnersOfMaterial_SkillMaterial_ReturnsOnlyMembersWithThatSkillApproved_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);
        await AddMemberAsync("An", MemberStatus.Active, [], _ct);
        await AddMemberAsync("Binh", MemberStatus.Active, [seed.AltoId], _ct);
        var dung = await AddMemberAsync("Dung", MemberStatus.Active, [], _ct);
        await using (var context = _db.NewContext())
        {
            context.MemberSkills.Add(NewMemberSkill(dung, seed.AltoId, ApprovalStatus.Pending));
            await context.SaveChangesAsync(_ct);
        }

        var page = await GetLearnersAsync(
            await MaterialIdAsync("Alto audio", _ct), seed.AltoId, new SearchMaterialLearningProgressRequest(), _ct);

        Assert.Equal(["Binh", "Member"], page.Items.Select(m => m.User.FullName));
    }

    [Theory]
    [InlineData(null, new[] { "Binh", "Member" })]
    [InlineData(LearningStatus.NotStarted, new[] { "Binh" })]
    [InlineData(LearningStatus.NeedsPractice, new[] { "Member" })]
    [InlineData(LearningStatus.Learned, new string[0])]
    public async Task GetLearnersOfMaterial_Status_FiltersAndLoadsOnlyThatMaterialsRow_Async(
        LearningStatus? status, string[] expected)
    {
        var seed = await SeedMaterialsAsync(_ct);
        await AddMemberAsync("Binh", MemberStatus.Active, [seed.AltoId], _ct);
        var altoAudio = await MaterialIdAsync("Alto audio", _ct);
        await AddProgressAsync(seed.MemberId, altoAudio, LearningStatus.NeedsPractice, _ct);
        // A row on another material must neither match the filter nor be loaded.
        await AddProgressAsync(seed.MemberId, await MaterialIdAsync("General sheet", _ct), LearningStatus.Learned, _ct);

        var page = await GetLearnersAsync(altoAudio, seed.AltoId, new SearchMaterialLearningProgressRequest { Status = status }, _ct);

        Assert.Equal(expected, page.Items.Select(m => m.User.FullName));
        Assert.All(page.Items.SelectMany(m => m.LearningProgresses), p => Assert.Equal(altoAudio, p.MaterialId));
    }

    [Fact]
    public async Task GetLearnersOfMaterial_Paging_CountsWholeResultAndSkips_Async()
    {
        await SeedMaterialsAsync(_ct);
        await AddMemberAsync("An", MemberStatus.Active, [], _ct);
        await AddMemberAsync("Binh", MemberStatus.Active, [], _ct);

        var page = await GetLearnersAsync(await MaterialIdAsync("General sheet", _ct), null,
            new SearchMaterialLearningProgressRequest { PageNumber = 2, PageSize = 2 }, _ct);

        Assert.Equal(3, page.TotalCount);
        Assert.Equal(["Member"], page.Items.Select(m => m.User.FullName));
    }

    // ---- MemberProfileRepository.SearchAsync ----

    [Fact]
    public async Task SearchMembers_LoadsOnlyApprovedActiveSkillsWithCategory_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);
        var retired = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Retired", IsActive = false };
        await using (var context = _db.NewContext())
        {
            context.Skills.Add(retired);
            context.MemberSkills.Add(NewMemberSkill(seed.MemberId, retired.Id, ApprovalStatus.Approved));
            await context.SaveChangesAsync(_ct);
        }

        var member = Assert.Single((await SearchMembersAsync(new SearchMemberProfilesRequest(), _ct)).Items);

        // Bass is pending, Retired is inactive.
        Assert.Equal(["Alto", "Guitar"], member.MemberSkills.Select(s => s.Skill.Name).Order());
        Assert.All(member.MemberSkills, s => Assert.NotNull(s.Skill.Category));
    }

    [Fact]
    public async Task SearchMembers_SkillId_KeepsOnlyMembersWithThatSkillApproved_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);
        await AddMemberAsync("Binh", MemberStatus.Active, [seed.BassId], _ct);
        await AddMemberAsync("An", MemberStatus.Active, [], _ct);

        // "Member" has Bass only pending.
        var page = await SearchMembersAsync(new SearchMemberProfilesRequest { SkillId = seed.BassId }, _ct);

        Assert.Equal(["Binh"], page.Items.Select(m => m.User.FullName));
        Assert.Equal(1, page.TotalCount);
    }

    [Fact]
    public async Task SearchMembers_SkillIdOfInactiveSkill_ReturnsEmpty_Async()
    {
        await SeedMaterialsAsync(_ct);
        var retired = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Retired", IsActive = false };
        await using (var context = _db.NewContext())
        {
            context.Skills.Add(retired);
            await context.SaveChangesAsync(_ct);
        }
        await AddMemberAsync("Binh", MemberStatus.Active, [retired.Id], _ct);

        var page = await SearchMembersAsync(new SearchMemberProfilesRequest { SkillId = retired.Id }, _ct);

        Assert.Empty(page.Items);
        Assert.Equal(0, page.TotalCount);
    }

    [Fact]
    public async Task SearchMembers_EventIdAndHasChoir_FilterByCurrentMemberships_AndLoadTheChoirs_Async()
    {
        await SeedMaterialsAsync(_ct);
        var binh = await AddMemberAsync("Binh", MemberStatus.Active, [], _ct);
        var an = await AddMemberAsync("An", MemberStatus.Active, [], _ct);
        var location = new WorshipLocation { Id = Guid.NewGuid(), Name = "Main church" };
        var serving = new Choir { Id = Guid.NewGuid(), Name = "Serving" };
        var other = new Choir { Id = Guid.NewGuid(), Name = "Other" };
        var liturgicalEvent = new LiturgicalEvent { Id = Guid.NewGuid(), EventDate = VietnamTime.Today, LocationId = location.Id };
        await using (var context = _db.NewContext())
        {
            context.AddRange(location, serving, other, liturgicalEvent);
            context.AddRange(
                new LiturgicalEventChoir { Id = Guid.NewGuid(), EventId = liturgicalEvent.Id, ChoirId = serving.Id, IsLead = true },
                new ChoirMembership { Id = Guid.NewGuid(), ChoirId = serving.Id, MemberId = binh },
                // Left another choir before joining the serving one (one active choir per member).
                new ChoirMembership { Id = Guid.NewGuid(), ChoirId = other.Id, MemberId = binh, IsActive = false },
                // Left the serving choir: counts neither for the event nor as having a choir.
                new ChoirMembership { Id = Guid.NewGuid(), ChoirId = serving.Id, MemberId = an, IsActive = false });
            await context.SaveChangesAsync(_ct);
        }

        var forEvent = await SearchMembersAsync(new SearchMemberProfilesRequest { EventId = liturgicalEvent.Id }, _ct);
        var withoutChoir = await SearchMembersAsync(new SearchMemberProfilesRequest { HasChoir = false }, _ct);

        var row = Assert.Single(forEvent.Items);
        Assert.Equal(binh, row.Id);
        Assert.Equal(["Serving"], row.ChoirMemberships.Select(m => m.Choir.Name).Order());
        Assert.Equal(["An", "Member"], withoutChoir.Items.Select(m => m.User.FullName));
        Assert.Empty(withoutChoir.Items.Single(m => m.Id == an).ChoirMemberships);
    }

    // ---- MemberProfileRepository.GetByUserIdWithApprovedSkillsAsync ----

    [Fact]
    public async Task GetByUserIdWithApprovedSkills_LoadsRoleAndOnlyApprovedActiveSkills_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);
        var retired = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Retired", IsActive = false };
        Guid userId;
        await using (var context = _db.NewContext())
        {
            context.Skills.Add(retired);
            context.MemberSkills.Add(NewMemberSkill(seed.MemberId, retired.Id, ApprovalStatus.Approved));
            await context.SaveChangesAsync(_ct);
            userId = (await context.MemberProfiles.SingleAsync(x => x.Id == seed.MemberId, _ct)).UserId;
        }

        await using var readContext = _db.NewContext();
        var member = await new MemberProfileRepository(readContext).GetByUserIdWithApprovedSkillsAsync(userId, _ct);

        Assert.NotNull(member);
        Assert.False(string.IsNullOrEmpty(member.User.Role.Name));
        // Bass is pending, Retired is inactive.
        Assert.Equal(["Alto", "Guitar"], member.MemberSkills.Select(s => s.Skill.Name).Order());
        Assert.All(member.MemberSkills, s => Assert.NotNull(s.Skill.Category));
    }

    // ---- Director scope (D8): MemberProfileRepository.IsManagedByDirectorAsync, MemberSkillRepository.GetPendingAsync ----

    [Fact]
    public async Task IsManagedByDirector_OwnChoirOrNoChoir_ButNotAnotherDirectorsChoir_Async()
    {
        var scope = await SeedDirectorScopeAsync(_ct);
        await using var context = _db.NewContext();
        var repository = new MemberProfileRepository(context);

        Assert.True(await repository.IsManagedByDirectorAsync(scope.InMine, scope.MeId, _ct));
        Assert.True(await repository.IsManagedByDirectorAsync(scope.MovedToMine, scope.MeId, _ct));
        Assert.True(await repository.IsManagedByDirectorAsync(scope.NoChoir, scope.MeId, _ct));
        Assert.True(await repository.IsManagedByDirectorAsync(scope.LeftMine, scope.MeId, _ct));
        Assert.False(await repository.IsManagedByDirectorAsync(scope.InTheirs, scope.MeId, _ct));
        Assert.False(await repository.IsManagedByDirectorAsync(Guid.NewGuid(), scope.MeId, _ct));
    }

    [Fact]
    public async Task GetPendingSkills_KeepsOnlyMembersTheDirectorManages_Async()
    {
        var scope = await SeedDirectorScopeAsync(_ct);
        await using (var context = _db.NewContext())
        {
            context.MemberSkills.AddRange(
                new[] { scope.InMine, scope.InTheirs, scope.NoChoir }
                    .Select(id => NewMemberSkill(id, scope.SkillId, ApprovalStatus.Pending)));
            await context.SaveChangesAsync(_ct);
        }

        await using var readContext = _db.NewContext();
        var page = await new MemberSkillRepository(readContext).GetPendingAsync(scope.MeId, new PagingRequest(), _ct);

        Assert.Equal(["In Mine", "No Choir"], page.Items.Select(x => x.Member.User.FullName).Order());
        Assert.Equal(2, page.TotalCount);
    }

    [Fact]
    public async Task GetActiveUserIdsOfEventChoirs_ReturnsActiveMembersAndDirectorOfServingChoirs_OrNullWithoutChoir_Async()
    {
        var scope = await SeedDirectorScopeAsync(_ct);
        var location = new WorshipLocation { Id = Guid.NewGuid(), Name = "Main church" };
        LiturgicalEvent NewEvent(int hour) => new()
        {
            Id = Guid.NewGuid(), EventDate = VietnamTime.Today.AddDays(3), Time = new TimeOnly(hour, 0),
            LocationId = location.Id, Status = EventStatus.Published,
        };
        var served = NewEvent(7);
        var unserved = NewEvent(9);
        await using (var seed = _db.NewContext())
        {
            var mine = await seed.Choirs.SingleAsync(x => x.Name == "Mine", _ct);
            seed.AddRange(location, served, unserved);
            seed.LiturgicalEventChoirs.Add(new LiturgicalEventChoir { Id = Guid.NewGuid(), EventId = served.Id, ChoirId = mine.Id });
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var userIdOf = await context.MemberProfiles.ToDictionaryAsync(x => x.Id, x => x.UserId, _ct);
        var repository = new UserRepository(context);

        var recipients = await repository.GetActiveUserIdsOfEventChoirsAsync(served.Id, _ct);

        Assert.Equal(
            new[] { scope.MeId, userIdOf[scope.InMine], userIdOf[scope.MovedToMine] }.Order(),
            recipients!.Order());
        Assert.Null(await repository.GetActiveUserIdsOfEventChoirsAsync(unserved.Id, _ct));
    }

    // ---- One active choir per member (2026-11-18) ----

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task ChoirMembership_LeaveOldAndJoinNewInOneSave_IsAccepted_Async(bool rejoinsOldRow)
    {
        var scope = await SeedDirectorScopeAsync(_ct);
        await using (var context = _db.NewContext())
        {
            var theirs = await context.Choirs.SingleAsync(x => x.Name == "Theirs", _ct);
            var oldRow = await context.ChoirMemberships.SingleAsync(x => x.MemberId == scope.InMine, _ct);
            if (rejoinsOldRow)
            {
                context.ChoirMemberships.Add(new ChoirMembership
                {
                    Id = Guid.NewGuid(), ChoirId = theirs.Id, MemberId = scope.InMine, IsActive = false,
                });
                await context.SaveChangesAsync(_ct);
                (await context.ChoirMemberships.SingleAsync(
                    x => x.MemberId == scope.InMine && x.ChoirId == theirs.Id, _ct)).IsActive = true;
            }
            else
            {
                // Staged before the old row changes, so only EF's ordering keeps the index satisfied.
                context.ChoirMemberships.Add(new ChoirMembership { Id = Guid.NewGuid(), ChoirId = theirs.Id, MemberId = scope.InMine });
            }

            oldRow.IsActive = false;
            await context.SaveChangesAsync(_ct);
        }

        await using var readContext = _db.NewContext();
        var active = await readContext.ChoirMemberships
            .Where(x => x.MemberId == scope.InMine && x.IsActive)
            .Select(x => x.Choir.Name)
            .ToListAsync(_ct);
        Assert.Equal(["Theirs"], active);
    }

    [Fact]
    public async Task ChoirMembership_SecondActiveChoir_IsRejectedByTheIndex_Async()
    {
        var scope = await SeedDirectorScopeAsync(_ct);
        await using var context = _db.NewContext();
        var theirs = await context.Choirs.SingleAsync(x => x.Name == "Theirs", _ct);
        context.ChoirMemberships.Add(new ChoirMembership { Id = Guid.NewGuid(), ChoirId = theirs.Id, MemberId = scope.InMine });

        await Assert.ThrowsAsync<DbUpdateException>(() => context.SaveChangesAsync(_ct));
    }

    // ---- ChoirJoinRequestRepository ----

    [Fact]
    public async Task ChoirJoinRequest_SecondOwnPendingRequest_IsRejected_ButInvitationsMayWait_Async()
    {
        var scope = await SeedDirectorScopeAsync(_ct);
        await using (var context = _db.NewContext())
        {
            var choirIds = await context.Choirs.Select(x => x.Id).ToListAsync(_ct);
            var third = new Choir { Id = Guid.NewGuid(), Name = "Third" };
            context.Choirs.Add(third);
            context.ChoirJoinRequests.AddRange(
                NewJoinRequest(scope.NoChoir, choirIds[0], isInvitation: false),
                NewJoinRequest(scope.NoChoir, choirIds[1], isInvitation: true),
                NewJoinRequest(scope.NoChoir, third.Id, isInvitation: true));
            await context.SaveChangesAsync(_ct);
        }

        await using var failing = _db.NewContext();
        var other = await failing.Choirs.SingleAsync(x => x.Name == "Third", _ct);
        failing.ChoirJoinRequests.Add(NewJoinRequest(scope.NoChoir, other.Id, isInvitation: false));

        await Assert.ThrowsAsync<DbUpdateException>(() => failing.SaveChangesAsync(_ct));
    }

    [Fact]
    public async Task ChoirJoinRequestSearch_DirectorSeesOwnChoirs_WithTheMembersCurrentChoir_Async()
    {
        var scope = await SeedDirectorScopeAsync(_ct);
        await using (var context = _db.NewContext())
        {
            var mine = await context.Choirs.SingleAsync(x => x.Name == "Mine", _ct);
            var theirs = await context.Choirs.SingleAsync(x => x.Name == "Theirs", _ct);
            context.ChoirJoinRequests.AddRange(
                NewJoinRequest(scope.InTheirs, mine.Id, isInvitation: false),
                NewJoinRequest(scope.NoChoir, theirs.Id, isInvitation: false));
            await context.SaveChangesAsync(_ct);
        }

        await using var readContext = _db.NewContext();
        var repository = new ChoirJoinRequestRepository(readContext);
        var page = await repository.SearchAsync(new SearchChoirJoinRequestsRequest(), null, scope.MeId, _ct);
        var pending = await repository.GetPendingForUpdateAsync([scope.InTheirs, scope.NoChoir], _ct);

        var row = Assert.Single(page.Items);
        Assert.Equal((scope.InTheirs, "Mine", "In Theirs"), (row.MemberId, row.Choir.Name, row.Member.User.FullName));
        Assert.Equal(["Theirs"], row.Member.ChoirMemberships.Select(x => x.Choir.Name));
        Assert.Equal(2, pending.Count);
        Assert.All(pending, x => Assert.Equal(EntityState.Unchanged, readContext.Entry(x).State));
    }

    private static ChoirJoinRequest NewJoinRequest(Guid memberId, Guid choirId, bool isInvitation) => new()
    {
        Id = Guid.NewGuid(), MemberId = memberId, ChoirId = choirId, IsInvitation = isInvitation,
        Status = ChoirJoinRequestStatus.Pending,
    };

    private sealed record DirectorScope(
        Guid MeId, Guid SkillId, Guid InMine, Guid InTheirs, Guid MovedToMine, Guid NoChoir, Guid LeftMine);

    /// <summary>
    /// Choir "Mine" led by me, "Theirs" by another director, and one member per case: active in Mine, active in
    /// Theirs, moved from Theirs to Mine, in no choir, and one who left Mine.
    /// </summary>
    private async Task<DirectorScope> SeedDirectorScopeAsync(CancellationToken cancellationToken = default)
    {
        var me = await _db.AddUserAsync("me@test.com", RoleNames.ChoirDirector, cancellationToken);
        var other = await _db.AddUserAsync("other@test.com", RoleNames.ChoirDirector, cancellationToken);
        var inMine = await AddMemberAsync("In Mine", MemberStatus.Active, [], cancellationToken);
        var inTheirs = await AddMemberAsync("In Theirs", MemberStatus.Active, [], cancellationToken);
        var movedToMine = await AddMemberAsync("Moved To Mine", MemberStatus.Active, [], cancellationToken);
        var noChoir = await AddMemberAsync("No Choir", MemberStatus.Active, [], cancellationToken);
        var leftMine = await AddMemberAsync("Left Mine", MemberStatus.Active, [], cancellationToken);
        var skill = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Tenor", IsActive = true };
        var mine = new Choir { Id = Guid.NewGuid(), Name = "Mine", DirectorId = me.Id };
        var theirs = new Choir { Id = Guid.NewGuid(), Name = "Theirs", DirectorId = other.Id };

        await using var context = _db.NewContext();
        context.Skills.Add(skill);
        context.Choirs.AddRange(mine, theirs);
        context.ChoirMemberships.AddRange(
            NewMembership(mine.Id, inMine),
            NewMembership(theirs.Id, inTheirs),
            NewMembership(mine.Id, movedToMine),
            NewMembership(theirs.Id, movedToMine, isActive: false),
            NewMembership(mine.Id, leftMine, isActive: false));
        await context.SaveChangesAsync(cancellationToken);

        return new DirectorScope(me.Id, skill.Id, inMine, inTheirs, movedToMine, noChoir, leftMine);

        static ChoirMembership NewMembership(Guid choirId, Guid memberId, bool isActive = true) => new()
        {
            Id = Guid.NewGuid(), ChoirId = choirId, MemberId = memberId, JoinedDate = new DateOnly(2026, 1, 1),
            IsActive = isActive,
        };
    }

    private async Task<PagedList<MemberProfile>> SearchMembersAsync(
        SearchMemberProfilesRequest filter, CancellationToken cancellationToken = default,
        IReadOnlyCollection<Guid>? directedChoirIds = null)
    {
        await using var context = _db.NewContext();
        return await new MemberProfileRepository(context).SearchAsync(null, filter, directedChoirIds, cancellationToken);
    }

    [Fact]
    public async Task MemberProfile_Search_DirectedChoirs_KeepsOwnChoirAndNoChoir_ChoirIdNarrows_Async()
    {
        var seed = await SeedDirectorScopeAsync(_ct);
        Guid mineId;
        await using (var context = _db.NewContext())
            mineId = (await context.Choirs.SingleAsync(c => c.DirectorId == seed.MeId, _ct)).Id;

        var scoped = await SearchMembersAsync(new SearchMemberProfilesRequest(), _ct, [mineId]);
        var byChoir = await SearchMembersAsync(new SearchMemberProfilesRequest { ChoirId = mineId }, _ct);

        Assert.Equal(
            new[] { seed.InMine, seed.MovedToMine, seed.NoChoir, seed.LeftMine }.Order(),
            scoped.Items.Select(x => x.Id).Order());
        Assert.Equal(new[] { seed.InMine, seed.MovedToMine }.Order(), byChoir.Items.Select(x => x.Id).Order());
    }

    private async Task<PagedList<MemberProfile>> GetLearnersAsync(Guid materialId, Guid? targetSkillId,
        SearchMaterialLearningProgressRequest filter, CancellationToken cancellationToken = default)
    {
        await using var context = _db.NewContext();
        return await new MemberProfileRepository(context)
            .GetLearnersOfMaterialAsync(materialId, targetSkillId, Guid.NewGuid(), filter, cancellationToken);
    }

    /// <summary>Adds a member whose given skills are approved; returns the member id.</summary>
    private async Task<Guid> AddMemberAsync(
        string fullName, MemberStatus status, Guid[] approvedSkillIds, CancellationToken cancellationToken = default)
    {
        var user = await _db.AddUserAsync(
            $"{fullName.ToLowerInvariant()}@test.com", cancellationToken: cancellationToken, fullName: fullName);
        var member = new MemberProfile { Id = Guid.NewGuid(), UserId = user.Id, Status = status };
        await using var context = _db.NewContext();
        context.MemberProfiles.Add(member);
        context.MemberSkills.AddRange(approvedSkillIds.Select(id => NewMemberSkill(member.Id, id, ApprovalStatus.Approved)));
        await context.SaveChangesAsync(cancellationToken);
        return member.Id;
    }

    // ---- MaterialLearningProgressRepository ----

    [Fact]
    public async Task UpsertAsync_FirstMark_CreatesRow_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);
        var materialId = await MaterialIdAsync("General sheet", _ct);

        await using (var context = _db.NewContext())
        {
            var progress = await new MaterialLearningProgressRepository(context)
                .UpsertAsync(seed.MemberId, materialId, LearningStatus.Learned, _ct);
            Assert.NotEqual(Guid.Empty, progress.Id);
        }

        await using var verify = _db.NewContext();
        var row = await verify.MaterialLearningProgresses.SingleAsync(_ct);
        Assert.Equal((seed.MemberId, materialId, LearningStatus.Learned), (row.MemberId, row.MaterialId, row.Status));
    }

    [Fact]
    public async Task UpsertAsync_ExistingRow_UpdatesItAndLeavesOtherRowsAlone_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);
        var materialId = await MaterialIdAsync("General sheet", _ct);
        var otherMaterialId = await MaterialIdAsync("Alto audio", _ct);
        var existing = await AddProgressAsync(seed.MemberId, materialId, LearningStatus.Learned, _ct);
        var other = await AddProgressAsync(seed.MemberId, otherMaterialId, LearningStatus.Learned, _ct);

        await using (var context = _db.NewContext())
        {
            await new MaterialLearningProgressRepository(context)
                .UpsertAsync(seed.MemberId, materialId, LearningStatus.NeedsPractice, _ct);
        }

        await using var verify = _db.NewContext();
        var rows = await verify.MaterialLearningProgresses.ToDictionaryAsync(p => p.Id, _ct);
        Assert.Equal(2, rows.Count);
        Assert.Equal(LearningStatus.NeedsPractice, rows[existing.Id].Status);
        Assert.True(rows[existing.Id].UpdatedAt > existing.UpdatedAt);
        Assert.Equal(LearningStatus.Learned, rows[other.Id].Status);
    }

    [Fact]
    public async Task UpsertAsync_ConcurrentFirstMark_UpdatesTheRowTheOtherRequestInserted_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);
        var materialId = await MaterialIdAsync("General sheet", _ct);
        MaterialLearningProgress? raced = null;
        // Runs after the repository has read "no row" and before it inserts, like a second request would.
        var race = new BeforeFirstSaveInterceptor(async () =>
            raced = await AddProgressAsync(seed.MemberId, materialId, LearningStatus.NeedsPractice, _ct));

        await using (var context = _db.NewContext(race))
        {
            var progress = await new MaterialLearningProgressRepository(context)
                .UpsertAsync(seed.MemberId, materialId, LearningStatus.Learned, _ct);

            Assert.Equal(raced!.Id, progress.Id);
            Assert.Equal(LearningStatus.Learned, progress.Status);
        }

        await using var verify = _db.NewContext();
        var row = await verify.MaterialLearningProgresses.SingleAsync(_ct);
        Assert.Equal((raced.Id, LearningStatus.Learned), (row.Id, row.Status));
    }

    private async Task<Guid> MaterialIdAsync(string title, CancellationToken cancellationToken = default)
    {
        await using var context = _db.NewContext();
        return await context.MusicMaterials.Where(m => m.Title == title).Select(m => m.Id).SingleAsync(cancellationToken);
    }

    private async Task<MaterialLearningProgress> AddProgressAsync(
        Guid memberId, Guid materialId, LearningStatus status, CancellationToken cancellationToken = default)
    {
        var progress = new MaterialLearningProgress
        {
            Id = Guid.NewGuid(), MemberId = memberId, MaterialId = materialId,
            Status = status, UpdatedAt = DateTime.UtcNow.AddDays(-1),
        };
        await using var context = _db.NewContext();
        context.MaterialLearningProgresses.Add(progress);
        await context.SaveChangesAsync(cancellationToken);
        return progress;
    }

    /// <summary>Runs <paramref name="action"/> once, just before the context's first save hits the database.</summary>
    private sealed class BeforeFirstSaveInterceptor(Func<Task> action) : SaveChangesInterceptor
    {
        private bool _hasRun;

        public override async ValueTask<InterceptionResult<int>> SavingChangesAsync(
            DbContextEventData eventData, InterceptionResult<int> result, CancellationToken cancellationToken = default)
        {
            if (!_hasRun)
            {
                _hasRun = true;
                await action();
            }

            return result;
        }
    }

    private async Task<PagedList<MusicMaterial>> SearchMaterialsAsync(
        Guid memberId, string? keyword, SearchMusicMaterialsRequest filter, CancellationToken cancellationToken = default)
    {
        await using var context = _db.NewContext();
        return await new MusicMaterialRepository(context).GetActiveForMemberAsync(memberId, keyword, filter, cancellationToken);
    }

    private sealed record MaterialSeed(Guid MemberId, Guid AltoId, Guid BassId, Guid SeasonId, Guid KinhHoaBinhId);

    /// <summary>
    /// One member with Alto and Guitar approved and Bass pending. "Kinh Hoa Binh" is classified in one season;
    /// "Ave Maria" has no classification; "Old song" is inactive.
    /// </summary>
    private async Task<MaterialSeed> SeedMaterialsAsync(CancellationToken cancellationToken = default)
    {
        var user = await _db.AddUserAsync("member@test.com", cancellationToken: cancellationToken, fullName: "Member");
        var member = new MemberProfile { Id = Guid.NewGuid(), UserId = user.Id };
        var alto = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Alto" };
        var bass = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Bass" };
        var guitar = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Instrument, Name = "Guitar" };
        var seasonId = Guid.NewGuid();
        var kinhHoaBinh = new Song { Id = Guid.NewGuid(), Title = "Kinh Hoa Binh" };
        var aveMaria = new Song { Id = Guid.NewGuid(), Title = "Ave Maria" };
        var oldSong = new Song { Id = Guid.NewGuid(), Title = "Old song", IsActive = false };

        await using var context = _db.NewContext();
        context.MemberProfiles.Add(member);
        context.Skills.AddRange(alto, bass, guitar);
        context.Songs.AddRange(kinhHoaBinh, aveMaria, oldSong);
        context.MemberSkills.AddRange(
            NewMemberSkill(member.Id, alto.Id, ApprovalStatus.Approved),
            NewMemberSkill(member.Id, guitar.Id, ApprovalStatus.Approved),
            NewMemberSkill(member.Id, bass.Id, ApprovalStatus.Pending));
        context.SongClassifications.Add(new SongClassification
        {
            Id = Guid.NewGuid(), SongId = kinhHoaBinh.Id,
            TargetType = ClassificationTarget.LiturgicalSeason, TargetId = seasonId,
        });
        context.MusicMaterials.AddRange(
            NewMaterial(kinhHoaBinh.Id, MaterialType.SheetMusic, "General sheet", null),
            NewMaterial(kinhHoaBinh.Id, MaterialType.SampleAudio, "Alto audio", alto.Id),
            NewMaterial(aveMaria.Id, MaterialType.SheetMusic, "Guitar chords", guitar.Id),
            NewMaterial(aveMaria.Id, MaterialType.SampleAudio, "Bass audio", bass.Id),
            NewMaterial(aveMaria.Id, MaterialType.Lyrics, "Deleted lyrics", null, isActive: false),
            NewMaterial(oldSong.Id, MaterialType.Lyrics, "Old lyrics", null));
        await context.SaveChangesAsync(cancellationToken);

        return new MaterialSeed(member.Id, alto.Id, bass.Id, seasonId, kinhHoaBinh.Id);
    }

    [Fact]
    public async Task SongSearch_LibraryFilters_UseClassificationAndActiveMaterials_Async()
    {
        await SeedMaterialsAsync(_ct);
        await using var context = _db.NewContext();
        var repository = new SongRepository(context);
        async Task<IEnumerable<string>> TitlesAsync(SearchSongsRequest filter) =>
            (await repository.SearchAsync(null, filter, _ct)).Items.Select(x => x.Title);

        Assert.Equal(["Ave Maria"], await TitlesAsync(new SearchSongsRequest { IsClassified = false }));
        Assert.Equal(["Kinh Hoa Binh"], await TitlesAsync(new SearchSongsRequest { IsClassified = true }));
        // Ave Maria's lyrics are deleted, so it lacks lyrics too.
        Assert.Equal(
            ["Ave Maria", "Kinh Hoa Binh"], await TitlesAsync(new SearchSongsRequest { MissingMaterialType = MaterialType.Lyrics }));
        Assert.Empty(await TitlesAsync(new SearchSongsRequest { MissingMaterialType = MaterialType.SheetMusic }));
    }

    [Theory]
    [InlineData("xin vâng", "Kim Long", true)]
    [InlineData("Xin Vang", "Kim Long", false)]
    [InlineData("Xin Vâng", "kim long", true)]
    [InlineData("Xin Vâng", null, false)]
    public async Task SongExistsByTitle_IgnoresCase_ButKeepsDiacritics_Async(string title, string? composer, bool expected)
    {
        await using (var seed = _db.NewContext())
        {
            seed.Songs.Add(new Song { Id = Guid.NewGuid(), Title = "Xin Vâng", Composer = "Kim Long" });
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();

        Assert.Equal(expected, await new SongRepository(context).ExistsByTitleAsync(title, composer, null, _ct));
    }

    [Fact]
    public async Task SongExistsByTitle_BothWithoutComposer_IsDuplicate_Async()
    {
        await using (var seed = _db.NewContext())
        {
            seed.Songs.Add(new Song { Id = Guid.NewGuid(), Title = "Ave Maria" });
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();

        Assert.True(await new SongRepository(context).ExistsByTitleAsync("ave maria", null, null, _ct));
    }

    [Fact]
    public async Task SongSearch_Keyword_MatchesActiveLyricsText_Async()
    {
        var withLyrics = new Song { Id = Guid.NewGuid(), Title = "Xin vang" };
        var deletedLyrics = new Song { Id = Guid.NewGuid(), Title = "Me oi" };
        await using (var seed = _db.NewContext())
        {
            seed.Songs.AddRange(withLyrics, deletedLyrics);
            seed.MusicMaterials.AddRange(
                new MusicMaterial
                {
                    Id = Guid.NewGuid(), SongId = withLyrics.Id, MaterialType = MaterialType.Lyrics, Title = "Lyrics",
                    LyricsText = "Xin vang nghe loi Chua phan",
                },
                new MusicMaterial
                {
                    Id = Guid.NewGuid(), SongId = deletedLyrics.Id, MaterialType = MaterialType.Lyrics, Title = "Lyrics",
                    LyricsText = "loi Chua phan day", IsActive = false,
                });
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var page = await new SongRepository(context).SearchAsync("loi Chua", new SearchSongsRequest(), _ct);

        Assert.Equal(withLyrics.Id, Assert.Single(page.Items).Id);
    }

    [Fact]
    public async Task SongStats_CountActiveMaterialsByType_AndClassification_Async()
    {
        var seed = await SeedMaterialsAsync(_ct);
        await using var context = _db.NewContext();
        var aveMariaId = (await context.Songs.SingleAsync(x => x.Title == "Ave Maria", _ct)).Id;

        var stats = await new SongRepository(context).GetStatsAsync([seed.KinhHoaBinhId, aveMariaId], VietnamTime.Today, _ct);

        Assert.True(stats[seed.KinhHoaBinhId].IsClassified);
        Assert.False(stats[aveMariaId].IsClassified);
        Assert.Equal(
            (1, 1, 0, 0),
            (stats[aveMariaId].MaterialCounts[MaterialType.SheetMusic], stats[aveMariaId].MaterialCounts[MaterialType.SampleAudio],
                stats[aveMariaId].MaterialCounts[MaterialType.Lyrics], stats[aveMariaId].TimesUsed));
    }

    private static MemberSkill NewMemberSkill(Guid memberId, Guid skillId, ApprovalStatus status) =>
        new() { Id = Guid.NewGuid(), MemberId = memberId, SkillId = skillId, Status = status, DeclaredAt = DateTime.UtcNow };

    private static MusicMaterial NewMaterial(
        Guid songId, MaterialType type, string title, Guid? targetSkillId, bool isActive = true) =>
        new()
        {
            Id = Guid.NewGuid(), SongId = songId, MaterialType = type, Title = title, TargetSkillId = targetSkillId,
            FilePublicId = $"harmonia/{Guid.NewGuid()}", FileName = "file.pdf", IsActive = isActive,
        };

    // ---- MemberSkillRepository ----

    private async Task<(Guid MemberId, Guid SkillId)> SeedMemberAndSkillAsync(CancellationToken cancellationToken = default)
    {
        var user = await _db.AddUserAsync("ms@test.com", cancellationToken: cancellationToken);
        var member = new MemberProfile { Id = Guid.NewGuid(), UserId = user.Id };
        var tenor = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Tenor" };

        await using var context = _db.NewContext();
        context.MemberProfiles.Add(member);
        context.Skills.Add(tenor);
        await context.SaveChangesAsync(cancellationToken);
        return (member.Id, tenor.Id);
    }

    [Fact]
    public async Task MemberSkill_RejectedRows_DoNotBlockNewDeclaration_Async()
    {
        var (memberId, skillId) = await SeedMemberAndSkillAsync(_ct);
        await using (var seed = _db.NewContext())
        {
            seed.MemberSkills.AddRange(
                NewMemberSkill(memberId, skillId, ApprovalStatus.Rejected),
                NewMemberSkill(memberId, skillId, ApprovalStatus.Rejected));
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var repository = new MemberSkillRepository(context);
        var hasLiveBefore = await repository.HasActiveDeclarationAsync(memberId, skillId, _ct);
        var added = await repository.TryAddAsync(NewMemberSkill(memberId, skillId, ApprovalStatus.Pending), _ct);

        Assert.False(hasLiveBefore);
        Assert.True(added);
        Assert.True(await repository.HasActiveDeclarationAsync(memberId, skillId, _ct));
    }

    [Fact]
    public async Task MemberSkill_TryAdd_SecondLiveDeclaration_ReturnsFalse_Async()
    {
        var (memberId, skillId) = await SeedMemberAndSkillAsync(_ct);
        await using (var seed = _db.NewContext())
        {
            seed.MemberSkills.Add(NewMemberSkill(memberId, skillId, ApprovalStatus.Approved));
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var added = await new MemberSkillRepository(context)
            .TryAddAsync(NewMemberSkill(memberId, skillId, ApprovalStatus.Pending), _ct);

        Assert.False(added);
        await using var verify = _db.NewContext();
        Assert.Equal(1, await verify.MemberSkills.CountAsync(x => x.MemberId == memberId, _ct));
    }

    [Fact]
    public async Task MemberSkill_GetByMember_ReturnsHistoryNewestFirstWithCategory_Async()
    {
        var (memberId, skillId) = await SeedMemberAndSkillAsync(_ct);
        var older = NewMemberSkill(memberId, skillId, ApprovalStatus.Rejected);
        older.DeclaredAt = DateTime.UtcNow.AddDays(-10);
        var newer = NewMemberSkill(memberId, skillId, ApprovalStatus.Pending);
        await using (var seed = _db.NewContext())
        {
            seed.MemberSkills.AddRange(older, newer);
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var repository = new MemberSkillRepository(context);
        var page = await repository.GetByMemberAsync(memberId, null, new PagingRequest(), _ct);
        var rejectedOnly = await repository.GetByMemberAsync(memberId, ApprovalStatus.Rejected, new PagingRequest(), _ct);

        Assert.Equal(2, page.TotalCount);
        Assert.Equal([newer.Id, older.Id], page.Items.Select(x => x.Id));
        Assert.All(page.Items, x => Assert.NotNull(x.Skill.Category));
        Assert.Equal(1, rejectedOnly.TotalCount);
        Assert.Equal(older.Id, Assert.Single(rejectedOnly.Items).Id);
    }

    [Fact]
    public async Task MemberSkill_TwoUploadsOfPendingEvidence_OnlyFirstWins_Async()
    {
        var (memberId, skillId) = await SeedMemberAndSkillAsync(_ct);
        var row = NewMemberSkill(memberId, skillId, ApprovalStatus.Pending);
        await using var seed = _db.NewContext();
        seed.Add(row);
        await seed.SaveChangesAsync(_ct);
        await using var first = _db.NewContext();
        await using var second = _db.NewContext();
        var a = new MemberSkillRepository(first);
        var b = new MemberSkillRepository(second);
        var winner = (await a.GetForReviewAsync(row.Id, _ct))!;
        var stale = (await b.GetForReviewAsync(row.Id, _ct))!;
        winner.EvidencePublicId = "winner.mp4";
        stale.EvidencePublicId = "stale.mp4";
        Assert.True(await a.TrySaveReviewAsync(winner, _ct));
        Assert.False(await b.TrySaveReviewAsync(stale, _ct));
        Assert.Equal("winner.mp4", (await b.GetWithSkillAsync(row.Id, _ct))!.EvidencePublicId);
    }

    [Fact]
    public async Task MemberSkill_TrySaveReview_ConcurrentReview_SecondReturnsFalseAndFirstStands_Async()
    {
        var (memberId, skillId) = await SeedMemberAndSkillAsync(_ct);
        var director = await _db.AddUserAsync("director@test.com", RoleNames.ChoirDirector, _ct);
        var row = NewMemberSkill(memberId, skillId, ApprovalStatus.Pending);
        await using (var seed = _db.NewContext())
        {
            seed.MemberSkills.Add(row);
            await seed.SaveChangesAsync(_ct);
        }

        // Both directors read the row while it is still Pending.
        await using var first = _db.NewContext();
        await using var second = _db.NewContext();
        var firstRepository = new MemberSkillRepository(first);
        var secondRepository = new MemberSkillRepository(second);
        var firstRow = (await firstRepository.GetForReviewAsync(row.Id, _ct))!;
        var secondRow = (await secondRepository.GetForReviewAsync(row.Id, _ct))!;

        firstRow.Status = ApprovalStatus.Approved;
        firstRow.ApprovedBy = director.Id;
        secondRow.Status = ApprovalStatus.Rejected;
        secondRow.ApprovedBy = director.Id;
        secondRow.RejectReason = "Not ready";

        Assert.True(await firstRepository.TrySaveReviewAsync(firstRow, _ct));
        Assert.False(await secondRepository.TrySaveReviewAsync(secondRow, _ct));

        await using var verify = _db.NewContext();
        var saved = await verify.MemberSkills.SingleAsync(x => x.Id == row.Id, _ct);
        Assert.Equal(ApprovalStatus.Approved, saved.Status);
        Assert.Null(saved.RejectReason);
    }

    // ---- PracticeAssignmentRepository ----

    private sealed record PracticeSeed(
        Guid MemberId, Guid ForAll, Guid ForMember, Guid ForApprovedSkill, Guid ForPendingSkill, Guid ForOtherMember, Guid Overdue);

    /// <summary>
    /// One member who holds Soprano approved and Alto pending. Of six assignments the member receives four:
    /// everyone, named directly, Soprano, and an overdue one for everyone; not Alto or another member's.
    /// </summary>
    private async Task<PracticeSeed> SeedPracticeAsync()
    {
        var soprano = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Soprano" };
        var alto = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Alto" };
        var user = await _db.AddUserAsync("member@test.com", cancellationToken: _ct);
        var otherUser = await _db.AddUserAsync("other@test.com", cancellationToken: _ct);
        var member = new MemberProfile { Id = Guid.NewGuid(), UserId = user.Id, Status = MemberStatus.Active };
        var other = new MemberProfile { Id = Guid.NewGuid(), UserId = otherUser.Id, Status = MemberStatus.Active };
        member.MemberSkills.Add(new MemberSkill { Id = Guid.NewGuid(), SkillId = soprano.Id, Status = ApprovalStatus.Approved });
        member.MemberSkills.Add(new MemberSkill { Id = Guid.NewGuid(), SkillId = alto.Id, Status = ApprovalStatus.Pending });

        PracticeAssignment Assignment(int dueInDays, AssignmentScope scope, params PracticeAssignmentTarget[] targets) => new()
        {
            Id = Guid.NewGuid(), Title = $"due {dueInDays}", Scope = scope,
            DueDate = DateTime.UtcNow.AddDays(dueInDays), Targets = [.. targets],
        };
        PracticeAssignmentTarget SkillTarget(Guid skillId) => new() { Id = Guid.NewGuid(), TargetType = TargetType.Skill, SkillId = skillId };
        PracticeAssignmentTarget MemberTarget(Guid memberId) => new() { Id = Guid.NewGuid(), TargetType = TargetType.Member, MemberId = memberId };

        var forAll = Assignment(3, AssignmentScope.All);
        var forMember = Assignment(1, AssignmentScope.Individual, MemberTarget(member.Id));
        var forApprovedSkill = Assignment(2, AssignmentScope.SkillGroup, SkillTarget(soprano.Id));
        var forPendingSkill = Assignment(2, AssignmentScope.SkillGroup, SkillTarget(alto.Id));
        var forOtherMember = Assignment(2, AssignmentScope.Individual, MemberTarget(other.Id));
        var overdue = Assignment(-1, AssignmentScope.All);

        SubmissionStatus[] attempts = [SubmissionStatus.NeedsRevision, SubmissionStatus.Submitted];
        forAll.Submissions = attempts
            .Select((status, i) => new PracticeSubmission
            {
                Id = Guid.NewGuid(), MemberId = member.Id, AttemptNo = i + 1, Status = status, AudioPublicId = "a",
            })
            .Append(new PracticeSubmission { Id = Guid.NewGuid(), MemberId = other.Id, AttemptNo = 5, AudioPublicId = "b" })
            .ToList();

        await using var context = _db.NewContext();
        context.AddRange(soprano, alto, member, other, forAll, forMember, forApprovedSkill, forPendingSkill, forOtherMember, overdue);
        await context.SaveChangesAsync(_ct);

        return new PracticeSeed(member.Id, forAll.Id, forMember.Id, forApprovedSkill.Id, forPendingSkill.Id, forOtherMember.Id, overdue.Id);
    }

    [Fact]
    public async Task PracticeAssignment_IsInstrumentOnlyForMember_DependsOnTheSkillsThatReachTheMember_Async()
    {
        var alto = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Alto" };
        var guitar = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Instrument, Name = "Guitar" };
        var guitaristUser = await _db.AddUserAsync("guitarist@test.com", cancellationToken: _ct);
        var singerUser = await _db.AddUserAsync("singer@test.com", cancellationToken: _ct);
        var guitarist = new MemberProfile { Id = Guid.NewGuid(), UserId = guitaristUser.Id };
        var singer = new MemberProfile { Id = Guid.NewGuid(), UserId = singerUser.Id };
        guitarist.MemberSkills.Add(new MemberSkill { Id = Guid.NewGuid(), SkillId = guitar.Id, Status = ApprovalStatus.Approved });
        guitarist.MemberSkills.Add(new MemberSkill { Id = Guid.NewGuid(), SkillId = alto.Id, Status = ApprovalStatus.Pending });
        singer.MemberSkills.Add(new MemberSkill { Id = Guid.NewGuid(), SkillId = guitar.Id, Status = ApprovalStatus.Approved });
        singer.MemberSkills.Add(new MemberSkill { Id = Guid.NewGuid(), SkillId = alto.Id, Status = ApprovalStatus.Approved });

        PracticeAssignment Assignment(AssignmentScope scope, params Guid[] skillIds) => new()
        {
            Id = Guid.NewGuid(), Title = "t", Scope = scope, DueDate = DateTime.UtcNow.AddDays(1),
            Targets = [.. skillIds.Select(id => new PracticeAssignmentTarget
            {
                Id = Guid.NewGuid(), TargetType = TargetType.Skill, SkillId = id,
            })],
        };
        var guitarOnly = Assignment(AssignmentScope.SkillGroup, guitar.Id);
        var mixed = Assignment(AssignmentScope.SkillGroup, alto.Id, guitar.Id);
        var altoOnly = Assignment(AssignmentScope.SkillGroup, alto.Id);
        var forAll = Assignment(AssignmentScope.All);
        await using (var seed = _db.NewContext())
        {
            seed.AddRange(alto, guitar, guitarist, singer, guitarOnly, mixed, altoOnly, forAll);
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var repository = new PracticeAssignmentRepository(context);
        Task<bool> IsInstrumentOnly(PracticeAssignment a, MemberProfile m) =>
            repository.IsInstrumentOnlyForMemberAsync(a.Id, m.Id, _ct);

        Assert.True(await IsInstrumentOnly(guitarOnly, guitarist));
        Assert.True(await IsInstrumentOnly(mixed, guitarist)); // Alto is only pending
        Assert.False(await IsInstrumentOnly(mixed, singer));
        Assert.True(await IsInstrumentOnly(guitarOnly, singer));
        Assert.False(await IsInstrumentOnly(altoOnly, guitarist)); // no skill reaches them: nothing to block
        Assert.False(await IsInstrumentOnly(forAll, guitarist));
    }

    [Fact]
    public async Task PracticeAssignment_GetVocalPartNamesForMember_ApprovedVocalSkills_NarrowedByTargets_Async()
    {
        var soprano = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Soprano" };
        var alto = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Alto" };
        var tenor = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Tenor" };
        var guitar = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Instrument, Name = "Guitar" };
        var singerUser = await _db.AddUserAsync("parts@test.com", cancellationToken: _ct);
        var guitaristUser = await _db.AddUserAsync("noparts@test.com", cancellationToken: _ct);
        var singer = new MemberProfile { Id = Guid.NewGuid(), UserId = singerUser.Id };
        var guitarist = new MemberProfile { Id = Guid.NewGuid(), UserId = guitaristUser.Id };
        singer.MemberSkills.Add(new MemberSkill { Id = Guid.NewGuid(), SkillId = soprano.Id, Status = ApprovalStatus.Approved });
        singer.MemberSkills.Add(new MemberSkill { Id = Guid.NewGuid(), SkillId = alto.Id, Status = ApprovalStatus.Approved });
        singer.MemberSkills.Add(new MemberSkill { Id = Guid.NewGuid(), SkillId = tenor.Id, Status = ApprovalStatus.Pending });
        singer.MemberSkills.Add(new MemberSkill { Id = Guid.NewGuid(), SkillId = guitar.Id, Status = ApprovalStatus.Approved });
        guitarist.MemberSkills.Add(new MemberSkill { Id = Guid.NewGuid(), SkillId = guitar.Id, Status = ApprovalStatus.Approved });

        PracticeAssignment Assignment(AssignmentScope scope, params Guid[] skillIds) => new()
        {
            Id = Guid.NewGuid(), Title = "t", Scope = scope, DueDate = DateTime.UtcNow.AddDays(1),
            Targets = [.. skillIds.Select(id => new PracticeAssignmentTarget
            {
                Id = Guid.NewGuid(), TargetType = TargetType.Skill, SkillId = id,
            })],
        };
        var forAll = Assignment(AssignmentScope.All);
        var altoOnly = Assignment(AssignmentScope.SkillGroup, alto.Id);
        var tenorOnly = Assignment(AssignmentScope.SkillGroup, tenor.Id);
        await using (var seed = _db.NewContext())
        {
            seed.AddRange(soprano, alto, tenor, guitar, singer, guitarist, forAll, altoOnly, tenorOnly);
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var repository = new PracticeAssignmentRepository(context);
        async Task<string[]> Parts(PracticeAssignment a, MemberProfile m) =>
            [.. (await repository.GetVocalSkillsForMemberAsync(a.Id, m.Id, _ct)).Select(x => x.Name).Order()];

        Assert.Equal(["Alto", "Soprano"], await Parts(forAll, singer)); // pending Tenor and Guitar left out
        Assert.Equal(["Alto"], await Parts(altoOnly, singer));
        Assert.Equal(["Alto", "Soprano"], await Parts(tenorOnly, singer)); // targeted part not approved: all parts
        Assert.Empty(await Parts(forAll, guitarist));
    }

    [Fact]
    public async Task PracticeAssignment_GetByIdForMember_LoadsEveryAttachedMaterial_Async()
    {
        var seed = await SeedPracticeAsync();
        var song = new Song { Id = Guid.NewGuid(), Title = "Song" };
        var sheet = NewMaterial(song.Id, MaterialType.SheetMusic, "Sheet", null);
        var audio = NewMaterial(song.Id, MaterialType.SampleAudio, "Audio", null);
        await using (var seedContext = _db.NewContext())
        {
            seedContext.AddRange(song, sheet, audio);
            seedContext.PracticeAssignmentMaterials.AddRange(
                new PracticeAssignmentMaterial { Id = Guid.NewGuid(), PracticeAssignmentId = seed.ForAll, MaterialId = audio.Id, DisplayOrder = 1 },
                new PracticeAssignmentMaterial { Id = Guid.NewGuid(), PracticeAssignmentId = seed.ForAll, MaterialId = sheet.Id, DisplayOrder = 0 });
            await seedContext.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var assignment = await new PracticeAssignmentRepository(context).GetByIdForMemberAsync(seed.ForAll, seed.MemberId, _ct);

        Assert.Equal(
            ["Sheet", "Audio"],
            assignment!.Materials.OrderBy(x => x.DisplayOrder).Select(x => x.Material.Title));
    }

    [Fact]
    public async Task PracticeAssignment_GetForMember_ReturnsReceivedAssignments_Async()
    {
        var seed = await SeedPracticeAsync();
        await using var context = _db.NewContext();

        var page = await new PracticeAssignmentRepository(context)
            .GetForMemberAsync(seed.MemberId, new SearchMyPracticeAssignmentsRequest(), _ct);

        Assert.Equal(
            new[] { seed.Overdue, seed.ForMember, seed.ForApprovedSkill, seed.ForAll }.Order(),
            page.Items.Select(x => x.Id).Order());
        Assert.Equal(4, page.TotalCount);
    }

    [Fact]
    public async Task PracticeAssignment_GetForMember_NewestAssignedFirstBeforePaging_Async()
    {
        var user = await _db.AddUserAsync("newest@test.com", cancellationToken: _ct);
        var member = new MemberProfile { Id = Guid.NewGuid(), UserId = user.Id };
        // The older one is due sooner, so ordering by due date would put it first.
        var older = new PracticeAssignment
        {
            Id = Guid.NewGuid(), Title = "older", Scope = AssignmentScope.All, DueDate = DateTime.UtcNow.AddDays(1),
        };
        var newer = new PracticeAssignment
        {
            Id = Guid.NewGuid(), Title = "newer", Scope = AssignmentScope.All, DueDate = DateTime.UtcNow.AddDays(5),
        };
        await using (var seedContext = _db.NewContext())
        {
            seedContext.AddRange(member, older, newer);
            await seedContext.SaveChangesAsync(_ct);
            // The audit interceptor stamps CreatedAt on insert, so set the assigned times afterwards.
            await seedContext.PracticeAssignments.Where(x => x.Id == older.Id)
                .ExecuteUpdateAsync(s => s.SetProperty(x => x.CreatedAt, DateTime.UtcNow.AddDays(-2)), _ct);
            await seedContext.PracticeAssignments.Where(x => x.Id == newer.Id)
                .ExecuteUpdateAsync(s => s.SetProperty(x => x.CreatedAt, DateTime.UtcNow.AddDays(-1)), _ct);
        }

        await using var context = _db.NewContext();
        var repository = new PracticeAssignmentRepository(context);
        var firstPage = await repository.GetForMemberAsync(
            member.Id, new SearchMyPracticeAssignmentsRequest { IsOpen = true, PageNumber = 1, PageSize = 1 }, _ct);
        var secondPage = await repository.GetForMemberAsync(
            member.Id, new SearchMyPracticeAssignmentsRequest { IsOpen = true, PageNumber = 2, PageSize = 1 }, _ct);

        Assert.Equal(newer.Id, Assert.Single(firstPage.Items).Id);
        Assert.Equal(older.Id, Assert.Single(secondPage.Items).Id);
        Assert.Equal(2, firstPage.TotalCount);
    }

    [Fact]
    public async Task PracticeAssignment_GetForMember_LoadsOnlyMembersNewestSubmission_Async()
    {
        var seed = await SeedPracticeAsync();
        await using var context = _db.NewContext();

        var page = await new PracticeAssignmentRepository(context)
            .GetForMemberAsync(seed.MemberId, new SearchMyPracticeAssignmentsRequest(), _ct);

        var submission = Assert.Single(page.Items.Single(x => x.Id == seed.ForAll).Submissions);
        Assert.Equal(seed.MemberId, submission.MemberId);
        Assert.Equal(2, submission.AttemptNo);
    }

    [Theory]
    [InlineData(true, 3)]
    [InlineData(false, 1)]
    public async Task PracticeAssignment_GetForMember_IsOpenFiltersByDueDate_Async(bool isOpen, int expected)
    {
        var seed = await SeedPracticeAsync();
        await using var context = _db.NewContext();

        var page = await new PracticeAssignmentRepository(context)
            .GetForMemberAsync(seed.MemberId, new SearchMyPracticeAssignmentsRequest { IsOpen = isOpen }, _ct);

        Assert.Equal(expected, page.TotalCount);
    }

    [Fact]
    public async Task PracticeSearch_FiltersByChoirSkillAndMemberName_Async()
    {
        var tenor = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Tenor" };
        var choirA = new Choir { Id = Guid.NewGuid(), Name = "Choir A" };
        var choirB = new Choir { Id = Guid.NewGuid(), Name = "Choir B" };
        var anna = new MemberProfile
        {
            Id = Guid.NewGuid(), Status = MemberStatus.Active,
            UserId = (await _db.AddUserAsync("anna@test.com", cancellationToken: _ct, fullName: "Anna Nguyen")).Id,
        };
        var bao = new MemberProfile
        {
            Id = Guid.NewGuid(), Status = MemberStatus.Active,
            UserId = (await _db.AddUserAsync("bao@test.com", cancellationToken: _ct, fullName: "Bao Tran")).Id,
        };
        var bySkill = new PracticeAssignment
        {
            Id = Guid.NewGuid(), Title = "Kinh Hoa Binh", Scope = AssignmentScope.SkillGroup, ChoirId = choirA.Id,
            DueDate = DateTime.UtcNow.AddDays(3),
            Targets = [new() { Id = Guid.NewGuid(), TargetType = TargetType.Skill, SkillId = tenor.Id }],
            Submissions = [new() { Id = Guid.NewGuid(), MemberId = bao.Id, AttemptNo = 1, AudioPublicId = "b" }],
        };
        var byName = new PracticeAssignment
        {
            Id = Guid.NewGuid(), Title = "Alleluia", Scope = AssignmentScope.Individual, ChoirId = choirB.Id,
            DueDate = DateTime.UtcNow.AddDays(3),
            Targets = [new() { Id = Guid.NewGuid(), TargetType = TargetType.Member, MemberId = anna.Id }],
            Submissions = [new() { Id = Guid.NewGuid(), MemberId = anna.Id, AttemptNo = 1, AudioPublicId = "a" }],
        };
        await using (var seed = _db.NewContext())
        {
            seed.AddRange(tenor, choirA, choirB, anna, bao, bySkill, byName);
            await seed.SaveChangesAsync(_ct);
        }
        await using var context = _db.NewContext();
        var assignments = new PracticeAssignmentRepository(context);
        var submissions = new PracticeSubmissionRepository(context);

        async Task<Guid> AssignmentAsync(SearchPracticeAssignmentsRequest filter) =>
            Assert.Single((await assignments.SearchAsync(filter, null, _ct)).Items).Id;
        async Task<Guid> SubmitterAsync(Guid? assignmentId, SearchPracticeSubmissionsRequest filter) =>
            Assert.Single((await submissions.SearchAsync(assignmentId, filter, null, _ct)).Items).MemberId;

        Assert.Equal(bySkill.Id, await AssignmentAsync(new() { ChoirId = choirA.Id }));
        Assert.Equal(bySkill.Id, await AssignmentAsync(new() { SkillId = tenor.Id }));
        Assert.Equal(bySkill.Id, await AssignmentAsync(new() { Keyword = "Hoa Binh" }));
        Assert.Equal(byName.Id, await AssignmentAsync(new() { Keyword = "Anna" }));
        Assert.Equal(anna.Id, await SubmitterAsync(null, new() { ChoirId = choirB.Id }));
        Assert.Equal(bao.Id, await SubmitterAsync(null, new() { SkillId = tenor.Id }));
        Assert.Equal(bao.Id, await SubmitterAsync(null, new() { Keyword = "Bao" }));
        // Within one assignment the choir filter is ignored.
        Assert.Equal(bao.Id, await SubmitterAsync(bySkill.Id, new() { ChoirId = choirB.Id }));
    }

    [Fact]
    public async Task PracticeAssignment_GetByIdForMember_NotReceived_ReturnsNull_Async()
    {
        var seed = await SeedPracticeAsync();
        await using var context = _db.NewContext();
        var repository = new PracticeAssignmentRepository(context);

        Assert.NotNull(await repository.GetByIdForMemberAsync(seed.ForApprovedSkill, seed.MemberId, _ct));
        Assert.Null(await repository.GetByIdForMemberAsync(seed.ForPendingSkill, seed.MemberId, _ct));
        Assert.Null(await repository.GetByIdForMemberAsync(seed.ForOtherMember, seed.MemberId, _ct));
    }

    private sealed record ProgressSeed(
        Guid MemberId, Guid OpenNotSubmitted, Guid OverdueNotSubmitted, Guid OverdueNeedsRevision,
        Guid LatePassed, Guid OpenSubmitted, Guid OnlyOtherMemberSubmitted);

    /// <summary>
    /// Six assignments for everyone, seen by one member. "Late" ones are past due. OverdueNeedsRevision went
    /// Submitted then NeedsRevision; LatePassed went NeedsRevision then Passed, so only the newest attempt counts.
    /// OnlyOtherMemberSubmitted has a Passed attempt from someone else, which must not count for this member.
    /// </summary>
    private async Task<ProgressSeed> SeedProgressAsync()
    {
        var user = await _db.AddUserAsync("progress@test.com", cancellationToken: _ct);
        var otherUser = await _db.AddUserAsync("progress-other@test.com", cancellationToken: _ct);
        var member = new MemberProfile { Id = Guid.NewGuid(), UserId = user.Id };
        var other = new MemberProfile { Id = Guid.NewGuid(), UserId = otherUser.Id };

        PracticeAssignment Assignment(int dueInDays, params (MemberProfile By, SubmissionStatus Status)[] attempts) => new()
        {
            Id = Guid.NewGuid(), Title = "t", Scope = AssignmentScope.All, DueDate = DateTime.UtcNow.AddDays(dueInDays),
            Submissions = attempts.Select((a, i) => new PracticeSubmission
            {
                Id = Guid.NewGuid(), MemberId = a.By.Id, AttemptNo = i + 1, Status = a.Status, AudioPublicId = "audio",
            }).ToList(),
        };

        var openNotSubmitted = Assignment(2);
        var overdueNotSubmitted = Assignment(-1);
        var overdueNeedsRevision = Assignment(-1, (member, SubmissionStatus.Submitted), (member, SubmissionStatus.NeedsRevision));
        var latePassed = Assignment(-1, (member, SubmissionStatus.NeedsRevision), (member, SubmissionStatus.Passed));
        var openSubmitted = Assignment(2, (member, SubmissionStatus.Submitted));
        var onlyOther = Assignment(2, (other, SubmissionStatus.Passed));

        await using var context = _db.NewContext();
        context.AddRange(member, other, openNotSubmitted, overdueNotSubmitted, overdueNeedsRevision, latePassed, openSubmitted, onlyOther);
        await context.SaveChangesAsync(_ct);

        return new ProgressSeed(member.Id, openNotSubmitted.Id, overdueNotSubmitted.Id, overdueNeedsRevision.Id,
            latePassed.Id, openSubmitted.Id, onlyOther.Id);
    }

    private async Task<Guid[]> FilterAsync(Guid memberId, SearchMyPracticeAssignmentsRequest filter)
    {
        await using var context = _db.NewContext();
        var page = await new PracticeAssignmentRepository(context).GetForMemberAsync(memberId, filter, _ct);
        return page.Items.Select(x => x.Id).Order().ToArray();
    }

    [Fact]
    public async Task PracticeAssignment_FilterByStatus_MatchesNewestAttemptOfThisMember_Async()
    {
        var seed = await SeedProgressAsync();

        Assert.Equal([seed.OpenSubmitted], await FilterAsync(seed.MemberId, new() { Status = SubmissionStatus.Submitted }));
        Assert.Equal([seed.OverdueNeedsRevision], await FilterAsync(seed.MemberId, new() { Status = SubmissionStatus.NeedsRevision }));
        Assert.Equal([seed.LatePassed], await FilterAsync(seed.MemberId, new() { Status = SubmissionStatus.Passed }));
    }

    [Fact]
    public async Task PracticeAssignment_FilterByHasSubmission_CombinesWithIsOpen_Async()
    {
        var seed = await SeedProgressAsync();

        Assert.Equal(
            new[] { seed.OpenNotSubmitted, seed.OverdueNotSubmitted, seed.OnlyOtherMemberSubmitted }.Order(),
            await FilterAsync(seed.MemberId, new() { HasSubmission = false }));
        Assert.Equal(
            new[] { seed.OpenNotSubmitted, seed.OnlyOtherMemberSubmitted }.Order(),
            await FilterAsync(seed.MemberId, new() { HasSubmission = false, IsOpen = true }));
    }

    [Fact]
    public async Task PracticeAssignment_OverdueFilter_AgreesWithDomainRule_Async()
    {
        var seed = await SeedProgressAsync();
        await using var context = _db.NewContext();
        var repository = new PracticeAssignmentRepository(context);

        // The SQL filter and PracticeAssignment.IsOverdue must pick the same assignments from the same data.
        var filtered = await FilterAsync(seed.MemberId, new() { Status = SubmissionStatus.Overdue });
        var progress = await repository.GetProgressForMemberAsync(seed.MemberId, _ct);
        var now = DateTime.UtcNow;

        Assert.Equal(new[] { seed.OverdueNotSubmitted, seed.OverdueNeedsRevision }.Order(), filtered);
        Assert.Equal(filtered.Length, progress.Count(x => PracticeAssignment.IsOverdue(x.DueDate, x.LatestStatus, now)));
    }

    [Fact]
    public async Task PracticeAssignment_GetProgressForMember_OneRowPerAssignmentWithNewestStatus_Async()
    {
        var seed = await SeedProgressAsync();
        await using var context = _db.NewContext();

        var progress = await new PracticeAssignmentRepository(context).GetProgressForMemberAsync(seed.MemberId, _ct);

        Assert.Equal(
            // Enum order: Submitted, Passed, NeedsRevision.
            new SubmissionStatus?[] { null, null, null, SubmissionStatus.Submitted, SubmissionStatus.Passed, SubmissionStatus.NeedsRevision },
            progress.Select(x => x.LatestStatus).OrderBy(x => x.HasValue).ThenBy(x => x));
    }

    // ---- PracticeSubmissionRepository ----

    [Fact]
    public async Task PracticeSubmission_TryAdd_SameAttemptTwice_SecondReturnsFalse_Async()
    {
        var seed = await SeedPracticeAsync();
        PracticeSubmission Attempt(int attemptNo) => new()
        {
            Id = Guid.NewGuid(), PracticeAssignmentId = seed.ForMember, MemberId = seed.MemberId,
            AttemptNo = attemptNo, AudioPublicId = "audio", SubmittedAt = DateTime.UtcNow,
        };

        await using (var first = _db.NewContext())
        {
            Assert.True(await new PracticeSubmissionRepository(first).TryAddAsync(Attempt(1), _ct));
        }

        await using var second = _db.NewContext();
        var repository = new PracticeSubmissionRepository(second);
        Assert.False(await repository.TryAddAsync(Attempt(1), _ct));
        Assert.True(await repository.TryAddAsync(Attempt(2), _ct));
    }

    private sealed record SubmissionSeed(
        Guid AssignmentId, Guid BinhOld, Guid BinhNewest, Guid AnNewest, Guid OtherAssignmentSubmission);

    /// <summary>
    /// Assignment A: Binh submitted twice (attempt 1 NeedsRevision, attempt 2 Submitted), An once (Passed).
    /// Assignment B: An submitted once (Submitted), earliest of all. Submission times go up in seeding order,
    /// except B's which is the oldest.
    /// </summary>
    private async Task<SubmissionSeed> SeedSubmissionsAsync()
    {
        var anUser = await _db.AddUserAsync("an@test.com", fullName: "An", cancellationToken: _ct);
        var binhUser = await _db.AddUserAsync("binh@test.com", fullName: "Binh", cancellationToken: _ct);
        var an = new MemberProfile { Id = Guid.NewGuid(), UserId = anUser.Id };
        var binh = new MemberProfile { Id = Guid.NewGuid(), UserId = binhUser.Id };
        var due = DateTime.UtcNow.AddDays(2);
        var a = new PracticeAssignment { Id = Guid.NewGuid(), Title = "A", Scope = AssignmentScope.All, DueDate = due };
        var b = new PracticeAssignment { Id = Guid.NewGuid(), Title = "B", Scope = AssignmentScope.All, DueDate = due };
        var start = DateTime.UtcNow.AddHours(-10);

        PracticeSubmission Submission(PracticeAssignment assignment, MemberProfile member, int attemptNo, SubmissionStatus status, int hour) => new()
        {
            Id = Guid.NewGuid(), PracticeAssignmentId = assignment.Id, MemberId = member.Id, AttemptNo = attemptNo,
            Status = status, AudioPublicId = "audio", SubmittedAt = start.AddHours(hour),
        };

        var binhOld = Submission(a, binh, 1, SubmissionStatus.NeedsRevision, 1);
        var binhNewest = Submission(a, binh, 2, SubmissionStatus.Submitted, 2);
        var anNewest = Submission(a, an, 1, SubmissionStatus.Passed, 3);
        var other = Submission(b, an, 1, SubmissionStatus.Submitted, 0);

        await using var context = _db.NewContext();
        context.AddRange(an, binh, a, b, binhOld, binhNewest, anNewest, other);
        await context.SaveChangesAsync(_ct);

        return new SubmissionSeed(a.Id, binhOld.Id, binhNewest.Id, anNewest.Id, other.Id);
    }

    [Fact]
    public async Task PracticeSubmission_SearchByAssignment_NewestPerMemberOrderedByName_Async()
    {
        var seed = await SeedSubmissionsAsync();
        await using var context = _db.NewContext();

        var page = await new PracticeSubmissionRepository(context)
            .SearchAsync(seed.AssignmentId, new SearchPracticeSubmissionsRequest(), null, _ct);

        Assert.Equal([seed.AnNewest, seed.BinhNewest], page.Items.Select(x => x.Id));
        Assert.Equal("An", page.Items[0].Member.User.FullName);
        Assert.Equal("A", page.Items[0].PracticeAssignment.Title);
    }

    [Fact]
    public async Task PracticeSubmission_SearchByAssignment_AllAttemptsNewestFirstPerMember_Async()
    {
        var seed = await SeedSubmissionsAsync();
        await using var context = _db.NewContext();

        var page = await new PracticeSubmissionRepository(context)
            .SearchAsync(seed.AssignmentId, new SearchPracticeSubmissionsRequest { AllAttempts = true }, null, _ct);

        Assert.Equal([seed.AnNewest, seed.BinhNewest, seed.BinhOld], page.Items.Select(x => x.Id));
    }

    [Fact]
    public async Task PracticeSubmission_ReviewQueue_FiltersNewestByStatusOldestFirst_Async()
    {
        var seed = await SeedSubmissionsAsync();
        await using var context = _db.NewContext();

        var page = await new PracticeSubmissionRepository(context)
            .SearchAsync(null, new SearchPracticeSubmissionsRequest { Status = SubmissionStatus.Submitted }, null, _ct);

        Assert.Equal([seed.OtherAssignmentSubmission, seed.BinhNewest], page.Items.Select(x => x.Id));
        Assert.Equal(2, page.TotalCount);
    }

    [Fact]
    public async Task PracticeSubmission_ReviewQueue_StatusOfOlderAttemptDoesNotMatch_Async()
    {
        await SeedSubmissionsAsync();
        await using var context = _db.NewContext();

        // Binh's attempt 1 is NeedsRevision but attempt 2 supersedes it.
        var page = await new PracticeSubmissionRepository(context)
            .SearchAsync(null, new SearchPracticeSubmissionsRequest { Status = SubmissionStatus.NeedsRevision }, null, _ct);

        Assert.Empty(page.Items);
    }

    [Fact]
    public async Task PracticeSubmission_OverdueFilter_NewestUnpassedAttemptsPastDue_EvenWithAllAttempts_Async()
    {
        var seed = await SeedSubmissionsAsync();
        await using (var setup = _db.NewContext())
        {
            await setup.PracticeAssignments.Where(x => x.Id == seed.AssignmentId)
                .ExecuteUpdateAsync(s => s.SetProperty(x => x.DueDate, DateTime.UtcNow.AddDays(-1)), _ct);
        }

        await using var context = _db.NewContext();

        // A is past due: An passed, Binh's attempt 1 is superseded; B is not due yet.
        var page = await new PracticeSubmissionRepository(context).SearchAsync(
            null, new SearchPracticeSubmissionsRequest { Status = SubmissionStatus.Overdue, AllAttempts = true }, null, _ct);

        Assert.Equal([seed.BinhNewest], page.Items.Select(x => x.Id));
    }

    [Fact]
    public async Task PracticeAssignment_Search_FiltersBySong_Async()
    {
        var song = new Song { Id = Guid.NewGuid(), Title = "Kyrie" };
        PracticeAssignment Assignment(Guid? songId) => new()
        {
            Id = Guid.NewGuid(), Title = "t", Scope = AssignmentScope.All, DueDate = DateTime.UtcNow.AddDays(1), SongId = songId,
        };
        var withSong = Assignment(song.Id);
        await using (var setup = _db.NewContext())
        {
            setup.AddRange(song, withSong, Assignment(null));
            await setup.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var page = await new PracticeAssignmentRepository(context)
            .SearchAsync(new SearchPracticeAssignmentsRequest { SongId = song.Id }, null, _ct);

        Assert.Equal([withSong.Id], page.Items.Select(x => x.Id));
    }

    [Fact]
    public async Task PracticeSubmission_GetWithMember_LoadsMemberAndAssignment_Async()
    {
        var seed = await SeedSubmissionsAsync();
        await using var context = _db.NewContext();
        var repository = new PracticeSubmissionRepository(context);

        var submission = await repository.GetWithMemberAsync(seed.BinhOld, _ct);

        Assert.NotNull(submission);
        Assert.Equal("Binh", submission.Member.User.FullName);
        Assert.Equal("A", submission.PracticeAssignment.Title);
        Assert.Null(await repository.GetWithMemberAsync(Guid.NewGuid(), _ct));
    }

    [Fact]
    public async Task PracticeSubmission_GetWithMember_LoadsFeedbacksWithReviewer_Async()
    {
        var seed = await SeedSubmissionsAsync();
        var director = await _db.AddUserAsync("director@test.com", RoleNames.ChoirDirector, _ct, fullName: "Director");
        await using (var seedContext = _db.NewContext())
        {
            seedContext.PracticeFeedbacks.AddRange(
                new PracticeFeedback
                {
                    Id = Guid.NewGuid(), SubmissionId = seed.BinhOld, ReviewerId = director.Id,
                    Result = SubmissionStatus.NeedsRevision, Comment = "Breathe earlier", ReviewedAt = DateTime.UtcNow.AddHours(-1),
                },
                new PracticeFeedback
                {
                    Id = Guid.NewGuid(), SubmissionId = seed.BinhOld, ReviewerId = director.Id,
                    Result = SubmissionStatus.NeedsRevision, Comment = "And slower", ReviewedAt = DateTime.UtcNow,
                });
            await seedContext.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var submission = await new PracticeSubmissionRepository(context).GetWithMemberAsync(seed.BinhOld, _ct);

        Assert.Equal(2, submission!.Feedbacks.Count);
        Assert.All(submission.Feedbacks, f => Assert.Equal("Director", f.Reviewer.FullName));
    }

    [Fact]
    public async Task PracticeSubmission_SearchForMember_OnlyOwnAttemptsNewestFirst_Async()
    {
        var seed = await SeedSubmissionsAsync();
        await using var context = _db.NewContext();
        var repository = new PracticeSubmissionRepository(context);
        var binhId = (await context.PracticeSubmissions.SingleAsync(x => x.Id == seed.BinhOld, _ct)).MemberId;

        var all = await repository.SearchForMemberAsync(binhId, new SearchMyPracticeSubmissionsRequest(), _ct);
        var otherAssignment = await repository.SearchForMemberAsync(
            binhId, new SearchMyPracticeSubmissionsRequest { AssignmentId = Guid.NewGuid() }, _ct);

        Assert.Equal([seed.BinhNewest, seed.BinhOld], all.Items.Select(x => x.Id));
        Assert.Equal("A", all.Items[0].PracticeAssignment.Title);
        Assert.Empty(otherAssignment.Items);
    }

    [Fact]
    public async Task PracticeSubmission_IsLatestAttempt_FalseWhenMemberSubmittedAgain_Async()
    {
        var seed = await SeedSubmissionsAsync();
        await using var context = _db.NewContext();
        var repository = new PracticeSubmissionRepository(context);

        var old = await repository.GetForReviewAsync(seed.BinhOld, _ct);
        var newest = await repository.GetForReviewAsync(seed.BinhNewest, _ct);

        Assert.False(await repository.IsLatestAttemptAsync(old!, _ct));
        Assert.True(await repository.IsLatestAttemptAsync(newest!, _ct));
    }

    [Fact]
    public async Task PracticeSubmission_TrySaveReview_ConcurrentReview_SecondReturnsFalseAndFirstStands_Async()
    {
        var seed = await SeedSubmissionsAsync();
        var directorId = (await _db.AddUserAsync("director@test.com", RoleNames.ChoirDirector, _ct)).Id;
        await using var firstContext = _db.NewContext();
        await using var secondContext = _db.NewContext();
        var first = new PracticeSubmissionRepository(firstContext);
        var second = new PracticeSubmissionRepository(secondContext);

        // Both directors read the row while it is still Submitted.
        var firstRead = await first.GetForReviewAsync(seed.BinhNewest, _ct);
        var secondRead = await second.GetForReviewAsync(seed.BinhNewest, _ct);

        PracticeFeedback Review(PracticeSubmission submission, SubmissionStatus result)
        {
            submission.Status = result;
            return new PracticeFeedback
            {
                Id = Guid.NewGuid(), SubmissionId = submission.Id, ReviewerId = directorId, Result = result,
                ReviewedAt = DateTime.UtcNow,
            };
        }

        Assert.True(await first.TrySaveReviewAsync(firstRead!, Review(firstRead!, SubmissionStatus.Passed), _ct));
        Assert.False(await second.TrySaveReviewAsync(secondRead!, Review(secondRead!, SubmissionStatus.NeedsRevision), _ct));

        await using var check = _db.NewContext();
        var saved = await check.PracticeSubmissions.Include(x => x.Feedbacks).SingleAsync(x => x.Id == seed.BinhNewest, _ct);
        Assert.Equal(SubmissionStatus.Passed, saved.Status);
        Assert.Equal(SubmissionStatus.Passed, Assert.Single(saved.Feedbacks).Result);
        // Nothing of the losing review is left pending for a later save in the same request.
        Assert.DoesNotContain(secondContext.ChangeTracker.Entries(), e => e.State != EntityState.Unchanged);
    }

    // ---- GenericRepository ----

    [Fact]
    public async Task GenericRepository_AddGetRemove_RoundTrips_Async()
    {
        var id = Guid.NewGuid();
        await using (var context = _db.NewContext())
        {
            var repository = new GenericRepository<Role>(context);
            await repository.AddAsync(new Role { Id = id, Name = "Temp" }, _ct);
            await repository.SaveChangesAsync(_ct);
        }

        await using (var context = _db.NewContext())
        {
            var repository = new GenericRepository<Role>(context);
            var role = await repository.GetByIdAsync(id, _ct);
            Assert.NotNull(role);
            repository.Remove(role);
            await repository.SaveChangesAsync(_ct);
        }

        await using var verify = _db.NewContext();
        Assert.Null(await new GenericRepository<Role>(verify).GetByIdAsync(id, _ct));
    }

    // ---- LiturgicalEventRepository.ExistsBySlotAsync ----

    [Fact]
    public async Task CancelledEvent_FreesItsSlot_ForTheCheckAndTheUniqueIndex_Async()
    {
        var location = new WorshipLocation { Id = Guid.NewGuid(), Name = "Main church" };
        var (date, time) = (new DateOnly(2026, 12, 25), new TimeOnly(8, 0));
        LiturgicalEvent NewEvent(EventStatus status) =>
            new() { Id = Guid.NewGuid(), EventDate = date, Time = time, LocationId = location.Id, Status = status };
        await using (var seed = _db.NewContext())
        {
            seed.AddRange(location, NewEvent(EventStatus.Cancelled));
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var repository = new LiturgicalEventRepository(context);
        Assert.False(await repository.ExistsBySlotAsync(date, time, location.Id, null, _ct));

        context.Add(NewEvent(EventStatus.Draft));
        await context.SaveChangesAsync(_ct);
        Assert.True(await repository.ExistsBySlotAsync(date, time, location.Id, null, _ct));
    }

    // ---- ServiceRosterRepository ----

    [Fact]
    public async Task SaveRoster_ConcurrentAssignmentWrites_RejectsTheStaleRoster_Async()
    {
        var eventId = Guid.NewGuid();
        var firstUser = await _db.AddUserAsync("roster-first@test.com", cancellationToken: _ct);
        var secondUser = await _db.AddUserAsync("roster-second@test.com", cancellationToken: _ct);
        var firstMember = new MemberProfile { Id = Guid.NewGuid(), UserId = firstUser.Id };
        var secondMember = new MemberProfile { Id = Guid.NewGuid(), UserId = secondUser.Id };
        var skill = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Alto" };
        await using (var seed = _db.NewContext())
        {
            var location = new WorshipLocation { Id = Guid.NewGuid(), Name = "Church" };
            seed.AddRange(firstMember, secondMember, skill, location, new LiturgicalEvent
            {
                Id = eventId, EventDate = new DateOnly(2026, 12, 13), LocationId = location.Id,
                ServiceRoster = new ServiceRoster { Id = Guid.NewGuid() },
            });
            await seed.SaveChangesAsync(_ct);
        }
        await using var firstContext = _db.NewContext();
        await using var secondContext = _db.NewContext();
        var first = (await new ServiceRosterRepository(firstContext).GetEventWithRosterAsync(eventId, _ct))!.ServiceRoster!;
        var second = (await new ServiceRosterRepository(secondContext).GetEventWithRosterAsync(eventId, _ct))!.ServiceRoster!;
        first.Assignments.Add(new RosterAssignment { MemberId = firstMember.Id, SkillId = skill.Id });
        second.Assignments.Add(new RosterAssignment { MemberId = secondMember.Id, SkillId = skill.Id });
        first.UpdatedAt = DateTime.UtcNow;
        second.UpdatedAt = DateTime.UtcNow;

        await firstContext.SaveChangesAsync(_ct);
        await Assert.ThrowsAsync<DbUpdateConcurrencyException>(() => secondContext.SaveChangesAsync(_ct));

        await using var verify = _db.NewContext();
        Assert.Equal(firstMember.Id, (await verify.RosterAssignments.SingleAsync(_ct)).MemberId);
    }

    [Fact]
    public async Task GetSongDefaultRequirementsAsync_IncludesMandatoryActiveVoicePartsAndInstruments_Async()
    {
        var song = new Song { Id = Guid.NewGuid(), Title = "Opening hymn" };
        var required = new Skill { Id = Guid.NewGuid(), Name = "Alto", CategoryId = SkillCategoryIds.Vocal, IsActive = true };
        var optional = new Skill { Id = Guid.NewGuid(), Name = "Bass", CategoryId = SkillCategoryIds.Vocal, IsActive = true };
        var inactive = new Skill { Id = Guid.NewGuid(), Name = "Tenor", CategoryId = SkillCategoryIds.Vocal, IsActive = false };
        var instrument = new Skill { Id = Guid.NewGuid(), Name = "Organ", CategoryId = SkillCategoryIds.Instrument, IsActive = true };
        await using (var seed = _db.NewContext())
        {
            seed.AddRange(song, required, optional, inactive, instrument,
                new SongVocalRequirement { SongId = song.Id, SkillId = required.Id, IsMandatory = true, RequiredCount = 2 },
                new SongVocalRequirement { SongId = song.Id, SkillId = optional.Id },
                new SongVocalRequirement { SongId = song.Id, SkillId = inactive.Id, IsMandatory = true },
                new SongInstrumentRequirement { SongId = song.Id, SkillId = instrument.Id, IsMandatory = true, RequiredCount = 1 });
            await seed.SaveChangesAsync(_ct);
        }
        await using var context = _db.NewContext();

        var result = await new SongListRepository(context).GetSongDefaultRequirementsAsync([song.Id], _ct);

        Assert.Equal(2, result.Count);
        Assert.Contains((song.Id, required.Id, 2), result);
        Assert.Contains((song.Id, instrument.Id, 1), result);
    }

    private sealed record RosterSeed(
        Guid EventId, Guid SopranoId, Guid ConfirmedId, Guid DeclinedId, Guid InactiveId, Guid PendingId, Guid UnsureId);

    /// <summary>
    /// One upcoming event plus two past ones 10 and 90 days earlier. Of five sopranos only "confirmed" is a
    /// candidate: the others are unsure, declined, are inactive, or still wait for skill approval. "confirmed" served
    /// the 10-day-old event twice (two skills) and the 90-day-old one once.
    /// </summary>
    private async Task<RosterSeed> SeedRosterAsync()
    {
        var soprano = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Soprano" };
        var alto = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Alto" };
        var location = new WorshipLocation { Id = Guid.NewGuid(), Name = "Main church" };
        var today = VietnamTime.Today;
        LiturgicalEvent NewEvent(int days) => new() { Id = Guid.NewGuid(), EventDate = today.AddDays(days), LocationId = location.Id };
        var upcoming = NewEvent(5);
        var recent = NewEvent(-10);
        var old = NewEvent(-90);

        async Task<MemberProfile> MemberAsync(string email, MemberStatus status, ParticipationStatus participation, ApprovalStatus skillStatus)
        {
            var user = await _db.AddUserAsync(email, fullName: email, cancellationToken: _ct);
            var member = new MemberProfile { Id = Guid.NewGuid(), UserId = user.Id, Status = status };
            member.EventParticipations.Add(new EventParticipation { Id = Guid.NewGuid(), EventId = upcoming.Id, Status = participation });
            member.MemberSkills.Add(new MemberSkill { Id = Guid.NewGuid(), SkillId = soprano.Id, Status = skillStatus });
            return member;
        }

        var confirmed = await MemberAsync("confirmed@test.com", MemberStatus.Active, ParticipationStatus.Confirmed, ApprovalStatus.Approved);
        var declined = await MemberAsync("declined@test.com", MemberStatus.Active, ParticipationStatus.Declined, ApprovalStatus.Approved);
        var inactive = await MemberAsync("inactive@test.com", MemberStatus.Inactive, ParticipationStatus.Confirmed, ApprovalStatus.Approved);
        var pending = await MemberAsync("pending@test.com", MemberStatus.Active, ParticipationStatus.Confirmed, ApprovalStatus.Pending);
        var unsure = await MemberAsync("unsure@test.com", MemberStatus.Active, ParticipationStatus.Unsure, ApprovalStatus.Approved);

        RosterAssignment Assign(Guid skillId) => new() { Id = Guid.NewGuid(), MemberId = confirmed.Id, SkillId = skillId };
        await using var context = _db.NewContext();
        context.AddRange(soprano, alto, location, upcoming, recent, old, confirmed, declined, inactive, pending, unsure);
        context.AddRange(
            new ServiceRoster { Id = Guid.NewGuid(), EventId = recent.Id, Assignments = [Assign(soprano.Id), Assign(alto.Id)] },
            new ServiceRoster { Id = Guid.NewGuid(), EventId = old.Id, Assignments = [Assign(soprano.Id)] });
        await context.SaveChangesAsync(_ct);

        return new RosterSeed(upcoming.Id, soprano.Id, confirmed.Id, declined.Id, inactive.Id, pending.Id, unsure.Id);
    }

    [Fact]
    public async Task GetEventWithRoster_LineAddedToExistingRoster_IsInserted_Async()
    {
        // Mirrors RosterService manual add after the roster exists (e.g. finalized): the new line has no preset Id.
        var seed = await SeedRosterAsync();
        await using (var context = _db.NewContext())
        {
            context.Add(new ServiceRoster { Id = Guid.NewGuid(), EventId = seed.EventId, Status = RosterStatus.Finalized });
            await context.SaveChangesAsync(_ct);
        }

        await using (var context = _db.NewContext())
        {
            var repository = new ServiceRosterRepository(context);
            var roster = (await repository.GetEventWithRosterAsync(seed.EventId, _ct))!.ServiceRoster!;
            roster.Assignments.Add(new RosterAssignment
            {
                RosterId = roster.Id, MemberId = seed.ConfirmedId, SkillId = seed.SopranoId, Source = AssignmentSource.Manual,
            });
            await repository.SaveChangesAsync(_ct);
        }

        await using var verify = _db.NewContext();
        Assert.True(await verify.RosterAssignments.AnyAsync(
            x => x.Roster.EventId == seed.EventId && x.MemberId == seed.ConfirmedId, _ct));
    }

    [Theory]
    [InlineData("confirmed", true)]
    [InlineData("unsure", true)]
    [InlineData("declined", false)]
    public async Task GetMemberForAssignment_LoadsConfirmedOrUnsureParticipationOnly_Async(string who, bool eligible)
    {
        var seed = await SeedRosterAsync();
        var memberId = who switch { "confirmed" => seed.ConfirmedId, "unsure" => seed.UnsureId, _ => seed.DeclinedId };
        await using var context = _db.NewContext();

        var member = await new ServiceRosterRepository(context).GetMemberForAssignmentAsync(
            memberId, seed.EventId, _ct);

        Assert.Equal(eligible, member!.EventParticipations.Count == 1);
    }

    [Fact]
    public async Task GetAssignments_LoadsOnlyApprovedSkillsOfEachMember_Async()
    {
        var seed = await SeedRosterAsync();
        await using var context = _db.NewContext();
        var roster = new ServiceRoster
        {
            Id = Guid.NewGuid(), EventId = seed.EventId,
            Assignments =
            [
                new() { Id = Guid.NewGuid(), MemberId = seed.ConfirmedId, SkillId = seed.SopranoId },
                new() { Id = Guid.NewGuid(), MemberId = seed.PendingId, SkillId = seed.SopranoId },
            ],
        };
        context.Add(roster);
        await context.SaveChangesAsync(_ct);

        var lines = await new ServiceRosterRepository(context).GetAssignmentsAsync(roster.Id, _ct);

        Assert.Single(lines.Single(x => x.MemberId == seed.ConfirmedId).Member.MemberSkills);
        Assert.Empty(lines.Single(x => x.MemberId == seed.PendingId).Member.MemberSkills);
    }

    [Fact]
    public async Task GetCandidateSkills_ReturnsOnlyApprovedSkillsOfActiveConfirmedMembers_Async()
    {
        var seed = await SeedRosterAsync();
        await using var context = _db.NewContext();

        var candidates = await new ServiceRosterRepository(context).GetCandidateSkillsAsync(seed.EventId, [seed.SopranoId], _ct);

        Assert.Equal(seed.ConfirmedId, Assert.Single(candidates).MemberId);
    }

    [Fact]
    public async Task GetCandidateSkills_SkipsMembersNotFittingSkillGender_Async()
    {
        var seed = await SeedRosterAsync();
        await using (var context = _db.NewContext())
        {
            (await context.Skills.SingleAsync(x => x.Id == seed.SopranoId, _ct)).Gender = Gender.Female;
            (await context.MemberProfiles.Include(x => x.User).SingleAsync(x => x.Id == seed.ConfirmedId, _ct)).User.Gender = Gender.Male;
            await context.SaveChangesAsync(_ct);
        }

        await using var verify = _db.NewContext();
        var candidates = await new ServiceRosterRepository(verify).GetCandidateSkillsAsync(seed.EventId, [seed.SopranoId], _ct);

        Assert.Empty(candidates);
    }

    [Fact]
    public async Task GetRecentSkillServices_GroupsByMemberAndSkillInsideTheWindow_Async()
    {
        var seed = await SeedRosterAsync();
        var today = VietnamTime.Today;
        await using var context = _db.NewContext();

        var services = await new ServiceRosterRepository(context).GetRecentSkillServicesAsync(
            [seed.ConfirmedId, seed.DeclinedId], [seed.SopranoId], today.AddDays(-60), today, _ct);

        // The 10-day-old event counts once for soprano; its alto line is another skill and the 90-day-old event is outside.
        var soprano = Assert.Single(services);
        Assert.Equal((seed.ConfirmedId, seed.SopranoId, 1, today.AddDays(-10)),
            (soprano.MemberId, soprano.SkillId, soprano.EventCount, soprano.LastEventDate));
    }

    [Fact]
    public async Task GetMembersServingNear_ReturnsMembersActiveOnAnotherLiveEventInTheWindow_Async()
    {
        var seed = await SeedRosterAsync();
        var date = VietnamTime.Today.AddDays(-10);
        Guid recentEventId;
        Guid locationId;
        await using (var lookup = _db.NewContext())
        {
            recentEventId = (await lookup.ServiceRosters.SingleAsync(x => x.Assignments.Count == 2, _ct)).EventId;
            locationId = (await lookup.LiturgicalEvents.SingleAsync(x => x.Id == recentEventId, _ct)).LocationId;
        }

        // The window used for events held elsewhere starts at farFrom; it matches the same-place one unless given.
        async Task<List<Guid>> NearAsync(
            Guid excludeEventId, DateOnly day, TimeOnly from, Guid? at = null, TimeOnly? farFrom = null)
        {
            await using var context = _db.NewContext();
            return await new ServiceRosterRepository(context).GetMembersServingNearAsync(
                [seed.ConfirmedId, seed.DeclinedId], excludeEventId, day, from, new TimeOnly(1, 0),
                at ?? locationId, farFrom ?? from, new TimeOnly(1, 0), _ct);
        }

        // "confirmed" serves the 10-day-old event, starting 00:00, on two lines: listed once.
        Assert.Equal([seed.ConfirmedId], await NearAsync(seed.EventId, date, TimeOnly.MinValue));
        // Same place reads the near window, another place the far one.
        Assert.Equal([seed.ConfirmedId], await NearAsync(seed.EventId, date, TimeOnly.MinValue, farFrom: new TimeOnly(0, 1)));
        Assert.Empty(await NearAsync(seed.EventId, date, TimeOnly.MinValue, Guid.NewGuid(), new TimeOnly(0, 1)));
        Assert.Equal([seed.ConfirmedId], await NearAsync(seed.EventId, date, new TimeOnly(0, 1), Guid.NewGuid(), TimeOnly.MinValue));
        Assert.Empty(await NearAsync(recentEventId, date, TimeOnly.MinValue));
        Assert.Empty(await NearAsync(seed.EventId, date, new TimeOnly(0, 1)));
        Assert.Empty(await NearAsync(seed.EventId, date.AddDays(1), TimeOnly.MinValue));

        await using (var change = _db.NewContext())
            await change.LiturgicalEvents.Where(x => x.Id == recentEventId)
                .ExecuteUpdateAsync(s => s.SetProperty(x => x.Status, EventStatus.Cancelled), _ct);
        Assert.Empty(await NearAsync(seed.EventId, date, TimeOnly.MinValue));

        await using (var change = _db.NewContext())
        {
            await change.LiturgicalEvents.Where(x => x.Id == recentEventId)
                .ExecuteUpdateAsync(s => s.SetProperty(x => x.Status, EventStatus.Published), _ct);
            await change.RosterAssignments.Where(x => x.Roster.EventId == recentEventId)
                .ExecuteUpdateAsync(s => s.SetProperty(x => x.Status, RosterAssignmentStatus.Replaced), _ct);
        }
        Assert.Empty(await NearAsync(seed.EventId, date, TimeOnly.MinValue));
    }

    [Fact]
    public async Task GetEventWithRoster_LoadsRosterAssignmentsTracked_Async()
    {
        var seed = await SeedRosterAsync();
        Guid recentEventId;
        await using (var lookup = _db.NewContext())
            recentEventId = (await lookup.ServiceRosters.SingleAsync(x => x.Assignments.Count == 2, _ct)).EventId;
        await using var context = _db.NewContext();

        var liturgicalEvent = await new ServiceRosterRepository(context).GetEventWithRosterAsync(recentEventId, _ct);

        Assert.Equal(2, liturgicalEvent!.ServiceRoster!.Assignments.Count);
        Assert.Equal(EntityState.Unchanged, context.Entry(liturgicalEvent.ServiceRoster).State);
        Assert.NotEqual(seed.EventId, recentEventId);
    }

    // ---- Participation history (UC-11) & attendance (UC-30) ----

    private sealed record HistorySeed(
        Guid MemberId, Guid OtherId, Guid InvitedEventId, Guid ServedEventId, Guid SeasonId, Guid SkillId, Guid[] ExcludedEventIds);

    /// <summary>
    /// Past Published events: "invited" (member has a participation row, two rehearsals), "served" (member only on a
    /// Finalized roster), "draft" (member only on a Draft roster) and "other" (only another member involved).
    /// Plus a Cancelled past event and an upcoming one, both with the member invited.
    /// </summary>
    private async Task<HistorySeed> SeedHistoryAsync()
    {
        var location = new WorshipLocation { Id = Guid.NewGuid(), Name = "Main church" };
        var season = new LiturgicalSeason { Id = Guid.NewGuid(), Name = "Advent" };
        var tenor = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "Tenor" };
        var member = new MemberProfile { Id = Guid.NewGuid(), UserId = (await _db.AddUserAsync("m@test.com", cancellationToken: _ct)).Id };
        var other = new MemberProfile { Id = Guid.NewGuid(), UserId = (await _db.AddUserAsync("o@test.com", cancellationToken: _ct)).Id };
        var today = VietnamTime.Today;
        LiturgicalEvent NewEvent(int days, EventStatus status = EventStatus.Published) =>
            new() { Id = Guid.NewGuid(), EventDate = today.AddDays(days), LocationId = location.Id, Status = status };
        EventParticipation Invite(Guid memberId) => new() { Id = Guid.NewGuid(), MemberId = memberId, Status = ParticipationStatus.Confirmed };
        ServiceRoster Roster(RosterStatus status, Guid memberId) => new()
        {
            Id = Guid.NewGuid(), Status = status,
            Assignments = [new RosterAssignment { Id = Guid.NewGuid(), MemberId = memberId, SkillId = tenor.Id }],
        };

        var invited = NewEvent(-3);
        invited.LiturgicalSeasonId = season.Id;
        invited.EventParticipations = [Invite(member.Id), Invite(other.Id)];
        invited.Rehearsals = new[] { 1, 2 }.Select(i => new Rehearsal
        {
            Id = Guid.NewGuid(), StartTime = DateTime.UtcNow.AddDays(-4 - i), EndTime = DateTime.UtcNow.AddDays(-4 - i).AddHours(2),
            Attendances =
            [
                new RehearsalAttendance { Id = Guid.NewGuid(), MemberId = member.Id, CheckedBy = member.UserId, Status = AttendanceStatus.Present },
                new RehearsalAttendance { Id = Guid.NewGuid(), MemberId = other.Id, CheckedBy = member.UserId, Status = AttendanceStatus.Absent },
            ],
        }).ToList();
        var served = NewEvent(-10);
        served.ServiceRoster = Roster(RosterStatus.Finalized, member.Id);
        var draft = NewEvent(-20);
        draft.ServiceRoster = Roster(RosterStatus.Draft, member.Id);
        var otherOnly = NewEvent(-5);
        otherOnly.EventParticipations = [Invite(other.Id)];
        var cancelled = NewEvent(-7, EventStatus.Cancelled);
        cancelled.EventParticipations = [Invite(member.Id)];
        var upcoming = NewEvent(3);
        upcoming.EventParticipations = [Invite(member.Id)];

        await using var context = _db.NewContext();
        context.AddRange(location, season, tenor, member, other, invited, served, draft, otherOnly, cancelled, upcoming);
        await context.SaveChangesAsync(_ct);

        return new HistorySeed(member.Id, other.Id, invited.Id, served.Id, season.Id, tenor.Id,
            [draft.Id, otherOnly.Id, cancelled.Id, upcoming.Id]);
    }

    [Fact]
    public async Task GetHistoryForMember_ReturnsPastPublishedInvolvedEvents_WithOnlyTheMembersRows_Async()
    {
        var seed = await SeedHistoryAsync();
        await using var context = _db.NewContext();

        var page = await new LiturgicalEventRepository(context).GetHistoryForMemberAsync(
            seed.MemberId, new SearchMyParticipationHistoryRequest(), VietnamTime.Today, _ct);

        Assert.Equal([seed.InvitedEventId, seed.ServedEventId], page.Items.Select(e => e.Id));
        Assert.Equal(2, page.TotalCount);
        var invited = page.Items[0];
        Assert.Equal("Advent", invited.LiturgicalSeason!.Name);
        Assert.Equal(seed.MemberId, Assert.Single(invited.EventParticipations).MemberId);
        Assert.Equal(2, invited.Rehearsals.Count);
        Assert.All(invited.Rehearsals, r => Assert.Equal(seed.MemberId, Assert.Single(r.Attendances).MemberId));
        Assert.Equal("Tenor", Assert.Single(page.Items[1].ServiceRoster!.Assignments).Skill.Name);
    }

    [Fact]
    public async Task GetHistoryForMember_FiltersBySeason_Async()
    {
        var seed = await SeedHistoryAsync();
        await using var context = _db.NewContext();

        var page = await new LiturgicalEventRepository(context).GetHistoryForMemberAsync(
            seed.MemberId, new SearchMyParticipationHistoryRequest { LiturgicalSeasonId = seed.SeasonId }, VietnamTime.Today, _ct);

        Assert.Equal(seed.InvitedEventId, Assert.Single(page.Items).Id);
    }

    [Fact]
    public async Task GetForMemberByEvents_ReturnsReceivedAssignmentsOfThoseEvents_WithNewestSubmission_Async()
    {
        var seed = await SeedHistoryAsync();
        PracticeAssignment Assignment(Guid eventId, AssignmentScope scope) => new()
        {
            Id = Guid.NewGuid(), EventId = eventId, Title = "t", Scope = scope, DueDate = DateTime.UtcNow.AddDays(-1),
        };
        var all = Assignment(seed.InvitedEventId, AssignmentScope.All);
        all.Submissions =
        [
            new PracticeSubmission { Id = Guid.NewGuid(), MemberId = seed.MemberId, AudioPublicId = "a1", AttemptNo = 1, Status = SubmissionStatus.NeedsRevision },
            new PracticeSubmission { Id = Guid.NewGuid(), MemberId = seed.MemberId, AudioPublicId = "a2", AttemptNo = 2, Status = SubmissionStatus.Passed },
            new PracticeSubmission { Id = Guid.NewGuid(), MemberId = seed.OtherId, AudioPublicId = "a3", AttemptNo = 1, Status = SubmissionStatus.Submitted },
        ];
        var forOther = Assignment(seed.InvitedEventId, AssignmentScope.Individual);
        forOther.Targets = [new PracticeAssignmentTarget { Id = Guid.NewGuid(), TargetType = TargetType.Member, MemberId = seed.OtherId }];
        var otherEvent = Assignment(seed.ServedEventId, AssignmentScope.All);
        await using (var seedContext = _db.NewContext())
        {
            seedContext.AddRange(all, forOther, otherEvent);
            await seedContext.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var assignments = await new PracticeAssignmentRepository(context).GetForMemberByEventsAsync(
            seed.MemberId, [seed.InvitedEventId], _ct);

        var received = Assert.Single(assignments);
        Assert.Equal(all.Id, received.Id);
        Assert.Equal(SubmissionStatus.Passed, Assert.Single(received.Submissions).Status);
    }

    [Fact]
    public async Task TrySaveAttendances_InsertsNewRowsAndUpdatesExistingOnes_Async()
    {
        var seed = await SeedHistoryAsync();
        Guid rehearsalId;
        await using (var lookup = _db.NewContext())
            rehearsalId = (await lookup.Rehearsals.FirstAsync(_ct)).Id;
        var newcomer = new MemberProfile { Id = Guid.NewGuid(), UserId = (await _db.AddUserAsync("n@test.com", cancellationToken: _ct)).Id };
        await using (var seedContext = _db.NewContext())
        {
            seedContext.Add(newcomer);
            await seedContext.SaveChangesAsync(_ct);
        }

        await using (var context = _db.NewContext())
        {
            var repository = new RehearsalRepository(context);
            var rehearsal = await repository.GetWithAttendancesForUpdateAsync(rehearsalId, _ct);
            rehearsal!.Attendances.Single(a => a.MemberId == seed.MemberId).Status = AttendanceStatus.Late;
            // Id left unset, exactly as RehearsalAttendanceService adds it.
            rehearsal.Attendances.Add(new RehearsalAttendance
            {
                RehearsalId = rehearsalId, MemberId = newcomer.Id, CheckedBy = newcomer.UserId, Status = AttendanceStatus.Excused,
            });

            Assert.True(await repository.TrySaveAttendancesAsync(rehearsal, _ct));
        }

        await using var check = _db.NewContext();
        var saved = await check.RehearsalAttendances.Where(a => a.RehearsalId == rehearsalId).ToListAsync(_ct);
        Assert.Equal(3, saved.Count);
        Assert.Equal(AttendanceStatus.Late, saved.Single(a => a.MemberId == seed.MemberId).Status);
        Assert.NotEqual(Guid.Empty, saved.Single(a => a.MemberId == newcomer.Id).Id);
    }

    // ---- Reports ----

    private sealed record ReportSeed(Guid KyrieId, Guid GloriaId, Guid UnusedId, Guid RecentEventId, Guid OlderEventId);

    /// <summary>
    /// Two past Published events: "recent" (approved list: Kyrie twice + Gloria; a rejected list holding Unused)
    /// and "older" (approved list: Kyrie). An upcoming and a past Cancelled event both hold Gloria approved.
    /// Songs: Kyrie, Gloria, Unused (active, never approved) and Deleted (inactive, never used).
    /// </summary>
    private async Task<ReportSeed> SeedReportsAsync()
    {
        var proposer = await _db.AddUserAsync("d@test.com", RoleNames.ChoirDirector, _ct);
        var location = new WorshipLocation { Id = Guid.NewGuid(), Name = "Main church" };
        var slot = new LiturgicalSlot { Id = Guid.NewGuid(), Name = "Report slot" };
        var kyrie = new Song { Id = Guid.NewGuid(), Title = "Kyrie" };
        var gloria = new Song { Id = Guid.NewGuid(), Title = "Gloria" };
        var unused = new Song { Id = Guid.NewGuid(), Title = "Unused" };
        var deleted = new Song { Id = Guid.NewGuid(), Title = "Deleted", IsActive = false };
        var today = VietnamTime.Today;
        LiturgicalEvent NewEvent(int days, EventStatus status = EventStatus.Published) =>
            new() { Id = Guid.NewGuid(), EventDate = today.AddDays(days), LocationId = location.Id, Status = status };
        SongList List(int version, SongListStatus status, params Song[] songs) => new()
        {
            Id = Guid.NewGuid(), Version = version, Status = status, ProposedBy = proposer.Id,
            Items = songs.Select((s, i) => new SongListItem
            {
                Id = Guid.NewGuid(), SongId = s.Id, SlotId = slot.Id, DisplayOrder = i,
            }).ToList(),
        };

        var recent = NewEvent(-3);
        recent.SongLists = [List(1, SongListStatus.Rejected, unused), List(2, SongListStatus.Approved, kyrie, kyrie, gloria)];
        var older = NewEvent(-10);
        older.SongLists = [List(1, SongListStatus.Approved, kyrie)];
        var upcoming = NewEvent(3);
        upcoming.SongLists = [List(1, SongListStatus.Approved, gloria)];
        var cancelled = NewEvent(-5, EventStatus.Cancelled);
        cancelled.SongLists = [List(1, SongListStatus.Approved, gloria)];

        await using var context = _db.NewContext();
        context.AddRange(location, slot, kyrie, gloria, unused, deleted, recent, older, upcoming, cancelled);
        await context.SaveChangesAsync(_ct);

        return new ReportSeed(kyrie.Id, gloria.Id, unused.Id, recent.Id, older.Id);
    }

    [Fact]
    public async Task IsInUse_AnySongListVersion_CountsAsUse_Async()
    {
        var seed = await SeedReportsAsync();
        await using var context = _db.NewContext();
        var repository = new SongRepository(context);
        var deletedId = (await context.Songs.SingleAsync(x => x.Title == "Deleted", _ct)).Id;

        Assert.True(await repository.IsInUseAsync(seed.KyrieId, _ct));
        // Only in a rejected list, still referenced.
        Assert.True(await repository.IsInUseAsync(seed.UnusedId, _ct));
        Assert.False(await repository.IsInUseAsync(deletedId, _ct));
    }

    [Fact]
    public async Task SongStats_UsageMatchesTheSongUsageReport_Async()
    {
        var seed = await SeedReportsAsync();
        await using var context = _db.NewContext();

        var stats = await new SongRepository(context).GetStatsAsync([seed.KyrieId, seed.UnusedId], VietnamTime.Today, _ct);

        Assert.Equal((2, VietnamTime.Today.AddDays(-3)), (stats[seed.KyrieId].TimesUsed, stats[seed.KyrieId].LastUsedDate));
        Assert.Equal((0, (DateOnly?)null), (stats[seed.UnusedId].TimesUsed, stats[seed.UnusedId].LastUsedDate));
    }

    [Fact]
    public async Task SongStats_LiturgicalSlots_ComeFromClassification_NotFromPastSongLists_Async()
    {
        var seed = await SeedReportsAsync();
        var entrance = new LiturgicalSlot { Id = Guid.NewGuid(), Name = "Entrance", DefaultOrder = 1 };
        var closing = new LiturgicalSlot { Id = Guid.NewGuid(), Name = "Closing", DefaultOrder = 5, IsActive = false };
        await using (var arrange = _db.NewContext())
        {
            arrange.AddRange(entrance, closing);
            arrange.AddRange(
                new SongClassification { Id = Guid.NewGuid(), SongId = seed.KyrieId, TargetType = ClassificationTarget.LiturgicalSlot, TargetId = closing.Id },
                new SongClassification { Id = Guid.NewGuid(), SongId = seed.KyrieId, TargetType = ClassificationTarget.LiturgicalSlot, TargetId = entrance.Id });
            await arrange.SaveChangesAsync(_ct);
        }
        await using var context = _db.NewContext();

        var stats = await new SongRepository(context).GetStatsAsync([seed.KyrieId, seed.GloriaId], VietnamTime.Today, _ct);

        // Kyrie served in "Report slot" in past lists; only its classified slots count, inactive one included.
        Assert.Equal([(entrance.Id, "Entrance"), (closing.Id, "Closing")], stats[seed.KyrieId].LiturgicalSlots!);
        Assert.Empty(stats[seed.GloriaId].LiturgicalSlots!);
    }

    [Fact]
    public async Task GetUsage_CountsPastPublishedEventsWithApprovedList_AndListsUnusedActiveSongs_Async()
    {
        var seed = await SeedReportsAsync();
        await using var context = _db.NewContext();

        var page = await new SongRepository(context).GetUsageAsync(new SearchReportsRequest(), VietnamTime.Today, _ct);

        Assert.Equal(3, page.TotalCount);
        Assert.Equal(
            [(seed.KyrieId, 2, VietnamTime.Today.AddDays(-3)), (seed.GloriaId, 1, VietnamTime.Today.AddDays(-3)), (seed.UnusedId, 0, (DateOnly?)null)],
            page.Items.Select(x => (x.Song.Id, x.TimesUsed, x.LastUsedDate)));
    }

    [Fact]
    public async Task GetUsage_DateRange_CountsOnlyEventsInside_Async()
    {
        var seed = await SeedReportsAsync();
        await using var context = _db.NewContext();

        var page = await new SongRepository(context).GetUsageAsync(
            new SearchReportsRequest { ToDate = VietnamTime.Today.AddDays(-7) }, VietnamTime.Today, _ct);

        var kyrie = page.Items[0];
        Assert.Equal((seed.KyrieId, 1, VietnamTime.Today.AddDays(-10)), (kyrie.Song.Id, kyrie.TimesUsed, kyrie.LastUsedDate));
        Assert.Equal(0, page.Items.Single(x => x.Song.Id == seed.GloriaId).TimesUsed);
    }

    [Fact]
    public async Task GetServiceHistory_ReturnsPastPublishedNewestFirst_WithOnlyApprovedLists_Async()
    {
        var seed = await SeedReportsAsync();
        await using var context = _db.NewContext();

        var page = await new LiturgicalEventRepository(context).GetServiceHistoryAsync(
            new SearchReportsRequest(), VietnamTime.Today, _ct);

        Assert.Equal([seed.RecentEventId, seed.OlderEventId], page.Items.Select(e => e.Id));
        Assert.Equal(2, page.TotalCount);
        var approved = Assert.Single(page.Items[0].SongLists);
        Assert.Equal(3, approved.Items.Count);
        Assert.Equal("Main church", page.Items[0].Location.Name);
    }

    // ---- Rehearsal songs ----

    [Fact]
    public async Task RehearsalSongs_UpdateThroughService_InsertsKeepsRemovesAndReorders_Async()
    {
        var kyrie = new Song { Id = Guid.NewGuid(), Title = "Kyrie" };
        var gloria = new Song { Id = Guid.NewGuid(), Title = "Gloria" };
        var sanctus = new Song { Id = Guid.NewGuid(), Title = "Sanctus" };
        var rehearsal = new Rehearsal
        {
            Id = Guid.NewGuid(), StartTime = DateTime.UtcNow.AddDays(1), EndTime = DateTime.UtcNow.AddDays(1).AddHours(2),
        };
        await using (var seedContext = _db.NewContext())
        {
            seedContext.AddRange(kyrie, gloria, sanctus, rehearsal);
            await seedContext.SaveChangesAsync(_ct);
        }

        var mapper = new AutoMapper.MapperConfiguration(
                cfg =>
                {
                    cfg.AddProfile<Harmonia.Application.Mappings.RehearsalSongProfile>();
                    cfg.AddProfile<Harmonia.Application.Mappings.RehearsalProfile>();
                },
                Microsoft.Extensions.Logging.Abstractions.NullLoggerFactory.Instance)
            .CreateMapper();

        async Task<List<RehearsalSongDto>> UpdateAsync(params (Guid SongId, string? Note)[] items)
        {
            await using var context = _db.NewContext();
            var service = new Harmonia.Application.Services.RehearsalSongService(
                new RehearsalRepository(context), new GenericRepository<Song>(context),
                new LiturgicalEventRepository(context), new SongListRepository(context),
                new Harmonia.Application.Services.ChoirScopeService(
                    new GenericRepository<Choir>(context), new GenericRepository<ChoirMembership>(context),
                    new GenericRepository<LiturgicalEventChoir>(context), _db.CurrentUser),
                mapper);
            var result = await service.UpdateAsync(
                rehearsal.Id,
                new UpdateRehearsalSongsRequest
                {
                    Items = items.Select(i => new UpdateRehearsalSongRequest { SongId = i.SongId, Note = i.Note }).ToList(),
                },
                _ct);
            Assert.True(result.IsSuccess);
            return result.Value!;
        }

        var first = await UpdateAsync((kyrie.Id, "slowly"), (gloria.Id, null));
        Assert.Equal(["Kyrie", "Gloria"], first.Select(s => s.SongTitle));

        // Gloria moves first, Kyrie is dropped, Sanctus is new: an update, a delete and an insert in one save.
        var second = await UpdateAsync((gloria.Id, "verse 2"), (sanctus.Id, null));
        Assert.Equal(["Gloria", "Sanctus"], second.Select(s => s.SongTitle));
        Assert.Equal([1, 2], second.Select(s => s.DisplayOrder));
        Assert.Equal("verse 2", second[0].Note);

        await using var check = _db.NewContext();
        Assert.Equal(2, await check.RehearsalSongs.CountAsync(x => x.RehearsalId == rehearsal.Id, _ct));
        var upcoming = Assert.Single(await new RehearsalRepository(check).GetUpcomingAsync(DateTime.UtcNow, null, _ct));
        var summary = mapper.Map<RehearsalSummaryDto>(upcoming);
        Assert.Equal(["Gloria", "Sanctus"], summary.Songs.Select(s => s.SongTitle));
    }

    // ---- DirectorNoteRepository & UserRepository.GetActiveByRoleAsync (UC-17) ----

    [Fact]
    public async Task DirectorNotes_SearchForUser_ReturnsOnlySentOrReceived_NewestFirst_WithDetails_Async()
    {
        var priest = await _db.AddUserAsync("priest@test.com", RoleNames.ParishPriest, _ct, "Priest");
        var directorA = await _db.AddUserAsync("a@test.com", RoleNames.ChoirDirector, _ct, "A");
        var directorB = await _db.AddUserAsync("b@test.com", RoleNames.ChoirDirector, _ct, "B");
        var start = new DateTime(2026, 10, 1, 0, 0, 0, DateTimeKind.Utc);
        DirectorNote Note(Guid to, int hours) => new()
        {
            Id = Guid.NewGuid(), FromUserId = priest.Id, ToUserId = to, Content = $"to-{to}-{hours}",
            NoteDate = new DateOnly(2026, 10, 1), SentAt = start.AddHours(hours),
        };
        var older = Note(directorA.Id, 1);
        var newer = Note(directorA.Id, 2);
        await using (var seed = _db.NewContext())
        {
            seed.DirectorNotes.AddRange(older, newer, Note(directorB.Id, 3));
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var repository = new DirectorNoteRepository(context);
        var received = await repository.SearchForUserAsync(directorA.Id, new SearchDirectorNotesRequest(), _ct);
        var sent = await repository.SearchForUserAsync(priest.Id, new SearchDirectorNotesRequest(), _ct);

        Assert.Equal([newer.Id, older.Id], received.Items.Select(n => n.Id));
        Assert.All(received.Items, n => Assert.Equal(("Priest", "A"), (n.FromUser.FullName, n.ToUser.FullName)));
        Assert.Equal(3, sent.TotalCount);
    }

    [Fact]
    public async Task DirectorNotes_Conversations_LatestPerParty_UnreadCount_ThreadAndMarkRead_Async()
    {
        var priest = await _db.AddUserAsync("priest@test.com", RoleNames.ParishPriest, _ct, "Priest");
        var directorA = await _db.AddUserAsync("a@test.com", RoleNames.ChoirDirector, _ct, "A");
        var directorB = await _db.AddUserAsync("b@test.com", RoleNames.ChoirDirector, _ct, "B");
        var start = new DateTime(2026, 10, 1, 0, 0, 0, DateTimeKind.Utc);
        DirectorNote Note(Guid from, Guid to, int hours) => new()
        {
            Id = Guid.NewGuid(), FromUserId = from, ToUserId = to, Content = "x", SentAt = start.AddHours(hours),
        };
        var fromA1 = Note(directorA.Id, priest.Id, 1);
        var fromA2 = Note(directorA.Id, priest.Id, 2);
        var toB = Note(priest.Id, directorB.Id, 3);
        var replyToA = Note(priest.Id, directorA.Id, 4);
        await using (var seed = _db.NewContext())
        {
            seed.DirectorNotes.AddRange(fromA1, fromA2, toB, replyToA);
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var repository = new DirectorNoteRepository(context);

        var conversations = await repository.GetConversationsAsync(priest.Id, _ct);
        Assert.Equal([(replyToA.Id, 2), (toB.Id, 0)], conversations.Select(c => (c.LastNote.Id, c.UnreadCount)));
        Assert.Equal("A", conversations[0].LastNote.ToUser.FullName);

        var thread = await repository.SearchForUserAsync(
            priest.Id, new SearchDirectorNotesRequest { WithUserId = directorA.Id }, _ct);
        Assert.Equal([replyToA.Id, fromA2.Id, fromA1.Id], thread.Items.Select(n => n.Id));

        Assert.Equal(2, await repository.MarkReadAsync(priest.Id, directorA.Id, start, _ct));
        Assert.Equal(0, await repository.MarkReadAsync(priest.Id, directorA.Id, start, _ct));
        Assert.All(await repository.GetConversationsAsync(priest.Id, _ct), c => Assert.Equal(0, c.UnreadCount));
    }

    [Fact]
    public async Task GetActiveByRole_ReturnsOnlyActiveUsersOfThatRole_OrderedByName_Async()
    {
        await _db.AddUserAsync("z@test.com", RoleNames.ChoirDirector, _ct, "Zeta");
        await _db.AddUserAsync("a@test.com", RoleNames.ChoirDirector, _ct, "Alpha");
        var inactive = await _db.AddUserAsync("off@test.com", RoleNames.ChoirDirector, _ct, "Off");
        await _db.AddUserAsync("m@test.com", RoleNames.ChoirMember, _ct, "Member");
        await using (var seed = _db.NewContext())
        {
            (await seed.Users.SingleAsync(u => u.Id == inactive.Id, _ct)).IsActive = false;
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var directors = await new UserRepository(context).GetActiveByRoleAsync(RoleNames.ChoirDirector, _ct);

        Assert.Equal(["Alpha", "Zeta"], directors.Select(u => u.FullName));
        Assert.All(directors, u => Assert.Equal(RoleNames.ChoirDirector, u.Role.Name));
    }

    // ---- Admin reports (UC-34) ----

    [Fact]
    public async Task GetActiveWithActivity_LoadsRowsOfPublishedEventsAndRehearsalsInsideTheFilter_Async()
    {
        var seed = await SeedHistoryAsync();
        var today = VietnamTime.Today;
        async Task<MemberProfile> MemberAsync(SearchReportsRequest filter)
        {
            await using var context = _db.NewContext();
            var page = await new MemberProfileRepository(context).GetActiveWithActivityAsync(filter, null, _ct);
            Assert.Equal(2, page.TotalCount);
            return page.Items.Single(m => m.Id == seed.MemberId);
        }

        var all = await MemberAsync(new SearchReportsRequest());
        // The cancelled event's participation is left out; the upcoming one counts.
        Assert.Equal((2, 2), (all.RehearsalAttendances.Count, all.EventParticipations.Count));
        Assert.NotNull(all.User);

        var inSeason = await MemberAsync(new SearchReportsRequest { LiturgicalSeasonId = seed.SeasonId });
        Assert.Equal((2, 1), (inSeason.RehearsalAttendances.Count, inSeason.EventParticipations.Count));

        // Rehearsals were 5 and 6 days ago; the invited event 3 days ago, the upcoming one in 3 days.
        var ranged = await MemberAsync(new SearchReportsRequest { FromDate = today.AddDays(-5), ToDate = today });
        Assert.Equal((1, 1), (ranged.RehearsalAttendances.Count, ranged.EventParticipations.Count));

        var ofEvent = await MemberAsync(new SearchReportsRequest { EventId = seed.InvitedEventId });
        Assert.Equal((2, 1), (ofEvent.RehearsalAttendances.Count, ofEvent.EventParticipations.Count));
        var ofOtherEvent = await MemberAsync(new SearchReportsRequest { EventId = seed.ServedEventId });
        Assert.Equal((0, 0), (ofOtherEvent.RehearsalAttendances.Count, ofOtherEvent.EventParticipations.Count));
    }

    [Fact]
    public async Task ReportFilters_EventId_NarrowsHistoryUsageAndAssignments_Async()
    {
        var seed = await SeedReportsAsync();
        var filter = new SearchReportsRequest { EventId = seed.OlderEventId };
        await using (var seedContext = _db.NewContext())
        {
            seedContext.AddRange(new[] { seed.OlderEventId, seed.RecentEventId }.Select(eventId => new PracticeAssignment
            {
                Id = Guid.NewGuid(), EventId = eventId, Title = "t", Scope = AssignmentScope.All, DueDate = DateTime.UtcNow,
            }));
            await seedContext.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var history = await new LiturgicalEventRepository(context).GetServiceHistoryAsync(filter, VietnamTime.Today, _ct);
        var usage = await new SongRepository(context).GetUsageAsync(filter, VietnamTime.Today, _ct);
        var assignments = await new PracticeAssignmentRepository(context).GetForReportAsync(filter, [], _ct);

        Assert.Equal(seed.OlderEventId, Assert.Single(history.Items).Id);
        Assert.Equal(1, usage.Items.Single(x => x.Song.Id == seed.KyrieId).TimesUsed);
        Assert.Equal(0, usage.Items.Single(x => x.Song.Id == seed.GloriaId).TimesUsed);
        Assert.Equal(seed.OlderEventId, Assert.Single(assignments).EventId);
    }

    [Fact]
    public async Task ReportExports_GetPage_ReturnsNewestFirst_WithExporter_Async()
    {
        var admin = await _db.AddUserAsync("exporter@test.com", RoleNames.Admin, _ct, "Admin");
        ReportExport Export(int hoursAgo) => new()
        {
            Id = Guid.NewGuid(), ReportType = ReportType.SongUsage, Parameters = "{}", FileUrl = "f.csv",
            ExportedBy = admin.Id, ExportedAt = DateTime.UtcNow.AddHours(-hoursAgo),
        };
        var (older, newer) = (Export(5), Export(1));
        await using (var seedContext = _db.NewContext())
        {
            seedContext.AddRange(older, newer);
            await seedContext.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var page = await new ReportExportRepository(context).GetPageAsync(new PagingRequest { PageSize = 1 }, _ct);

        Assert.Equal(2, page.TotalCount);
        var first = Assert.Single(page.Items);
        Assert.Equal((newer.Id, "Admin"), (first.Id, first.Exporter.FullName));
    }

    [Fact]
    public async Task GetActiveWithActivity_LeavesOutMembersWhoAreNotActive_Async()
    {
        var seed = await SeedHistoryAsync();
        await using (var seedContext = _db.NewContext())
        {
            (await seedContext.MemberProfiles.SingleAsync(m => m.Id == seed.OtherId, _ct)).Status = MemberStatus.Left;
            await seedContext.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var page = await new MemberProfileRepository(context).GetActiveWithActivityAsync(new SearchReportsRequest(), null, _ct);

        Assert.Equal(seed.MemberId, Assert.Single(page.Items).Id);
    }

    [Fact]
    public async Task GetActiveWithActivity_ChoirId_KeepsOnlyTheChoirsActiveMembers_Async()
    {
        var seed = await SeedHistoryAsync();
        var choir = new Choir { Id = Guid.NewGuid(), Name = "Choir A" };
        var otherChoir = new Choir { Id = Guid.NewGuid(), Name = "Choir B" };
        await using (var seedContext = _db.NewContext())
        {
            seedContext.AddRange(choir, otherChoir);
            seedContext.AddRange(
                new ChoirMembership { Id = Guid.NewGuid(), ChoirId = choir.Id, MemberId = seed.MemberId },
                // Left the choir: the row stays as history but no longer counts.
                new ChoirMembership { Id = Guid.NewGuid(), ChoirId = choir.Id, MemberId = seed.OtherId, IsActive = false },
                new ChoirMembership { Id = Guid.NewGuid(), ChoirId = otherChoir.Id, MemberId = seed.OtherId });
            await seedContext.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var page = await new MemberProfileRepository(context).GetActiveWithActivityAsync(
            new SearchReportsRequest { ChoirId = choir.Id }, null, _ct);

        Assert.Equal(1, page.TotalCount);
        Assert.Equal(seed.MemberId, Assert.Single(page.Items).Id);
    }

    [Fact]
    public async Task GetForReport_PicksAssignmentsByDueDateAndSeason_WithOnlyTheGivenMembersSubmissions_Async()
    {
        var seed = await SeedHistoryAsync();
        PracticeAssignment Assignment(Guid? eventId, int dueInDays) => new()
        {
            Id = Guid.NewGuid(), EventId = eventId, Title = "t", Scope = AssignmentScope.Individual,
            DueDate = DateTime.UtcNow.AddDays(dueInDays),
            Targets = [new PracticeAssignmentTarget { Id = Guid.NewGuid(), TargetType = TargetType.Member, MemberId = seed.MemberId }],
        };
        var seasonal = Assignment(seed.InvitedEventId, -1);
        seasonal.Submissions =
        [
            new PracticeSubmission { Id = Guid.NewGuid(), MemberId = seed.MemberId, AudioPublicId = "a1", AttemptNo = 1 },
            new PracticeSubmission { Id = Guid.NewGuid(), MemberId = seed.OtherId, AudioPublicId = "a2", AttemptNo = 1 },
        ];
        var noEvent = Assignment(null, -2);
        var old = Assignment(seed.InvitedEventId, -30);
        await using (var seedContext = _db.NewContext())
        {
            seedContext.AddRange(seasonal, noEvent, old);
            await seedContext.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var repository = new PracticeAssignmentRepository(context);
        var recent = new SearchReportsRequest { FromDate = VietnamTime.Today.AddDays(-7) };

        var ranged = await repository.GetForReportAsync(recent, [seed.MemberId], _ct);
        recent.LiturgicalSeasonId = seed.SeasonId;
        var inSeason = await repository.GetForReportAsync(recent, [seed.MemberId], _ct);

        Assert.Equal(new[] { seasonal.Id, noEvent.Id }.Order(), ranged.Select(a => a.Id).Order());
        var only = Assert.Single(inSeason);
        Assert.Equal(seed.MemberId, Assert.Single(only.Submissions).MemberId);
        Assert.Single(only.Targets);
    }

    [Fact]
    public async Task GetActivity_CountsAuditLogsInsideTheRange_PerUser_Async()
    {
        var admin = await _db.AddUserAsync("a@test.com", RoleNames.Admin, _ct);
        var member = await _db.AddUserAsync("b@test.com", cancellationToken: _ct);
        const string passwordChanged = Data.Interceptors.AuditableEntityInterceptor.PasswordChangedAction;
        AuditLog Log(string action, Guid? actorId, int daysAgo = 1) => new()
        {
            Id = Guid.NewGuid(), Action = action, EntityType = nameof(User), EntityId = member.Id,
            UserId = actorId, CreatedAt = DateTime.UtcNow.AddDays(-daysAgo),
        };
        await using (var seedContext = _db.NewContext())
        {
            seedContext.AddRange(
                Log(passwordChanged, member.Id), Log(passwordChanged, null), Log("Updated", admin.Id),
                Log(passwordChanged, member.Id, daysAgo: 40));
            await seedContext.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var page = await new UserRepository(context).GetActivityAsync(
            new SearchReportsRequest { FromDate = VietnamTime.Today.AddDays(-7) }, _ct);

        Assert.Equal(2, page.TotalCount);
        Assert.Equal(
            [(admin.Id, RoleNames.Admin, 0, 0, 0, 1), (member.Id, RoleNames.ChoirMember, 1, 1, 1, 1)],
            page.Items.Select(x => (x.User.Id, x.User.Role.Name, x.PasswordChangeCount, x.PasswordResetCount, x.AccountChangeCount, x.ActionCount)));
    }

    [Fact]
    public async Task GetActivity_KeyedSeason_CountsLogsOnTheSyncedDaysOfThatSeason_Async()
    {
        var member = await _db.AddUserAsync("b@test.com", cancellationToken: _ct);
        var today = VietnamTime.Today;
        var lent = new LiturgicalSeason { Id = Guid.NewGuid(), Name = "Lent", CalendarKey = LiturgicalCalendarSeasons.Lent };
        LiturgicalDay Day(int daysAgo, string season) =>
            new() { Id = Guid.NewGuid(), Date = today.AddDays(-daysAgo), CelebrationName = "d", SeasonName = season };
        AuditLog Log(int daysAgo) => new()
        {
            Id = Guid.NewGuid(), Action = "Updated", EntityType = nameof(User), EntityId = member.Id, UserId = member.Id,
            CreatedAt = VietnamTime.StartOfDayUtc(today.AddDays(-daysAgo)).AddHours(12),
        };
        await using (var seedContext = _db.NewContext())
        {
            // Two separate runs of Lent days, with an Easter day between them.
            seedContext.AddRange(lent,
                Day(10, LiturgicalCalendarSeasons.Lent), Day(9, LiturgicalCalendarSeasons.Lent),
                Day(8, LiturgicalCalendarSeasons.Easter), Day(5, LiturgicalCalendarSeasons.Lent));
            seedContext.AddRange(Log(10), Log(9), Log(8), Log(5), Log(2));
            await seedContext.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var page = await new UserRepository(context).GetActivityAsync(
            new SearchReportsRequest { LiturgicalSeasonId = lent.Id }, _ct);

        Assert.Equal(3, page.Items.Single(x => x.User.Id == member.Id).ActionCount);
    }

    // ---- Audit log (UC-35) ----

    [Fact]
    public async Task AuditLogs_Search_FiltersAndReturnsNewestFirst_WithUser_Async()
    {
        var admin = await _db.AddUserAsync("audit-admin@test.com", RoleNames.Admin, _ct, "Admin");
        var entityId = Guid.NewGuid();
        // "Probe" keeps these rows apart from the ones the interceptor wrote while seeding the user.
        AuditLog Log(string action, int daysAgo, Guid? userId = null, Guid? entity = null) => new()
        {
            Id = Guid.NewGuid(), Action = action, EntityType = "Probe", EntityId = entity ?? Guid.NewGuid(),
            UserId = userId, CreatedAt = DateTime.UtcNow.AddDays(-daysAgo),
        };
        var (recent, older, ancient) = (Log("Updated", 1, admin.Id, entityId), Log("Created", 3, entity: entityId), Log("Updated", 40));
        await using (var seedContext = _db.NewContext())
        {
            seedContext.AddRange(recent, older, ancient);
            await seedContext.SaveChangesAsync(_ct);
        }

        async Task<PagedList<AuditLog>> SearchAsync(SearchAuditLogsRequest filter)
        {
            filter.EntityType = "Probe";
            await using var context = _db.NewContext();
            return await new AuditLogRepository(context).SearchAsync(filter, _ct);
        }

        var all = await SearchAsync(new SearchAuditLogsRequest());
        Assert.Equal([recent.Id, older.Id, ancient.Id], all.Items.Select(l => l.Id));
        Assert.Equal(("Admin", null), (all.Items[0].User!.FullName, all.Items[1].User));

        Assert.Equal(recent.Id, Assert.Single((await SearchAsync(new SearchAuditLogsRequest { UserId = admin.Id })).Items).Id);
        Assert.Equal(older.Id, Assert.Single((await SearchAsync(new SearchAuditLogsRequest { Action = "Created" })).Items).Id);
        Assert.Equal(2, (await SearchAsync(new SearchAuditLogsRequest { EntityId = entityId })).TotalCount);

        var today = VietnamTime.Today;
        var ranged = await SearchAsync(new SearchAuditLogsRequest { FromDate = today.AddDays(-7), ToDate = today.AddDays(-2) });
        Assert.Equal(older.Id, Assert.Single(ranged.Items).Id);

        var paged = await SearchAsync(new SearchAuditLogsRequest { PageSize = 1, PageNumber = 2 });
        Assert.Equal((older.Id, 3), (Assert.Single(paged.Items).Id, paged.TotalCount));
    }

    private static RefreshToken NewRefreshToken(Guid userId, string hash, DateTime? revokedAt = null) =>
        new()
        {
            Id = Guid.NewGuid(), UserId = userId, TokenHash = hash,
            ExpiresAt = DateTime.UtcNow.AddDays(7), RevokedAt = revokedAt,
        };

    private static PasswordResetToken NewResetToken(Guid userId, string hash, DateTime? usedAt = null) =>
        new()
        {
            Id = Guid.NewGuid(), UserId = userId, TokenHash = hash,
            ExpiresAt = DateTime.UtcNow.AddHours(1), UsedAt = usedAt,
        };

    private static Notification NewNotification(string title, DateTime createdAt, Guid userId, bool isRead = false) =>
        new()
        {
            Id = Guid.NewGuid(), Title = title, Content = "c", CreatedAt = createdAt,
            Recipients = [new NotificationRecipient { Id = Guid.NewGuid(), UserId = userId, IsRead = isRead }],
        };

    // ---- FE requests B14 / B20 / B23 ----

    private async Task<(Guid DraftOnlyEventId, Guid MixedEventId, Guid DraftEventId)> SeedEventsWithSongListsAsync()
    {
        var proposer = await _db.AddUserAsync("director@test.com", RoleNames.ChoirDirector, cancellationToken: _ct);
        var location = new WorshipLocation { Id = Guid.NewGuid(), Name = "Main church" };
        var season = new LiturgicalSeason { Id = Guid.NewGuid(), Name = "Advent" };
        var today = VietnamTime.Today;
        LiturgicalEvent NewEvent(int days, EventStatus status) =>
            new() { Id = Guid.NewGuid(), EventDate = today.AddDays(days), LocationId = location.Id, Status = status };
        SongList List(int version, SongListStatus status) =>
            new() { Id = Guid.NewGuid(), Version = version, Status = status, ProposedBy = proposer.Id };

        var draftOnly = NewEvent(-2, EventStatus.Published);
        draftOnly.SongLists = [List(1, SongListStatus.Draft)];
        var mixed = NewEvent(3, EventStatus.Published);
        mixed.LiturgicalSeasonId = season.Id;
        mixed.SongLists = [List(1, SongListStatus.NeedsRevision), List(2, SongListStatus.Draft)];
        var draft = NewEvent(5, EventStatus.Draft);

        await using var seed = _db.NewContext();
        seed.AddRange(location, season, draftOnly, mixed, draft);
        await seed.SaveChangesAsync(_ct);
        return (draftOnly.Id, mixed.Id, draft.Id);
    }

    [Fact]
    public async Task SongListGetLatestWithDetails_SkipsDraftUnlessIncluded_Async()
    {
        var seed = await SeedEventsWithSongListsAsync();
        await using var context = _db.NewContext();
        var repository = new SongListRepository(context);

        Assert.Equal(2, (await repository.GetLatestWithDetailsAsync(seed.MixedEventId, true, _ct))!.Version);
        Assert.Equal(1, (await repository.GetLatestWithDetailsAsync(seed.MixedEventId, false, _ct))!.Version);
        Assert.Null(await repository.GetLatestWithDetailsAsync(seed.DraftOnlyEventId, false, _ct));
    }

    [Fact]
    public async Task LiturgicalEventSearch_HidesDraftsUnlessIncluded_AndLoadsListData_Async()
    {
        var seed = await SeedEventsWithSongListsAsync();
        await using var context = _db.NewContext();
        var repository = new LiturgicalEventRepository(context);

        var all = await repository.SearchAsync(new SearchLiturgicalEventsRequest(), true, null, null, _ct);
        var published = await repository.SearchAsync(new SearchLiturgicalEventsRequest(), false, null, null, _ct);

        Assert.Equal(3, all.TotalCount);
        Assert.Equal([seed.DraftOnlyEventId, seed.MixedEventId], published.Items.Select(x => x.Id));
        var mixed = published.Items[1];
        Assert.Equal("Advent", mixed.LiturgicalSeason!.Name);
        Assert.Equal(2, mixed.SongLists.Count);
    }

    [Fact]
    public async Task RehearsalHasConflict_SkipsExcludedRehearsal_Async()
    {
        var location = new WorshipLocation { Id = Guid.NewGuid(), Name = "Hall" };
        var start = DateTime.UtcNow.AddDays(1);
        var rehearsal = new Rehearsal { Id = Guid.NewGuid(), LocationId = location.Id, StartTime = start, EndTime = start.AddHours(2) };
        await using (var seed = _db.NewContext())
        {
            seed.AddRange(location, rehearsal);
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var repository = new RehearsalRepository(context);

        Assert.True(await repository.HasConflictAsync(location.Id, start.AddHours(1), start.AddHours(3), null, _ct));
        Assert.False(await repository.HasConflictAsync(location.Id, start.AddHours(1), start.AddHours(3), rehearsal.Id, _ct));
    }

    [Fact]
    public async Task RehearsalHasChoirConflict_MatchesSameChoirAndJointRehearsalsOfServedEvents_Async()
    {
        var location = new WorshipLocation { Id = Guid.NewGuid(), Name = "Main church" };
        var paul = new Choir { Id = Guid.NewGuid(), Name = "Paul" };
        var cecilia = new Choir { Id = Guid.NewGuid(), Name = "Cecilia" };
        var idle = new Choir { Id = Guid.NewGuid(), Name = "Idle" };
        var mass = new LiturgicalEvent { Id = Guid.NewGuid(), EventDate = VietnamTime.Today.AddDays(5), LocationId = location.Id };
        var start = DateTime.UtcNow.AddDays(1);
        var own = new Rehearsal { Id = Guid.NewGuid(), ChoirId = paul.Id, StartTime = start, EndTime = start.AddHours(1) };
        var joint = new Rehearsal { Id = Guid.NewGuid(), IsJoint = true, EventId = mass.Id, StartTime = start.AddHours(3), EndTime = start.AddHours(4) };
        await using (var seed = _db.NewContext())
        {
            seed.AddRange(location, paul, cecilia, idle, mass, own, joint);
            seed.LiturgicalEventChoirs.Add(new LiturgicalEventChoir { Id = Guid.NewGuid(), EventId = mass.Id, ChoirId = cecilia.Id });
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var repository = new RehearsalRepository(context);

        // Same choir at another place; the rehearsal itself is skipped on edit; touching ends do not clash.
        var conflict = Assert.Single(await repository.GetChoirConflictsAsync(paul.Id, null, start, start.AddHours(1), null, _ct));
        Assert.Equal((own.Id, paul.Id), (conflict.Rehearsal.Id, conflict.Choir.Id));
        Assert.Empty(await repository.GetChoirConflictsAsync(paul.Id, null, start, start.AddHours(1), own.Id, _ct));
        Assert.Empty(await repository.GetChoirConflictsAsync(paul.Id, null, start.AddHours(1), start.AddHours(2), null, _ct));
        // A joint rehearsal blocks the choirs serving its event, and a new joint one checks each of them.
        Assert.NotEmpty(await repository.GetChoirConflictsAsync(cecilia.Id, null, start.AddHours(3), start.AddHours(4), null, _ct));
        Assert.Empty(await repository.GetChoirConflictsAsync(idle.Id, null, start.AddHours(3), start.AddHours(4), null, _ct));
        Assert.NotEmpty(await repository.GetChoirConflictsAsync(null, mass.Id, start.AddHours(3), start.AddHours(4), null, _ct));
        Assert.Empty(await repository.GetChoirConflictsAsync(null, null, start, start.AddHours(4), null, _ct));
        var overlap = new Rehearsal { ChoirId = paul.Id, StartTime = joint.StartTime, EndTime = joint.EndTime };
        context.AddRange(overlap, new Rehearsal { ChoirId = idle.Id, StartTime = joint.EndTime, EndTime = joint.EndTime.AddHours(1) });
        await context.SaveChangesAsync(_ct);
        var warning = Assert.Single(await repository.GetAddedChoirConflictsAsync(mass.Id, [paul.Id, idle.Id], start, _ct));
        Assert.Equal((paul.Id, joint.Id, overlap.Id), (warning.ChoirId, warning.Joint.Id, warning.Conflict.Id));
        Assert.Empty(await repository.GetAddedChoirConflictsAsync(mass.Id, [paul.Id], joint.EndTime, _ct));
    }

    [Fact]
    public async Task RehearsalUpcomingAndSearch_IncludeOngoing_AndFilterByParishDate_Async()
    {
        var now = DateTime.UtcNow;
        var ongoing = new Rehearsal { Id = Guid.NewGuid(), StartTime = now.AddHours(-1), EndTime = now.AddHours(1) };
        var ended = new Rehearsal { Id = Guid.NewGuid(), StartTime = now.AddDays(-2), EndTime = now.AddDays(-2).AddHours(2) };
        await using (var seed = _db.NewContext())
        {
            seed.AddRange(ongoing, ended);
            await seed.SaveChangesAsync(_ct);
        }

        await using var context = _db.NewContext();
        var repository = new RehearsalRepository(context);

        Assert.Equal([ongoing.Id], (await repository.GetUpcomingAsync(now, null, _ct)).Select(x => x.Id));
        var page = await repository.SearchAsync(new SearchRehearsalsRequest(), null, _ct);
        Assert.Equal([ongoing.Id, ended.Id], page.Items.Select(x => x.Id));
        // Filter by the parish date the ended rehearsal starts on.
        var endedDate = DateOnly.FromDateTime(VietnamTime.FromUtc(ended.StartTime));
        var filtered = await repository.SearchAsync(
            new SearchRehearsalsRequest { FromDate = endedDate, ToDate = endedDate }, null, _ct);
        Assert.Equal([ended.Id], filtered.Items.Select(x => x.Id));
    }
}
