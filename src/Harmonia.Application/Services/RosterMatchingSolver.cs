namespace Harmonia.Application.Services;

/// <summary>Unit augmentations can move an earlier pick to another eligible slot via a reverse edge.</summary>
public sealed class RosterMatchingSolver
{
    public sealed record Position(Guid? ExclusiveScopeId, int Tier, int Count, IReadOnlyList<Guid> RankedMembers);

    // Lexicographic costs keep a higher priority vacancy more expensive than any amount of rotation.
    private readonly record struct Cost(int First, int Second, int Third, long Load, long Rank) : IComparable<Cost>
    {
        public int CompareTo(Cost other) => (First, Second, Third, Load, Rank)
            .CompareTo((other.First, other.Second, other.Third, other.Load, other.Rank));

        public static Cost operator +(Cost a, Cost b) => new(
            a.First + b.First, a.Second + b.Second, a.Third + b.Third, a.Load + b.Load, a.Rank + b.Rank);

        public static Cost operator -(Cost a) => new(-a.First, -a.Second, -a.Third, -a.Load, -a.Rank);
    }

    private sealed class Edge(int to, int capacity, Cost cost)
    {
        public int To => to;
        public int Remaining { get; set; } = capacity;
        public Cost Cost => cost;
        public Edge Reverse { get; set; } = null!;
    }

    private readonly List<List<Edge>> _graph = [[], []];
    private const int Source = 0, Sink = 1;

    private int Node()
    {
        _graph.Add([]);
        return _graph.Count - 1;
    }

    private Edge Connect(int from, int to, int capacity, Cost cost = default)
    {
        var edge = new Edge(to, capacity, cost);
        edge.Reverse = new Edge(from, 0, -cost) { Reverse = edge };
        _graph[from].Add(edge);
        _graph[to].Add(edge.Reverse);
        return edge;
    }

    public static List<Guid>[] Solve(IReadOnlyList<Position> positions, IReadOnlyDictionary<Guid, int> initialLoad,
        CancellationToken cancellationToken, int assignmentWeight = 1)
    {
        var network = new RosterMatchingSolver();
        var members = new Dictionary<Guid, int>();
        var scopes = new Dictionary<(Guid, Guid), int>();
        var load = new Dictionary<Guid, int>(initialLoad);
        var choices = new List<(int Slot, Guid Member, Edge Edge)>();
        for (var i = 0; i < positions.Count; i++)
        {
            var position = positions[i];
            var slot = network.Node();
            network.Connect(Source, slot, position.Count, new Cost(
                position.Tier == 1 ? -1 : 0, position.Tier == 2 ? -1 : 0, position.Tier == 3 ? -1 : 0, 0, 0));
            var rank = 0;
            foreach (var id in position.RankedMembers.Distinct())
            {
                if (!members.TryGetValue(id, out var member)) members[id] = member = network.Node();
                var target = member;
                if (position.ExclusiveScopeId is { } song)
                {
                    if (!scopes.TryGetValue((song, id), out target))
                    {
                        scopes[(song, id)] = target = network.Node();
                        network.Connect(target, member, 1);
                    }
                    else
                    {
                        choices.Add((i, id, network.Connect(slot, target, 1, new Cost(0, 0, 0, 0, rank++))));
                        continue;
                    }
                }
                // Increasing marginal costs minimize the sum of squared workloads.
                var prior = load.GetValueOrDefault(id);
                network.Connect(member, Sink, 1, new Cost(0, 0, 0, prior, 0));
                load[id] = prior + assignmentWeight;
                choices.Add((i, id, network.Connect(slot, target, 1, new Cost(0, 0, 0, 0, rank++))));
            }
        }

        network.MaxFlow(cancellationToken);
        var result = positions.Select(_ => new List<Guid>()).ToArray();
        foreach (var choice in choices)
            if (choice.Edge.Remaining == 0) result[choice.Slot].Add(choice.Member);
        return result;
    }

    private void MaxFlow(CancellationToken cancellationToken)
    {
        var distance = new Cost?[_graph.Count];
        var previous = new Edge[_graph.Count];
        var queued = new bool[_graph.Count];
        var queue = new Queue<int>();
        while (true)
        {
            cancellationToken.ThrowIfCancellationRequested();
            Array.Clear(distance);
            distance[Source] = default(Cost);
            queue.Enqueue(Source);
            while (queue.TryDequeue(out var node))
            {
                queued[node] = false;
                foreach (var edge in _graph[node])
                {
                    if (edge.Remaining == 0 || edge.To == Source) continue;
                    var next = distance[node]!.Value + edge.Cost;
                    if (distance[edge.To] is { } current && current.CompareTo(next) <= 0) continue;
                    distance[edge.To] = next;
                    previous[edge.To] = edge;
                    if (edge.To == Sink || queued[edge.To]) continue;
                    queued[edge.To] = true;
                    queue.Enqueue(edge.To);
                }
            }
            if (distance[Sink] is null) return;
            for (var node = Sink; node != Source; node = previous[node].Reverse.To)
            {
                previous[node].Remaining--;
                previous[node].Reverse.Remaining++;
            }
        }
    }
}
