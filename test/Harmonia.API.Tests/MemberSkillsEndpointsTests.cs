using System.Net;
using System.Net.Http.Json;
using Harmonia.Application.DTOs;
using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;
using Microsoft.EntityFrameworkCore;

namespace Harmonia.API.Tests;

public class MemberSkillsEndpointsTests(HarmoniaApiFactory factory) : IClassFixture<HarmoniaApiFactory>
{
    private readonly CancellationToken _ct = TestContext.Current.CancellationToken;

    private sealed record Page(List<MemberSkillDto> Items, int TotalCount);

    /// <summary>Creates a choir member through the API, the way Admin does, so the profile comes from UserService.</summary>
    private async Task<HttpClient> CreateMemberClientAsync(string email, CancellationToken cancellationToken = default)
    {
        var admin = await factory.CreateClientAsAsync("admin@test.com", cancellationToken);
        var response = await admin.PostAsJsonAsync(
            "api/users",
            new { email, fullName = "Skill Member", gender = "Male", roleName = RoleNames.ChoirMember },
            cancellationToken);
        response.EnsureSuccessStatusCode();
        await factory.CompleteFirstSignInAsync(email, cancellationToken);
        return await factory.CreateClientAsAsync(email, cancellationToken);
    }

    private async Task<Skill> AddSkillAsync(string name, bool isActive = true, CancellationToken cancellationToken = default)
    {
        var skill = new Skill { Id = Guid.NewGuid(), CategoryId = SkillCategoryIds.Vocal, Name = name, IsActive = isActive };
        await factory.WithDbAsync(async (db, ct) =>
        {
            db.Skills.Add(skill);
            return await db.SaveChangesAsync(ct);
        }, cancellationToken);
        return skill;
    }

    private static Task<HttpResponseMessage> PostDeclareAsync(
        HttpClient member, CancellationToken cancellationToken, params Guid[] skillIds) =>
        member.PostAsJsonAsync("api/member-skills", new { skillIds }, cancellationToken);

    private static async Task<DeclareMemberSkillsResponse> ReadDeclaredAsync(
        HttpResponseMessage response, CancellationToken cancellationToken) =>
        (await response.Content.ReadFromJsonAsync<DeclareMemberSkillsResponse>(TestJson.Options, cancellationToken))!;

    [Fact]
    public async Task Member_DeclaresSeveralSkills_ThenSeesThemPendingInMine_Async()
    {
        var member = await CreateMemberClientAsync("ms-declare@test.com", _ct);
        var tenor = await AddSkillAsync("ms-Tenor", cancellationToken: _ct);
        var flute = await AddSkillAsync("ms-Flute", cancellationToken: _ct);

        var post = await PostDeclareAsync(member, _ct, tenor.Id, flute.Id);
        var mine = (await member.GetFromJsonAsync<Page>("api/member-skills/mine", TestJson.Options, _ct))!;

        Assert.Equal(HttpStatusCode.OK, post.StatusCode);
        var body = await ReadDeclaredAsync(post, _ct);
        Assert.Empty(body.Failed);
        Assert.Equal(["ms-Flute", "ms-Tenor"], body.Declared.Select(x => x.SkillName).Order());
        Assert.All(body.Declared, x => Assert.Equal(ApprovalStatus.Pending, x.Status));
        Assert.Equal(body.Declared.Select(x => x.Id).Order(), mine.Items.Select(x => x.Id).Order());
    }

    [Fact]
    public async Task Member_DeclaresSameSkillTwice_ReportsAlreadyDeclared_Async()
    {
        var member = await CreateMemberClientAsync("ms-twice@test.com", _ct);
        var alto = await AddSkillAsync("ms-Alto", cancellationToken: _ct);

        await PostDeclareAsync(member, _ct, alto.Id);
        var second = await PostDeclareAsync(member, _ct, alto.Id);

        Assert.Equal(HttpStatusCode.OK, second.StatusCode);
        var body = await ReadDeclaredAsync(second, _ct);
        Assert.Empty(body.Declared);
        Assert.Equal((alto.Id, ErrorCodes.MemberSkillAlreadyDeclared), (body.Failed.Single().Id, body.Failed.Single().Code));
    }

    [Fact]
    public async Task Member_RedeclaresAfterRejection_KeepsRejectedRowAsHistory_Async()
    {
        var member = await CreateMemberClientAsync("ms-again@test.com", _ct);
        var bass = await AddSkillAsync("ms-Bass", cancellationToken: _ct);
        var first = (await ReadDeclaredAsync(await PostDeclareAsync(member, _ct, bass.Id), _ct)).Declared.Single();
        await factory.WithDbAsync(async (db, ct) =>
        {
            var row = await db.MemberSkills.SingleAsync(x => x.Id == first.Id, ct);
            row.Status = ApprovalStatus.Rejected;
            row.RejectReason = "Not ready";
            return await db.SaveChangesAsync(ct);
        }, _ct);

        var again = await PostDeclareAsync(member, _ct, bass.Id);
        var mine = (await member.GetFromJsonAsync<Page>("api/member-skills/mine", TestJson.Options, _ct))!;
        var rejected = (await member.GetFromJsonAsync<Page>("api/member-skills/mine?status=Rejected", TestJson.Options, _ct))!;

        Assert.Equal(HttpStatusCode.OK, again.StatusCode);
        Assert.Single((await ReadDeclaredAsync(again, _ct)).Declared);
        Assert.Equal(2, mine.TotalCount);
        Assert.Contains(mine.Items, x => x.Status == ApprovalStatus.Pending);
        Assert.Contains(mine.Items, x => x.Id == first.Id && x.Status == ApprovalStatus.Rejected && x.RejectReason == "Not ready");
        Assert.Equal(first.Id, Assert.Single(rejected.Items).Id);
    }

    [Fact]
    public async Task Member_GetsOwnDeclarationById_ButNotAnotherMembers_Async()
    {
        var owner = await CreateMemberClientAsync("ms-owner@test.com", _ct);
        var other = await CreateMemberClientAsync("ms-other@test.com", _ct);
        var organ = await AddSkillAsync("ms-Organ", cancellationToken: _ct);
        var declared = await DeclareAsync(owner, organ.Id, _ct);

        var own = await owner.GetFromJsonAsync<MemberSkillDto>($"api/member-skills/{declared.Id}", TestJson.Options, _ct);
        var foreign = await other.GetAsync($"api/member-skills/{declared.Id}", _ct);

        Assert.Equal(declared.Id, own!.Id);
        Assert.Equal(HttpStatusCode.NotFound, foreign.StatusCode);
        var error = (await foreign.Content.ReadFromJsonAsync<ErrorResponse>(TestJson.Options, _ct))!;
        Assert.Equal(ErrorCodes.MemberSkillNotFound, error.Code);
    }

    [Fact]
    public async Task Member_InactiveOrUnknownSkill_IsReported_WhileTheValidOneIsDeclared_Async()
    {
        var member = await CreateMemberClientAsync("ms-inactive@test.com", _ct);
        var retired = await AddSkillAsync("ms-Retired", isActive: false, cancellationToken: _ct);
        var cello = await AddSkillAsync("ms-Cello", cancellationToken: _ct);
        var unknown = Guid.NewGuid();

        var response = await PostDeclareAsync(member, _ct, retired.Id, cello.Id, unknown);

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var body = await ReadDeclaredAsync(response, _ct);
        Assert.Equal(cello.Id, Assert.Single(body.Declared).SkillId);
        Assert.Equal(
            [(retired.Id, ErrorCodes.SkillInactive), (unknown, ErrorCodes.SkillNotFound)],
            body.Failed.Select(x => (x.Id, x.Code)));
    }

    [Fact]
    public async Task Member_NoSkillOrMoreThanTen_Returns400_Async()
    {
        var member = await CreateMemberClientAsync("ms-shape@test.com", _ct);

        var empty = await PostDeclareAsync(member, _ct);
        var tooMany = await PostDeclareAsync(member, _ct, Enumerable.Range(0, 11).Select(_ => Guid.NewGuid()).ToArray());

        Assert.Equal(HttpStatusCode.BadRequest, empty.StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, tooMany.StatusCode);
    }

    private sealed record DetailPage(List<MemberSkillDetailDto> Items, int TotalCount);

    private async Task<MemberSkillDto> DeclareAsync(HttpClient member, Guid skillId, CancellationToken cancellationToken = default) =>
        (await ReadDeclaredAsync(await PostDeclareAsync(member, cancellationToken, skillId), cancellationToken)).Declared.Single();

    private Task<int> CountSkillNotificationsAsync(Guid memberSkillId, CancellationToken cancellationToken = default) =>
        factory.WithDbAsync((db, ct) => db.Notifications.CountAsync(
            x => x.Type == NotificationType.SkillReview && x.ReferenceId == memberSkillId, ct), cancellationToken);

    [Fact]
    public async Task Director_ApprovesPending_MemberSeesApprovedAndIsNotified_Async()
    {
        var member = await CreateMemberClientAsync("ms-approve@test.com", _ct);
        var director = await factory.CreateClientAsAsync("director@test.com", _ct);
        var soprano = await AddSkillAsync("ms-Soprano", cancellationToken: _ct);
        var declared = await DeclareAsync(member, soprano.Id, _ct);

        var pending = (await director.GetFromJsonAsync<DetailPage>("api/member-skills/pending?pageSize=100", TestJson.Options, _ct))!;
        var approve = await director.PatchAsync($"api/member-skills/{declared.Id}/approve", null, _ct);
        var again = await director.PatchAsync($"api/member-skills/{declared.Id}/approve", null, _ct);
        var own = (await member.GetFromJsonAsync<MemberSkillDto>($"api/member-skills/{declared.Id}", TestJson.Options, _ct))!;

        Assert.Contains(pending.Items, x => x.Id == declared.Id && x.MemberFullName == "Skill Member");
        Assert.Equal(HttpStatusCode.OK, approve.StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, again.StatusCode);
        Assert.Equal(ApprovalStatus.Approved, own.Status);
        Assert.NotNull(own.ApprovedAt);
        // One to the directors on declaring, one to the member on the (single) review.
        Assert.Equal(2, await CountSkillNotificationsAsync(declared.Id, _ct));
    }

    [Fact]
    public async Task Director_Rejects_RequiresReason_ThenMemberSeesReason_Async()
    {
        var member = await CreateMemberClientAsync("ms-reject@test.com", _ct);
        var director = await factory.CreateClientAsAsync("director@test.com", _ct);
        var guitar = await AddSkillAsync("ms-Guitar", cancellationToken: _ct);
        var declared = await DeclareAsync(member, guitar.Id, _ct);

        var noReason = await director.PatchAsJsonAsync($"api/member-skills/{declared.Id}/reject", new { reason = " " }, _ct);
        var reject = await director.PatchAsJsonAsync($"api/member-skills/{declared.Id}/reject", new { reason = "Not ready" }, _ct);
        var own = (await member.GetFromJsonAsync<MemberSkillDto>($"api/member-skills/{declared.Id}", TestJson.Options, _ct))!;

        Assert.Equal(HttpStatusCode.BadRequest, noReason.StatusCode);
        Assert.Contains(ErrorCodes.MemberSkillRejectReasonRequired, await noReason.Content.ReadAsStringAsync(_ct));
        Assert.Equal(HttpStatusCode.OK, reject.StatusCode);
        Assert.Equal(ApprovalStatus.Rejected, own.Status);
        Assert.Equal("Not ready", own.RejectReason);
        // One to the directors on declaring, one to the member on the (single) review.
        Assert.Equal(2, await CountSkillNotificationsAsync(declared.Id, _ct));
    }

    [Fact]
    public async Task Member_CannotReviewOrListPending_Async()
    {
        var member = await CreateMemberClientAsync("ms-noreview@test.com", _ct);
        var psalmist = await AddSkillAsync("ms-Psalmist", cancellationToken: _ct);
        var declared = await DeclareAsync(member, psalmist.Id, _ct);

        var approve = await member.PatchAsync($"api/member-skills/{declared.Id}/approve", null, _ct);
        var pending = await member.GetAsync("api/member-skills/pending", _ct);

        Assert.Equal(HttpStatusCode.Forbidden, approve.StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, pending.StatusCode);
    }

    private static MultipartFormDataContent EvidenceForm(string fileName)
    {
        var file = new ByteArrayContent([1, 2, 3]);
        file.Headers.ContentType = new("audio/mpeg"); // Deliberately lies for non-mp3 names; the server must ignore it.
        return new MultipartFormDataContent { { file, "file", fileName } };
    }

    [Fact]
    public async Task UploadEvidence_MultipartAtLimitAccepted_OneByteOverRejected_Async()
    {
        var member = await CreateMemberClientAsync("ms-limit@test.com", _ct);
        var skill = await AddSkillAsync("ms-Limit", cancellationToken: _ct);
        var declared = await DeclareAsync(member, skill.Id, _ct);
        const int limit = 100 * 1024 * 1024;
        var bytes = new byte[limit + 1];
        foreach (var size in new[] { 16 * 1024 * 1024, limit, limit + 1 })
        {
            using var form = new MultipartFormDataContent { { new ByteArrayContent(bytes, 0, size), "file", "clip.mp4" } };
            using var response = await member.PutAsync($"api/member-skills/{declared.Id}/evidence", form, _ct);
            if (size <= limit)
            {
                Assert.Equal(HttpStatusCode.OK, response.StatusCode);
                var dto = await response.Content.ReadFromJsonAsync<MemberSkillDto>(TestJson.Options, _ct);
                Assert.Equal(size, dto!.Evidence!.FileSizeBytes);
            }
            else
            {
                Assert.Equal(HttpStatusCode.RequestEntityTooLarge, response.StatusCode);
                Assert.Contains(ErrorCodes.MemberSkillEvidenceTooLarge, await response.Content.ReadAsStringAsync(_ct));
            }
        }
    }

    [Fact]
    public async Task Member_UploadsEvidence_DirectorSeesItInPending_Async()
    {
        var member = await CreateMemberClientAsync("ms-evidence@test.com", _ct);
        var director = await factory.CreateClientAsAsync("director@test.com", _ct);
        var skill = await AddSkillAsync("ms-Evidence", cancellationToken: _ct);
        var declared = await DeclareAsync(member, skill.Id, _ct);

        var upload = await member.PutAsync($"api/member-skills/{declared.Id}/evidence", EvidenceForm("clip.mp4"), _ct);
        var pending = (await director.GetFromJsonAsync<DetailPage>("api/member-skills/pending?pageSize=100", TestJson.Options, _ct))!;

        Assert.Equal(HttpStatusCode.OK, upload.StatusCode);
        var uploaded = (await upload.Content.ReadFromJsonAsync<MemberSkillDto>(TestJson.Options, _ct))!;
        Assert.Equal(("Clip", "clip.mp4", 3L), (uploaded.Evidence!.Type, uploaded.Evidence.FileName, uploaded.Evidence.FileSizeBytes));
        var evidence = pending.Items.Single(x => x.Id == declared.Id).Evidence!;
        Assert.StartsWith("https://files.test/harmonia/member-skill-evidence/", evidence.Url);
    }

    [Fact]
    public async Task UploadEvidence_WrongRoleOrOwner_IsRefused_AndBadType_Returns400_Async()
    {
        var owner = await CreateMemberClientAsync("ms-evidence-owner@test.com", _ct);
        var other = await CreateMemberClientAsync("ms-evidence-other@test.com", _ct);
        var director = await factory.CreateClientAsAsync("director@test.com", _ct);
        var skill = await AddSkillAsync("ms-EvidenceOwner", cancellationToken: _ct);
        var declared = await DeclareAsync(owner, skill.Id, _ct);
        var route = $"api/member-skills/{declared.Id}/evidence";

        var foreign = await other.PutAsync(route, EvidenceForm("take.mp3"), _ct);
        var wrongRole = await director.PutAsync(route, EvidenceForm("take.mp3"), _ct);
        var badType = await owner.PutAsync(route, EvidenceForm("take.exe"), _ct);

        Assert.Equal(HttpStatusCode.NotFound, foreign.StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, wrongRole.StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, badType.StatusCode);
        var error = (await badType.Content.ReadFromJsonAsync<ErrorResponse>(TestJson.Options, _ct))!;
        Assert.Equal(ErrorCodes.MemberSkillEvidenceTypeNotAllowed, error.Code);
    }

    [Fact]
    public async Task Director_CannotDeclareOrReadMine_Async()
    {
        var director = await factory.CreateClientAsAsync("director@test.com", _ct);

        var post = await director.PostAsJsonAsync("api/member-skills", new { skillIds = new[] { Guid.NewGuid() } }, _ct);
        var mine = await director.GetAsync("api/member-skills/mine", _ct);

        Assert.Equal(HttpStatusCode.Forbidden, post.StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, mine.StatusCode);
    }
}
