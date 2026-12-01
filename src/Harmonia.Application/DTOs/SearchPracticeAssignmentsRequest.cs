using Harmonia.Application.Common.Models;
using System;

namespace Harmonia.Application.DTOs;

/// <summary>Query string of GET api/practice-assignments. Each filter left out matches every assignment.</summary>
public class SearchPracticeAssignmentsRequest : PagingRequest
{
    public Guid? EventId { get; set; }

    public Guid? SongId { get; set; }
}
