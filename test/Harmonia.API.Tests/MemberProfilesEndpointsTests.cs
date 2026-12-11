using System.Net;
using System.Net.Http.Json;
using Harmonia.Application.DTOs;
using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;
using Microsoft.EntityFrameworkCore;

namespace Harmonia.API.Tests;

public class MemberProfilesEndpointsTests(HarmoniaApiFactory factory) : IClassFixture<HarmoniaApiFactory>
{
    private readonly CancellationToken _ct = TestContext.Current.CancellationToken;

    private sealed record Page(List<MemberProfileSummaryDto> Items, int TotalCount);

    /// <summary>Creates the account through the API, the way Admin does, so the profile comes from UserService.</summary>
    private async Task<UserDto> CreateUserAsync(
        string email, string fullName, string roleName = RoleNames.ChoirMember, CancellationToken cancellationToken = default)
    {
        var admin = await factory.CreateClientAsAsync("admin@test.com", cancellationToken);
        var response = await admin.PostAsJsonAsync(
            "api/users", new { email, fullName, gender = "Male", roleName }, cancellationToken);
        response.EnsureSuccessStatusCode();
        await factory.CompleteFirstSignInAsync(email, cancellationToken);
        return (await response.Content.ReadFromJsonAsync<UserDto>(TestJson.Options, cancellationToken))!;
    }

    [Fact]
    public async Task CreateChoirMember_CreatesProfile_MemberCanReadAndEditOwn_Async()
    {
        await CreateUserAsync("mp-own@test.com", "Teresa Tran", cancellationToken: _ct);
        var member = await factory.CreateClientAsAsync("mp-own@test.com", _ct);

        var put = await member.PutAsJsonAsync(
            "api/member-profiles/me",
            new { fullName = " Teresa T. Tran ", phone = " 0901234567 ", dateOfBirth = "2001-05-20" },
            _ct);
        var mine = (await member.GetFromJsonAsync<MemberProfileDto>("api/member-profiles/me", TestJson.Options, _ct))!;

        Assert.Equal(HttpStatusCode.OK, put.StatusCode);
        Assert.Equal("Teresa T. Tran", mine.FullName);
        Assert.Equal("0901234567", mine.Phone);
        Assert.Equal(new DateOnly(2001, 5, 20), mine.DateOfBirth);
        Assert.Equal(MemberStatus.Active, mine.Status);
    }

    [Fact]
    public async Task CreateChoirDirector_HasNoProfile_AssignRoleToMember_CreatesOne_Async()
    {
        var user = await CreateUserAsync("mp-switch@test.com", "Phero Le", RoleNames.ChoirDirector, _ct);
        var admin = await factory.CreateClientAsAsync("admin@test.com", _ct);
        var director = await factory.CreateClientAsAsync("director@test.com", _ct);
        var before = (await director.GetFromJsonAsync<Page>("api/member-profiles?keyword=Phero", TestJson.Options, _ct))!;

        var assign = await admin.PutAsJsonAsync($"api/users/{user.Id}/role", new { roleName = RoleNames.ChoirMember }, _ct);
        var after = (await director.GetFromJsonAsync<Page>("api/member-profiles?keyword=Phero", TestJson.Options, _ct))!;

        Assert.Empty(before.Items);
        Assert.True(assign.IsSuccessStatusCode);
        Assert.Equal("mp-switch@test.com", Assert.Single(after.Items).Email);
    }

    [Fact]
    public async Task List_ReturnsCurrentRole_RetainedProfileShowsNewRole_Async()
    {
        var kept = await CreateUserAsync("mp-role-kept@test.com", "mp-role Kept", cancellationToken: _ct);
        await CreateUserAsync("mp-role-member@test.com", "mp-role Member", cancellationToken: _ct);
        var admin = await factory.CreateClientAsAsync("admin@test.com", _ct);
        var director = await factory.CreateClientAsAsync("director@test.com", _ct);

        var assign = await admin.PutAsJsonAsync($"api/users/{kept.Id}/role", new { roleName = RoleNames.ChoirDirector }, _ct);
        var page = (await director.GetFromJsonAsync<Page>("api/member-profiles?keyword=mp-role", TestJson.Options, _ct))!;

        Assert.True(assign.IsSuccessStatusCode);
        var keptRow = page.Items.Single(x => x.Email == "mp-role-kept@test.com");
        var memberRow = page.Items.Single(x => x.Email == "mp-role-member@test.com");
        Assert.Equal((RoleNames.ChoirDirector, MemberStatus.Inactive), (keptRow.RoleName, keptRow.Status));
        Assert.Equal((RoleNames.ChoirMember, MemberStatus.Active), (memberRow.RoleName, memberRow.Status));
    }

    [Fact]
    public async Task AssignRole_MemberBecomesDirector_LeavesChoir_ProfileIsReadOnly_ReturningReactivates_Async()
    {
        var user = await CreateUserAsync("mp-leave@test.com", "mp-leave Singer", cancellationToken: _ct);
        var admin = await factory.CreateClientAsAsync("admin@test.com", _ct);
        var director = await factory.CreateClientAsAsync("director@test.com", _ct);
        var memberId = await factory.WithDbAsync(async (db, ct) =>
        {
            var profile = await db.MemberProfiles.SingleAsync(x => x.UserId == user.Id, ct);
            var choir = new Choir { Id = Guid.NewGuid(), Name = "mp-leave choir" };
            db.Choirs.Add(choir);
            db.ChoirMemberships.Add(new ChoirMembership
            {
                Id = Guid.NewGuid(), ChoirId = choir.Id, MemberId = profile.Id, JoinedDate = new DateOnly(2024, 1, 1),
            });
            await db.SaveChangesAsync(ct);
            return profile.Id;
        }, _ct);

        await admin.PutAsJsonAsync($"api/users/{user.Id}/role", new { roleName = RoleNames.ChoirDirector }, _ct);
        var isInChoir = await factory.WithDbAsync(
            (db, ct) => db.ChoirMemberships.AnyAsync(x => x.MemberId == memberId && x.IsActive, ct), _ct);
        var put = await director.PutAsJsonAsync(
            $"api/member-profiles/{memberId}", new { joinedDate = "2020-01-15", status = "Active" }, _ct);
        var whileDirector = await factory.WithDbAsync(
            (db, ct) => db.MemberProfiles.Where(x => x.Id == memberId).Select(x => x.Status).SingleAsync(ct), _ct);

        await admin.PutAsJsonAsync($"api/users/{user.Id}/role", new { roleName = RoleNames.ChoirMember }, _ct);
        var afterReturn = await factory.WithDbAsync(
            (db, ct) => db.MemberProfiles.Where(x => x.Id == memberId).Select(x => x.Status).SingleAsync(ct), _ct);

        Assert.False(isInChoir);
        Assert.Equal(HttpStatusCode.Conflict, put.StatusCode);
        Assert.Equal(MemberStatus.Inactive, whileDirector);
        Assert.Equal(MemberStatus.Active, afterReturn);
    }

    [Fact]
    public async Task Director_UpdatesStatusAndJoinedDate_Async()
    {
        await CreateUserAsync("mp-managed@test.com", "Anna Pham", cancellationToken: _ct);
        var director = await factory.CreateClientAsAsync("director@test.com", _ct);
        var id = Assert.Single((await director.GetFromJsonAsync<Page>(
            "api/member-profiles?keyword=mp-managed", TestJson.Options, _ct))!.Items).Id;

        var put = await director.PutAsJsonAsync(
            $"api/member-profiles/{id}", new { joinedDate = "2020-01-15", status = "Inactive" }, _ct);
        var fetched = (await director.GetFromJsonAsync<MemberProfileDto>($"api/member-profiles/{id}", TestJson.Options, _ct))!;

        Assert.Equal(HttpStatusCode.OK, put.StatusCode);
        Assert.Equal(new DateOnly(2020, 1, 15), fetched.JoinedDate);
        Assert.Equal(MemberStatus.Inactive, fetched.Status);
    }

    [Fact]
    public async Task Director_JoinedDateInFuture_Returns400WithCode_Async()
    {
        await CreateUserAsync("mp-future@test.com", "Future Member", cancellationToken: _ct);
        var director = await factory.CreateClientAsAsync("director@test.com", _ct);
        var id = Assert.Single((await director.GetFromJsonAsync<Page>(
            "api/member-profiles?keyword=mp-future", TestJson.Options, _ct))!.Items).Id;
        var tomorrow = VietnamTime.Today.AddDays(1);

        var response = await director.PutAsJsonAsync(
            $"api/member-profiles/{id}", new { joinedDate = tomorrow, status = "Active" }, _ct);

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        var error = (await response.Content.ReadFromJsonAsync<ErrorResponse>(TestJson.Options, _ct))!;
        Assert.Contains(ErrorCodes.MemberJoinedDateInFuture, error.Errors!.SelectMany(e => e.Value));
    }

    [Fact]
    public async Task Priest_CanSearchParishWide_ToPickNominee_Async()
    {
        await CreateUserAsync("mp-nominee@test.com", "mp-nominee Joseph", cancellationToken: _ct);
        var priest = await factory.CreateClientAsAsync("priest@test.com", _ct);

        var page = (await priest.GetFromJsonAsync<Page>("api/member-profiles?keyword=mp-nominee", TestJson.Options, _ct))!;

        Assert.Equal("mp-nominee@test.com", Assert.Single(page.Items).Email);
    }

    [Fact]
    public async Task Member_CannotListOrReadOthers_Async()
    {
        await CreateUserAsync("mp-nosy@test.com", "Nosy Member", cancellationToken: _ct);
        var member = await factory.CreateClientAsAsync("mp-nosy@test.com", _ct);

        var list = await member.GetAsync("api/member-profiles", _ct);
        var other = await member.GetAsync($"api/member-profiles/{Guid.NewGuid()}", _ct);

        Assert.Equal(HttpStatusCode.Forbidden, list.StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, other.StatusCode);
    }

    [Fact]
    public async Task Director_ListsMembersWithApprovedSkills_FiltersBySkill_Async()
    {
        var user = await CreateUserAsync("mp-skill@test.com", "Skilled Singer", cancellationToken: _ct);
        var tenor = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "mp-Tenor" };
        var organ = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Instrument, Name = "mp-Organ" };
        await factory.WithDbAsync(async (db, ct) =>
        {
            var memberId = (await db.MemberProfiles.SingleAsync(x => x.UserId == user.Id, ct)).Id;
            db.Skills.AddRange(tenor, organ);
            db.MemberSkills.AddRange(
                new MemberSkill { Id = Guid.NewGuid(), MemberId = memberId, SkillId = tenor.Id, Status = ApprovalStatus.Approved },
                new MemberSkill { Id = Guid.NewGuid(), MemberId = memberId, SkillId = organ.Id, Status = ApprovalStatus.Pending });
            return await db.SaveChangesAsync(ct);
        }, _ct);
        var director = await factory.CreateClientAsAsync("director@test.com", _ct);

        var byTenor = (await director.GetFromJsonAsync<Page>($"api/member-profiles?skillId={tenor.Id}", TestJson.Options, _ct))!;
        var byOrgan = (await director.GetFromJsonAsync<Page>($"api/member-profiles?skillId={organ.Id}", TestJson.Options, _ct))!;

        var skill = Assert.Single(Assert.Single(byTenor.Items).ApprovedSkills);
        Assert.Equal("mp-Tenor", skill.SkillName);
        Assert.Equal(SkillCategoryIds.Vocal, skill.CategoryId);
        Assert.False(string.IsNullOrEmpty(skill.CategoryName));
        Assert.Empty(byOrgan.Items);
    }

    [Fact]
    public async Task Member_GetMine_ReturnsRoleAndApprovedSkills_Async()
    {
        var user = await CreateUserAsync("mp-mine-skill@test.com", "Mine Singer", cancellationToken: _ct);
        var alto = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = "mp-mine-Alto" };
        var guitar = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Instrument, Name = "mp-mine-Guitar" };
        await factory.WithDbAsync(async (db, ct) =>
        {
            var memberId = (await db.MemberProfiles.SingleAsync(x => x.UserId == user.Id, ct)).Id;
            db.Skills.AddRange(alto, guitar);
            db.MemberSkills.AddRange(
                new MemberSkill { Id = Guid.NewGuid(), MemberId = memberId, SkillId = alto.Id, Status = ApprovalStatus.Approved },
                new MemberSkill { Id = Guid.NewGuid(), MemberId = memberId, SkillId = guitar.Id, Status = ApprovalStatus.Rejected });
            return await db.SaveChangesAsync(ct);
        }, _ct);
        var member = await factory.CreateClientAsAsync("mp-mine-skill@test.com", _ct);

        var mine = (await member.GetFromJsonAsync<MemberProfileDetailDto>("api/member-profiles/me", TestJson.Options, _ct))!;

        Assert.Equal(RoleNames.ChoirMember, mine.RoleName);
        Assert.Equal("mp-mine-Alto", Assert.Single(mine.ApprovedSkills).SkillName);
        Assert.Empty(mine.ChoirNames);
    }

    [Fact]
    public async Task Member_GetMine_ReturnsActiveChoirNamesOnly_Async()
    {
        var user = await CreateUserAsync("mp-mine-choir@test.com", "Mine Choir Singer", cancellationToken: _ct);
        await factory.WithDbAsync(async (db, ct) =>
        {
            var memberId = (await db.MemberProfiles.SingleAsync(x => x.UserId == user.Id, ct)).Id;
            var current = new Choir { Id = Guid.NewGuid(), Name = "mp-mine current choir" };
            var former = new Choir { Id = Guid.NewGuid(), Name = "mp-mine former choir" };
            db.Choirs.AddRange(current, former);
            db.ChoirMemberships.AddRange(
                new ChoirMembership
                {
                    Id = Guid.NewGuid(), ChoirId = current.Id, MemberId = memberId, JoinedDate = new DateOnly(2025, 1, 1),
                },
                new ChoirMembership
                {
                    Id = Guid.NewGuid(), ChoirId = former.Id, MemberId = memberId, JoinedDate = new DateOnly(2024, 1, 1),
                    IsActive = false,
                });
            return await db.SaveChangesAsync(ct);
        }, _ct);
        var member = await factory.CreateClientAsAsync("mp-mine-choir@test.com", _ct);

        var mine = (await member.GetFromJsonAsync<MemberProfileDetailDto>("api/member-profiles/me", TestJson.Options, _ct))!;

        Assert.Equal("mp-mine current choir", Assert.Single(mine.ChoirNames));
    }

    [Fact]
    public async Task Director_ListsOwnChoirAndUnassigned_HidesOtherChoirs_FiltersByChoir_Async()
    {
        var own = await CreateUserAsync("mp-scope-own@test.com", "mp-scope Own", cancellationToken: _ct);
        var other = await CreateUserAsync("mp-scope-other@test.com", "mp-scope Other", cancellationToken: _ct);
        await CreateUserAsync("mp-scope-free@test.com", "mp-scope Free", cancellationToken: _ct);
        var ownChoir = new Choir { Id = Guid.NewGuid(), Name = "mp-scope own choir" };
        var otherChoir = new Choir { Id = Guid.NewGuid(), Name = "mp-scope other choir" };
        await factory.WithDbAsync(async (db, ct) =>
        {
            ownChoir.DirectorId = (await db.Users.SingleAsync(u => u.Email == "director@test.com", ct)).Id;
            db.Choirs.AddRange(ownChoir, otherChoir);
            foreach (var (userId, choirId) in new[] { (own.Id, ownChoir.Id), (other.Id, otherChoir.Id) })
            {
                db.ChoirMemberships.Add(new ChoirMembership
                {
                    Id = Guid.NewGuid(), ChoirId = choirId, JoinedDate = new DateOnly(2025, 1, 1),
                    MemberId = (await db.MemberProfiles.SingleAsync(x => x.UserId == userId, ct)).Id,
                });
            }
            return await db.SaveChangesAsync(ct);
        }, _ct);
        var director = await factory.CreateClientAsAsync("director@test.com", _ct);
        var admin = await factory.CreateClientAsAsync("admin@test.com", _ct);

        var all = (await director.GetFromJsonAsync<Page>("api/member-profiles?keyword=mp-scope", TestJson.Options, _ct))!;
        var byOwn = (await director.GetFromJsonAsync<Page>(
            $"api/member-profiles?keyword=mp-scope&choirId={ownChoir.Id}", TestJson.Options, _ct))!;
        var byOther = await director.GetAsync($"api/member-profiles?choirId={otherChoir.Id}", _ct);
        var adminByOther = (await admin.GetFromJsonAsync<Page>(
            $"api/member-profiles?choirId={otherChoir.Id}", TestJson.Options, _ct))!;

        Assert.Equal(["mp-scope-free@test.com", "mp-scope-own@test.com"], all.Items.Select(x => x.Email).Order());
        Assert.Equal("mp-scope-own@test.com", Assert.Single(byOwn.Items).Email);
        Assert.Equal(HttpStatusCode.NotFound, byOther.StatusCode);
        Assert.Equal("mp-scope-other@test.com", Assert.Single(adminByOther.Items).Email);
    }

    [Fact]
    public async Task Director_UnknownId_Returns404_Async()
    {
        var director = await factory.CreateClientAsAsync("director@test.com", _ct);

        var response = await director.GetAsync($"api/member-profiles/{Guid.NewGuid()}", _ct);

        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }
}
