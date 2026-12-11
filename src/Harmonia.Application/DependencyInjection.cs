using FluentValidation;
using Harmonia.Application.Interfaces.IServices;
using Harmonia.Application.Services;
using Microsoft.Extensions.DependencyInjection;

namespace Harmonia.Application;

public static class DependencyInjection
{
    public static IServiceCollection AddApplication(this IServiceCollection services)
    {
        services.AddValidatorsFromAssembly(typeof(DependencyInjection).Assembly);
        services.AddAutoMapper(cfg => { }, typeof(DependencyInjection).Assembly);

        services.AddScoped<IAuthService, AuthService>();
        services.AddScoped<INotificationService, NotificationService>();
        services.AddScoped<IUserService, UserService>();
        services.AddScoped<IMemberProfileService, MemberProfileService>();
        services.AddScoped<IMemberSkillService, MemberSkillService>();
        services.AddScoped<ISongService, SongService>();
        services.AddScoped<IMusicMaterialService, MusicMaterialService>();
        services.AddScoped<ILyricsExtractionService, LyricsExtractionService>();
        services.AddScoped<ILookupService, LookupService>();
        services.AddScoped<ISongPersonnelRequirementService, SongPersonnelRequirementService>();
        services.AddScoped<IEventPersonnelRequirementService, EventPersonnelRequirementService>();
        services.AddScoped<ISongSuggestionService, SongSuggestionService>();
        services.AddScoped<IRosterService, RosterService>();
        services.AddScoped<ILiturgicalDayService, LiturgicalDayService>();
        services.AddScoped<ILiturgicalNameTranslationService, LiturgicalNameTranslationService>();
        services.AddScoped<IUpcomingScheduleService, UpcomingScheduleService>();
        services.AddScoped<ILiturgicalEventService, LiturgicalEventService>();
        services.AddScoped<IPracticeAssignmentService, PracticeAssignmentService>();
        services.AddScoped<IPracticeSubmissionService, PracticeSubmissionService>();
        services.AddScoped<IPracticeScoreCommentService, PracticeScoreCommentService>();
        services.AddScoped<IRehearsalAttendanceService, RehearsalAttendanceService>();
        services.AddScoped<IRehearsalSongService, RehearsalSongService>();
        services.AddScoped<IRehearsalRecordingService, RehearsalRecordingService>();
        services.AddScoped<IEventPreparationService, EventPreparationService>();
        services.AddScoped<IDirectorNoteService, DirectorNoteService>();
        services.AddScoped<ISongListService, SongListService>();
        services.AddScoped<IReportService, ReportService>();
        services.AddScoped<IReportExportService, ReportExportService>();
        services.AddScoped<IAuditLogService, AuditLogService>();
        services.AddScoped<ISystemSettingService, SystemSettingService>();
        services.AddScoped<IRehearsalService, RehearsalService>();
        services.AddScoped<IEventParticipationService, EventParticipationService>();
        services.AddScoped<IChoirService, ChoirService>();
        services.AddScoped<IChoirScopeService, ChoirScopeService>();
        services.AddScoped<IChoirJoinRequestService, ChoirJoinRequestService>();
        services.AddScoped<IMassScheduleService, MassScheduleService>();
        services.AddScoped<IMemberRegistrationService, MemberRegistrationService>();
        services.AddScoped<IDirectorNominationService, DirectorNominationService>();
        services.AddScoped<IDirectorTrainingService, DirectorTrainingService>();

        return services;
    }
}
