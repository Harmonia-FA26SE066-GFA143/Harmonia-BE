namespace Harmonia.Application.DTOs;

public class GetPracticeMeasureStatisticsRequest
{
    public Guid? AssignmentId { get; set; }
    public Guid? SongId { get; set; }
    public Guid SkillId { get; set; }
    public Guid? MaterialId { get; set; }
    public int? FileRevision { get; set; }
}
