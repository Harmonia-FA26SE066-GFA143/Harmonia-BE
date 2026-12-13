namespace Harmonia.Application.DTOs;

/// <summary>Global issues such as a key change have no measure range.</summary>
public record PracticeMeasureIssue(string Kind, double Amount, int? FromMeasure, int? ToMeasure);
