using Harmonia.Application.Common.Models;

namespace Harmonia.Application.Interfaces.IServices;

/// <summary>AI that reads the lyrics printed on sheet music. Fails with EXTERNAL_AI_FAILED or AI_QUOTA_EXCEEDED.</summary>
public interface ILyricsExtractor
{
    /// <summary>
    /// <paramref name="fileUrl"/> is a signed URL of a .pdf, .png or .jpg; <paramref name="fileName"/> gives its extension.
    /// Lyrics is an empty string when the sheet has no lyrics. Usage is set whenever the model was asked, even when
    /// it failed, and null when the call never got that far (unsupported file, failed download or upload).
    /// </summary>
    Task<(Result<string> Lyrics, AiUsage? Usage)> ExtractAsync(string fileUrl, string fileName, CancellationToken cancellationToken);
}
