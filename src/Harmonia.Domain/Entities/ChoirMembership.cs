using System.Text.Json;
using Harmonia.Domain.Common;

namespace Harmonia.Domain.Entities;

public class ChoirMembership : BaseEntity
{
    public Guid MemberId { get; set; }

    public Guid ChoirId { get; set; }

    public DateOnly JoinedDate { get; set; }

    public DateTime? JoinedAt { get; set; }

    public string? MembershipHistoryJson { get; set; }

    private readonly record struct Period(DateTime Start, DateTime? End);

    private List<Period> PreviousPeriods() => MembershipHistoryJson == null
        ? [] : JsonSerializer.Deserialize<List<Period>>(MembershipHistoryJson) ?? [];

    // Older rows have only the local calendar date of entry.
    private DateTime StartUtc() => JoinedAt ?? (JoinedDate == default
        ? DateTime.MinValue : VietnamTime.StartOfDayUtc(JoinedDate));

    public void Join(DateTime utc)
    {
        // Preserve a legacy entry without inventing an exit date when reactivating its row.
        if (!IsActive && JoinedAt == null && MembershipHistoryJson == null)
            MembershipHistoryJson = JsonSerializer.Serialize(new[] { new Period(StartUtc(), null) });
        JoinedAt = utc;
        JoinedDate = DateOnly.FromDateTime(VietnamTime.FromUtc(utc));
        IsActive = true;
    }

    public void Leave(DateTime utc)
    {
        if (!IsActive) return;
        var periods = PreviousPeriods();
        periods.Add(new Period(StartUtc(), utc));
        MembershipHistoryJson = JsonSerializer.Serialize(periods);
        IsActive = false;
    }

    public bool Includes(DateTime utc, bool hasAttendance = false)
    {
        if (IsActive && StartUtc() <= utc) return true;
        if (MembershipHistoryJson == null)
            return !IsActive && JoinedAt == null && hasAttendance && StartUtc() <= utc;
        foreach (var period in PreviousPeriods())
            if (period.Start <= utc && (period.End is { } end ? utc < end : hasAttendance)) return true;
        return false;
    }

    // False once the member leaves the choir; the row stays as history.
    public bool IsActive { get; set; } = true;

    public MemberProfile Member { get; set; } = null!;

    public Choir Choir { get; set; } = null!;
}
