using Harmonia.Application.Common.Models;
using System;

namespace Harmonia.Application.DTOs;

/// <summary>Query string of GET api/practice-assignments. Each filter left out matches every assignment.</summary>
public class SearchPracticeAssignmentsRequest : PagingRequest
{
    public Guid? EventId { get; set; }

    public Guid? SongId { get; set; }

    /// <summary>Keeps only assignments given to this choir; a director may pick only a choir they lead.</summary>
    public Guid? ChoirId { get; set; }

    /// <summary>Keeps only assignments given to this skill group.</summary>
    public Guid? SkillId { get; set; }

    /// <summary>Part of the title, or of the name of a member the assignment is given to by name.</summary>
    public string? Keyword { get; set; }
}
