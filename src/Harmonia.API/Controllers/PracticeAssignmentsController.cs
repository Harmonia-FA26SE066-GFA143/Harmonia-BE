using Harmonia.API.Extensions;
using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IServices;
using Harmonia.Domain.Common;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Harmonia.API.Controllers;

[Route("api/practice-assignments")]
[Authorize]
public class PracticeAssignmentsController(
    IPracticeAssignmentService practiceAssignmentService,
    IPracticeSubmissionService practiceSubmissionService) : ApiControllerBase
{
    // Allow 1 MiB for multipart fields and headers within the IIS limit in web.config.
    private const long MaxAudioRequestBytes = 101 * 1024 * 1024;

    [HttpPost]
    [Authorize(Roles = RoleNames.ChoirDirector)]
    [ProducesResponseType<PracticeAssignmentDto>(StatusCodes.Status200OK)]
    public async Task<IActionResult> CreateAsync(
        [FromBody] CreatePracticeAssignmentRequest request, CancellationToken cancellationToken) =>
        ToActionResult(await practiceAssignmentService.CreateAsync(request, cancellationToken));

    [HttpPut("{id:guid}")]
    [Authorize(Roles = RoleNames.ChoirDirector)]
    [ProducesResponseType<PracticeAssignmentDto>(StatusCodes.Status200OK)]
    public async Task<IActionResult> UpdateAsync(
        Guid id, [FromBody] UpdatePracticeAssignmentRequest request, CancellationToken cancellationToken) =>
        ToActionResult(await practiceAssignmentService.UpdateAsync(id, request, cancellationToken));

    /// <summary>Withdraws the assignment while nobody has submitted to it.</summary>
    [HttpDelete("{id:guid}")]
    [Authorize(Roles = RoleNames.ChoirDirector)]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    public async Task<IActionResult> DeleteAsync(Guid id, CancellationToken cancellationToken) =>
        ToActionResult(await practiceAssignmentService.DeleteAsync(id, cancellationToken));

    /// <summary>Assignments the Choir Director has given, all or those of one event (B21).</summary>
    [HttpGet]
    [Authorize(Roles = RoleNames.ChoirDirector)]
    [ProducesResponseType<PagedList<PracticeAssignmentDto>>(StatusCodes.Status200OK)]
    public async Task<IActionResult> SearchAsync(
        [FromQuery] SearchPracticeAssignmentsRequest request, CancellationToken cancellationToken) =>
        ToActionResult(await practiceAssignmentService.SearchAsync(request, cancellationToken));

    /// <summary>Assignments the calling member receives (UC-09 / FE-10).</summary>
    [HttpGet("mine")]
    [Authorize(Roles = RoleNames.ChoirMember)]
    [ProducesResponseType<PagedList<PracticeAssignmentDetailDto>>(StatusCodes.Status200OK)]
    public async Task<IActionResult> GetMineAsync(
        [FromQuery] SearchMyPracticeAssignmentsRequest request, CancellationToken cancellationToken) =>
        ToActionResult(await practiceAssignmentService.GetMineAsync(User.GetUserId(), request, cancellationToken));

    /// <summary>How many of the calling member's assignments are in each state (UC-10 / FE-12).</summary>
    [HttpGet("mine/counts")]
    [Authorize(Roles = RoleNames.ChoirMember)]
    [ProducesResponseType<MyPracticeAssignmentCountsResponse>(StatusCodes.Status200OK)]
    public async Task<IActionResult> GetMyCountsAsync(CancellationToken cancellationToken) =>
        ToActionResult(await practiceAssignmentService.GetMyCountsAsync(User.GetUserId(), cancellationToken));

    [HttpGet("mine/{id:guid}")]
    [Authorize(Roles = RoleNames.ChoirMember)]
    [ProducesResponseType<PracticeAssignmentDetailDto>(StatusCodes.Status200OK)]
    public async Task<IActionResult> GetMineByIdAsync(Guid id, CancellationToken cancellationToken) =>
        ToActionResult(await practiceAssignmentService.GetMineByIdAsync(User.GetUserId(), id, cancellationToken));

    /// <summary>Submissions of one assignment for the Choir Director to listen to (UC-29 / FE-42).</summary>
    [HttpGet("{id:guid}/submissions")]
    [Authorize(Roles = RoleNames.ChoirDirector)]
    [ProducesResponseType<PagedList<PracticeSubmissionDetailDto>>(StatusCodes.Status200OK)]
    public async Task<IActionResult> GetSubmissionsAsync(
        Guid id, [FromQuery] SearchPracticeSubmissionsRequest request, CancellationToken cancellationToken) =>
        ToActionResult(await practiceSubmissionService.GetByAssignmentAsync(id, request, cancellationToken));

    /// <summary>Submits the calling member's recording (up to 100 MB) as their next attempt (UC-09 / FE-11).</summary>
    [HttpPost("{id:guid}/submissions")]
    [RequestSizeLimit(MaxAudioRequestBytes)]
    [Authorize(Roles = RoleNames.ChoirMember)]
    [Consumes("multipart/form-data")]
    [ProducesResponseType<PracticeSubmissionDto>(StatusCodes.Status200OK)]
    public async Task<IActionResult> SubmitAsync(
        Guid id, [FromForm] CreatePracticeSubmissionRequest request, IFormFile? file, CancellationToken cancellationToken)
    {
        if (file is null)
            return ToActionResult(await practiceAssignmentService.SubmitAsync(User.GetUserId(), id, request, null, cancellationToken));

        await using var content = file.OpenReadStream();
        return ToActionResult(await practiceAssignmentService.SubmitAsync(
            User.GetUserId(), id, request, new FileContent(content, file.FileName, file.Length), cancellationToken));
    }

    /// <summary>
    /// Scores a recording up to 100 MB against the assignment's MIDI reference before submission. Advisory only:
    /// the file is analysed and discarded, nothing is submitted.
    /// </summary>
    [HttpPost("mine/{id:guid}/score")]
    [RequestSizeLimit(MaxAudioRequestBytes)]
    [Authorize(Roles = RoleNames.ChoirMember)]
    [Consumes("multipart/form-data")]
    [ProducesResponseType<PracticeAudioScoreResponse>(StatusCodes.Status200OK)]
    public async Task<IActionResult> ScoreMyRecordingAsync(Guid id, IFormFile? file, CancellationToken cancellationToken)
    {
        if (file is null)
            return ToActionResult(await practiceAssignmentService.ScoreMyRecordingAsync(User.GetUserId(), id, null, cancellationToken));

        await using var content = file.OpenReadStream();
        return ToActionResult(await practiceAssignmentService.ScoreMyRecordingAsync(
            User.GetUserId(), id, new FileContent(content, file.FileName, file.Length), cancellationToken));
    }
}
