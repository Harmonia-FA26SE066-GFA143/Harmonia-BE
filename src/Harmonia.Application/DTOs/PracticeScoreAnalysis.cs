namespace Harmonia.Application.DTOs;

public record PracticeScoreAnalysis(Guid SkillId, int[] CoveredMeasures, PracticeMeasureIssue[] Issues);
