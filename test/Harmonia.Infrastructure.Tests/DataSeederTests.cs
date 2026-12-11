using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;
using Harmonia.Infrastructure.Data;
using Harmonia.Infrastructure.ExternalServices;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging.Abstractions;
using NSubstitute;

namespace Harmonia.Infrastructure.Tests;

public sealed class DataSeederTests : IDisposable
{
    private readonly TestDb _db = new();
    private readonly IConfiguration _configuration = Substitute.For<IConfiguration>();
    private readonly CancellationToken _ct = TestContext.Current.CancellationToken;

    public DataSeederTests()
    {
        _configuration["Seed:AdminEmail"].Returns("admin@test.com");
        _configuration["Seed:AdminPassword"].Returns("Passw0rd!");
    }

    public void Dispose() => _db.Dispose();

    private async Task SeedAsync(CancellationToken cancellationToken = default)
    {
        await using var context = _db.NewContext();
        await new DataSeeder(context, new PasswordHasherService(), _configuration, NullLogger<DataSeeder>.Instance)
            .SeedAsync(cancellationToken);
    }

    [Fact]
    public async Task SeedAsync_EmptyDatabase_CreatesFourRolesAndAdmin_Async()
    {
        await SeedAsync(_ct);

        await using var context = _db.NewContext();
        Assert.Equal(
            [RoleNames.Admin, RoleNames.ChoirDirector, RoleNames.ChoirMember, RoleNames.ParishPriest],
            await context.Roles.Select(r => r.Name).OrderBy(n => n).ToListAsync(_ct));
        var admin = await context.Users.Include(u => u.Role).SingleAsync(_ct);
        Assert.Equal("admin@test.com", admin.Email);
        Assert.Equal(RoleNames.Admin, admin.Role.Name);
        Assert.True(admin.IsActive);
        Assert.True(new PasswordHasherService().VerifyPassword(admin, "Passw0rd!"));
    }

    [Fact]
    public async Task SeedAsync_EmptyTranslations_LoadsTheBundledNamesOnce_AndNotAfterTheAdminDeletesOne_Async()
    {
        await SeedAsync(_ct);

        await using (var context = _db.NewContext())
        {
            var christmas = await context.LiturgicalNameTranslations
                .Where(x => x.EnglishName == "Christmas")
                .ToDictionaryAsync(x => x.Kind, x => x.VietnameseName, _ct);
            Assert.Equal(230, await context.LiturgicalNameTranslations.CountAsync(_ct));
            Assert.Equal("Chúa Giáng Sinh", christmas[LiturgicalNameKind.Celebration]);
            Assert.Equal("Mùa Giáng Sinh", christmas[LiturgicalNameKind.Season]);

            context.LiturgicalNameTranslations.Remove(await context.LiturgicalNameTranslations.FirstAsync(_ct));
            await context.SaveChangesAsync(_ct);
        }

        await SeedAsync(_ct);

        await using var verify = _db.NewContext();
        Assert.Equal(229, await verify.LiturgicalNameTranslations.CountAsync(_ct));
    }

    [Fact]
    public async Task SeedAsync_RunTwice_AddsNothingMore_Async()
    {
        await SeedAsync(_ct);
        await SeedAsync(_ct);

        await using var context = _db.NewContext();
        Assert.Equal(4, await context.Roles.CountAsync(_ct));
        Assert.Equal(1, await context.Users.CountAsync(_ct));
    }

    [Fact]
    public async Task SeedAsync_AddsMissingSystemSettings_AndKeepsValuesTheAdminChanged_Async()
    {
        await using (var seedContext = _db.NewContext())
        {
            seedContext.SystemSettings.Add(new SystemSetting
            {
                Id = Guid.NewGuid(), Key = SystemSettingKeys.RosterRecentServiceDays, Value = "14", DataType = SettingDataType.Int,
            });
            await seedContext.SaveChangesAsync(_ct);
        }

        await SeedAsync(_ct);
        await SeedAsync(_ct);

        await using var context = _db.NewContext();
        var settings = await context.SystemSettings.ToDictionaryAsync(x => x.Key, x => x.Value, _ct);
        Assert.Equal(SystemSettingKeys.All.Select(x => x.Key).Order(), settings.Keys.Order());
        Assert.Equal("14", settings[SystemSettingKeys.RosterRecentServiceDays]);
        Assert.Equal("true", settings[SystemSettingKeys.RehearsalAttendanceStartCheckEnabled]);
    }

    [Fact]
    public async Task SeedAsync_ExistingRolesAndAdmin_KeepsThemUntouched_Async()
    {
        var existingAdmin = await _db.AddUserAsync("old-admin@test.com", RoleNames.Admin, _ct);

        await SeedAsync(_ct);

        await using var context = _db.NewContext();
        Assert.Equal(existingAdmin.RoleId, (await context.Roles.SingleAsync(r => r.Name == RoleNames.Admin, _ct)).Id);
        Assert.Equal(4, await context.Roles.CountAsync(_ct));
        Assert.Equal("old-admin@test.com", (await context.Users.SingleAsync(_ct)).Email);
    }

    [Fact]
    public async Task SeedAsync_ChoirMemberWithoutProfile_GetsOne_OthersDoNot_Async()
    {
        var member = await _db.AddUserAsync("member@test.com", RoleNames.ChoirMember, _ct);
        await _db.AddUserAsync("director@test.com", RoleNames.ChoirDirector, _ct);

        await SeedAsync(_ct);
        await SeedAsync(_ct);

        await using var context = _db.NewContext();
        var profile = await context.MemberProfiles.SingleAsync(_ct);
        Assert.Equal(member.Id, profile.UserId);
        Assert.Equal(MemberStatus.Active, profile.Status);
    }

    [Fact]
    public async Task SeedAsync_ProfileRetainedAfterRoleChange_IsDeactivated_ChoirMemberIsNot_Async()
    {
        var director = await _db.AddUserAsync("retained@test.com", RoleNames.ChoirDirector, _ct);
        var left = await _db.AddUserAsync("retained-left@test.com", RoleNames.ParishPriest, _ct);
        var member = await _db.AddUserAsync("member@test.com", RoleNames.ChoirMember, _ct);
        MemberProfile Profile(User user, MemberStatus status) => new()
        {
            Id = Guid.NewGuid(), UserId = user.Id, JoinedDate = new DateOnly(2024, 1, 1), Status = status,
        };
        var (retained, retainedLeft, active) = (
            Profile(director, MemberStatus.Active), Profile(left, MemberStatus.Left), Profile(member, MemberStatus.Active));
        var choir = new Choir { Id = Guid.NewGuid(), Name = "Choir" };
        ChoirMembership Membership(MemberProfile profile) => new()
        {
            Id = Guid.NewGuid(), ChoirId = choir.Id, MemberId = profile.Id, JoinedDate = new DateOnly(2024, 1, 1),
        };
        await using (var seedContext = _db.NewContext())
        {
            seedContext.AddRange(retained, retainedLeft, active, choir, Membership(retained), Membership(retainedLeft), Membership(active));
            await seedContext.SaveChangesAsync(_ct);
        }

        await SeedAsync(_ct);
        await SeedAsync(_ct);

        await using var context = _db.NewContext();
        var statuses = await context.MemberProfiles.ToDictionaryAsync(x => x.Id, x => x.Status, _ct);
        Assert.Equal(MemberStatus.Inactive, statuses[retained.Id]);
        Assert.Equal(MemberStatus.Left, statuses[retainedLeft.Id]);
        Assert.Equal(MemberStatus.Active, statuses[active.Id]);
        Assert.Equal(active.Id, (await context.ChoirMemberships.SingleAsync(x => x.IsActive, _ct)).MemberId);
    }

    [Fact]
    public async Task SeedAsync_AssignmentWithSingleMaterialColumn_GetsItAsItsFirstMaterialRow_Async()
    {
        var song = new Song { Id = Guid.NewGuid(), Title = "Song" };
        var material = new MusicMaterial
        {
            Id = Guid.NewGuid(), SongId = song.Id, Title = "Sheet", MaterialType = MaterialType.SheetMusic,
            FilePublicId = "harmonia/sheet.pdf", FileName = "sheet.pdf",
        };
        PracticeAssignment Assignment(Guid? materialId) => new()
        {
            Id = Guid.NewGuid(), Title = "Practice", MaterialId = materialId, DueDate = DateTime.UtcNow.AddDays(1),
        };
        var old = Assignment(material.Id);
        var withoutMaterial = Assignment(null);
        await using (var seedContext = _db.NewContext())
        {
            seedContext.AddRange(song, material, old, withoutMaterial);
            await seedContext.SaveChangesAsync(_ct);
        }

        await SeedAsync(_ct);
        await SeedAsync(_ct);

        await using var context = _db.NewContext();
        var row = await context.PracticeAssignmentMaterials.SingleAsync(_ct);
        Assert.Equal((old.Id, material.Id, 0), (row.PracticeAssignmentId, row.MaterialId, row.DisplayOrder));
    }

    [Fact]
    public async Task SeedAsync_UpcomingEventLatestSongList_GetsMissingWholeServiceInstruments_Async()
    {
        await SeedAsync(_ct);

        Skill Instrument(string name) => new() { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Instrument, Name = name };
        var organ = Instrument("Organ");
        var guitar = Instrument("Guitar");
        var piano = Instrument("Piano");
        var location = new WorshipLocation { Id = Guid.NewGuid(), Name = "Church" };
        var slot = new LiturgicalSlot { Id = Guid.NewGuid(), Name = "Slot" };
        var song = new Song { Id = Guid.NewGuid(), Title = "Song" };
        LiturgicalEvent Event(int days) => new() { Id = Guid.NewGuid(), EventDate = VietnamTime.Today.AddDays(days), LocationId = location.Id };
        var upcoming = Event(7);
        var past = Event(-7);
        await using (var seedContext = _db.NewContext())
        {
            var proposerId = await seedContext.Users.Select(x => x.Id).SingleAsync(_ct);
            SongListItem List(LiturgicalEvent liturgicalEvent, int version, Skill skill, int count)
            {
                var list = new SongList { Id = Guid.NewGuid(), EventId = liturgicalEvent.Id, Version = version, ProposedBy = proposerId };
                var item = new SongListItem { Id = Guid.NewGuid(), SongListId = list.Id, SongId = song.Id, SlotId = slot.Id };
                seedContext.AddRange(list, item, new SongPersonnelRequirement
                {
                    Id = Guid.NewGuid(), SongListItemId = item.Id, SkillId = skill.Id, RequiredCount = count,
                });
                return item;
            }

            seedContext.AddRange(organ, guitar, piano, location, slot, song, upcoming, past);
            List(upcoming, 1, piano, 4); // older version: ignored
            List(upcoming, 2, organ, 1);
            List(past, 1, organ, 1);
            seedContext.AddRange(
                new SongInstrumentRequirement { Id = Guid.NewGuid(), SongId = song.Id, SkillId = organ.Id, IsMandatory = true, RequiredCount = 2 },
                new SongInstrumentRequirement { Id = Guid.NewGuid(), SongId = song.Id, SkillId = guitar.Id, IsMandatory = true, RequiredCount = 1 },
                new EventPersonnelRequirement { Id = Guid.NewGuid(), EventId = upcoming.Id, SkillId = guitar.Id, RequiredCount = 5 });
            await seedContext.SaveChangesAsync(_ct);
        }

        await SeedAsync(_ct);
        await SeedAsync(_ct);

        await using var context = _db.NewContext();
        var rows = await context.EventPersonnelRequirements
            .Select(x => new { x.EventId, x.SkillId, x.RequiredCount })
            .ToListAsync(_ct);
        Assert.Equal(2, rows.Count);
        Assert.Contains(new { EventId = upcoming.Id, SkillId = organ.Id, RequiredCount = 2 }, rows);
        Assert.Contains(new { EventId = upcoming.Id, SkillId = guitar.Id, RequiredCount = 5 }, rows);
    }

    [Fact]
    public async Task SeedAsync_NoSeedKeys_CreatesRolesOnly_Async()
    {
        _configuration["Seed:AdminPassword"].Returns((string?)null);

        await SeedAsync(_ct);

        await using var context = _db.NewContext();
        Assert.Equal(4, await context.Roles.CountAsync(_ct));
        Assert.False(await context.Users.AnyAsync(_ct));
    }
}
