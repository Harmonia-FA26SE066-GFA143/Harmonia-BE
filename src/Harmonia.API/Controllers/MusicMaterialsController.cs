using Harmonia.API.Extensions;
using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IServices;
using Harmonia.Domain.Common;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ModelBinding;

namespace Harmonia.API.Controllers;

/// <summary>
/// Music materials (UC-21 / FE-28): every role can list, only the Choir Director uploads, edits and deletes;
/// Choir Members list their own materials and mark their learning progress.
/// </summary>
[Route("api/music-materials")]
[Authorize]
public class MusicMaterialsController(
    IMusicMaterialService musicMaterialService, ILyricsExtractionService lyricsExtractionService) : ApiControllerBase
{
    [HttpPost]
    [Authorize(Roles = RoleNames.ChoirDirector)]
    [Consumes("multipart/form-data")]
    [ProducesResponseType<MusicMaterialDto>(StatusCodes.Status200OK)]
    public async Task<IActionResult> UploadAsync(
        [FromForm] UploadMusicMaterialRequest request, IFormFile? file, CancellationToken cancellationToken)
    {
        if (file is null)
            return ToActionResult(await musicMaterialService.UploadAsync(request, null, cancellationToken));

        await using var content = file.OpenReadStream();
        return ToActionResult(await musicMaterialService.UploadAsync(
            request, new FileContent(content, file.FileName, file.Length), cancellationToken));
    }

    [HttpGet]
    [ProducesResponseType<PagedList<MusicMaterialDto>>(StatusCodes.Status200OK)]
    public async Task<IActionResult> GetBySongAsync(
        [FromQuery, BindRequired] Guid songId, [FromQuery] PagingRequest paging, CancellationToken cancellationToken) =>
        ToActionResult(await musicMaterialService.GetBySongAsync(songId, paging, cancellationToken));

    /// <summary>
    /// Materials for the calling member's approved skills plus those for everyone (UC-07 / FE-08),
    /// optionally searched and filtered (UC-07E).
    /// </summary>
    [HttpGet("mine")]
    [Authorize(Roles = RoleNames.ChoirMember)]
    [ProducesResponseType<PagedList<MusicMaterialDetailDto>>(StatusCodes.Status200OK)]
    public async Task<IActionResult> GetMineAsync(
        [FromQuery] SearchMusicMaterialsRequest request, CancellationToken cancellationToken) =>
        ToActionResult(await musicMaterialService.GetMineAsync(User.GetUserId(), request, cancellationToken));

    /// <summary>Learning status of every active member expected to learn the material (UC-08 / FE-09).</summary>
    [HttpGet("{id:guid}/learning-progress")]
    [Authorize(Roles = RoleNames.ChoirDirector)]
    [ProducesResponseType<PagedList<MaterialLearningProgressDetailDto>>(StatusCodes.Status200OK)]
    public async Task<IActionResult> GetLearningProgressAsync(
        Guid id, [FromQuery] SearchMaterialLearningProgressRequest request, CancellationToken cancellationToken) =>
        ToActionResult(await musicMaterialService.GetLearningProgressAsync(User.GetUserId(), id, request, cancellationToken));

    /// <summary>Marks the material as learned or as needing practice for the calling member (UC-08 / FE-09).</summary>
    [HttpPut("{id:guid}/learning-progress")]
    [Authorize(Roles = RoleNames.ChoirMember)]
    [ProducesResponseType<MaterialLearningProgressDto>(StatusCodes.Status200OK)]
    public async Task<IActionResult> UpdateLearningProgressAsync(
        Guid id, [FromBody] UpdateMaterialLearningProgressRequest request, CancellationToken cancellationToken) =>
        ToActionResult(await musicMaterialService.UpdateLearningProgressAsync(
            User.GetUserId(), id, request, cancellationToken));

    /// <summary>
    /// Fresh signed URLs of the rendering (WAV + notes.json) of a MIDI material, for the mobile piano roll.
    /// Call again once the URLs expire; nothing is rendered again.
    /// </summary>
    [HttpGet("{id:guid}/playback")]
    [ProducesResponseType<PlaybackDto>(StatusCodes.Status200OK)]
    public async Task<IActionResult> GetPlaybackAsync(Guid id, CancellationToken cancellationToken) =>
        ToActionResult(await musicMaterialService.GetPlaybackAsync(id, cancellationToken));

    /// <summary>
    /// Fresh signed URLs of an interactive score (MusicXML/MXL) and the WAV rendered from the same revision, with
    /// hashes to verify them. Call again once the URLs expire; nothing is rendered again.
    /// </summary>
    [HttpGet("{id:guid}/score")]
    [ProducesResponseType<InteractiveScoreDto>(StatusCodes.Status200OK)]
    public async Task<IActionResult> GetScoreAsync(Guid id, CancellationToken cancellationToken) =>
        ToActionResult(await musicMaterialService.GetScoreAsync(id, cancellationToken));

    /// <summary>
    /// Karaoke timing of an audio material (SampleAudio or InteractiveScore). Check its audioRevision against the
    /// audio's revision before playing; TIMED_LYRICS_NOT_FOUND when none is saved.
    /// </summary>
    [HttpGet("{id:guid}/timed-lyrics")]
    [ProducesResponseType<TimedLyricsDto>(StatusCodes.Status200OK)]
    public async Task<IActionResult> GetTimedLyricsAsync(Guid id, CancellationToken cancellationToken) =>
        ToActionResult(await musicMaterialService.GetTimedLyricsAsync(id, cancellationToken));

    /// <summary>Creates or replaces the whole timing; removed automatically when the audio file is replaced.</summary>
    [HttpPut("{id:guid}/timed-lyrics")]
    [Authorize(Roles = RoleNames.ChoirDirector)]
    [ProducesResponseType<TimedLyricsDto>(StatusCodes.Status200OK)]
    public async Task<IActionResult> UpdateTimedLyricsAsync(
        Guid id, [FromBody] UpdateTimedLyricsRequest request, CancellationToken cancellationToken) =>
        ToActionResult(await musicMaterialService.UpdateTimedLyricsAsync(id, request, cancellationToken));

    [HttpDelete("{id:guid}/timed-lyrics")]
    [Authorize(Roles = RoleNames.ChoirDirector)]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    public async Task<IActionResult> DeleteTimedLyricsAsync(Guid id, CancellationToken cancellationToken) =>
        ToActionResult(await musicMaterialService.DeleteTimedLyricsAsync(id, cancellationToken));

    /// <summary>Draft lyrics read by AI from a sheet music file; nothing is saved. Save the edited text as a Lyrics material.</summary>
    [HttpPost("{id:guid}/extract-lyrics")]
    [Authorize(Roles = RoleNames.ChoirDirector)]
    [ProducesResponseType<ExtractedLyricsResponse>(StatusCodes.Status200OK)]
    public async Task<IActionResult> ExtractLyricsAsync(Guid id, CancellationToken cancellationToken) =>
        ToActionResult(await musicMaterialService.ExtractLyricsAsync(id, User.GetUserId(), cancellationToken));

    /// <summary>
    /// Starts AI lyrics extraction in the background and returns the job, or the material's job already
    /// Queued/Running. Poll the job until it is Succeeded or Failed; the result is kept 24 hours after it finishes.
    /// </summary>
    [HttpPost("{id:guid}/lyrics-extractions")]
    [Authorize(Roles = RoleNames.ChoirDirector)]
    [ProducesResponseType<LyricsExtractionJobDto>(StatusCodes.Status200OK)]
    public async Task<IActionResult> StartLyricsExtractionAsync(Guid id, CancellationToken cancellationToken) =>
        ToActionResult(await lyricsExtractionService.StartAsync(id, cancellationToken));

    /// <summary>Newest unexpired lyrics extraction of the material, for a page reloaded without the job id.</summary>
    [HttpGet("{id:guid}/lyrics-extractions/latest")]
    [Authorize(Roles = RoleNames.ChoirDirector)]
    [ProducesResponseType<LyricsExtractionJobDto>(StatusCodes.Status200OK)]
    public async Task<IActionResult> GetLatestLyricsExtractionAsync(Guid id, CancellationToken cancellationToken) =>
        ToActionResult(await lyricsExtractionService.GetLatestAsync(id, cancellationToken));

    [HttpGet("{id:guid}/lyrics-extractions/{jobId:guid}")]
    [Authorize(Roles = RoleNames.ChoirDirector)]
    [ProducesResponseType<LyricsExtractionJobDto>(StatusCodes.Status200OK)]
    public async Task<IActionResult> GetLyricsExtractionAsync(Guid id, Guid jobId, CancellationToken cancellationToken) =>
        ToActionResult(await lyricsExtractionService.GetAsync(id, jobId, cancellationToken));

    [HttpPut("{id:guid}")]
    [Authorize(Roles = RoleNames.ChoirDirector)]
    [ProducesResponseType<MusicMaterialDto>(StatusCodes.Status200OK)]
    public async Task<IActionResult> UpdateAsync(
        Guid id, [FromBody] UpdateMusicMaterialRequest request, CancellationToken cancellationToken) =>
        ToActionResult(await musicMaterialService.UpdateAsync(id, request, cancellationToken));

    [HttpPut("{id:guid}/file")]
    [Authorize(Roles = RoleNames.ChoirDirector)]
    [Consumes("multipart/form-data")]
    [ProducesResponseType<MusicMaterialDto>(StatusCodes.Status200OK)]
    public async Task<IActionResult> ReplaceFileAsync(
        Guid id, [FromForm] ReplaceMusicMaterialFileRequest request, IFormFile? file, CancellationToken cancellationToken)
    {
        if (file is null)
            return ToActionResult(await musicMaterialService.ReplaceFileAsync(id, request, null, cancellationToken));

        await using var content = file.OpenReadStream();
        return ToActionResult(await musicMaterialService.ReplaceFileAsync(
            id, request, new FileContent(content, file.FileName, file.Length), cancellationToken));
    }

    [HttpDelete("{id:guid}")]
    [Authorize(Roles = RoleNames.ChoirDirector)]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    public async Task<IActionResult> DeleteAsync(Guid id, CancellationToken cancellationToken) =>
        ToActionResult(await musicMaterialService.DeleteAsync(id, cancellationToken));
}
