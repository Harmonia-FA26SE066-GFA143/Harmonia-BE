using System.Net;
using System.Net.Http.Json;
using Harmonia.Domain.Common;

namespace Harmonia.API.Tests;

public class ChoirJoinRequestsEndpointsTests(HarmoniaApiFactory factory) : IClassFixture<HarmoniaApiFactory>
{
    private readonly CancellationToken _ct = TestContext.Current.CancellationToken;

    [Fact]
    public async Task Member_CannotBulkAnswer_Async()
    {
        var member = await factory.CreateClientAsAsync("member@test.com", _ct);

        var approve = await member.PostAsJsonAsync(
            "api/choir-join-requests/bulk-approve", new { ids = new[] { Guid.NewGuid() } }, _ct);
        var reject = await member.PostAsJsonAsync(
            "api/choir-join-requests/bulk-reject", new { items = new[] { new { id = Guid.NewGuid(), reason = "x" } } }, _ct);

        Assert.Equal(HttpStatusCode.Forbidden, approve.StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, reject.StatusCode);
    }

    [Fact]
    public async Task BulkReject_ItemWithoutReason_Returns400_Async()
    {
        var director = await factory.CreateClientAsAsync("director@test.com", _ct);

        var response = await director.PostAsJsonAsync(
            "api/choir-join-requests/bulk-reject", new { items = new[] { new { id = Guid.NewGuid(), reason = " " } } }, _ct);

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Contains(ErrorCodes.ChoirJoinRequestRejectReasonRequired, await response.Content.ReadAsStringAsync(_ct));
    }

    [Fact]
    public async Task BulkApprove_UnknownId_IsListedAsFailed_Async()
    {
        var director = await factory.CreateClientAsAsync("director@test.com", _ct);
        var id = Guid.NewGuid();

        var response = await director.PostAsJsonAsync("api/choir-join-requests/bulk-approve", new { ids = new[] { id } }, _ct);

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var body = await response.Content.ReadAsStringAsync(_ct);
        Assert.Contains(ErrorCodes.ChoirJoinRequestNotFound, body);
        Assert.Contains(id.ToString(), body);
    }
}
