using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;

namespace Harmonia.Application.Interfaces.IServices;

/// <summary>
/// Scores a recording against a MIDI reference by signal analysis: a sung line by pitch tracking, or with
/// <c>asInstrument</c> an accompaniment by its chords; then time alignment with the reference. <c>notesUrl</c> is the
/// signed URL of the material's notes.json. <c>expectedParts</c> are the names of the member's voice parts (vocal skills):
/// a sung line is scored against the track whose name matches one of them, and WrongPart is reported when another
/// track fits clearly better; empty, or no track name matching, scores against the best track.
/// Returns PRACTICE_AUDIO_UNREADABLE when the audio cannot be decoded or holds too little sound to judge.
/// </summary>
public interface IPracticeAudioScorer
{
    /// <param name="fileName">Only its extension is used, to pick the decoder.</param>
    Task<Result<PracticeAudioScoreResponse>> ScoreAsync(
        Stream audio, string fileName, string notesUrl, bool asInstrument, IReadOnlyCollection<string> expectedParts,
        CancellationToken cancellationToken, PracticeScoreReferenceOptions? reference = null);

    /// <summary>Same, for a recording already in storage, read from its signed URL.</summary>
    Task<Result<PracticeAudioScoreResponse>> ScoreAsync(
        string audioUrl, string fileName, string notesUrl, bool asInstrument, IReadOnlyCollection<string> expectedParts,
        CancellationToken cancellationToken, PracticeScoreReferenceOptions? reference = null);
}
