-- Harmonia — bước 1/2, chuẩn bị database và bảng trên SQL Server hoặc Azure SQL.
-- Script dùng database của kết nối hiện tại. Kiểm tra bằng SELECT DB_NAME().
-- Tên database phải chứa HarmoniaDb_Demo, không phân biệt hoa thường.
-- Chỉ chỉnh @DemoDatabase khi muốn tạo database mới từ master.

-- - Chưa có database: kết nối master, chỉ chạy khối đầu đến GO đầu tiên để tạo
--   database. Chờ database sẵn sàng rồi mở kết nối mới trực tiếp tới database đó.
-- - Đã có database: kết nối trực tiếp tới database demo và chạy toàn bộ file bằng
--   công cụ hỗ trợ GO. Các migration đã có sẽ được bỏ qua.
-- - Khởi động API một lần trên cùng database để DataSeeder tạo danh mục và Admin.
--   Sau đó chọn chạy demo-data-christmas.sql hoặc demo-data-easter.sql trên kết nối tới database demo.
DECLARE @DemoDatabase sysname = N'HarmoniaDb_Demo';

IF DB_NAME() = N'master' AND CHARINDEX(N'harmoniadb_demo', LOWER(@DemoDatabase)) > 0
BEGIN
    IF DB_ID(@DemoDatabase) IS NULL
    BEGIN
        DECLARE @CreateDatabase nvarchar(300) = N'CREATE DATABASE ' + QUOTENAME(@DemoDatabase);
        EXEC(@CreateDatabase);
    END;
    PRINT N'Open a new connection to ' + @DemoDatabase + N' and run demo-schema.sql there.';
    SET NOEXEC ON;
END
ELSE IF CHARINDEX(N'harmoniadb_demo', LOWER(DB_NAME())) = 0
BEGIN
    RAISERROR('Connect to a database whose name contains HarmoniaDb_Demo before creating tables.', 16, 1);
    SET NOEXEC ON;
END;
GO

-- ---------- SCHEMA (dotnet ef migrations script --idempotent), migration mới nhất: 20261213155208_AddChoirMembershipHistory ----------
IF OBJECT_ID(N'[__EFMigrationsHistory]') IS NULL
BEGIN
    CREATE TABLE [__EFMigrationsHistory] (
        [MigrationId] nvarchar(150) NOT NULL,
        [ProductVersion] nvarchar(32) NOT NULL,
        CONSTRAINT [PK___EFMigrationsHistory] PRIMARY KEY ([MigrationId])
    );
END;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [CeremonyTypes] (
        [Id] uniqueidentifier NOT NULL,
        [Name] nvarchar(100) NOT NULL,
        [Description] nvarchar(300) NULL,
        [IsActive] bit NOT NULL,
        CONSTRAINT [PK_CeremonyTypes] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [EventCategories] (
        [Id] uniqueidentifier NOT NULL,
        [Name] nvarchar(100) NOT NULL,
        [Description] nvarchar(300) NULL,
        [IsActive] bit NOT NULL,
        CONSTRAINT [PK_EventCategories] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [LiturgicalSeasons] (
        [Id] uniqueidentifier NOT NULL,
        [Name] nvarchar(100) NOT NULL,
        [StartDate] date NOT NULL,
        [EndDate] date NOT NULL,
        [ColorHex] nvarchar(7) NULL,
        [IsActive] bit NOT NULL,
        CONSTRAINT [PK_LiturgicalSeasons] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [LiturgicalSlots] (
        [Id] uniqueidentifier NOT NULL,
        [Name] nvarchar(100) NOT NULL,
        [DefaultOrder] int NOT NULL,
        [IsActive] bit NOT NULL,
        CONSTRAINT [PK_LiturgicalSlots] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [MassTypes] (
        [Id] uniqueidentifier NOT NULL,
        [Name] nvarchar(100) NOT NULL,
        [Description] nvarchar(300) NULL,
        [IsActive] bit NOT NULL,
        CONSTRAINT [PK_MassTypes] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [Notifications] (
        [Id] uniqueidentifier NOT NULL,
        [Type] int NOT NULL,
        [Title] nvarchar(200) NOT NULL,
        [Content] nvarchar(1000) NOT NULL,
        [ReferenceType] nvarchar(50) NULL,
        [ReferenceId] uniqueidentifier NULL,
        [CreatedAt] datetime2 NOT NULL,
        CONSTRAINT [PK_Notifications] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [Roles] (
        [Id] uniqueidentifier NOT NULL,
        [Name] nvarchar(50) NOT NULL,
        [Description] nvarchar(300) NULL,
        CONSTRAINT [PK_Roles] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [SkillCategories] (
        [Id] uniqueidentifier NOT NULL,
        [Name] nvarchar(50) NOT NULL,
        [Description] nvarchar(300) NULL,
        [IsActive] bit NOT NULL,
        CONSTRAINT [PK_SkillCategories] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [Songs] (
        [Id] uniqueidentifier NOT NULL,
        [Title] nvarchar(200) NOT NULL,
        [Composer] nvarchar(150) NULL,
        [Lyricist] nvarchar(150) NULL,
        [MusicalKey] nvarchar(10) NULL,
        [Tempo] nvarchar(50) NULL,
        [Notes] nvarchar(1000) NULL,
        [IsActive] bit NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_Songs] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [SongThemes] (
        [Id] uniqueidentifier NOT NULL,
        [Name] nvarchar(100) NOT NULL,
        [Description] nvarchar(300) NULL,
        [IsActive] bit NOT NULL,
        CONSTRAINT [PK_SongThemes] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [SystemSettings] (
        [Id] uniqueidentifier NOT NULL,
        [Key] nvarchar(100) NOT NULL,
        [Value] nvarchar(1000) NOT NULL,
        [DataType] int NOT NULL,
        [Description] nvarchar(300) NULL,
        CONSTRAINT [PK_SystemSettings] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [WorshipLocations] (
        [Id] uniqueidentifier NOT NULL,
        [Name] nvarchar(100) NOT NULL,
        [Address] nvarchar(300) NULL,
        [IsActive] bit NOT NULL,
        CONSTRAINT [PK_WorshipLocations] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [LiturgicalWeeks] (
        [Id] uniqueidentifier NOT NULL,
        [WeekStartDate] date NOT NULL,
        [WeekEndDate] date NOT NULL,
        [LiturgicalSeasonId] uniqueidentifier NULL,
        [Status] int NOT NULL,
        [PublishedAt] datetime2 NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_LiturgicalWeeks] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_LiturgicalWeeks_LiturgicalSeasons_LiturgicalSeasonId] FOREIGN KEY ([LiturgicalSeasonId]) REFERENCES [LiturgicalSeasons] ([Id]) ON DELETE SET NULL
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [Users] (
        [Id] uniqueidentifier NOT NULL,
        [Email] nvarchar(256) NOT NULL,
        [PasswordHash] nvarchar(500) NOT NULL,
        [RoleId] uniqueidentifier NOT NULL,
        [IsActive] bit NOT NULL,
        [LastLoginAt] datetime2 NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_Users] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Users_Roles_RoleId] FOREIGN KEY ([RoleId]) REFERENCES [Roles] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [Skills] (
        [Id] uniqueidentifier NOT NULL,
        [CategoryId] uniqueidentifier NOT NULL,
        [Name] nvarchar(50) NOT NULL,
        [Description] nvarchar(300) NULL,
        [IsActive] bit NOT NULL,
        CONSTRAINT [PK_Skills] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Skills_SkillCategories_CategoryId] FOREIGN KEY ([CategoryId]) REFERENCES [SkillCategories] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [SongClassifications] (
        [Id] uniqueidentifier NOT NULL,
        [SongId] uniqueidentifier NOT NULL,
        [TargetType] int NOT NULL,
        [TargetId] uniqueidentifier NOT NULL,
        CONSTRAINT [PK_SongClassifications] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_SongClassifications_Songs_SongId] FOREIGN KEY ([SongId]) REFERENCES [Songs] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [LiturgicalEvents] (
        [Id] uniqueidentifier NOT NULL,
        [WeekId] uniqueidentifier NOT NULL,
        [EventDate] date NOT NULL,
        [Time] time NOT NULL,
        [MassTypeId] uniqueidentifier NULL,
        [CeremonyTypeId] uniqueidentifier NULL,
        [CategoryId] uniqueidentifier NULL,
        [LocationId] uniqueidentifier NOT NULL,
        [Title] nvarchar(200) NULL,
        [SpecialRequirements] nvarchar(1000) NULL,
        [Status] int NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_LiturgicalEvents] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_LiturgicalEvents_CeremonyTypes_CeremonyTypeId] FOREIGN KEY ([CeremonyTypeId]) REFERENCES [CeremonyTypes] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_LiturgicalEvents_EventCategories_CategoryId] FOREIGN KEY ([CategoryId]) REFERENCES [EventCategories] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_LiturgicalEvents_LiturgicalWeeks_WeekId] FOREIGN KEY ([WeekId]) REFERENCES [LiturgicalWeeks] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_LiturgicalEvents_MassTypes_MassTypeId] FOREIGN KEY ([MassTypeId]) REFERENCES [MassTypes] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_LiturgicalEvents_WorshipLocations_LocationId] FOREIGN KEY ([LocationId]) REFERENCES [WorshipLocations] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [AuditLogs] (
        [Id] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NULL,
        [Action] nvarchar(100) NOT NULL,
        [EntityType] nvarchar(100) NOT NULL,
        [EntityId] uniqueidentifier NULL,
        [OldValue] nvarchar(max) NULL,
        [NewValue] nvarchar(max) NULL,
        [IpAddress] nvarchar(45) NULL,
        [CreatedAt] datetime2 NOT NULL,
        CONSTRAINT [PK_AuditLogs] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_AuditLogs_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE SET NULL
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [MemberProfiles] (
        [Id] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [FullName] nvarchar(100) NOT NULL,
        [Phone] nvarchar(20) NULL,
        [DateOfBirth] date NULL,
        [JoinedDate] date NOT NULL,
        [Status] int NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_MemberProfiles] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_MemberProfiles_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [NotificationRecipients] (
        [Id] uniqueidentifier NOT NULL,
        [NotificationId] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [IsRead] bit NOT NULL,
        [ReadAt] datetime2 NULL,
        CONSTRAINT [PK_NotificationRecipients] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_NotificationRecipients_Notifications_NotificationId] FOREIGN KEY ([NotificationId]) REFERENCES [Notifications] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_NotificationRecipients_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [RefreshTokens] (
        [Id] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [TokenHash] nvarchar(500) NOT NULL,
        [ExpiresAt] datetime2 NOT NULL,
        [RevokedAt] datetime2 NULL,
        [DeviceId] nvarchar(100) NULL,
        [Platform] int NULL,
        CONSTRAINT [PK_RefreshTokens] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_RefreshTokens_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [ReportExports] (
        [Id] uniqueidentifier NOT NULL,
        [ReportType] int NOT NULL,
        [Parameters] nvarchar(1000) NOT NULL,
        [FileUrl] nvarchar(500) NOT NULL,
        [ExportedBy] uniqueidentifier NOT NULL,
        [ExportedAt] datetime2 NOT NULL,
        CONSTRAINT [PK_ReportExports] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ReportExports_Users_ExportedBy] FOREIGN KEY ([ExportedBy]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [MusicMaterials] (
        [Id] uniqueidentifier NOT NULL,
        [SongId] uniqueidentifier NOT NULL,
        [MaterialType] int NOT NULL,
        [Title] nvarchar(200) NOT NULL,
        [FileUrl] nvarchar(500) NOT NULL,
        [FileName] nvarchar(200) NOT NULL,
        [FileSizeBytes] bigint NULL,
        [TargetSkillId] uniqueidentifier NULL,
        [IsActive] bit NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_MusicMaterials] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_MusicMaterials_Skills_TargetSkillId] FOREIGN KEY ([TargetSkillId]) REFERENCES [Skills] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_MusicMaterials_Songs_SongId] FOREIGN KEY ([SongId]) REFERENCES [Songs] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [SongInstrumentRequirements] (
        [Id] uniqueidentifier NOT NULL,
        [SongId] uniqueidentifier NOT NULL,
        [SkillId] uniqueidentifier NOT NULL,
        [IsMandatory] bit NOT NULL,
        CONSTRAINT [PK_SongInstrumentRequirements] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_SongInstrumentRequirements_Skills_SkillId] FOREIGN KEY ([SkillId]) REFERENCES [Skills] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_SongInstrumentRequirements_Songs_SongId] FOREIGN KEY ([SongId]) REFERENCES [Songs] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [SongVocalRequirements] (
        [Id] uniqueidentifier NOT NULL,
        [SongId] uniqueidentifier NOT NULL,
        [SkillId] uniqueidentifier NOT NULL,
        [IsMandatory] bit NOT NULL,
        CONSTRAINT [PK_SongVocalRequirements] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_SongVocalRequirements_Skills_SkillId] FOREIGN KEY ([SkillId]) REFERENCES [Skills] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_SongVocalRequirements_Songs_SongId] FOREIGN KEY ([SongId]) REFERENCES [Songs] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [DirectorNotes] (
        [Id] uniqueidentifier NOT NULL,
        [WeekId] uniqueidentifier NULL,
        [EventId] uniqueidentifier NULL,
        [FromUserId] uniqueidentifier NOT NULL,
        [ToUserId] uniqueidentifier NOT NULL,
        [Content] nvarchar(2000) NOT NULL,
        [SentAt] datetime2 NOT NULL,
        CONSTRAINT [PK_DirectorNotes] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_DirectorNotes_LiturgicalEvents_EventId] FOREIGN KEY ([EventId]) REFERENCES [LiturgicalEvents] ([Id]) ON DELETE SET NULL,
        CONSTRAINT [FK_DirectorNotes_LiturgicalWeeks_WeekId] FOREIGN KEY ([WeekId]) REFERENCES [LiturgicalWeeks] ([Id]),
        CONSTRAINT [FK_DirectorNotes_Users_FromUserId] FOREIGN KEY ([FromUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_DirectorNotes_Users_ToUserId] FOREIGN KEY ([ToUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [Rehearsals] (
        [Id] uniqueidentifier NOT NULL,
        [EventId] uniqueidentifier NULL,
        [LocationId] uniqueidentifier NULL,
        [StartTime] datetime2 NOT NULL,
        [EndTime] datetime2 NOT NULL,
        [Note] nvarchar(500) NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_Rehearsals] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Rehearsals_LiturgicalEvents_EventId] FOREIGN KEY ([EventId]) REFERENCES [LiturgicalEvents] ([Id]) ON DELETE SET NULL,
        CONSTRAINT [FK_Rehearsals_WorshipLocations_LocationId] FOREIGN KEY ([LocationId]) REFERENCES [WorshipLocations] ([Id]) ON DELETE SET NULL
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [ServiceRosters] (
        [Id] uniqueidentifier NOT NULL,
        [EventId] uniqueidentifier NOT NULL,
        [Status] int NOT NULL,
        [GeneratedAt] datetime2 NULL,
        [GeneratedBy] uniqueidentifier NULL,
        [FinalizedAt] datetime2 NULL,
        [FinalizedBy] uniqueidentifier NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_ServiceRosters] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ServiceRosters_LiturgicalEvents_EventId] FOREIGN KEY ([EventId]) REFERENCES [LiturgicalEvents] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_ServiceRosters_Users_FinalizedBy] FOREIGN KEY ([FinalizedBy]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ServiceRosters_Users_GeneratedBy] FOREIGN KEY ([GeneratedBy]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [SongLists] (
        [Id] uniqueidentifier NOT NULL,
        [EventId] uniqueidentifier NOT NULL,
        [Version] int NOT NULL,
        [Status] int NOT NULL,
        [ProposedBy] uniqueidentifier NOT NULL,
        [PreviousVersionId] uniqueidentifier NULL,
        [SubmittedAt] datetime2 NULL,
        [DecidedAt] datetime2 NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_SongLists] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_SongLists_LiturgicalEvents_EventId] FOREIGN KEY ([EventId]) REFERENCES [LiturgicalEvents] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_SongLists_SongLists_PreviousVersionId] FOREIGN KEY ([PreviousVersionId]) REFERENCES [SongLists] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_SongLists_Users_ProposedBy] FOREIGN KEY ([ProposedBy]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [EventParticipations] (
        [Id] uniqueidentifier NOT NULL,
        [EventId] uniqueidentifier NOT NULL,
        [MemberId] uniqueidentifier NOT NULL,
        [Status] int NOT NULL,
        [RequestedAt] datetime2 NOT NULL,
        [RespondedAt] datetime2 NULL,
        [Note] nvarchar(300) NULL,
        CONSTRAINT [PK_EventParticipations] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_EventParticipations_LiturgicalEvents_EventId] FOREIGN KEY ([EventId]) REFERENCES [LiturgicalEvents] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_EventParticipations_MemberProfiles_MemberId] FOREIGN KEY ([MemberId]) REFERENCES [MemberProfiles] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [MemberSkills] (
        [Id] uniqueidentifier NOT NULL,
        [MemberId] uniqueidentifier NOT NULL,
        [SkillId] uniqueidentifier NOT NULL,
        [Level] int NULL,
        [Status] int NOT NULL,
        [DeclaredAt] datetime2 NOT NULL,
        [ApprovedBy] uniqueidentifier NULL,
        [ApprovedAt] datetime2 NULL,
        [RejectReason] nvarchar(500) NULL,
        CONSTRAINT [PK_MemberSkills] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_MemberSkills_MemberProfiles_MemberId] FOREIGN KEY ([MemberId]) REFERENCES [MemberProfiles] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_MemberSkills_Skills_SkillId] FOREIGN KEY ([SkillId]) REFERENCES [Skills] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_MemberSkills_Users_ApprovedBy] FOREIGN KEY ([ApprovedBy]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [MaterialLearningProgresses] (
        [Id] uniqueidentifier NOT NULL,
        [MemberId] uniqueidentifier NOT NULL,
        [MaterialId] uniqueidentifier NOT NULL,
        [Status] int NOT NULL,
        [UpdatedAt] datetime2 NOT NULL,
        CONSTRAINT [PK_MaterialLearningProgresses] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_MaterialLearningProgresses_MemberProfiles_MemberId] FOREIGN KEY ([MemberId]) REFERENCES [MemberProfiles] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_MaterialLearningProgresses_MusicMaterials_MaterialId] FOREIGN KEY ([MaterialId]) REFERENCES [MusicMaterials] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [PracticeAssignments] (
        [Id] uniqueidentifier NOT NULL,
        [EventId] uniqueidentifier NULL,
        [SongId] uniqueidentifier NULL,
        [MaterialId] uniqueidentifier NULL,
        [Title] nvarchar(200) NOT NULL,
        [Instruction] nvarchar(1000) NULL,
        [Scope] int NOT NULL,
        [DueDate] datetime2 NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_PracticeAssignments] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_PracticeAssignments_LiturgicalEvents_EventId] FOREIGN KEY ([EventId]) REFERENCES [LiturgicalEvents] ([Id]) ON DELETE SET NULL,
        CONSTRAINT [FK_PracticeAssignments_MusicMaterials_MaterialId] FOREIGN KEY ([MaterialId]) REFERENCES [MusicMaterials] ([Id]) ON DELETE SET NULL,
        CONSTRAINT [FK_PracticeAssignments_Songs_SongId] FOREIGN KEY ([SongId]) REFERENCES [Songs] ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [RehearsalAttendances] (
        [Id] uniqueidentifier NOT NULL,
        [RehearsalId] uniqueidentifier NOT NULL,
        [MemberId] uniqueidentifier NOT NULL,
        [Status] int NOT NULL,
        [CheckedBy] uniqueidentifier NOT NULL,
        [CheckedAt] datetime2 NOT NULL,
        CONSTRAINT [PK_RehearsalAttendances] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_RehearsalAttendances_MemberProfiles_MemberId] FOREIGN KEY ([MemberId]) REFERENCES [MemberProfiles] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_RehearsalAttendances_Rehearsals_RehearsalId] FOREIGN KEY ([RehearsalId]) REFERENCES [Rehearsals] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_RehearsalAttendances_Users_CheckedBy] FOREIGN KEY ([CheckedBy]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [RosterShortages] (
        [Id] uniqueidentifier NOT NULL,
        [RosterId] uniqueidentifier NOT NULL,
        [SkillId] uniqueidentifier NOT NULL,
        [RequiredCount] int NOT NULL,
        [AvailableCount] int NOT NULL,
        [DetectedAt] datetime2 NOT NULL,
        CONSTRAINT [PK_RosterShortages] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_RosterShortages_ServiceRosters_RosterId] FOREIGN KEY ([RosterId]) REFERENCES [ServiceRosters] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_RosterShortages_Skills_SkillId] FOREIGN KEY ([SkillId]) REFERENCES [Skills] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [SongListItems] (
        [Id] uniqueidentifier NOT NULL,
        [SongListId] uniqueidentifier NOT NULL,
        [SongId] uniqueidentifier NOT NULL,
        [SlotId] uniqueidentifier NOT NULL,
        [DisplayOrder] int NOT NULL,
        [Note] nvarchar(500) NULL,
        CONSTRAINT [PK_SongListItems] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_SongListItems_LiturgicalSlots_SlotId] FOREIGN KEY ([SlotId]) REFERENCES [LiturgicalSlots] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_SongListItems_SongLists_SongListId] FOREIGN KEY ([SongListId]) REFERENCES [SongLists] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_SongListItems_Songs_SongId] FOREIGN KEY ([SongId]) REFERENCES [Songs] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [SongListReviews] (
        [Id] uniqueidentifier NOT NULL,
        [SongListId] uniqueidentifier NOT NULL,
        [ReviewerId] uniqueidentifier NOT NULL,
        [Decision] int NOT NULL,
        [Notes] nvarchar(1000) NULL,
        [ReviewedAt] datetime2 NOT NULL,
        CONSTRAINT [PK_SongListReviews] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_SongListReviews_SongLists_SongListId] FOREIGN KEY ([SongListId]) REFERENCES [SongLists] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_SongListReviews_Users_ReviewerId] FOREIGN KEY ([ReviewerId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [PracticeAssignmentTargets] (
        [Id] uniqueidentifier NOT NULL,
        [PracticeAssignmentId] uniqueidentifier NOT NULL,
        [TargetType] int NOT NULL,
        [MemberId] uniqueidentifier NULL,
        [SkillId] uniqueidentifier NULL,
        CONSTRAINT [PK_PracticeAssignmentTargets] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_PracticeAssignmentTargets_MemberProfiles_MemberId] FOREIGN KEY ([MemberId]) REFERENCES [MemberProfiles] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_PracticeAssignmentTargets_PracticeAssignments_PracticeAssignmentId] FOREIGN KEY ([PracticeAssignmentId]) REFERENCES [PracticeAssignments] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_PracticeAssignmentTargets_Skills_SkillId] FOREIGN KEY ([SkillId]) REFERENCES [Skills] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [PracticeSubmissions] (
        [Id] uniqueidentifier NOT NULL,
        [PracticeAssignmentId] uniqueidentifier NOT NULL,
        [MemberId] uniqueidentifier NOT NULL,
        [AudioUrl] nvarchar(500) NOT NULL,
        [DurationSeconds] int NULL,
        [AttemptNo] int NOT NULL,
        [SubmittedAt] datetime2 NOT NULL,
        [Status] int NOT NULL,
        CONSTRAINT [PK_PracticeSubmissions] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_PracticeSubmissions_MemberProfiles_MemberId] FOREIGN KEY ([MemberId]) REFERENCES [MemberProfiles] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_PracticeSubmissions_PracticeAssignments_PracticeAssignmentId] FOREIGN KEY ([PracticeAssignmentId]) REFERENCES [PracticeAssignments] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [RosterAssignments] (
        [Id] uniqueidentifier NOT NULL,
        [RosterId] uniqueidentifier NOT NULL,
        [MemberId] uniqueidentifier NOT NULL,
        [SkillId] uniqueidentifier NOT NULL,
        [SongListItemId] uniqueidentifier NULL,
        [Source] int NOT NULL,
        [NotifiedAt] datetime2 NULL,
        CONSTRAINT [PK_RosterAssignments] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_RosterAssignments_MemberProfiles_MemberId] FOREIGN KEY ([MemberId]) REFERENCES [MemberProfiles] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_RosterAssignments_ServiceRosters_RosterId] FOREIGN KEY ([RosterId]) REFERENCES [ServiceRosters] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_RosterAssignments_Skills_SkillId] FOREIGN KEY ([SkillId]) REFERENCES [Skills] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_RosterAssignments_SongListItems_SongListItemId] FOREIGN KEY ([SongListItemId]) REFERENCES [SongListItems] ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [SongPersonnelRequirements] (
        [Id] uniqueidentifier NOT NULL,
        [SongListItemId] uniqueidentifier NOT NULL,
        [SkillId] uniqueidentifier NOT NULL,
        [RequiredCount] int NOT NULL,
        CONSTRAINT [PK_SongPersonnelRequirements] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_SongPersonnelRequirements_Skills_SkillId] FOREIGN KEY ([SkillId]) REFERENCES [Skills] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_SongPersonnelRequirements_SongListItems_SongListItemId] FOREIGN KEY ([SongListItemId]) REFERENCES [SongListItems] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE TABLE [PracticeFeedbacks] (
        [Id] uniqueidentifier NOT NULL,
        [SubmissionId] uniqueidentifier NOT NULL,
        [ReviewerId] uniqueidentifier NOT NULL,
        [Result] int NOT NULL,
        [Comment] nvarchar(1000) NULL,
        [ReviewedAt] datetime2 NOT NULL,
        CONSTRAINT [PK_PracticeFeedbacks] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_PracticeFeedbacks_PracticeSubmissions_SubmissionId] FOREIGN KEY ([SubmissionId]) REFERENCES [PracticeSubmissions] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_PracticeFeedbacks_Users_ReviewerId] FOREIGN KEY ([ReviewerId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_AuditLogs_CreatedAt] ON [AuditLogs] ([CreatedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_AuditLogs_EntityType_EntityId] ON [AuditLogs] ([EntityType], [EntityId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_AuditLogs_UserId] ON [AuditLogs] ([UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_CeremonyTypes_Name] ON [CeremonyTypes] ([Name]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_DirectorNotes_EventId] ON [DirectorNotes] ([EventId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_DirectorNotes_FromUserId] ON [DirectorNotes] ([FromUserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_DirectorNotes_ToUserId] ON [DirectorNotes] ([ToUserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_DirectorNotes_WeekId] ON [DirectorNotes] ([WeekId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_EventCategories_Name] ON [EventCategories] ([Name]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_EventParticipations_EventId_MemberId] ON [EventParticipations] ([EventId], [MemberId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_EventParticipations_MemberId] ON [EventParticipations] ([MemberId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_LiturgicalEvents_CategoryId] ON [LiturgicalEvents] ([CategoryId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_LiturgicalEvents_CeremonyTypeId] ON [LiturgicalEvents] ([CeremonyTypeId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_LiturgicalEvents_EventDate_Time_LocationId] ON [LiturgicalEvents] ([EventDate], [Time], [LocationId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_LiturgicalEvents_LocationId] ON [LiturgicalEvents] ([LocationId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_LiturgicalEvents_MassTypeId] ON [LiturgicalEvents] ([MassTypeId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_LiturgicalEvents_WeekId] ON [LiturgicalEvents] ([WeekId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_LiturgicalSlots_Name] ON [LiturgicalSlots] ([Name]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_LiturgicalWeeks_LiturgicalSeasonId] ON [LiturgicalWeeks] ([LiturgicalSeasonId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_LiturgicalWeeks_WeekStartDate] ON [LiturgicalWeeks] ([WeekStartDate]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_MassTypes_Name] ON [MassTypes] ([Name]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_MaterialLearningProgresses_MaterialId] ON [MaterialLearningProgresses] ([MaterialId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_MaterialLearningProgresses_MemberId_MaterialId] ON [MaterialLearningProgresses] ([MemberId], [MaterialId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_MemberProfiles_UserId] ON [MemberProfiles] ([UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_MemberSkills_ApprovedBy] ON [MemberSkills] ([ApprovedBy]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_MemberSkills_MemberId_SkillId] ON [MemberSkills] ([MemberId], [SkillId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_MemberSkills_SkillId] ON [MemberSkills] ([SkillId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_MusicMaterials_SongId] ON [MusicMaterials] ([SongId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_MusicMaterials_TargetSkillId] ON [MusicMaterials] ([TargetSkillId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_NotificationRecipients_NotificationId_UserId] ON [NotificationRecipients] ([NotificationId], [UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_NotificationRecipients_UserId_IsRead] ON [NotificationRecipients] ([UserId], [IsRead]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Notifications_ReferenceType_ReferenceId] ON [Notifications] ([ReferenceType], [ReferenceId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_PracticeAssignments_EventId] ON [PracticeAssignments] ([EventId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_PracticeAssignments_MaterialId] ON [PracticeAssignments] ([MaterialId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_PracticeAssignments_SongId] ON [PracticeAssignments] ([SongId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_PracticeAssignmentTargets_MemberId] ON [PracticeAssignmentTargets] ([MemberId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_PracticeAssignmentTargets_PracticeAssignmentId] ON [PracticeAssignmentTargets] ([PracticeAssignmentId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_PracticeAssignmentTargets_SkillId] ON [PracticeAssignmentTargets] ([SkillId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_PracticeFeedbacks_ReviewerId] ON [PracticeFeedbacks] ([ReviewerId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_PracticeFeedbacks_SubmissionId] ON [PracticeFeedbacks] ([SubmissionId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_PracticeSubmissions_MemberId] ON [PracticeSubmissions] ([MemberId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_PracticeSubmissions_PracticeAssignmentId_MemberId_AttemptNo] ON [PracticeSubmissions] ([PracticeAssignmentId], [MemberId], [AttemptNo]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_RefreshTokens_TokenHash] ON [RefreshTokens] ([TokenHash]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_RefreshTokens_UserId] ON [RefreshTokens] ([UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_RehearsalAttendances_CheckedBy] ON [RehearsalAttendances] ([CheckedBy]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_RehearsalAttendances_MemberId] ON [RehearsalAttendances] ([MemberId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_RehearsalAttendances_RehearsalId_MemberId] ON [RehearsalAttendances] ([RehearsalId], [MemberId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Rehearsals_EventId] ON [Rehearsals] ([EventId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Rehearsals_LocationId] ON [Rehearsals] ([LocationId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_ReportExports_ExportedBy] ON [ReportExports] ([ExportedBy]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_Roles_Name] ON [Roles] ([Name]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_RosterAssignments_MemberId] ON [RosterAssignments] ([MemberId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_RosterAssignments_RosterId] ON [RosterAssignments] ([RosterId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_RosterAssignments_SkillId] ON [RosterAssignments] ([SkillId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_RosterAssignments_SongListItemId] ON [RosterAssignments] ([SongListItemId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_RosterShortages_RosterId] ON [RosterShortages] ([RosterId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_RosterShortages_SkillId] ON [RosterShortages] ([SkillId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_ServiceRosters_EventId] ON [ServiceRosters] ([EventId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_ServiceRosters_FinalizedBy] ON [ServiceRosters] ([FinalizedBy]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_ServiceRosters_GeneratedBy] ON [ServiceRosters] ([GeneratedBy]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_SkillCategories_Name] ON [SkillCategories] ([Name]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_Skills_CategoryId_Name] ON [Skills] ([CategoryId], [Name]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_SongClassifications_SongId_TargetType_TargetId] ON [SongClassifications] ([SongId], [TargetType], [TargetId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_SongClassifications_TargetType_TargetId] ON [SongClassifications] ([TargetType], [TargetId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_SongInstrumentRequirements_SkillId] ON [SongInstrumentRequirements] ([SkillId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_SongInstrumentRequirements_SongId_SkillId] ON [SongInstrumentRequirements] ([SongId], [SkillId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_SongListItems_SlotId] ON [SongListItems] ([SlotId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_SongListItems_SongId] ON [SongListItems] ([SongId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_SongListItems_SongListId] ON [SongListItems] ([SongListId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_SongListReviews_ReviewerId] ON [SongListReviews] ([ReviewerId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_SongListReviews_SongListId] ON [SongListReviews] ([SongListId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_SongLists_EventId_Version] ON [SongLists] ([EventId], [Version]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_SongLists_PreviousVersionId] ON [SongLists] ([PreviousVersionId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_SongLists_ProposedBy] ON [SongLists] ([ProposedBy]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_SongPersonnelRequirements_SkillId] ON [SongPersonnelRequirements] ([SkillId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_SongPersonnelRequirements_SongListItemId_SkillId] ON [SongPersonnelRequirements] ([SongListItemId], [SkillId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Songs_Title] ON [Songs] ([Title]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_SongThemes_Name] ON [SongThemes] ([Name]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_SongVocalRequirements_SkillId] ON [SongVocalRequirements] ([SkillId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_SongVocalRequirements_SongId_SkillId] ON [SongVocalRequirements] ([SongId], [SkillId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_SystemSettings_Key] ON [SystemSettings] ([Key]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_Users_Email] ON [Users] ([Email]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Users_RoleId] ON [Users] ([RoleId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_WorshipLocations_Name] ON [WorshipLocations] ([Name]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260921134752_InitialCreate'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20260921134752_InitialCreate', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260926080000_AddCloudinaryFileColumns'
)
BEGIN
    DECLARE @var sysname;
    SELECT @var = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[PracticeSubmissions]') AND [c].[name] = N'AudioUrl');
    IF @var IS NOT NULL EXEC(N'ALTER TABLE [PracticeSubmissions] DROP CONSTRAINT [' + @var + '];');
    ALTER TABLE [PracticeSubmissions] DROP COLUMN [AudioUrl];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260926080000_AddCloudinaryFileColumns'
)
BEGIN
    DECLARE @var1 sysname;
    SELECT @var1 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[MusicMaterials]') AND [c].[name] = N'FileUrl');
    IF @var1 IS NOT NULL EXEC(N'ALTER TABLE [MusicMaterials] DROP CONSTRAINT [' + @var1 + '];');
    ALTER TABLE [MusicMaterials] DROP COLUMN [FileUrl];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260926080000_AddCloudinaryFileColumns'
)
BEGIN
    ALTER TABLE [Users] ADD [AvatarPublicId] nvarchar(255) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260926080000_AddCloudinaryFileColumns'
)
BEGIN
    ALTER TABLE [Users] ADD [AvatarUrl] nvarchar(500) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260926080000_AddCloudinaryFileColumns'
)
BEGIN
    ALTER TABLE [PracticeSubmissions] ADD [AudioPublicId] nvarchar(255) NOT NULL DEFAULT N'';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260926080000_AddCloudinaryFileColumns'
)
BEGIN
    ALTER TABLE [MusicMaterials] ADD [FilePublicId] nvarchar(255) NOT NULL DEFAULT N'';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260926080000_AddCloudinaryFileColumns'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20260926080000_AddCloudinaryFileColumns', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260927073800_AddPasswordResetToken'
)
BEGIN
    CREATE TABLE [PasswordResetTokens] (
        [Id] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [TokenHash] nvarchar(500) NOT NULL,
        [ExpiresAt] datetime2 NOT NULL,
        [UsedAt] datetime2 NULL,
        CONSTRAINT [PK_PasswordResetTokens] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_PasswordResetTokens_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260927073800_AddPasswordResetToken'
)
BEGIN
    CREATE UNIQUE INDEX [IX_PasswordResetTokens_TokenHash] ON [PasswordResetTokens] ([TokenHash]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260927073800_AddPasswordResetToken'
)
BEGIN
    CREATE INDEX [IX_PasswordResetTokens_UserId] ON [PasswordResetTokens] ([UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20260927073800_AddPasswordResetToken'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20260927073800_AddPasswordResetToken', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261001033656_ReplaceLiturgicalWeekWithLiturgicalDay'
)
BEGIN
    ALTER TABLE [DirectorNotes] DROP CONSTRAINT [FK_DirectorNotes_LiturgicalWeeks_WeekId];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261001033656_ReplaceLiturgicalWeekWithLiturgicalDay'
)
BEGIN
    ALTER TABLE [LiturgicalEvents] DROP CONSTRAINT [FK_LiturgicalEvents_LiturgicalWeeks_WeekId];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261001033656_ReplaceLiturgicalWeekWithLiturgicalDay'
)
BEGIN
    DROP TABLE [LiturgicalWeeks];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261001033656_ReplaceLiturgicalWeekWithLiturgicalDay'
)
BEGIN
    DROP INDEX [IX_LiturgicalEvents_WeekId] ON [LiturgicalEvents];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261001033656_ReplaceLiturgicalWeekWithLiturgicalDay'
)
BEGIN
    DROP INDEX [IX_DirectorNotes_WeekId] ON [DirectorNotes];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261001033656_ReplaceLiturgicalWeekWithLiturgicalDay'
)
BEGIN
    DECLARE @var2 sysname;
    SELECT @var2 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[LiturgicalEvents]') AND [c].[name] = N'WeekId');
    IF @var2 IS NOT NULL EXEC(N'ALTER TABLE [LiturgicalEvents] DROP CONSTRAINT [' + @var2 + '];');
    ALTER TABLE [LiturgicalEvents] DROP COLUMN [WeekId];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261001033656_ReplaceLiturgicalWeekWithLiturgicalDay'
)
BEGIN
    DECLARE @var3 sysname;
    SELECT @var3 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[DirectorNotes]') AND [c].[name] = N'WeekId');
    IF @var3 IS NOT NULL EXEC(N'ALTER TABLE [DirectorNotes] DROP CONSTRAINT [' + @var3 + '];');
    ALTER TABLE [DirectorNotes] DROP COLUMN [WeekId];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261001033656_ReplaceLiturgicalWeekWithLiturgicalDay'
)
BEGIN
    ALTER TABLE [LiturgicalEvents] ADD [LiturgicalSeasonId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261001033656_ReplaceLiturgicalWeekWithLiturgicalDay'
)
BEGIN
    ALTER TABLE [LiturgicalEvents] ADD [PublishedAt] datetime2 NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261001033656_ReplaceLiturgicalWeekWithLiturgicalDay'
)
BEGIN
    ALTER TABLE [DirectorNotes] ADD [NoteDate] date NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261001033656_ReplaceLiturgicalWeekWithLiturgicalDay'
)
BEGIN
    CREATE TABLE [LiturgicalDays] (
        [Id] uniqueidentifier NOT NULL,
        [Date] date NOT NULL,
        [CelebrationName] nvarchar(200) NOT NULL,
        [Rank] nvarchar(50) NULL,
        [SeasonName] nvarchar(50) NULL,
        [FetchedAt] datetime2 NOT NULL,
        CONSTRAINT [PK_LiturgicalDays] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261001033656_ReplaceLiturgicalWeekWithLiturgicalDay'
)
BEGIN
    CREATE INDEX [IX_LiturgicalEvents_LiturgicalSeasonId] ON [LiturgicalEvents] ([LiturgicalSeasonId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261001033656_ReplaceLiturgicalWeekWithLiturgicalDay'
)
BEGIN
    CREATE UNIQUE INDEX [IX_LiturgicalDays_Date] ON [LiturgicalDays] ([Date]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261001033656_ReplaceLiturgicalWeekWithLiturgicalDay'
)
BEGIN
    ALTER TABLE [LiturgicalEvents] ADD CONSTRAINT [FK_LiturgicalEvents_LiturgicalSeasons_LiturgicalSeasonId] FOREIGN KEY ([LiturgicalSeasonId]) REFERENCES [LiturgicalSeasons] ([Id]) ON DELETE SET NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261001033656_ReplaceLiturgicalWeekWithLiturgicalDay'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261001033656_ReplaceLiturgicalWeekWithLiturgicalDay', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261003071755_MoveFullNameToUser'
)
BEGIN
    DECLARE @var4 sysname;
    SELECT @var4 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[MemberProfiles]') AND [c].[name] = N'FullName');
    IF @var4 IS NOT NULL EXEC(N'ALTER TABLE [MemberProfiles] DROP CONSTRAINT [' + @var4 + '];');
    ALTER TABLE [MemberProfiles] DROP COLUMN [FullName];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261003071755_MoveFullNameToUser'
)
BEGIN
    ALTER TABLE [Users] ADD [FullName] nvarchar(100) NOT NULL DEFAULT N'';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261003071755_MoveFullNameToUser'
)
BEGIN
    IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'Description', N'IsActive', N'Name') AND [object_id] = OBJECT_ID(N'[SkillCategories]'))
        SET IDENTITY_INSERT [SkillCategories] ON;
    EXEC(N'INSERT INTO [SkillCategories] ([Id], [Description], [IsActive], [Name])
    VALUES (''0904ad8b-87f2-46c5-9938-f6cfbf0fa70b'', NULL, CAST(1 AS bit), N''Instrument''),
    (''550a67bb-0393-4bc4-8fe0-d7a453871f81'', NULL, CAST(1 AS bit), N''Solo''),
    (''a1c322c5-14af-4ca4-892a-b6e8d0eacbbd'', NULL, CAST(1 AS bit), N''Psalm''),
    (''c4829abd-bb1d-4c6c-b401-9a177a88e66a'', NULL, CAST(1 AS bit), N''Vocal''),
    (''e2722720-3745-48ea-9e8e-14ec7a63907d'', NULL, CAST(1 AS bit), N''Conducting support'')');
    IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'Description', N'IsActive', N'Name') AND [object_id] = OBJECT_ID(N'[SkillCategories]'))
        SET IDENTITY_INSERT [SkillCategories] OFF;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261003071755_MoveFullNameToUser'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261003071755_MoveFullNameToUser', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261003073633_MoveFullNameToUsers'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261003073633_MoveFullNameToUsers', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261004091520_AddLiturgicalDays'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261004091520_AddLiturgicalDays', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261005063857_AllowRedeclareRejectedMemberSkill'
)
BEGIN
    DROP INDEX [IX_MemberSkills_MemberId_SkillId] ON [MemberSkills];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261005063857_AllowRedeclareRejectedMemberSkill'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_MemberSkills_MemberId_SkillId] ON [MemberSkills] ([MemberId], [SkillId]) WHERE [Status] <> 2');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261005063857_AllowRedeclareRejectedMemberSkill'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261005063857_AllowRedeclareRejectedMemberSkill', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261005082724_MemberSkillStatusConcurrencyToken'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261005082724_MemberSkillStatusConcurrencyToken', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261006112809_AddRosterAssignmentStatus'
)
BEGIN
    ALTER TABLE [RosterAssignments] ADD [ReplacedByAssignmentId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261006112809_AddRosterAssignmentStatus'
)
BEGIN
    ALTER TABLE [RosterAssignments] ADD [Status] int NOT NULL DEFAULT 0;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261006112809_AddRosterAssignmentStatus'
)
BEGIN
    CREATE INDEX [IX_RosterAssignments_ReplacedByAssignmentId] ON [RosterAssignments] ([ReplacedByAssignmentId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261006112809_AddRosterAssignmentStatus'
)
BEGIN
    ALTER TABLE [RosterAssignments] ADD CONSTRAINT [FK_RosterAssignments_RosterAssignments_ReplacedByAssignmentId] FOREIGN KEY ([ReplacedByAssignmentId]) REFERENCES [RosterAssignments] ([Id]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261006112809_AddRosterAssignmentStatus'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261006112809_AddRosterAssignmentStatus', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261006151005_has-pending-model-changes'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261006151005_has-pending-model-changes', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261007044416_MovePhoneToUser'
)
BEGIN
    DECLARE @var5 sysname;
    SELECT @var5 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[MemberProfiles]') AND [c].[name] = N'Phone');
    IF @var5 IS NOT NULL EXEC(N'ALTER TABLE [MemberProfiles] DROP CONSTRAINT [' + @var5 + '];');
    ALTER TABLE [MemberProfiles] DROP COLUMN [Phone];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261007044416_MovePhoneToUser'
)
BEGIN
    ALTER TABLE [Users] ADD [IsPasswordChangeRequired] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261007044416_MovePhoneToUser'
)
BEGIN
    ALTER TABLE [Users] ADD [Phone] nvarchar(20) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261007044416_MovePhoneToUser'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261007044416_MovePhoneToUser', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261007133227_PracticeSubmissionStatusConcurrencyToken'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261007133227_PracticeSubmissionStatusConcurrencyToken', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261010081507_AddRehearsalSong'
)
BEGIN
    CREATE TABLE [RehearsalSongs] (
        [Id] uniqueidentifier NOT NULL,
        [RehearsalId] uniqueidentifier NOT NULL,
        [SongId] uniqueidentifier NOT NULL,
        [DisplayOrder] int NOT NULL,
        [Note] nvarchar(500) NULL,
        CONSTRAINT [PK_RehearsalSongs] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_RehearsalSongs_Rehearsals_RehearsalId] FOREIGN KEY ([RehearsalId]) REFERENCES [Rehearsals] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_RehearsalSongs_Songs_SongId] FOREIGN KEY ([SongId]) REFERENCES [Songs] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261010081507_AddRehearsalSong'
)
BEGIN
    CREATE UNIQUE INDEX [IX_RehearsalSongs_RehearsalId_SongId] ON [RehearsalSongs] ([RehearsalId], [SongId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261010081507_AddRehearsalSong'
)
BEGIN
    CREATE INDEX [IX_RehearsalSongs_SongId] ON [RehearsalSongs] ([SongId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261010081507_AddRehearsalSong'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261010081507_AddRehearsalSong', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017080139_FilterLiturgicalEventSlotIndexByStatus'
)
BEGIN
    DROP INDEX [IX_LiturgicalEvents_EventDate_Time_LocationId] ON [LiturgicalEvents];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017080139_FilterLiturgicalEventSlotIndexByStatus'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_LiturgicalEvents_EventDate_Time_LocationId] ON [LiturgicalEvents] ([EventDate], [Time], [LocationId]) WHERE [Status] <> 2');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017080139_FilterLiturgicalEventSlotIndexByStatus'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261017080139_FilterLiturgicalEventSlotIndexByStatus', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    ALTER TABLE [SongLists] ADD [ChoirId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    ALTER TABLE [Rehearsals] ADD [ChoirId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    ALTER TABLE [PracticeAssignments] ADD [ChoirId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    CREATE TABLE [Choirs] (
        [Id] uniqueidentifier NOT NULL,
        [Name] nvarchar(100) NOT NULL,
        [Description] nvarchar(500) NULL,
        [IsActive] bit NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_Choirs] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    CREATE TABLE [ChoirMemberships] (
        [Id] uniqueidentifier NOT NULL,
        [MemberId] uniqueidentifier NOT NULL,
        [ChoirId] uniqueidentifier NOT NULL,
        [JoinedDate] date NOT NULL,
        [IsActive] bit NOT NULL,
        CONSTRAINT [PK_ChoirMemberships] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ChoirMemberships_Choirs_ChoirId] FOREIGN KEY ([ChoirId]) REFERENCES [Choirs] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_ChoirMemberships_MemberProfiles_MemberId] FOREIGN KEY ([MemberId]) REFERENCES [MemberProfiles] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    CREATE TABLE [LiturgicalEventChoirs] (
        [Id] uniqueidentifier NOT NULL,
        [EventId] uniqueidentifier NOT NULL,
        [ChoirId] uniqueidentifier NOT NULL,
        CONSTRAINT [PK_LiturgicalEventChoirs] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_LiturgicalEventChoirs_Choirs_ChoirId] FOREIGN KEY ([ChoirId]) REFERENCES [Choirs] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_LiturgicalEventChoirs_LiturgicalEvents_EventId] FOREIGN KEY ([EventId]) REFERENCES [LiturgicalEvents] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    EXEC(N'UPDATE [SkillCategories] SET [Name] = N''Nhạc cụ''
    WHERE [Id] = ''0904ad8b-87f2-46c5-9938-f6cfbf0fa70b'';
    SELECT @@ROWCOUNT');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    EXEC(N'UPDATE [SkillCategories] SET [Name] = N''Hát đơn ca''
    WHERE [Id] = ''550a67bb-0393-4bc4-8fe0-d7a453871f81'';
    SELECT @@ROWCOUNT');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    EXEC(N'UPDATE [SkillCategories] SET [Name] = N''Đáp ca''
    WHERE [Id] = ''a1c322c5-14af-4ca4-892a-b6e8d0eacbbd'';
    SELECT @@ROWCOUNT');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    EXEC(N'UPDATE [SkillCategories] SET [Name] = N''Giọng hát''
    WHERE [Id] = ''c4829abd-bb1d-4c6c-b401-9a177a88e66a'';
    SELECT @@ROWCOUNT');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    EXEC(N'UPDATE [SkillCategories] SET [Name] = N''Hỗ trợ điều khiển''
    WHERE [Id] = ''e2722720-3745-48ea-9e8e-14ec7a63907d'';
    SELECT @@ROWCOUNT');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    CREATE INDEX [IX_SongLists_ChoirId] ON [SongLists] ([ChoirId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    CREATE INDEX [IX_Rehearsals_ChoirId] ON [Rehearsals] ([ChoirId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    CREATE INDEX [IX_PracticeAssignments_ChoirId] ON [PracticeAssignments] ([ChoirId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    CREATE INDEX [IX_ChoirMemberships_ChoirId] ON [ChoirMemberships] ([ChoirId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    CREATE UNIQUE INDEX [IX_ChoirMemberships_MemberId_ChoirId] ON [ChoirMemberships] ([MemberId], [ChoirId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    CREATE UNIQUE INDEX [IX_Choirs_Name] ON [Choirs] ([Name]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    CREATE INDEX [IX_LiturgicalEventChoirs_ChoirId] ON [LiturgicalEventChoirs] ([ChoirId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    CREATE UNIQUE INDEX [IX_LiturgicalEventChoirs_EventId_ChoirId] ON [LiturgicalEventChoirs] ([EventId], [ChoirId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    ALTER TABLE [PracticeAssignments] ADD CONSTRAINT [FK_PracticeAssignments_Choirs_ChoirId] FOREIGN KEY ([ChoirId]) REFERENCES [Choirs] ([Id]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    ALTER TABLE [Rehearsals] ADD CONSTRAINT [FK_Rehearsals_Choirs_ChoirId] FOREIGN KEY ([ChoirId]) REFERENCES [Choirs] ([Id]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    ALTER TABLE [SongLists] ADD CONSTRAINT [FK_SongLists_Choirs_ChoirId] FOREIGN KEY ([ChoirId]) REFERENCES [Choirs] ([Id]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261017152453_TranslateSkillCategorySeed'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261017152453_TranslateSkillCategorySeed', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261020064412_AddMassSchedule'
)
BEGIN
    CREATE TABLE [MassSchedules] (
        [Id] uniqueidentifier NOT NULL,
        [DayOfWeek] int NOT NULL,
        [Time] time NOT NULL,
        [MassTypeId] uniqueidentifier NOT NULL,
        [LocationId] uniqueidentifier NOT NULL,
        [Title] nvarchar(200) NULL,
        [IsActive] bit NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_MassSchedules] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_MassSchedules_MassTypes_MassTypeId] FOREIGN KEY ([MassTypeId]) REFERENCES [MassTypes] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_MassSchedules_WorshipLocations_LocationId] FOREIGN KEY ([LocationId]) REFERENCES [WorshipLocations] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261020064412_AddMassSchedule'
)
BEGIN
    CREATE UNIQUE INDEX [IX_MassSchedules_DayOfWeek_Time_LocationId] ON [MassSchedules] ([DayOfWeek], [Time], [LocationId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261020064412_AddMassSchedule'
)
BEGIN
    CREATE INDEX [IX_MassSchedules_LocationId] ON [MassSchedules] ([LocationId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261020064412_AddMassSchedule'
)
BEGIN
    CREATE INDEX [IX_MassSchedules_MassTypeId] ON [MassSchedules] ([MassTypeId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261020064412_AddMassSchedule'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261020064412_AddMassSchedule', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261025100911_AddChoirDirector'
)
BEGIN
    ALTER TABLE [Choirs] ADD [DirectorId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261025100911_AddChoirDirector'
)
BEGIN
    CREATE INDEX [IX_Choirs_DirectorId] ON [Choirs] ([DirectorId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261025100911_AddChoirDirector'
)
BEGIN
    ALTER TABLE [Choirs] ADD CONSTRAINT [FK_Choirs_Users_DirectorId] FOREIGN KEY ([DirectorId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261025100911_AddChoirDirector'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261025100911_AddChoirDirector', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261025111554_AddEventLeadChoir'
)
BEGIN
    ALTER TABLE [LiturgicalEventChoirs] ADD [IsLead] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261025111554_AddEventLeadChoir'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261025111554_AddEventLeadChoir', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261025154906_AddAssignmentMaterialsAndNameTranslations'
)
BEGIN
    CREATE TABLE [LiturgicalNameTranslations] (
        [Id] uniqueidentifier NOT NULL,
        [Kind] int NOT NULL,
        [EnglishName] nvarchar(200) NOT NULL,
        [VietnameseName] nvarchar(200) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_LiturgicalNameTranslations] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261025154906_AddAssignmentMaterialsAndNameTranslations'
)
BEGIN
    CREATE TABLE [PracticeAssignmentMaterials] (
        [Id] uniqueidentifier NOT NULL,
        [PracticeAssignmentId] uniqueidentifier NOT NULL,
        [MaterialId] uniqueidentifier NOT NULL,
        [DisplayOrder] int NOT NULL,
        CONSTRAINT [PK_PracticeAssignmentMaterials] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_PracticeAssignmentMaterials_MusicMaterials_MaterialId] FOREIGN KEY ([MaterialId]) REFERENCES [MusicMaterials] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_PracticeAssignmentMaterials_PracticeAssignments_PracticeAssignmentId] FOREIGN KEY ([PracticeAssignmentId]) REFERENCES [PracticeAssignments] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261025154906_AddAssignmentMaterialsAndNameTranslations'
)
BEGIN
    CREATE UNIQUE INDEX [IX_LiturgicalNameTranslations_Kind_EnglishName] ON [LiturgicalNameTranslations] ([Kind], [EnglishName]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261025154906_AddAssignmentMaterialsAndNameTranslations'
)
BEGIN
    CREATE INDEX [IX_PracticeAssignmentMaterials_MaterialId] ON [PracticeAssignmentMaterials] ([MaterialId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261025154906_AddAssignmentMaterialsAndNameTranslations'
)
BEGIN
    CREATE UNIQUE INDEX [IX_PracticeAssignmentMaterials_PracticeAssignmentId_MaterialId] ON [PracticeAssignmentMaterials] ([PracticeAssignmentId], [MaterialId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261025154906_AddAssignmentMaterialsAndNameTranslations'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261025154906_AddAssignmentMaterialsAndNameTranslations', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261027023830_AddSongClassificationAndRosterTiers'
)
BEGIN
    DROP TABLE [RosterShortages];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261027023830_AddSongClassificationAndRosterTiers'
)
BEGIN
    ALTER TABLE [SongVocalRequirements] ADD [RequiredCount] int NOT NULL DEFAULT 1;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261027023830_AddSongClassificationAndRosterTiers'
)
BEGIN
    ALTER TABLE [SongThemes] ADD [ParentId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261027023830_AddSongClassificationAndRosterTiers'
)
BEGIN
    ALTER TABLE [SongInstrumentRequirements] ADD [RequiredCount] int NOT NULL DEFAULT 1;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261027023830_AddSongClassificationAndRosterTiers'
)
BEGIN
    ALTER TABLE [ServiceRosters] ADD [WholeServiceFinalizedAt] datetime2 NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261027023830_AddSongClassificationAndRosterTiers'
)
BEGIN
    ALTER TABLE [RosterAssignments] ADD [Note] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261027023830_AddSongClassificationAndRosterTiers'
)
BEGIN
    CREATE TABLE [EventPersonnelRequirements] (
        [Id] uniqueidentifier NOT NULL,
        [EventId] uniqueidentifier NOT NULL,
        [SkillId] uniqueidentifier NOT NULL,
        [RequiredCount] int NOT NULL,
        CONSTRAINT [PK_EventPersonnelRequirements] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_EventPersonnelRequirements_LiturgicalEvents_EventId] FOREIGN KEY ([EventId]) REFERENCES [LiturgicalEvents] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_EventPersonnelRequirements_Skills_SkillId] FOREIGN KEY ([SkillId]) REFERENCES [Skills] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261027023830_AddSongClassificationAndRosterTiers'
)
BEGIN
    CREATE TABLE [LiturgicalSlotRequirements] (
        [Id] uniqueidentifier NOT NULL,
        [SlotId] uniqueidentifier NOT NULL,
        [SkillId] uniqueidentifier NOT NULL,
        [RequiredCount] int NOT NULL,
        CONSTRAINT [PK_LiturgicalSlotRequirements] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_LiturgicalSlotRequirements_LiturgicalSlots_SlotId] FOREIGN KEY ([SlotId]) REFERENCES [LiturgicalSlots] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_LiturgicalSlotRequirements_Skills_SkillId] FOREIGN KEY ([SkillId]) REFERENCES [Skills] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261027023830_AddSongClassificationAndRosterTiers'
)
BEGIN
    CREATE INDEX [IX_SongThemes_ParentId] ON [SongThemes] ([ParentId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261027023830_AddSongClassificationAndRosterTiers'
)
BEGIN
    CREATE UNIQUE INDEX [IX_EventPersonnelRequirements_EventId_SkillId] ON [EventPersonnelRequirements] ([EventId], [SkillId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261027023830_AddSongClassificationAndRosterTiers'
)
BEGIN
    CREATE INDEX [IX_EventPersonnelRequirements_SkillId] ON [EventPersonnelRequirements] ([SkillId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261027023830_AddSongClassificationAndRosterTiers'
)
BEGIN
    CREATE INDEX [IX_LiturgicalSlotRequirements_SkillId] ON [LiturgicalSlotRequirements] ([SkillId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261027023830_AddSongClassificationAndRosterTiers'
)
BEGIN
    CREATE UNIQUE INDEX [IX_LiturgicalSlotRequirements_SlotId_SkillId] ON [LiturgicalSlotRequirements] ([SlotId], [SkillId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261027023830_AddSongClassificationAndRosterTiers'
)
BEGIN
    ALTER TABLE [SongThemes] ADD CONSTRAINT [FK_SongThemes_SongThemes_ParentId] FOREIGN KEY ([ParentId]) REFERENCES [SongThemes] ([Id]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261027023830_AddSongClassificationAndRosterTiers'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261027023830_AddSongClassificationAndRosterTiers', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261030055040_AddMusicMaterialLyricsText'
)
BEGIN
    DECLARE @var6 sysname;
    SELECT @var6 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[MusicMaterials]') AND [c].[name] = N'FilePublicId');
    IF @var6 IS NOT NULL EXEC(N'ALTER TABLE [MusicMaterials] DROP CONSTRAINT [' + @var6 + '];');
    ALTER TABLE [MusicMaterials] ALTER COLUMN [FilePublicId] nvarchar(255) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261030055040_AddMusicMaterialLyricsText'
)
BEGIN
    DECLARE @var7 sysname;
    SELECT @var7 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[MusicMaterials]') AND [c].[name] = N'FileName');
    IF @var7 IS NOT NULL EXEC(N'ALTER TABLE [MusicMaterials] DROP CONSTRAINT [' + @var7 + '];');
    ALTER TABLE [MusicMaterials] ALTER COLUMN [FileName] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261030055040_AddMusicMaterialLyricsText'
)
BEGIN
    ALTER TABLE [MusicMaterials] ADD [LyricsText] nvarchar(max) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261030055040_AddMusicMaterialLyricsText'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261030055040_AddMusicMaterialLyricsText', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261030075713_AddMusicMaterialPlayback'
)
BEGIN
    ALTER TABLE [MusicMaterials] ADD [PlaybackAudioPublicId] nvarchar(255) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261030075713_AddMusicMaterialPlayback'
)
BEGIN
    ALTER TABLE [MusicMaterials] ADD [PlaybackDurationSeconds] float NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261030075713_AddMusicMaterialPlayback'
)
BEGIN
    ALTER TABLE [MusicMaterials] ADD [PlaybackInstrument] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261030075713_AddMusicMaterialPlayback'
)
BEGIN
    ALTER TABLE [MusicMaterials] ADD [PlaybackNotesPublicId] nvarchar(255) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261030075713_AddMusicMaterialPlayback'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261030075713_AddMusicMaterialPlayback', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261101090720_AddRehearsalRecordingAndDayColor'
)
BEGIN
    ALTER TABLE [LiturgicalDays] ADD [Color] nvarchar(20) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261101090720_AddRehearsalRecordingAndDayColor'
)
BEGIN
    CREATE TABLE [RehearsalRecordings] (
        [Id] uniqueidentifier NOT NULL,
        [RehearsalId] uniqueidentifier NOT NULL,
        [SongId] uniqueidentifier NULL,
        [Title] nvarchar(200) NULL,
        [AudioPublicId] nvarchar(255) NOT NULL,
        [FileName] nvarchar(255) NOT NULL,
        [FileSizeBytes] bigint NOT NULL,
        [DurationSeconds] int NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_RehearsalRecordings] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_RehearsalRecordings_Rehearsals_RehearsalId] FOREIGN KEY ([RehearsalId]) REFERENCES [Rehearsals] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_RehearsalRecordings_Songs_SongId] FOREIGN KEY ([SongId]) REFERENCES [Songs] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261101090720_AddRehearsalRecordingAndDayColor'
)
BEGIN
    CREATE INDEX [IX_RehearsalRecordings_RehearsalId_CreatedAt] ON [RehearsalRecordings] ([RehearsalId], [CreatedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261101090720_AddRehearsalRecordingAndDayColor'
)
BEGIN
    CREATE INDEX [IX_RehearsalRecordings_SongId] ON [RehearsalRecordings] ([SongId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261101090720_AddRehearsalRecordingAndDayColor'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261101090720_AddRehearsalRecordingAndDayColor', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103115412_AddMemberSkillEvidence'
)
BEGIN
    ALTER TABLE [MemberSkills] ADD [EvidenceFileName] nvarchar(255) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103115412_AddMemberSkillEvidence'
)
BEGIN
    ALTER TABLE [MemberSkills] ADD [EvidencePublicId] nvarchar(255) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103115412_AddMemberSkillEvidence'
)
BEGIN
    ALTER TABLE [MemberSkills] ADD [EvidenceSizeBytes] bigint NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103115412_AddMemberSkillEvidence'
)
BEGIN
    ALTER TABLE [MemberSkills] ADD [EvidenceUploadedAt] datetime2 NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103115412_AddMemberSkillEvidence'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261103115412_AddMemberSkillEvidence', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107033342_AddEventChoirSubstituteDirector'
)
BEGIN
    ALTER TABLE [LiturgicalEventChoirs] ADD [Reason] nvarchar(500) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107033342_AddEventChoirSubstituteDirector'
)
BEGIN
    ALTER TABLE [LiturgicalEventChoirs] ADD [SubstituteDirectorId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107033342_AddEventChoirSubstituteDirector'
)
BEGIN
    CREATE INDEX [IX_LiturgicalEventChoirs_SubstituteDirectorId] ON [LiturgicalEventChoirs] ([SubstituteDirectorId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107033342_AddEventChoirSubstituteDirector'
)
BEGIN
    ALTER TABLE [LiturgicalEventChoirs] ADD CONSTRAINT [FK_LiturgicalEventChoirs_Users_SubstituteDirectorId] FOREIGN KEY ([SubstituteDirectorId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107033342_AddEventChoirSubstituteDirector'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261107033342_AddEventChoirSubstituteDirector', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107042423_AddInteractiveScore'
)
BEGIN
    ALTER TABLE [MusicMaterials] ADD [PlaybackAudioSha256] nvarchar(64) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107042423_AddInteractiveScore'
)
BEGIN
    ALTER TABLE [MusicMaterials] ADD [ScoreRevision] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107042423_AddInteractiveScore'
)
BEGIN
    ALTER TABLE [MusicMaterials] ADD [ScoreSha256] nvarchar(64) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107042423_AddInteractiveScore'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261107042423_AddInteractiveScore', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107094210_AddDirectorNoteReadAt'
)
BEGIN
    ALTER TABLE [DirectorNotes] ADD [ReadAt] datetime2 NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107094210_AddDirectorNoteReadAt'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261107094210_AddDirectorNoteReadAt', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261109090147_AddMemberRegistration'
)
BEGIN
    CREATE TABLE [MemberRegistrations] (
        [Id] uniqueidentifier NOT NULL,
        [FullName] nvarchar(100) NOT NULL,
        [Email] nvarchar(256) NOT NULL,
        [Phone] nvarchar(20) NULL,
        [Note] nvarchar(500) NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_MemberRegistrations] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261109090147_AddMemberRegistration'
)
BEGIN
    CREATE INDEX [IX_MemberRegistrations_Email] ON [MemberRegistrations] ([Email]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261109090147_AddMemberRegistration'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261109090147_AddMemberRegistration', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261109094125_AddDirectorNomination'
)
BEGIN
    CREATE TABLE [DirectorNominations] (
        [Id] uniqueidentifier NOT NULL,
        [MemberId] uniqueidentifier NOT NULL,
        [NominatedById] uniqueidentifier NOT NULL,
        [Reason] nvarchar(1000) NOT NULL,
        [ProposedChoirId] uniqueidentifier NULL,
        [Status] int NOT NULL,
        [ReviewedById] uniqueidentifier NULL,
        [ReviewedAt] datetime2 NULL,
        [ReviewNote] nvarchar(500) NULL,
        [TrainingWaiverReason] nvarchar(500) NULL,
        [AppointedChoirId] uniqueidentifier NULL,
        [AppointedAt] datetime2 NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_DirectorNominations] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_DirectorNominations_Choirs_AppointedChoirId] FOREIGN KEY ([AppointedChoirId]) REFERENCES [Choirs] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_DirectorNominations_Choirs_ProposedChoirId] FOREIGN KEY ([ProposedChoirId]) REFERENCES [Choirs] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_DirectorNominations_MemberProfiles_MemberId] FOREIGN KEY ([MemberId]) REFERENCES [MemberProfiles] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_DirectorNominations_Users_NominatedById] FOREIGN KEY ([NominatedById]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_DirectorNominations_Users_ReviewedById] FOREIGN KEY ([ReviewedById]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261109094125_AddDirectorNomination'
)
BEGIN
    CREATE INDEX [IX_DirectorNominations_AppointedChoirId] ON [DirectorNominations] ([AppointedChoirId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261109094125_AddDirectorNomination'
)
BEGIN
    CREATE INDEX [IX_DirectorNominations_MemberId_Status] ON [DirectorNominations] ([MemberId], [Status]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261109094125_AddDirectorNomination'
)
BEGIN
    CREATE INDEX [IX_DirectorNominations_NominatedById] ON [DirectorNominations] ([NominatedById]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261109094125_AddDirectorNomination'
)
BEGIN
    CREATE INDEX [IX_DirectorNominations_ProposedChoirId] ON [DirectorNominations] ([ProposedChoirId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261109094125_AddDirectorNomination'
)
BEGIN
    CREATE INDEX [IX_DirectorNominations_ReviewedById] ON [DirectorNominations] ([ReviewedById]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261109094125_AddDirectorNomination'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261109094125_AddDirectorNomination', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261109095744_AddDirectorTraining'
)
BEGIN
    CREATE TABLE [DirectorTrainings] (
        [Id] uniqueidentifier NOT NULL,
        [NominationId] uniqueidentifier NOT NULL,
        [CourseName] nvarchar(200) NOT NULL,
        [Organizer] nvarchar(200) NULL,
        [StartDate] date NOT NULL,
        [EndDate] date NULL,
        [Result] int NOT NULL,
        [ResultNote] nvarchar(500) NULL,
        [ResultRecordedAt] datetime2 NULL,
        [CertificatePublicId] nvarchar(255) NULL,
        [CertificateFileName] nvarchar(255) NULL,
        [CertificateSizeBytes] bigint NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_DirectorTrainings] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_DirectorTrainings_DirectorNominations_NominationId] FOREIGN KEY ([NominationId]) REFERENCES [DirectorNominations] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261109095744_AddDirectorTraining'
)
BEGIN
    CREATE INDEX [IX_DirectorTrainings_NominationId] ON [DirectorTrainings] ([NominationId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261109095744_AddDirectorTraining'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261109095744_AddDirectorTraining', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261110063426_AddTimedLyrics'
)
BEGIN
    ALTER TABLE [MusicMaterials] ADD [AudioDurationSeconds] float NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261110063426_AddTimedLyrics'
)
BEGIN
    ALTER TABLE [MusicMaterials] ADD [FileRevision] int NOT NULL DEFAULT 1;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261110063426_AddTimedLyrics'
)
BEGIN
    ALTER TABLE [MusicMaterials] ADD [PlaybackNotesSha256] nvarchar(64) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261110063426_AddTimedLyrics'
)
BEGIN
    CREATE TABLE [TimedLyrics] (
        [Id] uniqueidentifier NOT NULL,
        [AudioMaterialId] uniqueidentifier NOT NULL,
        [LyricsMaterialId] uniqueidentifier NOT NULL,
        [AudioRevision] int NOT NULL,
        [Granularity] int NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [Lines] nvarchar(max) NULL,
        CONSTRAINT [PK_TimedLyrics] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_TimedLyrics_MusicMaterials_AudioMaterialId] FOREIGN KEY ([AudioMaterialId]) REFERENCES [MusicMaterials] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_TimedLyrics_MusicMaterials_LyricsMaterialId] FOREIGN KEY ([LyricsMaterialId]) REFERENCES [MusicMaterials] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261110063426_AddTimedLyrics'
)
BEGIN
    CREATE UNIQUE INDEX [IX_TimedLyrics_AudioMaterialId] ON [TimedLyrics] ([AudioMaterialId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261110063426_AddTimedLyrics'
)
BEGIN
    CREATE INDEX [IX_TimedLyrics_LyricsMaterialId] ON [TimedLyrics] ([LyricsMaterialId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261110063426_AddTimedLyrics'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261110063426_AddTimedLyrics', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261110094153_AddSaintName'
)
BEGIN
    ALTER TABLE [Users] ADD [SaintName] nvarchar(50) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261110094153_AddSaintName'
)
BEGIN
    ALTER TABLE [MemberRegistrations] ADD [SaintName] nvarchar(50) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261110094153_AddSaintName'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261110094153_AddSaintName', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261112050613_AddLyricsExtractionJob'
)
BEGIN
    CREATE TABLE [LyricsExtractionJobs] (
        [Id] uniqueidentifier NOT NULL,
        [MusicMaterialId] uniqueidentifier NOT NULL,
        [Status] int NOT NULL,
        [LyricsText] nvarchar(max) NULL,
        [ErrorCode] nvarchar(100) NULL,
        [CompletedAt] datetime2 NULL,
        [ExpiresAt] datetime2 NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_LyricsExtractionJobs] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_LyricsExtractionJobs_MusicMaterials_MusicMaterialId] FOREIGN KEY ([MusicMaterialId]) REFERENCES [MusicMaterials] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261112050613_AddLyricsExtractionJob'
)
BEGIN
    CREATE INDEX [IX_LyricsExtractionJobs_MusicMaterialId_Status] ON [LyricsExtractionJobs] ([MusicMaterialId], [Status]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261112050613_AddLyricsExtractionJob'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261112050613_AddLyricsExtractionJob', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261113103628_AddGender'
)
BEGIN
    ALTER TABLE [Users] ADD [Gender] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261113103628_AddGender'
)
BEGIN
    ALTER TABLE [MemberRegistrations] ADD [Gender] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261113103628_AddGender'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261113103628_AddGender', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261114064642_AddMemberSkillRevocation'
)
BEGIN
    DROP INDEX [IX_MemberSkills_MemberId_SkillId] ON [MemberSkills];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261114064642_AddMemberSkillRevocation'
)
BEGIN
    ALTER TABLE [MemberSkills] ADD [RevokeReason] nvarchar(500) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261114064642_AddMemberSkillRevocation'
)
BEGIN
    ALTER TABLE [MemberSkills] ADD [RevokedAt] datetime2 NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261114064642_AddMemberSkillRevocation'
)
BEGIN
    ALTER TABLE [MemberSkills] ADD [RevokedBy] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261114064642_AddMemberSkillRevocation'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_MemberSkills_MemberId_SkillId] ON [MemberSkills] ([MemberId], [SkillId]) WHERE [Status] IN (0, 1)');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261114064642_AddMemberSkillRevocation'
)
BEGIN
    CREATE INDEX [IX_MemberSkills_RevokedBy] ON [MemberSkills] ([RevokedBy]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261114064642_AddMemberSkillRevocation'
)
BEGIN
    ALTER TABLE [MemberSkills] ADD CONSTRAINT [FK_MemberSkills_Users_RevokedBy] FOREIGN KEY ([RevokedBy]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261114064642_AddMemberSkillRevocation'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261114064642_AddMemberSkillRevocation', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261115045120_AddParticipationLastReminderAt'
)
BEGIN
    ALTER TABLE [EventParticipations] ADD [LastReminderAt] datetime2 NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261115045120_AddParticipationLastReminderAt'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261115045120_AddParticipationLastReminderAt', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261115080853_AddRehearsalIsJoint'
)
BEGIN
    ALTER TABLE [Rehearsals] ADD [IsJoint] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261115080853_AddRehearsalIsJoint'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261115080853_AddRehearsalIsJoint', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261117092643_AddLiturgicalSeasonCalendarKey'
)
BEGIN
    DECLARE @var8 sysname;
    SELECT @var8 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[LiturgicalSeasons]') AND [c].[name] = N'StartDate');
    IF @var8 IS NOT NULL EXEC(N'ALTER TABLE [LiturgicalSeasons] DROP CONSTRAINT [' + @var8 + '];');
    ALTER TABLE [LiturgicalSeasons] ALTER COLUMN [StartDate] date NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261117092643_AddLiturgicalSeasonCalendarKey'
)
BEGIN
    DECLARE @var9 sysname;
    SELECT @var9 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[LiturgicalSeasons]') AND [c].[name] = N'EndDate');
    IF @var9 IS NOT NULL EXEC(N'ALTER TABLE [LiturgicalSeasons] DROP CONSTRAINT [' + @var9 + '];');
    ALTER TABLE [LiturgicalSeasons] ALTER COLUMN [EndDate] date NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261117092643_AddLiturgicalSeasonCalendarKey'
)
BEGIN
    ALTER TABLE [LiturgicalSeasons] ADD [CalendarKey] nvarchar(20) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261117092643_AddLiturgicalSeasonCalendarKey'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_LiturgicalSeasons_CalendarKey] ON [LiturgicalSeasons] ([CalendarKey]) WHERE [CalendarKey] IS NOT NULL AND [IsActive] = 1');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261117092643_AddLiturgicalSeasonCalendarKey'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261117092643_AddLiturgicalSeasonCalendarKey', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261118022035_AddSkillGender'
)
BEGIN
    DECLARE @var10 sysname;
    SELECT @var10 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[MemberSkills]') AND [c].[name] = N'Level');
    IF @var10 IS NOT NULL EXEC(N'ALTER TABLE [MemberSkills] DROP CONSTRAINT [' + @var10 + '];');
    ALTER TABLE [MemberSkills] DROP COLUMN [Level];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261118022035_AddSkillGender'
)
BEGIN
    ALTER TABLE [Skills] ADD [Gender] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261118022035_AddSkillGender'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261118022035_AddSkillGender', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261118035620_AddChoirJoinRequest'
)
BEGIN
    ALTER TABLE [MemberRegistrations] ADD [PreferredChoirId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261118035620_AddChoirJoinRequest'
)
BEGIN
    CREATE TABLE [ChoirJoinRequests] (
        [Id] uniqueidentifier NOT NULL,
        [MemberId] uniqueidentifier NOT NULL,
        [ChoirId] uniqueidentifier NOT NULL,
        [IsInvitation] bit NOT NULL,
        [Status] int NOT NULL,
        [Message] nvarchar(500) NULL,
        [RejectReason] nvarchar(500) NULL,
        [ReviewedById] uniqueidentifier NULL,
        [ReviewedAt] datetime2 NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        CONSTRAINT [PK_ChoirJoinRequests] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ChoirJoinRequests_Choirs_ChoirId] FOREIGN KEY ([ChoirId]) REFERENCES [Choirs] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ChoirJoinRequests_MemberProfiles_MemberId] FOREIGN KEY ([MemberId]) REFERENCES [MemberProfiles] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ChoirJoinRequests_Users_ReviewedById] FOREIGN KEY ([ReviewedById]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261118035620_AddChoirJoinRequest'
)
BEGIN
    CREATE INDEX [IX_MemberRegistrations_PreferredChoirId] ON [MemberRegistrations] ([PreferredChoirId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261118035620_AddChoirJoinRequest'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_ChoirMemberships_MemberId_Active] ON [ChoirMemberships] ([MemberId], [IsActive]) WHERE [IsActive] = 1');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261118035620_AddChoirJoinRequest'
)
BEGIN
    CREATE INDEX [IX_ChoirJoinRequests_ChoirId_Status] ON [ChoirJoinRequests] ([ChoirId], [Status]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261118035620_AddChoirJoinRequest'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_ChoirJoinRequests_MemberId_ChoirId] ON [ChoirJoinRequests] ([MemberId], [ChoirId]) WHERE [Status] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261118035620_AddChoirJoinRequest'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_ChoirJoinRequests_MemberId_PendingRequest] ON [ChoirJoinRequests] ([MemberId]) WHERE [Status] = 0 AND [IsInvitation] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261118035620_AddChoirJoinRequest'
)
BEGIN
    CREATE INDEX [IX_ChoirJoinRequests_ReviewedById] ON [ChoirJoinRequests] ([ReviewedById]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261118035620_AddChoirJoinRequest'
)
BEGIN
    ALTER TABLE [MemberRegistrations] ADD CONSTRAINT [FK_MemberRegistrations_Choirs_PreferredChoirId] FOREIGN KEY ([PreferredChoirId]) REFERENCES [Choirs] ([Id]) ON DELETE SET NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261118035620_AddChoirJoinRequest'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261118035620_AddChoirJoinRequest', N'9.0.6');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129124815_AddLiturgicalEventCancelReason'
)
BEGIN
    ALTER TABLE [LiturgicalEvents] ADD [CancelReason] nvarchar(500) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129124815_AddLiturgicalEventCancelReason'
)
BEGIN
    ALTER TABLE [LiturgicalEvents] ADD [CancelledAt] datetime2 NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129124815_AddLiturgicalEventCancelReason'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261129124815_AddLiturgicalEventCancelReason', N'9.0.6');
END;

COMMIT;
GO

IF NOT EXISTS (SELECT 1 FROM [__EFMigrationsHistory] WHERE [MigrationId] = N'20261211075427_AddAiUsageLog')
BEGIN
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
    CREATE TABLE [AiUsageLogs] (
        [Id] uniqueidentifier NOT NULL,
        [Model] nvarchar(100) NOT NULL,
        [InputTokens] int NOT NULL,
        [OutputTokens] int NOT NULL,
        [EstimatedCostUsd] decimal(18,8) NULL,
        [IsSuccess] bit NOT NULL,
        [ErrorCode] nvarchar(100) NULL,
        [UserId] uniqueidentifier NULL,
        [CreatedAt] datetime2 NOT NULL,
        CONSTRAINT [PK_AiUsageLogs] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_AiUsageLogs_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
    CREATE INDEX [IX_AiUsageLogs_CreatedAt] ON [AiUsageLogs] ([CreatedAt]);
    CREATE INDEX [IX_AiUsageLogs_UserId] ON [AiUsageLogs] ([UserId]);
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261211075427_AddAiUsageLog', N'9.0.6');
    COMMIT;
END;
GO

IF NOT EXISTS (SELECT 1 FROM [__EFMigrationsHistory] WHERE [MigrationId] = N'20261211085204_AddAiUsageLogFeature')
BEGIN
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
    ALTER TABLE [AiUsageLogs] ADD [Feature] int NOT NULL DEFAULT 0;
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261211085204_AddAiUsageLogFeature', N'9.0.6');
    COMMIT;
END;
GO

IF NOT EXISTS (SELECT 1 FROM [__EFMigrationsHistory] WHERE [MigrationId] = N'20261213012039_AddPracticeAssignmentKind')
BEGIN
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
    ALTER TABLE [PracticeAssignments] ADD [Kind] int NOT NULL DEFAULT 0;
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261213012039_AddPracticeAssignmentKind', N'9.0.6');
    COMMIT;
END;
GO

IF NOT EXISTS (SELECT 1 FROM [__EFMigrationsHistory] WHERE [MigrationId] = N'20261213150704_AddPracticePassagesAndRosterPriority')
BEGIN
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
    ALTER TABLE [Skills] ADD [RosterPriority] int NULL;
    ALTER TABLE [PracticeAssignments] ADD [FromMeasure] int NULL, [ReferenceFileRevision] int NULL,
        [ReferenceMaterialId] uniqueidentifier NULL, [ToMeasure] int NULL;
    ALTER TABLE [MusicMaterials] ADD [TrackVoicePartsJson] nvarchar(max) NULL;
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261213150704_AddPracticePassagesAndRosterPriority', N'9.0.6');
    COMMIT;
END;
GO

IF NOT EXISTS (SELECT 1 FROM [__EFMigrationsHistory] WHERE [MigrationId] = N'20261213153746_AddPracticeSubmissionScoreAnalysis')
BEGIN
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
    ALTER TABLE [PracticeSubmissions] ADD [ScoreAnalysisJson] nvarchar(max) NULL, [ScoreFileRevision] int NULL,
        [ScoreMaterialId] uniqueidentifier NULL, [ScoreVoiceSkillId] uniqueidentifier NULL, [ScoredAt] datetime2 NULL;
    -- Compile the filtered index only after the new columns exist.
    EXEC(N'CREATE INDEX [IX_PracticeSubmissions_ScoreMaterialId_ScoreFileRevision_ScoreVoiceSkillId_MemberId]
        ON [PracticeSubmissions] ([ScoreMaterialId], [ScoreFileRevision], [ScoreVoiceSkillId], [MemberId])
        WHERE [ScoreVoiceSkillId] IS NOT NULL');
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261213153746_AddPracticeSubmissionScoreAnalysis', N'9.0.6');
    COMMIT;
END;
GO

IF NOT EXISTS (SELECT 1 FROM [__EFMigrationsHistory] WHERE [MigrationId] = N'20261213155208_AddChoirMembershipHistory')
BEGIN
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
    ALTER TABLE [ChoirMemberships] ADD [JoinedAt] datetime2 NULL, [MembershipHistoryJson] nvarchar(max) NULL;
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261213155208_AddChoirMembershipHistory', N'9.0.6');
    COMMIT;
END;
GO

SET NOEXEC OFF;
GO
