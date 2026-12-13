namespace Harmonia.Application.DTOs;

public record PracticeMeasureStatisticsDto(string SkillName, int FileRevision, int MinimumMemberCount,
    IReadOnlyList<PracticeMeasureStatisticDto> Measures);
