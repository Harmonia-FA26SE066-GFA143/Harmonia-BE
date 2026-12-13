using System.Net;
using CloudinaryDotNet;
using CloudinaryDotNet.Actions;
using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IServices;
using Harmonia.Domain.Common;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace Harmonia.Infrastructure.ExternalServices;

public class CloudinaryFileStorageService : IFileStorageService
{
    private const string RootFolder = "harmonia";
    private const string PublicDeliveryType = "upload";
    private const string PrivateDeliveryType = "authenticated";
    private const long ChunkedVideoThresholdBytes = 100_000_000;

    private readonly Cloudinary _cloudinary;
    private readonly CloudinaryOptions _options;
    private readonly ILogger<CloudinaryFileStorageService> _logger;

    public CloudinaryFileStorageService(IOptions<CloudinaryOptions> options, ILogger<CloudinaryFileStorageService> logger)
    {
        _options = options.Value;
        _logger = logger;
        _cloudinary = new Cloudinary(new Account(_options.CloudName, _options.ApiKey, _options.ApiSecret));
        _cloudinary.Api.Secure = true;
    }

    public async Task<Result<FileUploadResponse>> UploadAsync(
        Stream content, string fileName, string folder, bool isPrivate, CancellationToken cancellationToken)
    {
        var extension = Path.GetExtension(fileName).ToLowerInvariant();
        var resourceType = GetResourceType(extension);

        // Cloudinary keeps the extension out of image/video public ids; we add it back in the
        // returned id so GetSignedUrl/DeleteAsync can recover the resource type and format.
        // A raw file's id must carry the extension itself, so it is already there.
        var isRaw = resourceType == ResourceType.Raw;
        var cloudinaryId = $"{RootFolder}/{folder}/{Guid.NewGuid()}{(isRaw ? extension : string.Empty)}";
        // Dynamic-folder accounts ignore slashes in PublicId when placing assets in the Media Library.
        var assetFolder = $"{RootFolder}/{folder}";
        // The client's original name never reaches Cloudinary; PublicId above decides the stored name.
        var file = new FileDescription("upload" + extension, content);
        var type = isPrivate ? PrivateDeliveryType : PublicDeliveryType;

        try
        {
            UploadResult result = resourceType switch
            {
                ResourceType.Video => await UploadVideoAsync(
                    new VideoUploadParams { File = file, PublicId = cloudinaryId, AssetFolder = assetFolder, Type = type, Overwrite = false },
                    cancellationToken),
                ResourceType.Raw => await _cloudinary.UploadAsync(
                    new RawUploadParams { File = file, PublicId = cloudinaryId, AssetFolder = assetFolder, Type = type, Overwrite = false },
                    "raw",
                    cancellationToken),
                _ => await _cloudinary.UploadAsync(
                    new ImageUploadParams { File = file, PublicId = cloudinaryId, AssetFolder = assetFolder, Type = type, Overwrite = false },
                    cancellationToken),
            };

            if (result.StatusCode == HttpStatusCode.RequestEntityTooLarge)
            {
                _logger.LogWarning("Cloudinary rejected an oversized upload to {Folder}", folder);
                return Result<FileUploadResponse>.Failure(ErrorCodes.ExternalStorageFileTooLarge);
            }

            if (result.Error is not null || result.SecureUrl is null || string.IsNullOrEmpty(result.PublicId))
            {
                _logger.LogWarning("Cloudinary rejected upload to {Folder}: {Error}", folder, result.Error?.Message);
                return Result<FileUploadResponse>.Failure(ErrorCodes.ExternalStorageFailed);
            }

            return Result<FileUploadResponse>.Success(
                new FileUploadResponse(isRaw ? result.PublicId : result.PublicId + extension, result.SecureUrl.ToString()));
        }
        catch (HttpRequestException ex) when (ex.StatusCode == HttpStatusCode.RequestEntityTooLarge)
        {
            _logger.LogWarning("Cloudinary rejected an oversized upload to {Folder}", folder);
            return Result<FileUploadResponse>.Failure(ErrorCodes.ExternalStorageFileTooLarge);
        }
        catch (Exception ex) when (IsProviderFailure(ex, cancellationToken) || ex is Newtonsoft.Json.JsonException)
        {
            _logger.LogWarning(ex, "Cloudinary upload to {Folder} failed", folder);
            return Result<FileUploadResponse>.Failure(ErrorCodes.ExternalStorageFailed);
        }
    }

    private Task<VideoUploadResult> UploadVideoAsync(VideoUploadParams request, CancellationToken cancellationToken) =>
        request.File.Stream is { CanSeek: true } content
            && content.Length - content.Position >= ChunkedVideoThresholdBytes
            ? _cloudinary.UploadLargeAsync(request, bufferSize: 10 * 1024 * 1024, cancellationToken: cancellationToken)
            : _cloudinary.UploadAsync(request, cancellationToken);

    public string GetSignedUrl(string publicId)
    {
        var (cloudinaryId, format, resourceType) = Split(publicId);

        // A plain signed delivery URL never expires, so use the private download API,
        // which honours expires_at.
        var expiresAt = DateTimeOffset.UtcNow.AddMinutes(_options.SignedUrlExpiryMinutes).ToUnixTimeSeconds();

        return _cloudinary.DownloadPrivate(
            cloudinaryId,
            attachment: false,
            format: format,
            type: PrivateDeliveryType,
            expiresAt: expiresAt,
            resourceType: resourceType.ToString().ToLowerInvariant());
    }

    public string? GetThumbnailUrl(string publicId)
    {
        var (cloudinaryId, _, resourceType) = Split(publicId);
        if (resourceType != ResourceType.Image) return null;

        // The signature covers the transformation, so a client cannot edit the URL to render a bigger image;
        // authenticated assets reject unsigned URLs outright. f_auto serves WebP/AVIF where supported, JPEG otherwise.
        var transformation = new Transformation()
            .Page(1).Width(160).Height(220).Crop("limit").Quality("auto:low").FetchFormat("auto");

        return _cloudinary.Api.UrlImgUp
            .Type(PrivateDeliveryType)
            .Signed(true)
            .Transform(transformation)
            .BuildUrl(cloudinaryId + ".jpg");
    }

    public async Task<Result> DeleteAsync(string publicId, bool isPrivate, CancellationToken cancellationToken)
    {
        var (cloudinaryId, _, resourceType) = Split(publicId);

        try
        {
            // The SDK's DestroyAsync takes no CancellationToken; WaitAsync stops us waiting, the call itself still completes.
            var result = await _cloudinary.DestroyAsync(new DeletionParams(cloudinaryId)
            {
                ResourceType = resourceType,
                Type = isPrivate ? PrivateDeliveryType : PublicDeliveryType,
                // Also purges CDN copies of derived images (thumbnails), which outlive the file otherwise.
                Invalidate = true
            }).WaitAsync(cancellationToken);

            if (result.Error is not null)
            {
                _logger.LogWarning("Cloudinary rejected delete of {PublicId}: {Error}", publicId, result.Error.Message);
                return Result.Failure(ErrorCodes.ExternalStorageFailed);
            }

            return Result.Success();
        }
        catch (Exception ex) when (IsProviderFailure(ex, cancellationToken))
        {
            _logger.LogWarning(ex, "Cloudinary delete of {PublicId} failed", publicId);
            return Result.Failure(ErrorCodes.ExternalStorageFailed);
        }
    }

    // Network errors and HttpClient timeouts. A cancelled request is not the provider's fault,
    // so it keeps propagating as OperationCanceledException.
    private static bool IsProviderFailure(Exception ex, CancellationToken cancellationToken) =>
        ex is HttpRequestException
        || (ex is TaskCanceledException && !cancellationToken.IsCancellationRequested);

    private static (string CloudinaryId, string Format, ResourceType ResourceType) Split(string publicId)
    {
        var extension = Path.GetExtension(publicId).ToLowerInvariant();
        var resourceType = GetResourceType(extension);

        // A raw file's Cloudinary id includes the extension and it has no separate format.
        return resourceType == ResourceType.Raw
            ? (publicId, string.Empty, resourceType)
            : (publicId[..^extension.Length], extension.TrimStart('.'), resourceType);
    }

    // Cloudinary files audio and clips under the "video" resource type; PDFs are served as "image".
    // Exported report files other than PDF, MIDI (which Cloudinary cannot transcode), Word lyrics and MusicXML scores
    // are "raw": stored as they are, never transformed.
    // An unsupported extension is a caller bug (callers whitelist first), so it still throws.
    private static ResourceType GetResourceType(string extension) => extension switch
    {
        ".mp3" or ".m4a" or ".wav" or ".webm" or ".ogg" or ".mp4" or ".mov" => ResourceType.Video,
        ".pdf" or ".png" or ".jpg" or ".jpeg" or ".webp" => ResourceType.Image,
        ".csv" or ".xlsx" or ".xml" or ".json" or ".mid" or ".midi" or ".docx" or ".musicxml" or ".mxl" => ResourceType.Raw,
        _ => throw new NotSupportedException($"File extension '{extension}' is not supported for storage.")
    };
}
