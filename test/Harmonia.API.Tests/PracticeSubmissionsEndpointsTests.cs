using System.Net;
using System.Text.Json;
using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;

namespace Harmonia.API.Tests;

public class PracticeSubmissionsEndpointsTests(HarmoniaApiFactory factory) : IClassFixture<HarmoniaApiFactory>
{
    private const string Path = "api/practice-submissions/measure-statistics";
    private readonly CancellationToken _ct = TestContext.Current.CancellationToken;

    [Fact]
    public async Task PracticeUploads_RequireChoirMember_Async()
    {
        var director = await factory.AddUserAsync("upload-director@test.com", RoleNames.ChoirDirector, cancellationToken: _ct);
        using var client = await factory.CreateClientAsAsync(director.Email, _ct);
        var id = Guid.NewGuid();
        foreach (var route in new[] { $"{id}/submissions", $"mine/{id}/score" })
        {
            using var form = new MultipartFormDataContent();
            using var response = await client.PostAsync($"api/practice-assignments/{route}", form, _ct);
            Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
        }
    }

    [Fact]
    public async Task Statistics_RequiresDirectorAndValidScope_Async()
    {
        var director = await factory.AddUserAsync("stats-director@test.com", RoleNames.ChoirDirector, cancellationToken: _ct);
        var member = await factory.AddUserAsync("stats-member@test.com", cancellationToken: _ct);
        var client = await factory.CreateClientAsAsync(director.Email, _ct);
        var memberClient = await factory.CreateClientAsAsync(member.Email, _ct);
        var skill = new Skill { Id = Guid.NewGuid(), Name = "Statistics Alto", CategoryId = SkillCategoryIds.Vocal };
        await factory.WithDbAsync((db, ct) => { db.Add(skill); return db.SaveChangesAsync(ct); }, _ct);
        var url = $"{Path}?skillId={skill.Id}&songId={Guid.NewGuid()}&materialId={Guid.NewGuid()}&fileRevision=1";
        Assert.Equal(HttpStatusCode.Forbidden, (await memberClient.GetAsync(url, _ct)).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await client.GetAsync($"{url}&assignmentId={Guid.NewGuid()}", _ct)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync(
            $"{Path}?skillId={skill.Id}&assignmentId={Guid.NewGuid()}", _ct)).StatusCode);
        using var result = JsonDocument.Parse(await client.GetStringAsync(url, _ct));
        Assert.Equal(3, result.RootElement.GetProperty("minimumMemberCount").GetInt32());
        Assert.Equal(0, result.RootElement.GetProperty("measures").GetArrayLength());
    }

    [Fact]
    public async Task Swagger_ReportsStatisticsAndHidesInternalAnalysis_Async()
    {
        using var spec = JsonDocument.Parse(await factory.CreateClient().GetStringAsync("swagger/v1/swagger.json", _ct));
        var operation = spec.RootElement.GetProperty("paths").GetProperty("/" + Path).GetProperty("get");
        Assert.True(operation.GetProperty("responses").TryGetProperty("200", out _));
        var schemas = spec.RootElement.GetProperty("components").GetProperty("schemas");
        Assert.False(schemas.GetProperty("PracticeAudioScoreResponse").GetProperty("properties").TryGetProperty("analysis", out _));
    }
}
