using System.Net;
using System.Net.Http.Json;
using System.Text.Json;

namespace Harmonia.API.Tests;

public class ServiceRostersEndpointsTests(HarmoniaApiFactory factory) : IClassFixture<HarmoniaApiFactory>
{
    private readonly CancellationToken _ct = TestContext.Current.CancellationToken;

    [Fact]
    public async Task Assignments_MemberIsForbidden_Async()
    {
        var member = await factory.CreateClientAsAsync("member@test.com", _ct);
        var response = await member.PostAsJsonAsync("api/service-rosters/assignments",
            new { eventId = Guid.NewGuid(), memberId = Guid.NewGuid(), skillId = Guid.NewGuid() }, _ct);
        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
    }

    [Fact]
    public async Task Swagger_ExposesRoleConflictWarning_Async()
    {
        using var client = factory.CreateClient();
        using var document = await client.GetFromJsonAsync<JsonDocument>("swagger/v1/swagger.json", _ct);
        var schemas = document!.RootElement.GetProperty("components").GetProperty("schemas");
        var properties = schemas.GetProperty("RosterAssignmentDto").GetProperty("properties");
        Assert.Equal("boolean", properties.GetProperty("hasRoleConflict").GetProperty("type").GetString());
    }
}
