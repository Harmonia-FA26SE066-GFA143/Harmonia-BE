using System.Diagnostics;
using Harmonia.Application.Services;
using Position = Harmonia.Application.Services.RosterMatchingSolver.Position;

namespace Harmonia.Application.Tests;

public class RosterMatchingSolverTests(ITestOutputHelper output)
{
    [Fact]
    public void Solve_ReassignsFlexibleSingerAndBalancesAcrossSongs()
    {
        var a = Guid.NewGuid();
        var b = Guid.NewGuid();
        var song = Guid.NewGuid();
        var result = RosterMatchingSolver.Solve([
            new Position(song, 2, 1, [a, b]), new Position(song, 3, 1, [a]),
            new Position(Guid.NewGuid(), 3, 1, [a, b])],
            new Dictionary<Guid, int> { [a] = 1 }, TestContext.Current.CancellationToken);
        Assert.Equal(b, Assert.Single(result[0]));
        Assert.Equal(a, Assert.Single(result[1]));
        Assert.Equal(b, Assert.Single(result[2]));
    }

    [Fact]
    public void Solve_LargeChoir_ComparedToTierOrderedGreedy()
    {
        var members = Enumerable.Range(0, 80).Select(_ => Guid.NewGuid()).ToArray();
        var slots = Enumerable.Range(0, 12).SelectMany(_ =>
        {
            var song = Guid.NewGuid();
            return new[] { new Position(song, 2, 10, members), new Position(song, 3, 10, members[..10]) };
        }).ToList();
        var watch = Stopwatch.StartNew();
        var used = new HashSet<(Guid?, Guid)>();
        var load = new Dictionary<Guid, int>();
        foreach (var slot in slots.OrderBy(s => s.Tier))
        {
            var picks = slot.RankedMembers.Where(id => !used.Contains((slot.ExclusiveScopeId, id)))
                .OrderBy(id => load.GetValueOrDefault(id)).Take(slot.Count).ToList();
            foreach (var id in picks)
            {
                used.Add((slot.ExclusiveScopeId, id));
                load[id] = load.GetValueOrDefault(id) + 1;
            }
        }
        output.WriteLine($"Greedy: {used.Count} picks in {watch.Elapsed.TotalMilliseconds:F2} ms");
        watch.Restart();
        var result = RosterMatchingSolver.Solve(slots, new Dictionary<Guid, int>(), TestContext.Current.CancellationToken);
        output.WriteLine($"Matching: {result.Sum(r => r.Count)} picks in {watch.Elapsed.TotalMilliseconds:F2} ms");
        Assert.Equal(240, result.Sum(r => r.Count));
        Assert.True(used.Count < 240);
        for (var i = 0; i < result.Length; i += 2)
            Assert.Empty(result[i].Intersect(result[i + 1]));
    }
}
