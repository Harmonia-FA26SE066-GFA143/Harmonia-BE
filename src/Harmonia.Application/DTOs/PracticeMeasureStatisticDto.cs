namespace Harmonia.Application.DTOs;

public record PracticeMeasureStatisticDto(int Measure, int CoveredMemberCount, int AffectedMemberCount,
    double ErrorRate, IReadOnlyDictionary<string, int> Issues);
