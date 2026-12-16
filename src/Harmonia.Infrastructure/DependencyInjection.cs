using System.Text;
using Harmonia.Application.Common.Models;
using Harmonia.Application.Interfaces.IRepositories;
using Harmonia.Application.Interfaces.IServices;
using Harmonia.Application.Services;
using Harmonia.Infrastructure.BackgroundJobs;
using Harmonia.Infrastructure.Data;
using Harmonia.Infrastructure.Data.Interceptors;
using Harmonia.Infrastructure.ExternalServices;
using Harmonia.Infrastructure.Repositories;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;

namespace Harmonia.Infrastructure;

public static class DependencyInjection
{
    public static IServiceCollection AddInfrastructure(this IServiceCollection services, IConfiguration configuration)
    {
        var connectionString = configuration.GetConnectionString("DefaultConnection")
            ?? throw new InvalidOperationException(
                "Missing ConnectionStrings__DefaultConnection. See src/Harmonia.API/.env.example.");

        // Scoped: it reads the caller through ICurrentUserService, which is per request.
        services.AddScoped<AuditableEntityInterceptor>();

        services.AddDbContext<HarmoniaDbContext>((serviceProvider, options) =>
            // Azure SQL drops connections transiently (serverless resume, failover); retry instead of returning 500.
            options.UseSqlServer(connectionString, sql => sql.EnableRetryOnFailure())
                .AddInterceptors(serviceProvider.GetRequiredService<AuditableEntityInterceptor>()));

        services.AddOptions<JwtOptions>()
            .Bind(configuration.GetSection(JwtOptions.SectionName))
            .Validate(
                // HMAC-SHA256 signs with the UTF-8 bytes of Key: 03-security.md requires at least 256 bits.
                o => Encoding.UTF8.GetByteCount(o.Key) >= 32
                    && !string.IsNullOrWhiteSpace(o.Key)
                    && !string.IsNullOrWhiteSpace(o.Issuer)
                    && !string.IsNullOrWhiteSpace(o.Audience)
                    && o.ExpiryMinutes > 0
                    && o.RefreshTokenExpiryDays > 0,
                "Missing or invalid Jwt__* configuration. See src/Harmonia.API/.env.example.")
            .ValidateOnStart();

        services.AddOptions<CloudinaryOptions>()
            .Bind(configuration.GetSection(CloudinaryOptions.SectionName))
            .Validate(
                o => !string.IsNullOrWhiteSpace(o.CloudName)
                    && !string.IsNullOrWhiteSpace(o.ApiKey)
                    && !string.IsNullOrWhiteSpace(o.ApiSecret)
                    && o.SignedUrlExpiryMinutes > 0,
                "Missing or invalid Cloudinary__* configuration. See src/Harmonia.API/.env.example.")
            .ValidateOnStart();

        services.AddOptions<BrevoOptions>()
            .Bind(configuration.GetSection(BrevoOptions.SectionName))
            .Validate(
                o => !string.IsNullOrWhiteSpace(o.ApiKey)
                    && !string.IsNullOrWhiteSpace(o.FromEmail)
                    && !string.IsNullOrWhiteSpace(o.FromName)
                    && Uri.TryCreate(o.AssetBaseUrl, UriKind.Absolute, out var assets) && assets.Scheme == Uri.UriSchemeHttps,
                "Missing or invalid Brevo__* configuration. See src/Harmonia.API/.env.example.")
            .ValidateOnStart();

        // Read by AuthService in Application, bound here because this is where IConfiguration is available.
        services.AddOptions<PasswordResetOptions>()
            .Bind(configuration.GetSection(PasswordResetOptions.SectionName))
            .Validate(
                o => Uri.IsWellFormedUriString(o.WebUrl, UriKind.Absolute)
                    && Uri.IsWellFormedUriString(o.MobileUrl, UriKind.Absolute),
                "Missing or invalid PasswordReset__* configuration. See src/Harmonia.API/.env.example.")
            .ValidateOnStart();

        services.AddOptions<GoogleAuthOptions>()
            .Bind(configuration.GetSection(GoogleAuthOptions.SectionName))
            .Validate(
                o => o.GetClientIds().Length > 0,
                "Missing or invalid Google__* configuration. See src/Harmonia.API/.env.example.")
            .ValidateOnStart();

        services.AddOptions<GeminiOptions>()
            .Bind(configuration.GetSection(GeminiOptions.SectionName))
            .Validate(
                o => !string.IsNullOrWhiteSpace(o.ApiKey) && !string.IsNullOrWhiteSpace(o.Model),
                "Missing or invalid Gemini__* configuration. See src/Harmonia.API/.env.example.")
            .ValidateOnStart();

        // Optional section: the default SoundFont path works when it is absent.
        services.AddOptions<MidiRendererOptions>().Bind(configuration.GetSection(MidiRendererOptions.SectionName));

        services.AddHttpContextAccessor();

        // Plain CRUD: inject IGenericRepository<T> directly, no per-entity repository needed.
        services.AddScoped(typeof(IGenericRepository<>), typeof(GenericRepository<>));
        services.AddScoped<IUserRepository, UserRepository>();
        services.AddScoped<INotificationRepository, NotificationRepository>();
        services.AddScoped<IMemberProfileRepository, MemberProfileRepository>();
        services.AddScoped<IMemberSkillRepository, MemberSkillRepository>();
        services.AddScoped<ISongRepository, SongRepository>();
        services.AddScoped<IMusicMaterialRepository, MusicMaterialRepository>();
        services.AddScoped<IMaterialLearningProgressRepository, MaterialLearningProgressRepository>();
        services.AddScoped<ITimedLyricsRepository, TimedLyricsRepository>();
        services.AddScoped<ILyricsExtractionJobRepository, LyricsExtractionJobRepository>();
        // One instance is both the queue services write to and the hosted worker that reads it.
        services.AddSingleton<LyricsExtractionWorker>();
        services.AddSingleton<ILyricsExtractionQueue>(sp => sp.GetRequiredService<LyricsExtractionWorker>());
        services.AddHostedService(sp => sp.GetRequiredService<LyricsExtractionWorker>());
        services.AddSingleton<ParticipationReminderWorker>();
        services.AddSingleton<IParticipationReminderTrigger>(sp => sp.GetRequiredService<ParticipationReminderWorker>());
        services.AddHostedService(sp => sp.GetRequiredService<ParticipationReminderWorker>());
        services.AddScoped<ISongListItemRepository, SongListItemRepository>();
        services.AddScoped<ISongListRepository, SongListRepository>();
        services.AddScoped<IServiceRosterRepository, ServiceRosterRepository>();
        services.AddHttpClient<ILyricsExtractor, GeminiLyricsExtractor>(client =>
        {
            client.BaseAddress = new Uri("https://generativelanguage.googleapis.com/");
            // Per request: a 20 MB download or upload, or the model reading a multi-page PDF. A thinking model
            // took over 60 s on Azure; stays under the ~230 s App Service request limit.
            client.Timeout = TimeSpan.FromSeconds(180);
        });
        // Downloads a recording up to 100 MB and a notes.json from signed storage URLs.
        services.AddKeyedSingleton<IMemoryCache>(nameof(PracticeAudioScorer), (_, _) =>
            new MemoryCache(new MemoryCacheOptions { SizeLimit = 32 * 1024 * 1024 }));
        services.AddHttpClient<IPracticeAudioScorer, PracticeAudioScorer>(client => client.Timeout = TimeSpan.FromSeconds(60));
        services.AddHttpClient<IScoreTimelineReader, ScoreTimelineReader>(client => client.Timeout = TimeSpan.FromSeconds(15));
        services.AddHttpClient<IPracticeScoreCommenter, GeminiPracticeScoreCommenter>(client =>
        {
            client.BaseAddress = new Uri("https://generativelanguage.googleapis.com/");
            // The member is waiting on the score; past this the score goes back without a comment.
            client.Timeout = TimeSpan.FromSeconds(20);
        });
        services.AddHttpClient<ILiturgicalCalendarClient, LiturgicalCalendarApiClient>(client =>
        {
            client.BaseAddress = new Uri("https://litcal.johnromanodorazio.com/");
            // A full year with readings is a few hundred KB; the priest waits for it once per year.
            client.Timeout = TimeSpan.FromSeconds(30);
        });
        services.AddScoped<ILiturgicalDayRepository, LiturgicalDayRepository>();
        services.AddScoped<ILiturgicalNameTranslationRepository, LiturgicalNameTranslationRepository>();
        services.AddScoped<ILiturgicalEventRepository, LiturgicalEventRepository>();
        services.AddScoped<IRehearsalRepository, RehearsalRepository>();
        services.AddScoped<IRehearsalRecordingRepository, RehearsalRecordingRepository>();
        services.AddScoped<IPracticeAssignmentRepository, PracticeAssignmentRepository>();
        services.AddScoped<IPracticeSubmissionRepository, PracticeSubmissionRepository>();
        services.AddScoped<IDirectorNoteRepository, DirectorNoteRepository>();
        services.AddScoped<IReportExportRepository, ReportExportRepository>();
        services.AddScoped<IAiUsageLogRepository, AiUsageLogRepository>();
        services.AddScoped<IAuditLogRepository, AuditLogRepository>();
        services.AddScoped<IEventParticipationRepository, EventParticipationRepository>();
        services.AddScoped<IMemberRegistrationRepository, MemberRegistrationRepository>();
        services.AddScoped<IDirectorNominationRepository, DirectorNominationRepository>();
        services.AddScoped<IChoirJoinRequestRepository, ChoirJoinRequestRepository>();

        services.AddScoped<IJwtTokenService, JwtTokenService>();
        services.AddScoped<IPasswordHasherService, PasswordHasherService>();
        services.AddScoped<ICurrentUserService, CurrentUserService>();
        services.AddSingleton<IFileStorageService, CloudinaryFileStorageService>();
        services.AddSingleton<IReportFileWriter, ReportFileWriter>();
        // Singleton so the SoundFont is loaded once.
        services.AddSingleton<IMidiRenderer, MidiRenderer>();
        services.AddSingleton<IScoreConverter, MusicXmlScoreConverter>();
        services.AddSingleton<IAudioDurationReader, AudioDurationReader>();
        services.AddSingleton<IEmailSender, BrevoEmailSender>();
        services.AddSingleton<IGoogleTokenValidator, GoogleTokenValidator>();
        services.AddScoped<DataSeeder>();

        return services;
    }

    /// <summary>Inserts the four roles and the first Admin when missing. Never updates or deletes.</summary>
    public static async Task SeedDataAsync(this IServiceProvider serviceProvider, CancellationToken cancellationToken = default)
    {
        await using var scope = serviceProvider.CreateAsyncScope();
        try
        {
            await scope.ServiceProvider.GetRequiredService<DataSeeder>().SeedAsync(cancellationToken);
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            // Best effort: a database that is briefly unreachable (e.g. Azure SQL resuming) must not
            // stop the app from starting; deployed databases already hold the seed anyway.
            scope.ServiceProvider.GetRequiredService<ILogger<DataSeeder>>()
                .LogError(ex, "Data seeding failed; the app keeps starting without it.");
        }
    }
}
