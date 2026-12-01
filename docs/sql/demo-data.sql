/* =====================================================================
   Harmonia — dữ liệu demo theo "Kịch bản thuyết trình & demo" bản 2026-12-01 (sinh bởi gen_demo2.py)
   ---------------------------------------------------------------------
   CHẠY TRÊN DB TRỐNG MỚI, theo thứ tự:
     1. Chạy file này lần 1: phần SCHEMA tạo toàn bộ bảng (idempotent — migration nào đã có thì bỏ qua), rồi phần
        demo dừng với lỗi "Run the API once". Trỏ connection string vào DB này, chạy API một lần để DataSeeder tạo
        role, Admin đầu tiên, loại lễ, nghi thức, vị trí trong lễ, mùa phụng vụ, system settings. File có lệnh GO:
        chạy bằng SSMS, Azure Data Studio hoặc sqlcmd.
     2. Kho nhạc (86 bài, 16 tư liệu) chép từ HarmoniaDb; file nằm trên Cloudinary nên DB mới
        phải dùng cùng tài khoản Cloudinary. Bảng Songs đã có dữ liệu thì bỏ qua phần chép, tra bài theo TÊN
        trong bảng @Song; thiếu bài nào script dừng và in tên bài thiếu.
     3. SỬA @DefenseDate rồi chạy file này lần 2. Mọi ngày giờ được tính theo ngày bảo vệ:
          @Sun0 = Chúa nhật đầu tiên SAU ngày bảo vệ (lễ 8:00 ở Demo 4)
          @Xmas = 25/12 sắp tới (sau 24/12 thì sang năm sau)
     4. Đồng bộ lịch phụng vụ trên web (cha xứ) một lần trước giờ demo.
   * Chỉ INSERT. Chạy lần 2 tự dừng. Id demo dạng de<TT>0000-0000-4000-8000-<n>; khối CLEANUP ở cuối.
   * Mật khẩu mọi tài khoản demo: Harmonia@2026  (không bắt đổi). Admin dùng tài khoản Seed__AdminEmail có sẵn.
   * Cột datetime2 lưu UTC; LiturgicalEvents.EventDate/Time là giờ Việt Nam.

   Tài khoản:
     Cha xứ           chaxu@demo.harmonia.vn
     Ca trưởng A      catruong.a@demo.harmonia.vn    Phạm Đức An   (Cecilia + Phaolô)
     Ca trưởng B      catruong.b@demo.harmonia.vn    Trần Văn Bình (Giuse)
     Minh             minh.tq@demo.harmonia.vn       Cecilia, đủ ngưỡng đề cử (bắt nhịp 23 lễ, chuyên cần ~96 %, 6 năm)
     Hùng             hung.bv@demo.harmonia.vn       Cecilia, CHƯA đủ ngưỡng (10 tháng, 3 lễ, ~60 %)
     Hà               ha.nn@demo.harmonia.vn         Cecilia, bè Alto — Demo 2 luyện tập (Lễ Ban ngày Giáng Sinh)
     Tuấn             tuan.la@demo.harmonia.vn       Cecilia, có phân công organ lễ @Sun0+7 08:00 — Demo 3 xin chuyển sang Giuse
     Lan              lan.nt@demo.harmonia.vn        chưa có ca đoàn (bè Alto)
     Phát             phat.dv@demo.harmonia.vn       chưa có ca đoàn, xin vào Phaolô 21 ngày chưa ai nhận
     Ca viên khác: SELECT Email, FullName FROM Users WHERE Email LIKE '%@demo.harmonia.vn'
   ===================================================================== */

/* ---------- SCHEMA (dotnet ef migrations script --idempotent), migration mới nhất: 20261129124815_AddLiturgicalEventCancelReason ---------- */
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

/* ---------- DỮ LIỆU DEMO ---------- */
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @DefenseDate date = '2026-12-01';   -- <<< SỬA: ngày bảo vệ, ví dụ '2027-03-15'
IF @DefenseDate IS NULL THROW 50000, 'Set @DefenseDate at the top of the file first.', 1;
DECLARE @Sun0 date = DATEADD(day, 7 - DATEDIFF(day, '19000107', @DefenseDate) % 7, @DefenseDate);
DECLARE @Xmas date = DATEFROMPARTS(YEAR(@DefenseDate) + IIF(@DefenseDate > DATEFROMPARTS(YEAR(@DefenseDate), 12, 24), 1, 0), 12, 25);
PRINT CONCAT('Defense ', @DefenseDate, ' | Demo 4 Sunday ', @Sun0, ' | Christmas ', @Xmas);

IF EXISTS (SELECT 1 FROM Users WHERE Id = 'de010000-0000-4000-8000-000000000001')
BEGIN
    PRINT 'Demo data already present - nothing inserted.';
    RETURN;
END;

-- Rows DataSeeder creates with random ids: resolve them by name
DECLARE @RoleAdmin uniqueidentifier = (SELECT Id FROM Roles WHERE Name = 'Admin');
DECLARE @RolePriest uniqueidentifier = (SELECT Id FROM Roles WHERE Name = 'ParishPriest');
DECLARE @RoleDirector uniqueidentifier = (SELECT Id FROM Roles WHERE Name = 'ChoirDirector');
DECLARE @RoleMember uniqueidentifier = (SELECT Id FROM Roles WHERE Name = 'ChoirMember');
DECLARE @AdminId uniqueidentifier = (SELECT TOP 1 Id FROM Users WHERE RoleId = @RoleAdmin AND IsActive = 1 ORDER BY CreatedAt);
DECLARE @MtSunday uniqueidentifier = (SELECT Id FROM MassTypes WHERE Name = N'Lễ Chúa nhật');
DECLARE @MtWeekday uniqueidentifier = (SELECT Id FROM MassTypes WHERE Name = N'Lễ ngày thường');
DECLARE @MtSolemnity uniqueidentifier = (SELECT Id FROM MassTypes WHERE Name = N'Lễ trọng');
DECLARE @MtVigil uniqueidentifier = (SELECT Id FROM MassTypes WHERE Name = N'Lễ vọng');
DECLARE @SlotEntrance uniqueidentifier = (SELECT Id FROM LiturgicalSlots WHERE Name = N'Nhập lễ');
DECLARE @SlotPsalm uniqueidentifier = (SELECT Id FROM LiturgicalSlots WHERE Name = N'Đáp ca');
DECLARE @SlotGospel uniqueidentifier = (SELECT Id FROM LiturgicalSlots WHERE Name = N'Tung hô Tin Mừng');
DECLARE @SlotOffertory uniqueidentifier = (SELECT Id FROM LiturgicalSlots WHERE Name = N'Dâng lễ');
DECLARE @SlotCommunion uniqueidentifier = (SELECT Id FROM LiturgicalSlots WHERE Name = N'Hiệp lễ');
DECLARE @SlotRecessional uniqueidentifier = (SELECT Id FROM LiturgicalSlots WHERE Name = N'Kết lễ');
DECLARE @SeasonChristmas uniqueidentifier = (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = 'Christmas' AND IsActive = 1);
-- Fixed ids (SkillCategoryIds, seeded by migration HasData)
DECLARE @CatVocal uniqueidentifier = 'c4829abd-bb1d-4c6c-b401-9a177a88e66a';
DECLARE @CatInstrument uniqueidentifier = '0904ad8b-87f2-46c5-9938-f6cfbf0fa70b';
DECLARE @CatSolo uniqueidentifier = '550a67bb-0393-4bc4-8fe0-d7a453871f81';
DECLARE @CatPsalm uniqueidentifier = 'a1c322c5-14af-4ca4-892a-b6e8d0eacbbd';
DECLARE @CatConducting uniqueidentifier = 'e2722720-3745-48ea-9e8e-14ec7a63907d';

DECLARE @missing nvarchar(2000) = CONCAT_WS(', ',
    IIF(@RoleAdmin IS NULL OR @RolePriest IS NULL OR @RoleDirector IS NULL OR @RoleMember IS NULL, 'Roles', NULL),
    IIF(@AdminId IS NULL, 'active Admin user', NULL),
    IIF(@MtSunday IS NULL OR @MtWeekday IS NULL OR @MtSolemnity IS NULL OR @MtVigil IS NULL, 'MassTypes', NULL),
    IIF(@SlotEntrance IS NULL OR @SlotPsalm IS NULL OR @SlotGospel IS NULL OR @SlotOffertory IS NULL OR @SlotCommunion IS NULL OR @SlotRecessional IS NULL, 'LiturgicalSlots', NULL),
    IIF(@SeasonChristmas IS NULL, 'LiturgicalSeasons Christmas', NULL),
    IIF((SELECT COUNT(*) FROM SkillCategories WHERE Id IN (@CatVocal, @CatInstrument, @CatSolo, @CatPsalm, @CatConducting)) <> 5, 'SkillCategories', NULL));
IF @missing <> '' BEGIN SET @missing = CONCAT('Run the API once on this database first (DataSeeder). Missing: ', @missing); THROW 50001, @missing, 1; END;
IF EXISTS (SELECT 1 FROM Skills WHERE IsActive = 1) OR EXISTS (SELECT 1 FROM Choirs) OR EXISTS (SELECT 1 FROM LiturgicalEvents)
    THROW 50002, 'This script expects an empty database (skills, choirs and events already exist).', 1;

BEGIN TRY
BEGIN TRANSACTION;

-- Skills: 10 rows
INSERT INTO [Skills] ([Id], [CategoryId], [Name], [Description], [IsActive], [Gender]) VALUES
  (N'de210000-0000-4000-8000-000000000001', @CatVocal, N'Giọng nữ cao', NULL, 1, 2),
  (N'de210000-0000-4000-8000-000000000002', @CatVocal, N'Giọng nữ trầm', NULL, 1, 2),
  (N'de210000-0000-4000-8000-000000000003', @CatVocal, N'Giọng nam cao', NULL, 1, 1),
  (N'de210000-0000-4000-8000-000000000004', @CatVocal, N'Giọng nam trầm', NULL, 1, 1),
  (N'de210000-0000-4000-8000-000000000005', @CatInstrument, N'Đàn organ', NULL, 1, NULL),
  (N'de210000-0000-4000-8000-000000000006', @CatInstrument, N'Đàn piano', NULL, 1, NULL),
  (N'de210000-0000-4000-8000-000000000007', @CatInstrument, N'Đàn guitar', NULL, 1, NULL),
  (N'de210000-0000-4000-8000-000000000008', @CatSolo, N'Hát đơn ca', NULL, 1, NULL),
  (N'de210000-0000-4000-8000-000000000009', @CatPsalm, N'Xướng đáp ca', NULL, 1, NULL),
  (N'de210000-0000-4000-8000-00000000000a', @CatConducting, N'Bắt nhịp', NULL, 1, NULL);

IF NOT EXISTS (SELECT 1 FROM Songs)
BEGIN
    -- Songs: 86 rows
    INSERT INTO [Songs] ([Id], [Title], [Composer], [Lyricist], [MusicalKey], [Tempo], [Notes], [IsActive], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy]) VALUES
      (N'1C624761-A3FB-499C-9AB5-AEFC2D28C119', N'The Orphan’s Prayer', N'Abrams, Harriett', N'M. G. Lewis', NULL, NULL, NULL, 1, N'2026-11-17T05:28:04.4681846', @AdminId, NULL, NULL),
      (N'CB34FE5C-245F-4E73-904F-040BA3A67766', N'Nhập lễ (1-10)', NULL, NULL, NULL, NULL, NULL, 1, N'2026-11-17T05:41:47.1703364', @AdminId, NULL, NULL),
      (N'F451EF25-F2B9-4905-ACDB-D1665350441E', N'Hãy đến mừng Xuân', N'Lm. La Thập Tự', NULL, NULL, NULL, N'Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/a-theo-thanh-le/1-nhap-le/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T02:56:45.3000932', @AdminId, N'2026-11-29T09:19:34.2120291', NULL),
      (N'F1B35707-151A-4A54-BDFE-2FA8387E372C', N'Vui lên nào', N'Lm. Giang Tâm', NULL, NULL, NULL, NULL, 1, N'2026-11-18T03:02:16.6802265', @AdminId, N'2026-11-27T10:15:47.4749751', NULL),
      (N'BDD76CAF-5509-47D5-BB69-D1C5DF6B8388', N'Mừng Các Thánh', N'Lm. Hoài Đức', NULL, NULL, NULL, N'Thể loại: Nhập lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/a-theo-thanh-le/1-nhap-le/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:03:16.0295922', @AdminId, NULL, NULL),
      (N'FAE64581-A589-49BB-9980-20049146507E', N'Lên đường về Nhà Cha', N'Mai Nguyên Vũ', NULL, NULL, NULL, N'Thể loại: Nhập lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/a-theo-thanh-le/1-nhap-le/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:03:25.2607173', @AdminId, NULL, NULL),
      (N'6D77BEC7-AFBB-4603-98D1-9F7575D9D3D3', N'Hãy lắng nghe', N'Lm. Mi Trầm', NULL, NULL, NULL, N'Thể loại: Nhập lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/a-theo-thanh-le/1-nhap-le/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:03:34.3721578', @AdminId, N'2026-11-29T09:19:40.3755604', NULL),
      (N'FE55EB63-4ACC-4253-A430-ED7CB6A5D429', N'Lễ dâng đầu năm', N'Xuân Đàn', NULL, NULL, NULL, N'Thể loại: Dâng lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/a-theo-thanh-le/2-dang-le/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:03:53.6222967', @AdminId, NULL, NULL),
      (N'4850E9E9-CE5E-4C07-A3AC-F14880EF28A0', N'Dâng lời tạ ơn', N'Phanxicô', NULL, NULL, NULL, N'Thể loại: Dâng lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/a-theo-thanh-le/2-dang-le/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:04:02.7560383', @AdminId, N'2026-11-29T09:20:02.9842789', NULL),
      (N'43C1DE1A-8C2D-472F-AA3B-AF537E897A89', N'Lễ dâng tạ ơn', N'Phạm Đức Huyến', NULL, NULL, NULL, N'Thể loại: Dâng lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/a-theo-thanh-le/2-dang-le/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:04:11.8006175', @AdminId, NULL, NULL),
      (N'B125CF25-36B0-4A2E-8AEE-B9D63D86F50C', N'Dâng tuổi xuân', N'Lm. Mi Trầm', NULL, NULL, NULL, N'Thể loại: Dâng lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/a-theo-thanh-le/2-dang-le/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:04:20.8861409', @AdminId, N'2026-11-29T09:18:59.4610802', NULL),
      (N'EFB10093-903A-47B5-86CF-244B19205B0F', N'Tấm bánh với ly rượu', N'Lm. Nguyễn Duy', NULL, NULL, NULL, N'Thể loại: Dâng lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/a-theo-thanh-le/2-dang-le/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:04:30.0643363', @AdminId, N'2026-11-29T09:20:17.4107677', NULL),
      (N'282D8C8C-25AE-48B6-A211-41C0F9E86185', N'Con vững tin nơi Ngài', N'Viễn Xứ', NULL, NULL, NULL, N'Thể loại: Hiệp lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/2025/03/02/thanh-ca-imprimatur-hiep-le/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:04:46.8635642', @AdminId, NULL, NULL),
      (N'F3CAF0D6-499A-4109-9B56-B8874AF6EA81', N'Tình Ngài 1', N'Viễn Xứ', NULL, NULL, NULL, N'Thể loại: Hiệp lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/2025/03/02/thanh-ca-imprimatur-hiep-le/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:04:55.9294723', @AdminId, N'2026-11-29T09:19:28.2048282', NULL),
      (N'7F3F3EF3-ECE2-414A-895A-9617797D629D', N'Bánh Hằng Sống', N'Thế Thông', NULL, NULL, NULL, N'Thể loại: Hiệp lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/2025/03/02/thanh-ca-imprimatur-hiep-le/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:05:05.0241132', @AdminId, N'2026-11-25T11:21:12.0751069', NULL),
      (N'D6CDBC79-23BD-4B99-B936-5971F86DA1AF', N'Dẫn con từng bước', N'Lm. Nguyễn Duy', NULL, NULL, NULL, N'Thể loại: Hiệp lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/2025/03/02/thanh-ca-imprimatur-hiep-le/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:05:14.1648094', @AdminId, N'2026-11-27T10:26:01.7353271', NULL),
      (N'32355F61-3EA3-48E8-9E4D-C62C3A8E89B7', N'Bỏ Ngài con biết theo ai?', N'Sr. Hiền Hòa', NULL, NULL, NULL, N'Thể loại: Hiệp lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/2025/03/02/thanh-ca-imprimatur-hiep-le/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:05:26.9176007', @AdminId, N'2026-11-29T09:20:22.6482763', NULL),
      (N'BD7377A0-5D05-4709-B9DF-E7794B254701', N'Ra về trong an bình', N'Lm. Kim Long', NULL, NULL, NULL, N'Thể loại: Kết lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/2025/02/24/thanh-ca-imprimatur-ket-le/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:05:44.8408065', @AdminId, N'2026-11-27T10:26:27.9811429', NULL),
      (N'71E504B1-CA27-495E-8EA5-D19B227E0243', N'Ta ra về', N'Lm. Kim Long', NULL, NULL, NULL, N'Thể loại: Kết lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/2025/02/24/thanh-ca-imprimatur-ket-le/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:05:54.0521054', @AdminId, NULL, NULL),
      (N'2EE6F07F-6F4C-4285-8FB0-EEC380D8AA87', N'Thánh lễ đã hết', N'Lm. Kim Long', NULL, NULL, NULL, N'Thể loại: Kết lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/2025/02/24/thanh-ca-imprimatur-ket-le/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:06:03.2726232', @AdminId, NULL, NULL),
      (N'E5530952-1C71-4311-A506-BE461023F398', N'Đi gieo Tin Mừng', N'Lm. Nguyễn Duy', NULL, NULL, NULL, N'Thể loại: Kết lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/2025/02/24/thanh-ca-imprimatur-ket-le/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:06:12.4853921', @AdminId, N'2026-11-27T10:25:36.9316702', NULL),
      (N'8ED4BA7F-C443-4940-8DDF-AA9F70A99415', N'Nhân chứng Phúc Âm', N'Lm. Thành Tâm', NULL, NULL, NULL, N'Thể loại: Kết lễ | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/2025/02/24/thanh-ca-imprimatur-ket-le/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:06:21.6910904', @AdminId, NULL, NULL),
      (N'7DAD2B70-6A97-4F27-A7CC-BDE2308E060C', N'Hãy tỉnh thức', N'Lm. Thành Tâm', NULL, NULL, NULL, N'Thể loại: Mùa Vọng | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/1-mua-vong/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:06:40.2001195', @AdminId, N'2026-11-29T09:19:52.4561097', NULL),
      (N'A3C5D4A9-659E-4EA1-8D30-42E6C52EC7ED', N'Đợi trông', N'Thanh Lâm (Song Mộc)', NULL, NULL, NULL, N'Thể loại: Mùa Vọng | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/1-mua-vong/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:07:17.6506355', @AdminId, N'2026-11-29T09:17:29.2177290', NULL),
      (N'2055F179-2C9A-4327-90FD-AA174B7B9A07', N'Kìa Chúa ngự đến', N'Lm. Kim Long', NULL, NULL, NULL, N'Thể loại: Mùa Vọng | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/1-mua-vong/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:07:34.2608447', @AdminId, NULL, NULL),
      (N'CE196A43-FC6C-498E-85AC-83B95FE81794', N'Nguyện trời cao', N'Lm. Kim Long', NULL, NULL, NULL, N'Thể loại: Mùa Vọng | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/1-mua-vong/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:07:50.8711258', @AdminId, NULL, NULL),
      (N'D4760DD9-17F4-4ED6-878F-C082B02DB419', N'Nước trời đã gần', N'Lm. Thành Tâm', NULL, NULL, NULL, N'Thể loại: Mùa Vọng | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/1-mua-vong/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:08:07.4431988', @AdminId, NULL, NULL),
      (N'291C637C-5442-437A-BBD9-6621D3009B13', N'Đêm tình thương', N'Lm. Thái Nguyên', NULL, NULL, NULL, N'Thể loại: Mùa Giáng Sinh | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/2-mua-giang-sinh/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:08:32.1039494', @AdminId, N'2026-11-29T09:17:37.3818292', NULL),
      (N'2E28AC1A-3A7D-4689-AA12-564757E9823F', N'Xin Ngài ở giữa chúng con', N'Sr. Trầm Hương', NULL, NULL, NULL, N'Thể loại: Mùa Giáng Sinh | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/2-mua-giang-sinh/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:08:48.7099334', @AdminId, N'2026-11-29T09:19:21.7359583', NULL),
      (N'55D1A736-9F8C-4077-BE67-B2DADB8D0BA0', N'Đêm hồng ân', N'Phùng Minh Mẫn', NULL, NULL, NULL, N'Thể loại: Mùa Giáng Sinh | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/2-mua-giang-sinh/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:09:05.3140872', @AdminId, N'2026-11-29T09:17:21.8659687', NULL),
      (N'6530FC1F-6C17-4F52-B94E-DEE640E6C807', N'Trong đêm hồng phúc', N'Phùng Minh Mẫn', NULL, NULL, NULL, N'Thể loại: Mùa Giáng Sinh | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/2-mua-giang-sinh/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:09:21.9008128', @AdminId, N'2026-11-29T09:19:12.0582016', NULL),
      (N'233C436B-308E-4DFD-9BBF-C1323D367D6D', N'Dâng Chúa trong đền thờ', N'Lm. Bùi Ninh', NULL, NULL, NULL, N'Thể loại: Mùa Giáng Sinh | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/2-mua-giang-sinh/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:09:38.4526424', @AdminId, N'2026-11-29T09:20:07.7360374', NULL),
      (N'A53FF4B9-6A2F-428E-BA8C-F5EBFAECDC09', N'Luật yêu thương', N'Lm. Nguyễn Duy', NULL, NULL, NULL, N'Thể loại: Mùa Chay | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/3-mua-chay/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:10:57.4213343', @AdminId, N'2026-11-29T09:17:03.4234248', NULL),
      (N'0AEB58A5-410D-4950-8756-4558F84B2204', N'Mẹ Sầu Bi', N'Lm. Giang Tâm', NULL, NULL, NULL, N'Thể loại: Mùa Chay | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/3-mua-chay/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:11:14.0034922', @AdminId, NULL, NULL),
      (N'1B41AC86-70A2-463F-83DB-FD88AEFE4902', N'Chút lòng son', N'Hồng Trần Phạm Đình Đài', NULL, NULL, NULL, N'Thể loại: Mùa Chay | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/3-mua-chay/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:11:30.5648624', @AdminId, NULL, NULL),
      (N'98FCC3A9-B4A2-4CB7-A72C-6840E13792C3', N'Hãy quay về', N'Xuân Hoàng, O.Cist.', NULL, NULL, NULL, N'Thể loại: Mùa Chay | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/3-mua-chay/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:11:47.1090575', @AdminId, N'2026-11-29T09:19:46.1539879', NULL),
      (N'8DE45EB7-6CB7-476D-823C-52927E55B0A7', N'Thánh Giá hiên ngang', N'Hải Triều', NULL, NULL, NULL, N'Thể loại: Mùa Chay | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/3-mua-chay/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:12:03.6558893', @AdminId, NULL, NULL),
      (N'96550E4C-F2D7-4572-8D8D-2F1AD514EF61', N'Tín thác Lòng Thương Xót Chúa', N'Dấu Chân', NULL, NULL, NULL, N'Thể loại: Mùa Phục Sinh | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/4-mua-phuc-sinh/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:12:29.4515821', @AdminId, NULL, NULL),
      (N'59577B89-73BA-4905-9D56-5C52E6A1FC5E', N'Bài ca đức tin', N'Ngọc Linh', NULL, NULL, NULL, N'Thể loại: Mùa Phục Sinh | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/4-mua-phuc-sinh/ | Phân loại tham khảo: https://www.dieuca.net/', 0, N'2026-11-18T03:12:46.0421005', @AdminId, N'2026-11-29T09:17:12.0608377', NULL),
      (N'2EFB1F99-F30F-4D95-A66C-D82D4BAEDCE7', N'Alleluia Chúa sống lại', N'Phạm Liên Hùng', NULL, NULL, NULL, N'Nguồn : https://www.dieuca.net/2026/04/alleluia-chua-da-song-lai-pham-lien-hung.html', 1, N'2026-11-18T03:13:02.6551793', @AdminId, N'2026-11-27T10:00:55.5661011', NULL),
      (N'D5C32C2A-CE03-4A6E-89EE-F2B1C9D88297', N'Này chị Maria Mađalêna', N'Lm. Xuân Thảo', NULL, NULL, NULL, N'Thể loại: Mùa Phục Sinh | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/4-mua-phuc-sinh/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:13:19.2551428', @AdminId, NULL, NULL),
      (N'390E53D1-695E-40C5-A6DB-4D509D69079F', N'Toàn thể địa cầu (Tv. 99)', N'Lm. Bùi Ninh', NULL, NULL, NULL, N'Thể loại: Mùa Phục Sinh | Nguồn chính: https://equable-orangutan-b42.notion.site/Th-nh-Ca-Imprimatur-2d8bd488e640826c8c0b818477202b39 | Đối chiếu PDF + audio: https://loinhacthanhcablog.wordpress.com/category/b-theo-mua-phung-vu/4-mua-phuc-sinh/ | Phân loại tham khảo: https://www.dieuca.net/', 1, N'2026-11-18T03:13:35.8395772', @AdminId, NULL, NULL),
      (N'1E1D7ADC-2689-4981-9CE3-B593E62A8629', N'Xin Vâng', NULL, NULL, N'Sol trưởng', NULL, N'Nguồn MuseScore:
https://musescore.com/user/128006933/scores/39816953', 1, N'2026-11-26T11:15:02.2987700', @AdminId, NULL, NULL),
      (N'72EB6209-FC05-4425-9684-64D8B60CF104', N'Đáp ca CN XIV Thường Niên – Năm B (Tv 122)', N'Ngọc Diệp', NULL, NULL, NULL, N'Đáp ca Chúa nhật XIV Thường Niên – Năm B, Thánh Vịnh 122.

Hòa âm và phối khí: Trần M. Hoàng.
Bản tham khảo gồm 53 ô nhịp, thời lượng khoảng 2:27.

Nguồn MuseScore:
https://musescore.com/user/1185421/scores/6849526', 1, N'2026-11-26T11:16:00.8952011', @AdminId, N'2026-11-26T13:37:15.0307692', NULL),
      (N'C7C5DCD0-1D82-4CEF-9839-35FB0AFF826E', N'Đấng Lạ Lùng – Đấng Mưu Luận', N'Nguyễn Chung', NULL, N'Đô trưởng', NULL, NULL, 1, N'2026-11-26T11:28:51.8436358', @AdminId, N'2026-11-26T13:37:15.0307692', NULL),
      (N'6B954313-667E-4233-8121-E09065CC8AB7', N'Máng Rơm Lòng Con', N'Nguyễn Chung', NULL, N'Sol trưởng', NULL, N'Thánh ca suy niệm về máng cỏ và việc đón Chúa ngự vào tâm hồn.
Nguồn MuseScore:
https://musescore.com/user/3893441/scores/40302183', 1, N'2026-11-26T11:33:24.7130628', @AdminId, NULL, NULL),
      (N'257B451F-6347-4D86-A521-0680026BFB46', N'Mừng Ngôi Hai Hạ Sinh', N'Bạch Vân', NULL, NULL, NULL, N'Phần phụng vụ: Ca nhập lễ. Phân loại bổ sung: Mùa Giáng Sinh. Nguồn Điệu Ca: https://www.dieuca.net/2025/10/mung-ngoi-hai-ha-sinh-bach-van.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Mừng%20Ngôi%20Hai%20Hạ%20Sinh. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca: bản Imprimatur; Ca Đoàn: MP3 + PDF đúng tên bài', 1, N'2026-11-27T11:06:01.7686620', @AdminId, NULL, NULL),
      (N'33F6191B-BAE0-4107-A478-CF7CEECF4905', N'Hoan Ca Phục Sinh', N'Nguyễn Duy', NULL, NULL, NULL, N'Phần phụng vụ: Ca nhập lễ. Phân loại bổ sung: Mùa Phục Sinh. Nguồn Điệu Ca: https://www.dieuca.net/2021/03/hoan-ca-phuc-sinh-nguyen-duy.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Hoan%20Ca%20Phục%20Sinh. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca: bản Imprimatur; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:08:34.4831877', @AdminId, NULL, NULL),
      (N'8158236D-C492-46DD-A315-EF771F299C28', N'Mừng Các Thánh', N'Hoài Đức', NULL, NULL, NULL, N'Phần phụng vụ: Ca nhập lễ. Phân loại bổ sung: Lễ Các Thánh. Nguồn Điệu Ca: https://www.dieuca.net/2017/10/mungcacthanh-hd.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Mừng%20Các%20Thánh. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca: bản Imprimatur; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:08:40.0475106', @AdminId, NULL, NULL),
      (N'87A6007C-CE65-4089-BF7B-E26229AA0DC1', N'Ave Maria', N'Thành Tâm', NULL, NULL, NULL, N'Phần phụng vụ: Ca nhập lễ. Phân loại bổ sung: Lễ Đức Mẹ. Nguồn Điệu Ca: https://www.dieuca.net/2017/09/avemaria-tt.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Ave%20Maria. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Chọn đúng bản Thành Tâm; Ca Đoàn có MP3 + PDF', 1, N'2026-11-27T11:08:58.8478363', @AdminId, NULL, NULL),
      (N'656F0170-45B4-4B9D-B0A4-D4ECB436346E', N'Đêm Thánh Vô Cùng', N'Franz Gruber; lời Việt: Hùng Lân', NULL, NULL, NULL, N'Phần phụng vụ: Ca nhập lễ. Phân loại bổ sung: Mùa Giáng Sinh. Nguồn Điệu Ca: https://www.dieuca.net/2017/11/demthanhvocung.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Đêm%20Thánh%20Vô%20Cùng. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Chọn đúng lời Việt Hùng Lân; Ca Đoàn có MP3 + PDF', 1, N'2026-11-27T11:09:03.7725132', @AdminId, NULL, NULL),
      (N'3D0DE48E-BB1A-4965-85D0-E924CB4D2B80', N'Khi Nâng Chén Tạ Ơn (Tv 115)', N'Cát Minh', NULL, NULL, NULL, N'Phần phụng vụ: Đáp ca. Phân loại bổ sung: Lễ Tạ Ơn. Nguồn Điệu Ca: https://www.dieuca.net/2020/03/thanh-vinh-115-cat-minh.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Khi%20Nâng%20Chén%20Tạ%20Ơn. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Chọn đúng Tv 115 của Cát Minh; Ca Đoàn có MP3 + PDF', 1, N'2026-11-27T11:09:11.8807750', @AdminId, NULL, NULL),
      (N'1FECCA02-47FB-474D-819E-478EFA52B3AD', N'Thánh Vịnh 120', N'Thanh Lâm', NULL, NULL, NULL, N'Phần phụng vụ: Đáp ca. Phân loại bổ sung: Chúa Nhật 29 Thường Niên C. Nguồn Điệu Ca: https://www.dieuca.net/2024/07/thanh-vinh-120-thanh-lam.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Thánh%20Vịnh%20120%20Thanh%20Lâm. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Bản Thanh Lâm; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:09:33.3565398', @AdminId, NULL, NULL),
      (N'AA10319B-BB23-4FF9-838E-771DDB758DC5', N'Thánh Vịnh 79', N'Kim Long', NULL, NULL, NULL, N'Phần phụng vụ: Đáp ca. Phân loại bổ sung: Chúa Nhật 27 Thường Niên A. Nguồn Điệu Ca: https://www.dieuca.net/2023/08/thanh-vinh-79-cn27tna-kim-long.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Thánh%20Vịnh%2079%20Kim%20Long. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Ca Đoàn: MP3 + PDF đúng tác giả Kim Long', 1, N'2026-11-27T11:10:59.6882962', @AdminId, NULL, NULL),
      (N'3650002C-0E65-4996-930D-DBE0DA0CD34E', N'THTM CN26 TNA', N'Kim Long', NULL, NULL, NULL, N'Phần phụng vụ: Tung hô Tin Mừng. Phân loại bổ sung: Chúa Nhật 26 Thường Niên A. Nguồn Điệu Ca: https://www.dieuca.net/2023/08/thanh-vinh-24-cn26tna-kim-long.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=THTM%20CN%2026%20TN%20A. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Câu xướng nằm trong bản Tv 24 Kim Long; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:11:17.1040270', @AdminId, NULL, NULL),
      (N'B8DCB221-9783-4087-B300-C063298895E1', N'THTM CN28 TNA', N'Kim Long', NULL, NULL, NULL, N'Phần phụng vụ: Tung hô Tin Mừng. Phân loại bổ sung: Chúa Nhật 28 Thường Niên A. Nguồn Điệu Ca: https://www.dieuca.net/2023/08/thanh-vinh-22-cn28tna-kim-long.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=THTM%20CN%2028%20TN%20A. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Câu xướng nằm trong bản Tv 22 Kim Long; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:11:34.4542124', @AdminId, NULL, NULL),
      (N'FC5BD1E4-1046-414C-ADD1-F100EFC852AF', N'Thánh Vịnh 121 (CN1MVA)', N'Kim Long', NULL, NULL, NULL, N'Phần phụng vụ: Đáp ca. Phân loại bổ sung: Chúa Nhật 1 Mùa Vọng A. Nguồn Điệu Ca: https://www.dieuca.net/2022/07/thanh-vinh-121-cn1mva-kim-long.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Thánh%20Vịnh%20121%20CN%201%20Mùa%20Vọng%20A. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Ca Đoàn: MP3 + PDF đúng tác giả Kim Long', 1, N'2026-11-27T11:12:09.4631548', @AdminId, NULL, NULL),
      (N'412B26C2-FB36-4796-B60E-51E2BD334C45', N'THTM CN30 TNA', N'Kim Long', NULL, NULL, NULL, N'Phần phụng vụ: Tung hô Tin Mừng. Phân loại bổ sung: Chúa Nhật 30 Thường Niên A. Nguồn Điệu Ca: https://www.dieuca.net/2023/10/tcpv-chua-nhat-30-thuong-nien-a.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=THTM%20CN%2030%20TN%20A. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Câu xướng nằm trong bản Tv 17 Kim Long; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:13:14.8157890', @AdminId, NULL, NULL),
      (N'1767E087-B5AF-4A53-8D0F-103893644DCB', N'Con Chỉ Là Tạo Vật', N'Phanxicô', NULL, NULL, NULL, N'Phần phụng vụ: Ca dâng lễ. Phân loại bổ sung: Thường Niên. Nguồn Điệu Ca: https://www.dieuca.net/2016/06/con-chi-la-tao-vat-phanxico.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Con%20Chỉ%20Là%20Tạo%20Vật. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca: bản Imprimatur; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:13:20.0323314', @AdminId, NULL, NULL),
      (N'90DB26B9-1B84-4BC5-A082-136E8B9CB488', N'Của Lễ Con Dâng', N'Nguyễn Duy', NULL, NULL, NULL, N'Phần phụng vụ: Ca dâng lễ. Phân loại bổ sung: Thường Niên. Nguồn Điệu Ca: https://www.dieuca.net/2017/08/cualecondang-nd.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Của%20Lễ%20Con%20Dâng. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca: bản Imprimatur; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:13:25.2423742', @AdminId, NULL, NULL),
      (N'771820AE-E8A3-45EF-A2ED-770335C202AA', N'Dâng 1', N'Nguyễn Duy', NULL, NULL, NULL, N'Phần phụng vụ: Ca dâng lễ. Phân loại bổ sung: Thường Niên. Nguồn Điệu Ca: https://www.dieuca.net/2015/06/dang-1-nguyen-duy.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Dâng%201%20Nguyễn%20Duy. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca: bản Imprimatur; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:13:30.6977858', @AdminId, NULL, NULL),
      (N'DED0C22D-601D-43A0-994F-6E3983BF0239', N'Lời Dâng 1', N'Nguyễn Duy', NULL, NULL, NULL, N'Phần phụng vụ: Ca dâng lễ. Phân loại bổ sung: Thường Niên. Nguồn Điệu Ca: https://www.dieuca.net/2015/06/loi-dang-1-nguyen-duy.html. Nguồn PDF/audio: https://www.cadoanthanhlinh.com.au/2021/08/?m=0. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: PDF: Điệu Ca; audio MP3: lịch hát Ca Đoàn Thánh Linh Perth', 1, N'2026-11-27T11:13:36.0591888', @AdminId, NULL, NULL),
      (N'B37928AE-5A88-4886-BF4A-7BAAC7734AEA', N'Tựa Làn Trầm Hương', N'Đỗ Vy Hạ', NULL, NULL, NULL, N'Phần phụng vụ: Ca dâng lễ. Phân loại bổ sung: Thường Niên. Nguồn Điệu Ca: https://www.dieuca.net/2022/07/tua-lan-tram-huong-do-vy-ha.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Tựa%20Làn%20Trầm%20Hương. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Ca Đoàn có nhiều bản MP3 + PDF', 1, N'2026-11-27T11:13:41.7714159', @AdminId, NULL, NULL),
      (N'5E6A54BD-B4B1-46E2-9B0F-06D3CDAA6272', N'Đôi Tay Này', N'Ân Duy', NULL, NULL, NULL, N'Phần phụng vụ: Ca dâng lễ. Phân loại bổ sung: Thường Niên. Nguồn Điệu Ca: https://www.dieuca.net/2018/06/doitaynay2.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Đôi%20Tay%20Này. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca: bản Imprimatur; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:14:06.1667194', @AdminId, NULL, NULL),
      (N'3835B90F-98F6-48FF-9788-1715A8BA9FA9', N'Bài Ca Ngàn Trùng', N'Kim Long', NULL, NULL, NULL, N'Phần phụng vụ: Ca dâng lễ. Phân loại bổ sung: Lễ Các Thánh Tử Đạo Việt Nam. Nguồn Điệu Ca: https://www.dieuca.net/2017/10/baicangantrung-kl.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Bài%20Ca%20Ngàn%20Trùng. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca xếp ca tiến lễ lễ tử đạo; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:14:11.4149825', @AdminId, NULL, NULL),
      (N'CBF5649C-80F2-4C29-B04E-2A706E044BC5', N'Kinh Hòa Bình', N'Kim Long', NULL, NULL, NULL, N'Phần phụng vụ: Ca hiệp lễ. Phân loại bổ sung: Thường Niên. Nguồn Điệu Ca: https://www.dieuca.net/2017/07/kinhhoabinh-kl.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Kinh%20Hòa%20Bình. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Bài rất quen thuộc; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:14:16.1457806', @AdminId, NULL, NULL),
      (N'8DBD4748-BC79-4503-BC12-DF31CE1BF0F9', N'Luật Yêu Thương', N'Nguyễn Duy', NULL, NULL, NULL, N'Phần phụng vụ: Ca hiệp lễ. Phân loại bổ sung: Thường Niên. Nguồn Điệu Ca: https://www.dieuca.net/2018/02/luatyeuthuong-nd.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Luật%20Yêu%20Thương. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Ca Đoàn có 2 bản MP3 + PDF', 1, N'2026-11-27T11:14:21.5766320', @AdminId, NULL, NULL),
      (N'E512DD30-1D3D-474E-BDA0-53F67E50B432', N'Đợi Trông', N'Thanh Lâm', NULL, NULL, NULL, N'Phần phụng vụ: Ca hiệp lễ. Phân loại bổ sung: Mùa Vọng. Nguồn Điệu Ca: https://www.dieuca.net/2017/09/doitrong-tl.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Đợi%20Trông. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca gợi ý ca nguyện Mùa Vọng; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:14:27.0445960', @AdminId, NULL, NULL),
      (N'9F1C2BED-B0EB-472D-A8B0-07299BF7CCD9', N'Mây Ơi Mưa Xuống', N'Nguyễn Duy', NULL, NULL, NULL, N'Phần phụng vụ: Ca hiệp lễ. Phân loại bổ sung: Mùa Vọng. Nguồn Điệu Ca: https://www.dieuca.net/2017/11/mayoimuaxuong-nd.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Mây%20Ơi%20Mưa%20Xuống. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca gợi ý ca nguyện Mùa Vọng; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:14:32.4494055', @AdminId, NULL, NULL),
      (N'F3E39697-4AB7-4303-A83D-84195E07A75F', N'Để Chúa Đến', N'Nguyễn Duy', NULL, NULL, NULL, N'Phần phụng vụ: Ca hiệp lễ. Phân loại bổ sung: Mùa Vọng. Nguồn Điệu Ca: https://www.dieuca.net/2017/09/dechuaden-nd.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Để%20Chúa%20Đến. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca: bản Imprimatur; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:14:56.8139414', @AdminId, NULL, NULL),
      (N'E77424C1-8A4A-4D8F-8731-E67F526672D7', N'Bao La Tình Chúa', N'Giang Ân', NULL, NULL, NULL, N'Phần phụng vụ: Ca hiệp lễ. Phân loại bổ sung: Lễ Tạ Ơn. Nguồn Điệu Ca: https://www.dieuca.net/2017/08/baolatinhchua-ga.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Bao%20La%20Tình%20Chúa. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca xếp hiệp lễ Tạ Ơn; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:15:02.2736669', @AdminId, NULL, NULL),
      (N'32F87E16-E746-41BE-9268-A729D10B7245', N'Chúa Là Con Đường', N'Phanxicô', NULL, NULL, NULL, N'Phần phụng vụ: Ca hiệp lễ. Phân loại bổ sung: Thường Niên. Nguồn Điệu Ca: https://www.dieuca.net/2017/08/chualaconduong-phanxico.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Chúa%20Là%20Con%20Đường. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Chọn đúng bản Phanxicô; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:15:07.0440739', @AdminId, NULL, NULL),
      (N'FDCCE3EF-AA3A-4DB0-B6B7-2E9347ECC874', N'Đồng Cỏ Tươi', N'Hùng Lân', NULL, NULL, NULL, N'Phần phụng vụ: Ca hiệp lễ. Phân loại bổ sung: Chúa Chiên Lành / Thường Niên. Nguồn Điệu Ca: https://www.dieuca.net/2021/04/dong-co-tuoi-hung-lan.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Đồng%20Cỏ%20Tươi. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca xếp hiệp lễ; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:15:12.7761268', @AdminId, NULL, NULL),
      (N'14B29E2E-4166-4F23-B591-001D8D81F512', N'Nguyện Mùa Vọng', N'Hoàng Vũ', NULL, NULL, NULL, N'Phần phụng vụ: Ca kết lễ. Phân loại bổ sung: Mùa Vọng. Nguồn Điệu Ca: https://www.dieuca.net/2023/11/tcpv-chua-nhat-4-mua-vong-abc.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Nguyện%20Mùa%20Vọng. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca xếp Tạ lễ Mùa Vọng; Ca Đoàn: 2 MP3 + PDF', 1, N'2026-11-27T11:15:18.5781129', @AdminId, NULL, NULL),
      (N'E4C71329-E527-4414-B250-DA525F79B2AC', N'Bài Ca Phục Vụ', N'Mi Trầm', NULL, NULL, NULL, N'Phần phụng vụ: Ca kết lễ. Phân loại bổ sung: Thường Niên. Nguồn Điệu Ca: https://www.dieuca.net/2022/05/bai-ca-phuc-vu-mi-tram.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Bài%20Ca%20Phục%20Vụ. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca: bản Imprimatur; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:15:24.0379323', @AdminId, NULL, NULL),
      (N'A1C6136A-385B-4BED-BD3B-E0E8772B2622', N'Tán Tụng Hồng Ân', N'Hải Linh & Vũ Đình Trác', NULL, NULL, NULL, N'Phần phụng vụ: Ca kết lễ. Phân loại bổ sung: Lễ Tạ Ơn. Nguồn Điệu Ca: https://www.dieuca.net/2017/08/tantunghongan-hlvdt.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Tán%20Tụng%20Hồng%20Ân. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca xếp Tạ lễ; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:15:46.1896437', @AdminId, NULL, NULL),
      (N'1624B63A-4F11-41AC-B268-C6ED7B3C18D5', N'Khúc Hát Tạ Ơn', N'Thy Yên', NULL, NULL, NULL, N'Phần phụng vụ: Ca kết lễ. Phân loại bổ sung: Lễ Tạ Ơn. Nguồn Điệu Ca: https://www.dieuca.net/2017/07/khuccataon-ty.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Khúc%20Hát%20Tạ%20Ơn. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca xếp Tạ lễ; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:15:50.7079976', @AdminId, NULL, NULL),
      (N'CB274E75-AAC6-4BD9-AEC5-36910F59B6C4', N'Trong An Bình', N'Nguyễn Duy', NULL, NULL, NULL, N'Phần phụng vụ: Ca kết lễ. Phân loại bổ sung: Thường Niên. Nguồn Điệu Ca: https://www.dieuca.net/2017/07/tronganbinh-nd.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Trong%20An%20Bình. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca: bản Imprimatur; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:15:55.3913042', @AdminId, NULL, NULL),
      (N'C1A5B7AF-076E-4655-98DB-97F4D5E7CCFF', N'Lễ Hết', N'Mi Trầm', NULL, NULL, NULL, N'Phần phụng vụ: Ca kết lễ. Phân loại bổ sung: Thường Niên. Nguồn Điệu Ca: https://www.dieuca.net/2017/07/lehet-mt.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Lễ%20Hết. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca: bản Imprimatur; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:16:02.9477935', @AdminId, NULL, NULL),
      (N'EF2787AE-400D-4AF4-898A-214FC76AF03B', N'Thắp Sáng Trong Con', N'Trầm Hương', NULL, NULL, NULL, N'Phần phụng vụ: Ca kết lễ. Phân loại bổ sung: Thường Niên. Nguồn Điệu Ca: https://www.dieuca.net/2017/03/thap-sang-trong-con-tram-huong.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Thắp%20Sáng%20Trong%20Con. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca: bản Imprimatur; Ca Đoàn: nhiều MP3 + PDF', 1, N'2026-11-27T11:16:08.5383067', @AdminId, NULL, NULL),
      (N'608D383F-DDA8-4D8E-941F-6951C70B56DB', N'Anh Hùng Việt Nam', N'Kim Long', NULL, NULL, NULL, N'Phần phụng vụ: Ca nhập lễ. Phân loại bổ sung: Lễ Các Thánh Tử Đạo Việt Nam. Nguồn Điệu Ca: https://www.dieuca.net/2017/10/anhhungvietnam-kl.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Anh%20Hùng%20Việt%20Nam. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca: bản Imprimatur; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:16:42.3884537', @AdminId, NULL, NULL),
      (N'41E8F493-59FF-4755-AB74-D6612560D26D', N'Khúc Ca Lên Đền', N'Giang Ân', NULL, NULL, NULL, N'Phần phụng vụ: Ca nhập lễ. Phân loại bổ sung: Thường Niên. Nguồn Điệu Ca: https://www.dieuca.net/2024/09/khuc-ca-len-den-giang-an.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Khúc%20Ca%20Lên%20Đền. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Điệu Ca: bản Imprimatur; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:16:47.3351038', @AdminId, NULL, NULL),
      (N'341878F0-581B-41AA-B48D-BF4FEC3BE138', N'Thánh Vịnh 127', N'Thanh Lâm', NULL, NULL, NULL, N'Phần phụng vụ: Đáp ca. Phân loại bổ sung: Hôn phối / Gia đình. Nguồn Điệu Ca: https://www.dieuca.net/2021/09/thanh-vinh-127b-thanh-lam.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Thánh%20Vịnh%20127%20Thanh%20Lâm. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Ca Đoàn ghi rõ nguồn Điệu Ca; MP3 + PDF', 1, N'2026-11-27T11:16:52.6990091', @AdminId, NULL, NULL),
      (N'5A39F403-1657-4255-875C-311C0018F353', N'Thánh Vịnh 17 (CN31TNB)', N'Kim Long', NULL, NULL, NULL, N'Phần phụng vụ: Đáp ca. Phân loại bổ sung: Chúa Nhật 31 Thường Niên B. Nguồn Điệu Ca: https://www.dieuca.net/2023/08/thanh-vinh-17-cn31tnb-kim-long.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=Thánh%20Vịnh%2017%20CN%2031%20TN%20B. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Ca Đoàn: MP3 + PDF đúng tác giả Kim Long', 1, N'2026-11-27T11:16:57.4654326', @AdminId, NULL, NULL),
      (N'CEA5BD07-5BFF-4730-BEF9-8FE010C006AE', N'THTM CN27 TNA', N'Kim Long', NULL, NULL, NULL, N'Phần phụng vụ: Tung hô Tin Mừng. Phân loại bổ sung: Chúa Nhật 27 Thường Niên A. Nguồn Điệu Ca: https://www.dieuca.net/2023/08/thanh-vinh-79-cn27tna-kim-long.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=THTM%20CN%2027%20TN%20A. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Câu xướng nằm trong bản Tv 79 Kim Long; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:17:03.1204631', @AdminId, NULL, NULL),
      (N'01019B65-1C4D-4888-B402-EAB8FBF05654', N'THTM CN29 TNA', N'Kim Long', NULL, NULL, NULL, N'Phần phụng vụ: Tung hô Tin Mừng. Phân loại bổ sung: Chúa Nhật 29 Thường Niên A. Nguồn Điệu Ca: https://www.dieuca.net/2023/08/thanh-vinh-95-cn29tna-kim-long.html. Nguồn PDF/audio: https://cadoan.net/baihat.php?op=search&sn=on&ss=on&text=THTM%20CN%2029%20TN%20A. MIDI/MusicXML: Chưa xác minh. Ghi chú nguồn: Câu xướng nằm trong bản Tv 95 Kim Long; Ca Đoàn: MP3 + PDF', 1, N'2026-11-27T11:17:08.6667149', @AdminId, NULL, NULL);
    -- MusicMaterials: 16 rows
    INSERT INTO [MusicMaterials] ([Id], [SongId], [MaterialType], [Title], [FileName], [FileSizeBytes], [TargetSkillId], [IsActive], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [FilePublicId], [LyricsText], [PlaybackAudioPublicId], [PlaybackDurationSeconds], [PlaybackInstrument], [PlaybackNotesPublicId], [PlaybackAudioSha256], [ScoreRevision], [ScoreSha256], [AudioDurationSeconds], [FileRevision], [PlaybackNotesSha256]) VALUES
      (N'DA048B24-576B-4F1D-8E90-D4661CC875BF', N'1C624761-A3FB-499C-9AB5-AEFC2D28C119', 4, N'lc6583966', N'lc6583966.mxl', 14309, NULL, 1, N'2026-11-17T05:28:36.1748739', @AdminId, NULL, NULL, N'harmonia/music-materials/interactive-score/37851727-4a2b-48d1-a7fc-10730a195944.mxl', NULL, N'harmonia/music-materials/playback/426227b4-ae79-45b8-be05-f8d9fbaa9c79.wav', 158.1956916099773, 0, N'harmonia/music-materials/playback/80727d32-f2f8-450b-a1ff-995e2cb6f8f8.json', N'7124f00215a4b5451499e32192c820486671c135e31b2dc71f0c1ea0697d4223', 1, N'41ca1fa445abcfca7e8351d1509fe7034d4095430c2f37457417a649667e1a0c', NULL, 1, N'5ded6e1e27fbe9720d75ac3925e6975ef465c17ad088048bfcb90098366c25d0'),
      (N'8BB2AD31-C846-405F-A0A1-2B243B86EC7A', N'CB34FE5C-245F-4E73-904F-040BA3A67766', 4, N'Nhap-le-UTF8', N'Nhap-le-UTF8.musicxml', 535200, NULL, 1, N'2026-11-17T05:42:29.8255353', @AdminId, NULL, NULL, N'harmonia/music-materials/interactive-score/88b6f261-6940-4953-90c6-9325512def65.musicxml', NULL, N'harmonia/music-materials/playback/d7a71ede-b198-4b10-a068-efa17dfcc14e.wav', 298.7812698412698, 0, N'harmonia/music-materials/playback/5c68f142-22bc-437e-bfc1-e62b12f5a4fb.json', N'82e8c381fc873974c74a3beca0e7ef536bba88ce7e6387d53b6bb646faaf523a', 1, N'2d301d1ab26de2661d848c3b86f84be37339fde594841fdb6f10543609c8efbb', NULL, 1, N'3ad47c334b697ae7f31f108f58ea341b29b4fe34c85a9724b22e3caf434cb714'),
      (N'C950FCC8-11A6-4B5F-8CF3-C72FA139470C', N'CB34FE5C-245F-4E73-904F-040BA3A67766', 0, N'music-sheet', N'music-sheet.pdf', 405523, NULL, 1, N'2026-11-19T13:34:00.8178094', @AdminId, NULL, NULL, N'harmonia/music-materials/sheet-music/1bd3945a-cb4b-4c4e-b872-1db8ccbf2bb3.pdf', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 1, NULL),
      (N'D49C5CDE-8C32-4E86-B8E5-BAD347BC04A7', N'72EB6209-FC05-4425-9684-64D8B60CF104', 0, N'Bản nhạc đáp ca – Tv 122', N'dap-ca-cnxivtnb-tv-122.pdf', 47963, NULL, 1, N'2026-11-26T11:16:48.1396694', @AdminId, NULL, NULL, N'harmonia/music-materials/sheet-music/701eb40a-eaef-40d1-802d-43723d0ee96c.pdf', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 1, NULL),
      (N'DB12F436-833A-4F9A-B8A4-5664F40703DB', N'72EB6209-FC05-4425-9684-64D8B60CF104', 4, N'Bản tương tác – Đáp ca Tv 122', N'dap-ca-cnxivtnb-tv-122.mxl', 6041, NULL, 1, N'2026-11-26T11:17:24.5692506', @AdminId, NULL, NULL, N'harmonia/music-materials/interactive-score/34c0f8a7-9aff-45e7-9c9b-a39d725a3b98.mxl', NULL, N'harmonia/music-materials/playback/6b62b107-8c01-4df3-9154-778992a6901c.wav', 147.7143310657596, 0, N'harmonia/music-materials/playback/bd82afc9-bf2f-490f-ab75-3b01acc3a35c.json', N'b276a279ffb80ceea1a82c257bbe263207e1f5d07442252561d09d3f4f6b328e', 1, N'8ef3bbabdb4876667422572d08c3c5fa5459ed7c7c95afbf6bf064e024f29506', NULL, 1, N'5855345e8f2e3f1aac9c4d697b76e11cc36ae1183cc777c0fe29f0ac0bc6d01a'),
      (N'F54736DF-2FBF-41B8-84E6-07B267772D28', N'C7C5DCD0-1D82-4CEF-9839-35FB0AFF826E', 4, N'Bản tương tác piano – Đấng Lạ Lùng', N'dang-la-lung-dang-muu-luan-nguyen-chung.mxl', 4751, NULL, 1, N'2026-11-26T11:29:19.0427225', @AdminId, NULL, NULL, N'harmonia/music-materials/interactive-score/34014f52-da83-4d98-9fc2-8f03c4a0dab7.mxl', NULL, N'harmonia/music-materials/playback/f777f994-6016-4343-8198-cd0ddfe79bbd.wav', 33.75002267573697, 0, N'harmonia/music-materials/playback/7fadd1e9-3922-4e21-aaec-76d53445f2b7.json', N'776afc00352bc720255236567ce99a4f5afc35f6bfda253b12053595f91134d5', 1, N'5e8136c2bacea87ec60daabf60ce87cbbcffc9d668a88babd36e19c12225b333', NULL, 1, N'22322aad1fa01b7c44becaacb4f689500bec70898f32f23b13bfbf8d82641649'),
      (N'E18AD269-DF98-455B-B8FD-47BE4D706B44', N'6B954313-667E-4233-8121-E09065CC8AB7', 4, N'Bản tương tác piano – Máng Rơm Lòng Con', N'mang-rom-long-con-nguyen-chung.mxl', 6242, NULL, 1, N'2026-11-26T11:33:48.7361362', @AdminId, NULL, NULL, N'harmonia/music-materials/interactive-score/35a941ba-dfb9-4d16-b503-c6bf46a85db6.mxl', NULL, N'harmonia/music-materials/playback/78944f39-d095-424d-81d1-7039b6a45ba4.wav', 121.1176870748299, 0, N'harmonia/music-materials/playback/dcd4c3fd-864f-4579-993a-b9c46cb29c5b.json', N'7dcacfe5e72d619a724fdebb2efbc96fb6fd5378c3cbaecefc7678ca1764d92b', 1, N'34516afb8060640748ca869449f3df1121a5f4f7381589043536b34a4f45a656', NULL, 1, N'f616e4df54b35d9ec882833d27b1ff521ebe551dce6c4201b510f3578d57b582'),
      (N'45F5FC0B-79C1-41EB-9E1E-F841A16597F9', N'2EFB1F99-F30F-4D95-A66C-D82D4BAEDCE7', 1, N'Lời Alleluia Chúa sống lại', NULL, NULL, NULL, 1, N'2026-11-26T11:45:26.3258564', @AdminId, NULL, NULL, NULL, N'ĐK: Al-le-lu-ia, Al-le-lu-ia. Al-le-lu-ia, Al-le-lu-ia. 
1. Chúa đã sống lại rồi Al-le-lu-ia. Vui lên đoàn dân mới Al-le-lu-ia. 

2. Chúa cứu rỗi mọi người Al-le-lu-ia. Vui lên loài người ơi Al-le-lu-ia. 

3. Ánh sáng đã lên rồi Al-le-lu-ia. Lui xa ngàn đêm tối Al-le-lu-ia. 

4. Chúa hướng dẫn mọi người Al-le-lu-ia. Đi lên đường cứu rỗi Al-le-lu-ia. 

5. Hãy tiến bước theo Người Al-le-lu-ia. Đi lên đường sống mới Al-le-lu-ia. 

6. Tiến bước với dân Người Al-le-lu-ia. Đi xây đời sống mới Al-le-lu-ia. 

Nguồn: https://www.dieuca.net/2026/04/alleluia-chua-da-song-lai-pham-lien-hung.html', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 1, NULL),
      (N'E4E7B3DC-2E1C-4FB1-BB43-A7785FDF2F9C', N'2EFB1F99-F30F-4D95-A66C-D82D4BAEDCE7', 0, N'Alleluia Chua Da Song Lai - Pham Lien Hung', N'Alleluia Chua Da Song Lai - Pham Lien Hung.pdf', 47563, NULL, 1, N'2026-11-27T10:01:15.4321952', @AdminId, NULL, NULL, N'harmonia/music-materials/sheet-music/1999fa8f-c162-46bb-abbe-97a3f20ac474.pdf', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 1, NULL),
      (N'4F13ADBB-5AF0-4768-8930-9B5F42F93AF0', N'2EFB1F99-F30F-4D95-A66C-D82D4BAEDCE7', 2, N'Alleluia Chua Da Song Lai - Pham Lien Hung', N'Alleluia Chua Da Song Lai - Pham Lien Hung.mp3', 373929, NULL, 1, N'2026-11-27T10:01:25.7564565', @AdminId, NULL, NULL, N'harmonia/music-materials/sample-audio/46865000-af44-4bbf-b1ef-df8b6dd5c3ed.mp3', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 27.455, 1, NULL),
      (N'27D02BF6-0941-4B99-8C3A-B9F6C0C23F5C', N'F1B35707-151A-4A54-BDFE-2FA8387E372C', 1, N'Lời Vui lên nào', NULL, NULL, NULL, 1, N'2026-11-27T10:16:24.1899045', @AdminId, NULL, NULL, NULL, N'ĐK: Gaudete! Gaudete! Christus est natus. Ex Maria virgine, gaudete! 
(Vui lên nào! Đây Đấng Cứu Thế sinh ra làm người. Làm con Nữ Trinh Maria, vui mừng lên!) 

1a. Tempus adest gratiae, hoc quod optabamus; carmina leatitiea devote reddamus. 

1b. Đây đến thời ân sủng vinh quang chúng ta hằng mãi đợi chờ. 
Nào cùng dâng lời ca hoan hỉ hỡi đoàn tín hữu vui lên! 

2a. Deus homo factus est, natura mirante; mundus renovatus est a Christo regmante. 

2b. Đây Vua Trời đã hoá con người cúi mình hạ sinh lạ lùng, 
Này trần gian được ơn đổi mới Chúa là Vua đến ngàn đời. 

3a. Ezechi elis porta clausa per transitur; unde lux est orta, salus invenitur. 

3b. Sau bao thời cánh cửa thiên đàng khép chặt giờ đã mở rồi: 
Để trần gian được ánh sáng mới khơi nguồn cứu thoát muôn đời. 

4a. Ergo nostra contio psallat iam in lustro; Benedicat Domino: salus regi nostro. 

4b. Ta vui mừng cùng đến hát vang muôn khúc nhạc vui rạng ngời 
Cùng ngợi khen quyền năng Thiên Chúa kính chào Thượng Đế muôn dân! 

Nguồn: https://www.dieuca.net/2024/10/vui-len-nao-gaudete-giang-tam.html?utm_source=chatgpt.com', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 1, NULL),
      (N'51A08C86-FC8A-46D4-B424-BF8681CDF58B', N'F1B35707-151A-4A54-BDFE-2FA8387E372C', 0, N'Vui Len Nao (Gaudete) - Giang Tam', N'Vui Len Nao (Gaudete) - Giang Tam.pdf', 56705, NULL, 1, N'2026-11-27T10:20:06.6861338', @AdminId, NULL, NULL, N'harmonia/music-materials/sheet-music/9fd37dc2-94ee-4e4a-9934-a6994ea6c5c6.pdf', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 1, NULL),
      (N'3286D462-844B-4334-9794-558CC8520013', N'BDD76CAF-5509-47D5-BB69-D1C5DF6B8388', 1, N'Lời Mừng Các Thánh', NULL, NULL, NULL, 1, N'2026-11-27T10:22:22.4959233', @AdminId, NULL, NULL, NULL, N'ĐK: Hào quang Thiên Quốc tươi sáng vô cùng! Nhạc ca Thiên Quốc ngây ngất vô cùng! Bên Chúa vinh quang Thần Thánh vui mừng. Bảo Toà triều thiên chứng minh toàn công. 

1. Trần gian không đường, đàn không tiếng ca, Trần thế không điệu nhạc, không tứ thơ. Mong tượng trưng diễn đạt được nơi trường xuân, Nơi nhạc thơ quyến hồn, đàn ca Thần Thánh ngân. Một nơi không còn thời gian ước mơ, Và hết kinh hoàng sầu bi lắng lo. Các Thánh ngắm chầu nhan Chúa không lúc rời. Đức kính mến nguyên tuyền không còn nhạt phai. 

2. Ngàn dân trên đời cùng vang tiếng lên, Thần Thánh Thiên Đàng ngợi khen Chúa trên. Nơi tòa cao Chúa Trời thưởng công đoàn con, Không kể muôn thế hệ cùng chung lòng sắt son. Vì bao công nghiệp, vì bao hy sinh, Vì chí trung thành thờ Cha chí linh. Thắm nét chữ vàng ghi sách thiêng cõi trời, Với tích thánh gương lành cho người đời soi.

Nguồn: https://www.dieuca.net/2017/10/mungcacthanh-hd.html', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 1, NULL),
      (N'D0DF8106-0BC1-4A03-8026-53117714D15A', N'BDD76CAF-5509-47D5-BB69-D1C5DF6B8388', 0, N'430. Mung Cac Thanh - Hoai Duc', N'430. Mung Cac Thanh - Hoai Duc.pdf', 104901, NULL, 1, N'2026-11-27T10:23:04.7958953', @AdminId, NULL, NULL, N'harmonia/music-materials/sheet-music/84420993-e35e-46ae-83f5-23331d34ffe2.pdf', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 1, NULL),
      (N'FF79DA71-EDF2-4420-8E7E-B18DE39115F3', N'6B954313-667E-4233-8121-E09065CC8AB7', 1, N'Lời Máng Rơm Lòng Con', NULL, NULL, NULL, 1, N'2026-11-27T10:29:39.9356467', @AdminId, NULL, NULL, NULL, N'Bết-lê-hem muôn vì sao sáng,
Chúa giáng sinh nơi máng rơm nghèo.
Không ngai vàng chẳng lụa là gấm vóc,
Vua thiên đàng đến giữa chốn nhân gian.

Máng rơm kia đón Vua hiển vinh,
Chẳng vàng bạc chẳng cao sang,
Con ngẫm suy lòng mình sao bé nhỏ,
Ước được Ngài ngự mãi trong tâm linh.

Lòng con đây xin Chúa ngự vào,
Ban bình an ơn phước dạt dào.
Như máng rơm đón Ngài đêm thánh ấy,
Con xin Ngài ở mãi trong tâm con.

Con dâng Ngài trọn cả đời con.', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 1, NULL),
      (N'920AA159-AD52-4152-8758-A2FE3520FB20', N'87A6007C-CE65-4089-BF7B-E26229AA0DC1', 1, N'Lời Ave Maria', NULL, NULL, NULL, 1, N'2026-11-29T09:13:34.8685795', @AdminId, NULL, NULL, NULL, N'1. Xin hát dâng Mẹ lời chào xưa khi Thiên Sứ loan tin: 
Ave Maria! Hãy vui mừng Thiên Chúa thương ở cùng. 
Vinh phúc cho Bà tràn đầy ơn được Thiên Chúa thương đến. 
Đấng Bà sẽ sinh ra là Con Chúa chí tôn quyền năng.
ĐK: Ave Ave Maria! Hãy vui mừng! Hỡi Nữ Trinh. 
Ave Ave Maria! Hỡi Nữ Trinh đẹp xinh.
2. Xin hát khen Mẹ là kỳ công của Thiên Chúa uy phong. 
Không ai trên đời này vết nguyên tội không nhiễm lây lạ lùng. 
Xin kết dâng Mẹ một tràng hoa “Ave Maria”. 
Hỡi Mẹ Chúa cao sang nguyện thương giúp chúng con lầm than.
3. Xưa với Con Mẹ, Mẹ hiệp công dâng lễ tế Chiên Con. 
Nay chốn thiên cung kia Chúa thưởng công cho hiển vinh xác hồn. 
Xin hát khen Mẹ ngàn lời ca cùng muôn muôn chư thánh. 
Kính Mừng Nữ Trinh Vương đầy ơn phúc đến muôn đời luôn.

Nguồn: https://www.dieuca.net/2017/09/avemaria-tt.html', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 1, NULL);
    -- SongInstrumentRequirements: 3 rows
    INSERT INTO [SongInstrumentRequirements] ([Id], [SongId], [SkillId], [IsMandatory], [RequiredCount]) VALUES
      (N'F2A48400-60CA-43F8-C98D-08DF4BAF1971', N'72EB6209-FC05-4425-9684-64D8B60CF104', N'de210000-0000-4000-8000-000000000006', 0, 1),
      (N'52FB7683-80A6-41E7-C98E-08DF4BAF1971', N'C7C5DCD0-1D82-4CEF-9839-35FB0AFF826E', N'de210000-0000-4000-8000-000000000006', 1, 1),
      (N'5022062A-5F23-4188-C98F-08DF4BAF1971', N'6B954313-667E-4233-8121-E09065CC8AB7', N'de210000-0000-4000-8000-000000000006', 0, 1);
    -- SongClassifications: 83 rows
    INSERT INTO [SongClassifications] ([Id], [SongId], [TargetType], [TargetId]) VALUES
      (N'C7BC0DAB-80C0-4E70-56D2-08DF4C6F96A0', N'14B29E2E-4166-4F23-B591-001D8D81F512', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'Advent' AND IsActive = 1)),
      (N'CDE104CF-9443-4EA7-570E-08DF4C6F96A0', N'14B29E2E-4166-4F23-B591-001D8D81F512', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Kết lễ')),
      (N'7D46BB95-01B0-457F-56A0-08DF4C6F96A0', N'257B451F-6347-4D86-A521-0680026BFB46', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'Christmas' AND IsActive = 1)),
      (N'968C7EEC-9F51-491F-56A2-08DF4C6F96A0', N'257B451F-6347-4D86-A521-0680026BFB46', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Nhập lễ')),
      (N'B1EABDD0-4778-403A-56FF-08DF4C6F96A0', N'5E6A54BD-B4B1-46E2-9B0F-06D3CDAA6272', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'B6E4B501-9CA2-46F1-5700-08DF4C6F96A0', N'5E6A54BD-B4B1-46E2-9B0F-06D3CDAA6272', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Dâng lễ')),
      (N'1FCD97F5-0050-4BD7-56C9-08DF4C6F96A0', N'9F1C2BED-B0EB-472D-A8B0-07299BF7CCD9', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'Advent' AND IsActive = 1)),
      (N'32DBC6A1-ED29-4442-5707-08DF4C6F96A0', N'9F1C2BED-B0EB-472D-A8B0-07299BF7CCD9', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Hiệp lễ')),
      (N'65D85EE3-94CD-41FB-56F5-08DF4C6F96A0', N'1767E087-B5AF-4A53-8D0F-103893644DCB', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'262B7F19-1407-40D5-56F6-08DF4C6F96A0', N'1767E087-B5AF-4A53-8D0F-103893644DCB', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Dâng lễ')),
      (N'1113CA18-2B31-449D-56F7-08DF4C6F96A0', N'90DB26B9-1B84-4BC5-A082-136E8B9CB488', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'CD2D04C1-889D-4A50-56F8-08DF4C6F96A0', N'90DB26B9-1B84-4BC5-A082-136E8B9CB488', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Dâng lễ')),
      (N'62B24B64-4D05-44C2-5701-08DF4C6F96A0', N'3835B90F-98F6-48FF-9788-1715A8BA9FA9', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Dâng lễ')),
      (N'BC9B2B39-115F-4B05-5717-08DF4C6F96A0', N'EF2787AE-400D-4AF4-898A-214FC76AF03B', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'84C21365-F991-496A-5718-08DF4C6F96A0', N'EF2787AE-400D-4AF4-898A-214FC76AF03B', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Kết lễ')),
      (N'CFE6614B-B11B-44B1-5702-08DF4C6F96A0', N'CBF5649C-80F2-4C29-B04E-2A706E044BC5', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'870BFEE2-08A6-4182-5703-08DF4C6F96A0', N'CBF5649C-80F2-4C29-B04E-2A706E044BC5', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Hiệp lễ')),
      (N'91307923-66CA-4FEB-570C-08DF4C6F96A0', N'FDCCE3EF-AA3A-4DB0-B6B7-2E9347ECC874', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'E12168D2-DAC9-4E85-570D-08DF4C6F96A0', N'FDCCE3EF-AA3A-4DB0-B6B7-2E9347ECC874', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Hiệp lễ')),
      (N'01203C57-7D8D-4DF4-569C-08DF4C6F96A0', N'F1B35707-151A-4A54-BDFE-2FA8387E372C', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'Christmas' AND IsActive = 1)),
      (N'59C0B77A-C8A0-43FF-569D-08DF4C6F96A0', N'F1B35707-151A-4A54-BDFE-2FA8387E372C', 1, (SELECT Id FROM MassTypes WHERE Name = N'Lễ trọng')),
      (N'3A7D287A-6E49-4F54-569F-08DF4C6F96A0', N'F1B35707-151A-4A54-BDFE-2FA8387E372C', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Nhập lễ')),
      (N'1ECCE365-82B7-47A5-5719-08DF4C6F96A0', N'5A39F403-1657-4255-875C-311C0018F353', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'D05C8933-C6A4-4D88-56E3-08DF4C6F96A0', N'5A39F403-1657-4255-875C-311C0018F353', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Đáp ca')),
      (N'6B6C1AF3-2037-43DE-5BC6-08DF4BAF1970', N'C7C5DCD0-1D82-4CEF-9839-35FB0AFF826E', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'Christmas' AND IsActive = 1)),
      (N'02C3437B-50C5-4E1E-5BC7-08DF4BAF1970', N'C7C5DCD0-1D82-4CEF-9839-35FB0AFF826E', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Nhập lễ')),
      (N'3596BD1B-E9E4-48BB-5BC8-08DF4BAF1970', N'C7C5DCD0-1D82-4CEF-9839-35FB0AFF826E', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Kết lễ')),
      (N'C1F76AF7-DF80-45FD-5713-08DF4C6F96A0', N'CB274E75-AAC6-4BD9-AEC5-36910F59B6C4', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'31A6C740-3050-4B3F-5714-08DF4C6F96A0', N'CB274E75-AAC6-4BD9-AEC5-36910F59B6C4', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Kết lễ')),
      (N'4ECBAA77-2228-444F-571A-08DF4C6F96A0', N'1FECCA02-47FB-474D-819E-478EFA52B3AD', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'42045D63-F6B5-4FBE-56AB-08DF4C6F96A0', N'1FECCA02-47FB-474D-819E-478EFA52B3AD', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Đáp ca')),
      (N'2792C816-37A1-45E6-56F3-08DF4C6F96A0', N'412B26C2-FB36-4796-B60E-51E2BD334C45', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'FCCD19F3-6257-440B-56F4-08DF4C6F96A0', N'412B26C2-FB36-4796-B60E-51E2BD334C45', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Tung hô Tin Mừng')),
      (N'2B616283-320D-4BF7-56C7-08DF4C6F96A0', N'E512DD30-1D3D-474E-BDA0-53F67E50B432', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'Advent' AND IsActive = 1)),
      (N'0550AF08-3705-4610-5706-08DF4C6F96A0', N'E512DD30-1D3D-474E-BDA0-53F67E50B432', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Hiệp lễ')),
      (N'E516E1C4-CCF1-483C-5BC3-08DF4BAF1970', N'72EB6209-FC05-4425-9684-64D8B60CF104', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'D747FE8E-0706-4ACC-5BC4-08DF4BAF1970', N'72EB6209-FC05-4425-9684-64D8B60CF104', 1, (SELECT Id FROM MassTypes WHERE Name = N'Lễ Chúa nhật')),
      (N'D8F553E4-BA88-494D-5BC5-08DF4BAF1970', N'72EB6209-FC05-4425-9684-64D8B60CF104', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Đáp ca')),
      (N'A4593EDF-3811-409F-56DE-08DF4C6F96A0', N'608D383F-DDA8-4D8E-941F-6951C70B56DB', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Nhập lễ')),
      (N'80A3988F-4D80-451D-56FB-08DF4C6F96A0', N'DED0C22D-601D-43A0-994F-6E3983BF0239', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'3B3474DA-4DF4-4F84-56FC-08DF4C6F96A0', N'DED0C22D-601D-43A0-994F-6E3983BF0239', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Dâng lễ')),
      (N'E358671D-3128-4B3E-56F9-08DF4C6F96A0', N'771820AE-E8A3-45EF-A2ED-770335C202AA', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'8ADA79BB-BF1D-4421-56FA-08DF4C6F96A0', N'771820AE-E8A3-45EF-A2ED-770335C202AA', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Dâng lễ')),
      (N'EA3E6FCB-6448-46CB-56EC-08DF4C6F96A0', N'AA10319B-BB23-4FF9-838E-771DDB758DC5', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'907F2487-B945-45EA-56AD-08DF4C6F96A0', N'AA10319B-BB23-4FF9-838E-771DDB758DC5', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Đáp ca')),
      (N'594A7334-D939-4F52-56FD-08DF4C6F96A0', N'B37928AE-5A88-4886-BF4A-7BAAC7734AEA', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'5E975D63-E4B6-404B-56FE-08DF4C6F96A0', N'B37928AE-5A88-4886-BF4A-7BAAC7734AEA', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Dâng lễ')),
      (N'9BEE50E9-76DB-4476-56CB-08DF4C6F96A0', N'F3E39697-4AB7-4303-A83D-84195E07A75F', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'Advent' AND IsActive = 1)),
      (N'D7BA8B1A-FBF9-49DF-5708-08DF4C6F96A0', N'F3E39697-4AB7-4303-A83D-84195E07A75F', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Hiệp lễ')),
      (N'DBA1D866-8155-4F1C-56EF-08DF4C6F96A0', N'CEA5BD07-5BFF-4730-BEF9-8FE010C006AE', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'28414F92-2D6F-4B03-56F0-08DF4C6F96A0', N'CEA5BD07-5BFF-4730-BEF9-8FE010C006AE', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Tung hô Tin Mừng')),
      (N'9106BCCE-F9DC-4C61-5715-08DF4C6F96A0', N'C1A5B7AF-076E-4655-98DB-97F4D5E7CCFF', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'26EA4820-8C8A-4C8D-5716-08DF4C6F96A0', N'C1A5B7AF-076E-4655-98DB-97F4D5E7CCFF', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Kết lễ')),
      (N'ECB1B19B-06D0-483A-570A-08DF4C6F96A0', N'32F87E16-E746-41BE-9268-A729D10B7245', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'F973C7F9-B06C-4FED-570B-08DF4C6F96A0', N'32F87E16-E746-41BE-9268-A729D10B7245', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Hiệp lễ')),
      (N'444075B4-5BB3-4E15-56E1-08DF4C6F96A0', N'341878F0-581B-41AA-B48D-BF4FEC3BE138', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Đáp ca')),
      (N'0001A8F9-4EB0-4A19-56E8-08DF4C6F96A0', N'B8DCB221-9783-4087-B300-C063298895E1', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'F047AE56-B9C4-49C9-56E9-08DF4C6F96A0', N'B8DCB221-9783-4087-B300-C063298895E1', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Tung hô Tin Mừng')),
      (N'FF14FDE1-E0CE-4D00-5712-08DF4C6F96A0', N'1624B63A-4F11-41AC-B268-C6ED7B3C18D5', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Kết lễ')),
      (N'90DF150A-5EBA-4846-56EA-08DF4C6F96A0', N'33F6191B-BAE0-4107-A478-CF7CEECF4905', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'Easter' AND IsActive = 1)),
      (N'29C34482-2991-4404-56A4-08DF4C6F96A0', N'33F6191B-BAE0-4107-A478-CF7CEECF4905', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Nhập lễ')),
      (N'37F87CA7-7C14-4FB7-56A7-08DF4C6F96A0', N'656F0170-45B4-4B9D-B0A4-D4ECB436346E', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'Christmas' AND IsActive = 1)),
      (N'3EBB0105-D79A-4B74-56A8-08DF4C6F96A0', N'656F0170-45B4-4B9D-B0A4-D4ECB436346E', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Nhập lễ')),
      (N'35B836A3-AA54-4C5B-56EB-08DF4C6F96A0', N'41E8F493-59FF-4755-AB74-D6612560D26D', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'015A6C83-3B29-4331-56E0-08DF4C6F96A0', N'41E8F493-59FF-4755-AB74-D6612560D26D', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Nhập lễ')),
      (N'40467115-A516-4770-570F-08DF4C6F96A0', N'E4C71329-E527-4414-B250-DA525F79B2AC', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'7E0D6973-C03C-478C-5710-08DF4C6F96A0', N'E4C71329-E527-4414-B250-DA525F79B2AC', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Kết lễ')),
      (N'E4DEAAE1-1C6D-4B83-56ED-08DF4C6F96A0', N'3650002C-0E65-4996-930D-DBE0DA0CD34E', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'D62F9FBE-7692-4083-56EE-08DF4C6F96A0', N'3650002C-0E65-4996-930D-DBE0DA0CD34E', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Tung hô Tin Mừng')),
      (N'5A38AB08-D4CF-49DE-5704-08DF4C6F96A0', N'8DBD4748-BC79-4503-BC12-DF31CE1BF0F9', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'BBBCF997-BB89-4516-5705-08DF4C6F96A0', N'8DBD4748-BC79-4503-BC12-DF31CE1BF0F9', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Hiệp lễ')),
      (N'0D2721AC-4B4D-4419-5BC9-08DF4BAF1970', N'6B954313-667E-4233-8121-E09065CC8AB7', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'Christmas' AND IsActive = 1)),
      (N'F0F0E6EC-2CA2-4DDA-5BCC-08DF4BAF1970', N'6B954313-667E-4233-8121-E09065CC8AB7', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Hiệp lễ')),
      (N'88309AD3-B045-4673-5BCB-08DF4BAF1970', N'6B954313-667E-4233-8121-E09065CC8AB7', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Dâng lễ')),
      (N'EEF1FB22-8542-48FA-5711-08DF4C6F96A0', N'A1C6136A-385B-4BED-BD3B-E0E8772B2622', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Kết lễ')),
      (N'F2174A67-3F15-44DD-56A6-08DF4C6F96A0', N'87A6007C-CE65-4089-BF7B-E26229AA0DC1', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Nhập lễ')),
      (N'16C49F21-942A-46A3-5709-08DF4C6F96A0', N'E77424C1-8A4A-4D8F-8731-E67F526672D7', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Hiệp lễ')),
      (N'7336081E-5373-4B19-56A9-08DF4C6F96A0', N'3D0DE48E-BB1A-4965-85D0-E924CB4D2B80', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Đáp ca')),
      (N'F752CAED-19FB-4C63-56F1-08DF4C6F96A0', N'01019B65-1C4D-4888-B402-EAB8FBF05654', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'OrdinaryTime' AND IsActive = 1)),
      (N'13844D86-A8C2-48BB-56F2-08DF4C6F96A0', N'01019B65-1C4D-4888-B402-EAB8FBF05654', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Tung hô Tin Mừng')),
      (N'4F89B49B-18F9-4965-56A5-08DF4C6F96A0', N'8158236D-C492-46DD-A315-EF771F299C28', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Nhập lễ')),
      (N'1C98596F-0C3E-41C3-56B2-08DF4C6F96A0', N'FC5BD1E4-1046-414C-ADD1-F100EFC852AF', 0, (SELECT TOP 1 Id FROM LiturgicalSeasons WHERE CalendarKey = N'Advent' AND IsActive = 1)),
      (N'0AB024CF-FD70-42E4-56B3-08DF4C6F96A0', N'FC5BD1E4-1046-414C-ADD1-F100EFC852AF', 4, (SELECT Id FROM LiturgicalSlots WHERE Name = N'Đáp ca'));
END;

DECLARE @Song TABLE (K nvarchar(20) PRIMARY KEY, Title nvarchar(200), Id uniqueidentifier NULL);
INSERT INTO @Song (K, Title) VALUES
  (N'NHAP0', N'Khúc Ca Lên Đền'),
  (N'NHAP1', N'Toàn thể địa cầu (Tv. 99)'),
  (N'NHAP2', N'Anh Hùng Việt Nam'),
  (N'NHAP3', N'Bài Ca Ngàn Trùng'),
  (N'DAP0', N'Thánh Vịnh 120'),
  (N'DAP1', N'Thánh Vịnh 127'),
  (N'DAP2', N'Thánh Vịnh 17 (CN31TNB)'),
  (N'DAP3', N'Thánh Vịnh 79'),
  (N'DAP4', N'Khi Nâng Chén Tạ Ơn (Tv 115)'),
  (N'DANG0', N'Của Lễ Con Dâng'),
  (N'DANG1', N'Lời Dâng 1'),
  (N'DANG2', N'Đôi Tay Này'),
  (N'DANG3', N'Tựa Làn Trầm Hương'),
  (N'DANG4', N'Con Chỉ Là Tạo Vật'),
  (N'HIEP0', N'Chúa Là Con Đường'),
  (N'HIEP1', N'Đồng Cỏ Tươi'),
  (N'HIEP2', N'Luật Yêu Thương'),
  (N'HIEP3', N'Kinh Hòa Bình'),
  (N'HIEP4', N'Bao La Tình Chúa'),
  (N'KET0', N'Lễ Hết'),
  (N'KET1', N'Trong An Bình'),
  (N'KET2', N'Thắp Sáng Trong Con'),
  (N'KET3', N'Bài Ca Phục Vụ'),
  (N'KET4', N'Khúc Hát Tạ Ơn'),
  (N'KET5', N'Tán Tụng Hồng Ân'),
  (N'XMAS0', N'Mừng Ngôi Hai Hạ Sinh'),
  (N'XMAS1', N'Máng Rơm Lòng Con'),
  (N'XMAS2', N'Đêm Thánh Vô Cùng'),
  (N'XMAS3', N'Đấng Lạ Lùng – Đấng Mưu Luận'),
  (N'XMAS4', N'Vui lên nào');
UPDATE x SET Id = (SELECT TOP 1 s.Id FROM Songs s WHERE s.Title = x.Title AND s.IsActive = 1 ORDER BY s.CreatedAt) FROM @Song x;
IF EXISTS (SELECT 1 FROM @Song WHERE Id IS NULL)
BEGIN
    SET @missing = (SELECT CONCAT('Songs missing from the library (edit @Song titles): ', STRING_AGG(Title, ' | ')) FROM @Song WHERE Id IS NULL);
    THROW 50003, @missing, 1;
END;

-- WorshipLocations: 3 rows
INSERT INTO [WorshipLocations] ([Id], [Name], [Address], [IsActive]) VALUES
  (N'de220000-0000-4000-8000-000000000001', N'Thánh đường Giáo xứ', NULL, 1),
  (N'de220000-0000-4000-8000-000000000002', N'Phòng sinh hoạt cộng đồng', N'Tầng 1 nhà giáo lý', 1),
  (N'de220000-0000-4000-8000-000000000003', N'Nhà nguyện Thánh Thể', NULL, 1);

-- EventCategories: 2 rows
INSERT INTO [EventCategories] ([Id], [Name], [Description], [IsActive]) VALUES
  (N'de230000-0000-4000-8000-000000000001', N'Phụng vụ Chúa nhật', NULL, 1),
  (N'de230000-0000-4000-8000-000000000002', N'Đại lễ Giáo xứ', NULL, 1);

-- Users: 27 rows
INSERT INTO [Users] ([Id], [Email], [PasswordHash], [RoleId], [IsActive], [LastLoginAt], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [AvatarPublicId], [AvatarUrl], [FullName], [IsPasswordChangeRequired], [Phone], [SaintName], [Gender]) VALUES
  (N'de010000-0000-4000-8000-000000000001', N'chaxu@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RolePriest, 1, NULL, DATEADD(minute, 120, CAST(DATEADD(day, -235, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Nguyễn Văn Thành', 0, N'0900002041', N'Giuse', 1),
  (N'de010000-0000-4000-8000-000000000002', N'catruong.a@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleDirector, 1, NULL, DATEADD(minute, 120, CAST(DATEADD(day, -234, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Phạm Đức An', 0, N'0900002082', N'Phêrô', 1),
  (N'de010000-0000-4000-8000-000000000003', N'catruong.b@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleDirector, 1, NULL, DATEADD(minute, 150, CAST(DATEADD(day, -234, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Trần Văn Bình', 0, N'0900002123', N'Giuse', 1),
  (N'de010000-0000-4000-8000-000000000004', N'minh.tq@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 120, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Trần Quang Minh', 0, N'0900002164', N'Giuse', 1),
  (N'de010000-0000-4000-8000-000000000005', N'tuan.la@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 121, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Lê Anh Tuấn', 0, N'0900002205', N'Phêrô', 1),
  (N'de010000-0000-4000-8000-000000000006', N'thu.pt@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 122, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Phạm Thị Thu', 0, N'0900002246', N'Maria', 2),
  (N'de010000-0000-4000-8000-000000000007', N'ha.nn@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 123, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Nguyễn Ngọc Hà', 0, N'0900002287', N'Anna', 2),
  (N'de010000-0000-4000-8000-000000000008', N'mai.vt@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 124, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Vũ Thị Mai', 0, N'0900002328', N'Têrêsa', 2),
  (N'de010000-0000-4000-8000-000000000009', N'ngan.dk@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 125, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Đỗ Kim Ngân', 0, N'0900002369', N'Cecilia', 2),
  (N'de010000-0000-4000-8000-00000000000a', N'duc.hm@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 126, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Hoàng Minh Đức', 0, N'0900002410', N'Phaolô', 1),
  (N'de010000-0000-4000-8000-00000000000b', N'hung.bv@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 127, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Bùi Văn Hùng', 0, N'0900002451', N'Gioan', 1),
  (N'de010000-0000-4000-8000-00000000000c', N'yen.nt@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 128, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Ngô Thị Yến', 0, N'0900002492', N'Rosa', 2),
  (N'de010000-0000-4000-8000-00000000000d', N'khai.dv@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 129, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Đặng Văn Khải', 0, N'0900002533', N'Antôn', 1),
  (N'de010000-0000-4000-8000-00000000000e', N'hoa.tt@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 130, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Trịnh Thị Hoa', 0, N'0900002574', N'Maria', 2),
  (N'de010000-0000-4000-8000-00000000000f', N'hong.lt@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 131, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Lý Thị Hồng', 0, N'0900002615', N'Anna', 2),
  (N'de010000-0000-4000-8000-000000000010', N'loi.pv@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 132, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Phan Văn Lợi', 0, N'0900002656', N'Gioan', 1),
  (N'de010000-0000-4000-8000-000000000011', N'thao.mt@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 133, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Mai Thị Thảo', 0, N'0900002697', N'Têrêsa', 2),
  (N'de010000-0000-4000-8000-000000000012', N'tam.cm@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 134, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Châu Minh Tâm', 0, N'0900002738', N'Đaminh', 1),
  (N'de010000-0000-4000-8000-000000000013', N'dieu.tt@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 135, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Tạ Thị Diệu', 0, N'0900002779', N'Catarina', 2),
  (N'de010000-0000-4000-8000-000000000014', N'long.vh@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 136, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Võ Hoàng Long', 0, N'0900002820', N'Phanxicô', 1),
  (N'de010000-0000-4000-8000-000000000015', N'anh.ht@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 137, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Huỳnh Thị Ánh', 0, N'0900002861', N'Maria', 2),
  (N'de010000-0000-4000-8000-000000000016', N'nga.lt@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 138, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Lâm Thị Nga', 0, N'0900002902', N'Luxia', 2),
  (N'de010000-0000-4000-8000-000000000017', N'bao.hq@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 139, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Hồ Quốc Bảo', 0, N'0900002943', N'Phêrô', 1),
  (N'de010000-0000-4000-8000-000000000018', N'ngoc.kt@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 140, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Kiều Thị Ngọc', 0, N'0900002984', N'Agnès', 2),
  (N'de010000-0000-4000-8000-000000000019', N'tung.qv@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 141, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Quách Văn Tùng', 0, N'0900003025', N'Giacôbê', 1),
  (N'de010000-0000-4000-8000-00000000001a', N'lan.nt@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 142, CAST(DATEADD(day, -30, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Nguyễn Thị Lan', 0, N'0900003066', N'Maria', 2),
  (N'de010000-0000-4000-8000-00000000001b', N'phat.dv@demo.harmonia.vn', N'AQAAAAIAAYagAAAAEMdLYh4/H2B0vA1ypqKmIYchfrfN5/kwR3mKcywv+FZtAG9WKzTjhzn6uA/LaxVwgA==', @RoleMember, 1, NULL, DATEADD(minute, 143, CAST(DATEADD(day, -40, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, NULL, NULL, N'Dương Văn Phát', 0, N'0900003107', N'Vinh Sơn', 1);

-- Choirs: 3 rows
INSERT INTO [Choirs] ([Id], [Name], [Description], [IsActive], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [DirectorId]) VALUES
  (N'de030000-0000-4000-8000-000000000001', N'Ca đoàn Cecilia', N'Phục vụ lễ sáng Chúa nhật 8:00. Tập tối thứ Năm 19:30 tại Phòng sinh hoạt cộng đồng.', 1, DATEADD(minute, 180, CAST(DATEADD(day, -233, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, N'de010000-0000-4000-8000-000000000002'),
  (N'de030000-0000-4000-8000-000000000002', N'Ca đoàn Phaolô', N'Ca đoàn giới trẻ, phục vụ lễ chiều Chúa nhật. Tập tối thứ Năm tại Nhà nguyện Thánh Thể.', 1, DATEADD(minute, 180, CAST(DATEADD(day, -233, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, N'de010000-0000-4000-8000-000000000002'),
  (N'de030000-0000-4000-8000-000000000003', N'Ca đoàn Giuse', N'Phục vụ lễ chiều Chúa nhật 17:30 và các lễ trọng.', 1, DATEADD(minute, 180, CAST(DATEADD(day, -233, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL, N'de010000-0000-4000-8000-000000000003');

-- MemberProfiles: 24 rows
INSERT INTO [MemberProfiles] ([Id], [UserId], [DateOfBirth], [JoinedDate], [Status], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy]) VALUES
  (N'de020000-0000-4000-8000-000000000001', N'de010000-0000-4000-8000-000000000004', DATEADD(day, -7000, @DefenseDate), DATEADD(day, -2200, @DefenseDate), 0, DATEADD(minute, 120, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-000000000002', N'de010000-0000-4000-8000-000000000005', DATEADD(day, -7523, @DefenseDate), DATEADD(day, -1500, @DefenseDate), 0, DATEADD(minute, 121, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-000000000003', N'de010000-0000-4000-8000-000000000006', DATEADD(day, -8046, @DefenseDate), DATEADD(day, -1900, @DefenseDate), 0, DATEADD(minute, 122, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-000000000004', N'de010000-0000-4000-8000-000000000007', DATEADD(day, -8569, @DefenseDate), DATEADD(day, -1100, @DefenseDate), 0, DATEADD(minute, 123, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-000000000005', N'de010000-0000-4000-8000-000000000008', DATEADD(day, -9092, @DefenseDate), DATEADD(day, -950, @DefenseDate), 0, DATEADD(minute, 124, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-000000000006', N'de010000-0000-4000-8000-000000000009', DATEADD(day, -9615, @DefenseDate), DATEADD(day, -1700, @DefenseDate), 0, DATEADD(minute, 125, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-000000000007', N'de010000-0000-4000-8000-00000000000a', DATEADD(day, -10138, @DefenseDate), DATEADD(day, -1300, @DefenseDate), 0, DATEADD(minute, 126, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-000000000008', N'de010000-0000-4000-8000-00000000000b', DATEADD(day, -10661, @DefenseDate), DATEADD(day, -300, @DefenseDate), 0, DATEADD(minute, 127, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-000000000009', N'de010000-0000-4000-8000-00000000000c', DATEADD(day, -11184, @DefenseDate), DATEADD(day, -800, @DefenseDate), 0, DATEADD(minute, 128, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-00000000000a', N'de010000-0000-4000-8000-00000000000d', DATEADD(day, -11707, @DefenseDate), DATEADD(day, -2000, @DefenseDate), 0, DATEADD(minute, 129, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-00000000000b', N'de010000-0000-4000-8000-00000000000e', DATEADD(day, -12230, @DefenseDate), DATEADD(day, -1400, @DefenseDate), 0, DATEADD(minute, 130, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-00000000000c', N'de010000-0000-4000-8000-00000000000f', DATEADD(day, -12753, @DefenseDate), DATEADD(day, -900, @DefenseDate), 0, DATEADD(minute, 131, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-00000000000d', N'de010000-0000-4000-8000-000000000010', DATEADD(day, -13276, @DefenseDate), DATEADD(day, -1600, @DefenseDate), 0, DATEADD(minute, 132, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-00000000000e', N'de010000-0000-4000-8000-000000000011', DATEADD(day, -13799, @DefenseDate), DATEADD(day, -700, @DefenseDate), 0, DATEADD(minute, 133, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-00000000000f', N'de010000-0000-4000-8000-000000000012', DATEADD(day, -14322, @DefenseDate), DATEADD(day, -650, @DefenseDate), 0, DATEADD(minute, 134, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-000000000010', N'de010000-0000-4000-8000-000000000013', DATEADD(day, -14845, @DefenseDate), DATEADD(day, -1200, @DefenseDate), 0, DATEADD(minute, 135, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-000000000011', N'de010000-0000-4000-8000-000000000014', DATEADD(day, -15368, @DefenseDate), DATEADD(day, -1000, @DefenseDate), 0, DATEADD(minute, 136, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-000000000012', N'de010000-0000-4000-8000-000000000015', DATEADD(day, -15891, @DefenseDate), DATEADD(day, -600, @DefenseDate), 0, DATEADD(minute, 137, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-000000000013', N'de010000-0000-4000-8000-000000000016', DATEADD(day, -16414, @DefenseDate), DATEADD(day, -850, @DefenseDate), 0, DATEADD(minute, 138, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-000000000014', N'de010000-0000-4000-8000-000000000017', DATEADD(day, -16937, @DefenseDate), DATEADD(day, -500, @DefenseDate), 0, DATEADD(minute, 139, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-000000000015', N'de010000-0000-4000-8000-000000000018', DATEADD(day, -17460, @DefenseDate), DATEADD(day, -450, @DefenseDate), 0, DATEADD(minute, 140, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-000000000016', N'de010000-0000-4000-8000-000000000019', DATEADD(day, -17983, @DefenseDate), DATEADD(day, -400, @DefenseDate), 0, DATEADD(minute, 141, CAST(DATEADD(day, -230, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-000000000017', N'de010000-0000-4000-8000-00000000001a', DATEADD(day, -18506, @DefenseDate), DATEADD(day, -30, @DefenseDate), 0, DATEADD(minute, 142, CAST(DATEADD(day, -30, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de020000-0000-4000-8000-000000000018', N'de010000-0000-4000-8000-00000000001b', DATEADD(day, -19029, @DefenseDate), DATEADD(day, -40, @DefenseDate), 0, DATEADD(minute, 143, CAST(DATEADD(day, -40, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL);

-- ChoirMemberships: 22 rows
INSERT INTO [ChoirMemberships] ([Id], [MemberId], [ChoirId], [JoinedDate], [IsActive]) VALUES
  (N'de040000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001', DATEADD(day, -2200, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000002', N'de030000-0000-4000-8000-000000000001', DATEADD(day, -1500, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000003', N'de030000-0000-4000-8000-000000000001', DATEADD(day, -1900, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000004', N'de030000-0000-4000-8000-000000000001', DATEADD(day, -1100, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000005', N'de030000-0000-4000-8000-000000000001', DATEADD(day, -950, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000006', N'de030000-0000-4000-8000-000000000001', DATEADD(day, -1700, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000007', N'de030000-0000-4000-8000-000000000001', DATEADD(day, -1300, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000008', N'de030000-0000-4000-8000-000000000001', DATEADD(day, -300, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000009', N'de030000-0000-4000-8000-000000000001', DATEADD(day, -800, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-00000000000a', N'de030000-0000-4000-8000-000000000003', DATEADD(day, -2000, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-00000000000b', N'de030000-0000-4000-8000-000000000003', DATEADD(day, -1400, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-00000000000c', N'de030000-0000-4000-8000-000000000003', DATEADD(day, -900, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-00000000000d', N'de030000-0000-4000-8000-000000000003', DATEADD(day, -1600, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-00000000000e', N'de030000-0000-4000-8000-000000000003', DATEADD(day, -700, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-00000000000f', N'de030000-0000-4000-8000-000000000003', DATEADD(day, -650, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000010', N'de030000-0000-4000-8000-000000000003', DATEADD(day, -1200, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000011', N'de030000-0000-4000-8000-000000000002', DATEADD(day, -1000, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000012', N'de030000-0000-4000-8000-000000000002', DATEADD(day, -600, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000013', N'de030000-0000-4000-8000-000000000002', DATEADD(day, -850, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000014', N'de030000-0000-4000-8000-000000000002', DATEADD(day, -500, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000015', N'de030000-0000-4000-8000-000000000002', DATEADD(day, -450, @DefenseDate), 1),
  (N'de040000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000016', N'de030000-0000-4000-8000-000000000002', DATEADD(day, -400, @DefenseDate), 1);

-- MemberSkills: 39 rows
INSERT INTO [MemberSkills] ([Id], [MemberId], [SkillId], [Status], [DeclaredAt], [ApprovedBy], [ApprovedAt], [RejectReason], [EvidenceFileName], [EvidencePublicId], [EvidenceSizeBytes], [EvidenceUploadedAt], [RevokeReason], [RevokedAt], [RevokedBy]) VALUES
  (N'de050000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-000000000004', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', 1, DATEADD(minute, 781, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 121, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-000000000003', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-000000000005', 1, DATEADD(minute, 781, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 121, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000003', N'de210000-0000-4000-8000-000000000001', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000003', N'de210000-0000-4000-8000-000000000008', 1, DATEADD(minute, 781, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 121, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000004', N'de210000-0000-4000-8000-000000000002', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000005', N'de210000-0000-4000-8000-000000000002', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-000000000002', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-000000000005', 1, DATEADD(minute, 781, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 121, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000007', N'de210000-0000-4000-8000-000000000003', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000007', N'de210000-0000-4000-8000-000000000009', 1, DATEADD(minute, 781, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 121, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000008', N'de210000-0000-4000-8000-000000000004', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000008', N'de210000-0000-4000-8000-00000000000a', 1, DATEADD(minute, 781, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 121, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000001', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000009', 1, DATEADD(minute, 781, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 121, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-00000000000a', N'de210000-0000-4000-8000-000000000003', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-00000000000a', N'de210000-0000-4000-8000-00000000000a', 1, DATEADD(minute, 781, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 121, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-00000000000b', N'de210000-0000-4000-8000-000000000001', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-00000000000b', N'de210000-0000-4000-8000-000000000008', 1, DATEADD(minute, 781, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 121, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-00000000000c', N'de210000-0000-4000-8000-000000000002', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-00000000000d', N'de210000-0000-4000-8000-000000000004', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-00000000000d', N'de210000-0000-4000-8000-000000000005', 1, DATEADD(minute, 781, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 121, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-00000000000e', N'de210000-0000-4000-8000-000000000001', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-00000000000e', N'de210000-0000-4000-8000-000000000009', 1, DATEADD(minute, 781, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 121, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-00000000000f', N'de210000-0000-4000-8000-000000000003', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-000000000010', N'de210000-0000-4000-8000-000000000002', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-000000000010', N'de210000-0000-4000-8000-000000000006', 1, DATEADD(minute, 781, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 121, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-000000000011', N'de210000-0000-4000-8000-000000000003', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-000000000011', N'de210000-0000-4000-8000-00000000000a', 1, DATEADD(minute, 781, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 121, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-000000000012', N'de210000-0000-4000-8000-000000000001', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-000000000013', N'de210000-0000-4000-8000-000000000002', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-000000000013', N'de210000-0000-4000-8000-000000000005', 1, DATEADD(minute, 781, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 121, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-000000000014', N'de210000-0000-4000-8000-000000000004', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-000000000015', N'de210000-0000-4000-8000-000000000001', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-000000000015', N'de210000-0000-4000-8000-000000000009', 1, DATEADD(minute, 781, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 121, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000016', N'de210000-0000-4000-8000-000000000004', 1, DATEADD(minute, 780, CAST(DATEADD(day, -227, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -226, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000017', N'de210000-0000-4000-8000-000000000002', 1, DATEADD(minute, 780, CAST(DATEADD(day, -29, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -28, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (N'de050000-0000-4000-8000-000000000027', N'de020000-0000-4000-8000-000000000018', N'de210000-0000-4000-8000-000000000003', 1, DATEADD(minute, 780, CAST(DATEADD(day, -39, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -38, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL);

-- ChoirJoinRequests: 1 rows
INSERT INTO [ChoirJoinRequests] ([Id], [MemberId], [ChoirId], [IsInvitation], [Status], [Message], [RejectReason], [ReviewedById], [ReviewedAt], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy]) VALUES
  (N'de060000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000018', N'de030000-0000-4000-8000-000000000002', 0, 0, N'Em muốn tham gia ca đoàn giới trẻ Phaolô, có thể hát bè nam cao.', NULL, NULL, NULL, DATEADD(minute, 780, CAST(DATEADD(day, -21, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-00000000001b', NULL, NULL);

-- MemberRegistrations: 1 rows
INSERT INTO [MemberRegistrations] ([Id], [FullName], [Email], [Phone], [Note], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [SaintName], [Gender], [PreferredChoirId]) VALUES
  (N'de070000-0000-4000-8000-000000000001', N'test test', N'abc@abc', N'123', N'asdfgh', DATEADD(minute, 1000, CAST(DATEADD(day, -3, @DefenseDate) AS datetime2)), NULL, NULL, NULL, NULL, NULL, NULL);

-- MassSchedules: 4 rows
INSERT INTO [MassSchedules] ([Id], [DayOfWeek], [Time], [MassTypeId], [LocationId], [Title], [IsActive], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy]) VALUES
  (N'de080000-0000-4000-8000-000000000001', 0, '08:00:00', @MtSunday, N'de220000-0000-4000-8000-000000000001', N'Lễ sáng Chúa nhật', 1, DATEADD(minute, 180, CAST(DATEADD(day, -232, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de080000-0000-4000-8000-000000000002', 0, '17:30:00', @MtSunday, N'de220000-0000-4000-8000-000000000001', N'Lễ chiều Chúa nhật', 1, DATEADD(minute, 180, CAST(DATEADD(day, -232, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de080000-0000-4000-8000-000000000003', 6, '18:00:00', @MtVigil, N'de220000-0000-4000-8000-000000000001', N'Lễ vọng Chúa nhật', 1, DATEADD(minute, 180, CAST(DATEADD(day, -232, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL),
  (N'de080000-0000-4000-8000-000000000004', 3, '18:00:00', @MtWeekday, N'de220000-0000-4000-8000-000000000001', N'Lễ chiều thứ Tư', 1, DATEADD(minute, 180, CAST(DATEADD(day, -232, @DefenseDate) AS datetime2)), @AdminId, NULL, NULL);

-- LiturgicalEvents: 44 rows
INSERT INTO [LiturgicalEvents] ([Id], [EventDate], [Time], [MassTypeId], [CeremonyTypeId], [CategoryId], [LocationId], [Title], [SpecialRequirements], [Status], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [LiturgicalSeasonId], [PublishedAt]) VALUES
  (N'de090000-0000-4000-8000-000000000001', DATEADD(day, -7, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -27, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000002', DATEADD(day, -14, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -34, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000003', DATEADD(day, -21, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -41, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000004', DATEADD(day, -28, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -48, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000005', DATEADD(day, -35, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -55, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000006', DATEADD(day, -42, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -62, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000007', DATEADD(day, -49, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -69, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000008', DATEADD(day, -56, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -76, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000009', DATEADD(day, -63, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -83, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-00000000000a', DATEADD(day, -70, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -90, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-00000000000b', DATEADD(day, -77, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -97, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -91, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -91, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-00000000000c', DATEADD(day, -84, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -104, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -98, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -98, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-00000000000d', DATEADD(day, -91, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -111, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -105, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -105, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-00000000000e', DATEADD(day, -98, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -118, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -112, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -112, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-00000000000f', DATEADD(day, -105, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -125, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -119, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -119, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000010', DATEADD(day, -112, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -132, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -126, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -126, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000011', DATEADD(day, -119, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -139, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -133, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -133, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000012', DATEADD(day, -126, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -146, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -140, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -140, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000013', DATEADD(day, -133, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -153, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -147, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -147, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000014', DATEADD(day, -140, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -160, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -154, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -154, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000015', DATEADD(day, -147, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -167, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -161, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -161, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000016', DATEADD(day, -154, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -174, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -168, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -168, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000017', DATEADD(day, -161, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -181, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -175, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -175, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000018', DATEADD(day, -168, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -188, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -182, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -182, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000019', DATEADD(day, -175, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -195, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -189, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -189, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-00000000001a', DATEADD(day, -182, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -202, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -196, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -196, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-00000000001b', DATEADD(day, -7, @Sun0), '17:30:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -27, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-00000000001c', DATEADD(day, -14, @Sun0), '17:30:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -34, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-00000000001d', DATEADD(day, -21, @Sun0), '17:30:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -41, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-00000000001e', DATEADD(day, -28, @Sun0), '17:30:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -48, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-00000000001f', DATEADD(day, -35, @Sun0), '17:30:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -55, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000020', DATEADD(day, -42, @Sun0), '17:30:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -62, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000021', DATEADD(day, -49, @Sun0), '17:30:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -69, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000022', DATEADD(day, -56, @Sun0), '17:30:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -76, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000023', DATEADD(day, -63, @Sun0), '17:30:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -83, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000024', DATEADD(day, -70, @Sun0), '17:30:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -90, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000025', DATEADD(day, -29, @Sun0), '19:00:00', @MtSolemnity, NULL, N'de230000-0000-4000-8000-000000000002', N'de220000-0000-4000-8000-000000000001', N'Lễ Bổn mạng Giáo xứ', N'Rước kiệu Thánh Bổn mạng trước lễ; hai ca đoàn hợp xướng.', 1, DATEADD(minute, 120, CAST(DATEADD(day, -54, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000026', DATEADD(day, 0, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 0, DATEADD(minute, 120, CAST(DATEADD(day, -9, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, NULL, NULL, NULL),
  (N'de090000-0000-4000-8000-000000000027', DATEADD(day, 7, @Sun0), '08:00:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -12, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000028', DATEADD(day, 7, @Sun0), '17:30:00', @MtSunday, NULL, N'de230000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000001', NULL, NULL, 1, DATEADD(minute, 120, CAST(DATEADD(day, -12, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2))),
  (N'de090000-0000-4000-8000-000000000029', DATEADD(day, -1, @Xmas), '22:00:00', @MtSolemnity, NULL, N'de230000-0000-4000-8000-000000000002', N'de220000-0000-4000-8000-000000000001', N'Thánh lễ Đêm Giáng Sinh', N'Canh thức 21:30, hoạt cảnh Giáng Sinh; hai ca đoàn hợp xướng.', 1, DATEADD(minute, 120, CAST(DATEADD(day, -12, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 120, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000001', @SeasonChristmas, DATEADD(minute, 120, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2))),
  (N'de090000-0000-4000-8000-00000000002a', DATEADD(day, 0, @Xmas), '05:30:00', @MtSolemnity, NULL, N'de230000-0000-4000-8000-000000000002', N'de220000-0000-4000-8000-000000000001', N'Thánh lễ Rạng đông Giáng Sinh', NULL, 0, DATEADD(minute, 180, CAST(DATEADD(day, -12, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, NULL, @SeasonChristmas, NULL),
  (N'de090000-0000-4000-8000-00000000002b', DATEADD(day, 0, @Xmas), '08:00:00', @MtSolemnity, NULL, N'de230000-0000-4000-8000-000000000002', N'de220000-0000-4000-8000-000000000001', N'Thánh lễ Ban ngày Giáng Sinh', NULL, 1, DATEADD(minute, 185, CAST(DATEADD(day, -12, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000001', DATEADD(minute, 125, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000001', @SeasonChristmas, DATEADD(minute, 125, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2))),
  (N'de090000-0000-4000-8000-00000000002c', DATEADD(day, -1, @Xmas), '20:30:00', NULL, NULL, N'de230000-0000-4000-8000-000000000002', N'de220000-0000-4000-8000-000000000001', N'Diễn nguyện Giáng Sinh', NULL, 0, DATEADD(minute, 190, CAST(DATEADD(day, -12, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000001', NULL, NULL, @SeasonChristmas, NULL);

-- LiturgicalEventChoirs: 44 rows
INSERT INTO [LiturgicalEventChoirs] ([Id], [EventId], [ChoirId], [IsLead], [Reason], [SubstituteDirectorId]) VALUES
  (N'de0a0000-0000-4000-8000-000000000001', N'de090000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000002', N'de090000-0000-4000-8000-000000000002', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000003', N'de090000-0000-4000-8000-000000000003', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000004', N'de090000-0000-4000-8000-000000000004', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000005', N'de090000-0000-4000-8000-000000000005', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000006', N'de090000-0000-4000-8000-000000000006', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000007', N'de090000-0000-4000-8000-000000000007', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000008', N'de090000-0000-4000-8000-000000000008', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000009', N'de090000-0000-4000-8000-000000000009', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-00000000000a', N'de090000-0000-4000-8000-00000000000a', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-00000000000b', N'de090000-0000-4000-8000-00000000000b', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-00000000000c', N'de090000-0000-4000-8000-00000000000c', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-00000000000d', N'de090000-0000-4000-8000-00000000000d', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-00000000000e', N'de090000-0000-4000-8000-00000000000e', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-00000000000f', N'de090000-0000-4000-8000-00000000000f', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000010', N'de090000-0000-4000-8000-000000000010', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000011', N'de090000-0000-4000-8000-000000000011', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000012', N'de090000-0000-4000-8000-000000000012', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000013', N'de090000-0000-4000-8000-000000000013', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000014', N'de090000-0000-4000-8000-000000000014', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000015', N'de090000-0000-4000-8000-000000000015', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000016', N'de090000-0000-4000-8000-000000000016', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000017', N'de090000-0000-4000-8000-000000000017', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000018', N'de090000-0000-4000-8000-000000000018', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000019', N'de090000-0000-4000-8000-000000000019', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-00000000001a', N'de090000-0000-4000-8000-00000000001a', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-00000000001b', N'de090000-0000-4000-8000-00000000001b', N'de030000-0000-4000-8000-000000000003', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-00000000001c', N'de090000-0000-4000-8000-00000000001c', N'de030000-0000-4000-8000-000000000003', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-00000000001d', N'de090000-0000-4000-8000-00000000001d', N'de030000-0000-4000-8000-000000000003', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-00000000001e', N'de090000-0000-4000-8000-00000000001e', N'de030000-0000-4000-8000-000000000003', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-00000000001f', N'de090000-0000-4000-8000-00000000001f', N'de030000-0000-4000-8000-000000000003', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000020', N'de090000-0000-4000-8000-000000000020', N'de030000-0000-4000-8000-000000000003', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000021', N'de090000-0000-4000-8000-000000000021', N'de030000-0000-4000-8000-000000000003', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000022', N'de090000-0000-4000-8000-000000000022', N'de030000-0000-4000-8000-000000000003', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000023', N'de090000-0000-4000-8000-000000000023', N'de030000-0000-4000-8000-000000000003', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000024', N'de090000-0000-4000-8000-000000000024', N'de030000-0000-4000-8000-000000000003', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000025', N'de090000-0000-4000-8000-000000000025', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000026', N'de090000-0000-4000-8000-000000000025', N'de030000-0000-4000-8000-000000000003', 0, N'Hợp xướng cùng ca đoàn phụ trách.', NULL),
  (N'de0a0000-0000-4000-8000-000000000027', N'de090000-0000-4000-8000-000000000027', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000028', N'de090000-0000-4000-8000-000000000028', N'de030000-0000-4000-8000-000000000002', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-000000000029', N'de090000-0000-4000-8000-000000000029', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-00000000002a', N'de090000-0000-4000-8000-000000000029', N'de030000-0000-4000-8000-000000000003', 0, N'Hợp xướng cùng ca đoàn phụ trách.', NULL),
  (N'de0a0000-0000-4000-8000-00000000002b', N'de090000-0000-4000-8000-00000000002a', N'de030000-0000-4000-8000-000000000003', 1, NULL, NULL),
  (N'de0a0000-0000-4000-8000-00000000002c', N'de090000-0000-4000-8000-00000000002b', N'de030000-0000-4000-8000-000000000001', 1, NULL, NULL);

-- EventPersonnelRequirements: 79 rows
INSERT INTO [EventPersonnelRequirements] ([Id], [EventId], [SkillId], [RequiredCount]) VALUES
  (N'de0b0000-0000-4000-8000-000000000001', N'de090000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000002', N'de090000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000003', N'de090000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000004', N'de090000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000005', N'de090000-0000-4000-8000-000000000003', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000006', N'de090000-0000-4000-8000-000000000003', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000007', N'de090000-0000-4000-8000-000000000004', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000008', N'de090000-0000-4000-8000-000000000004', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000009', N'de090000-0000-4000-8000-000000000005', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-00000000000a', N'de090000-0000-4000-8000-000000000005', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-00000000000b', N'de090000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-00000000000c', N'de090000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-00000000000d', N'de090000-0000-4000-8000-000000000007', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-00000000000e', N'de090000-0000-4000-8000-000000000007', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-00000000000f', N'de090000-0000-4000-8000-000000000008', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000010', N'de090000-0000-4000-8000-000000000008', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000011', N'de090000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000012', N'de090000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000013', N'de090000-0000-4000-8000-00000000000a', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000014', N'de090000-0000-4000-8000-00000000000a', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000015', N'de090000-0000-4000-8000-00000000000b', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000016', N'de090000-0000-4000-8000-00000000000b', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000017', N'de090000-0000-4000-8000-00000000000c', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000018', N'de090000-0000-4000-8000-00000000000c', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000019', N'de090000-0000-4000-8000-00000000000d', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-00000000001a', N'de090000-0000-4000-8000-00000000000d', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-00000000001b', N'de090000-0000-4000-8000-00000000000e', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-00000000001c', N'de090000-0000-4000-8000-00000000000e', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-00000000001d', N'de090000-0000-4000-8000-00000000000f', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-00000000001e', N'de090000-0000-4000-8000-00000000000f', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-00000000001f', N'de090000-0000-4000-8000-000000000010', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000020', N'de090000-0000-4000-8000-000000000010', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000021', N'de090000-0000-4000-8000-000000000011', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000022', N'de090000-0000-4000-8000-000000000011', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000023', N'de090000-0000-4000-8000-000000000012', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000024', N'de090000-0000-4000-8000-000000000012', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000025', N'de090000-0000-4000-8000-000000000013', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000026', N'de090000-0000-4000-8000-000000000013', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000027', N'de090000-0000-4000-8000-000000000014', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000028', N'de090000-0000-4000-8000-000000000014', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000029', N'de090000-0000-4000-8000-000000000015', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-00000000002a', N'de090000-0000-4000-8000-000000000015', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-00000000002b', N'de090000-0000-4000-8000-000000000016', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-00000000002c', N'de090000-0000-4000-8000-000000000016', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-00000000002d', N'de090000-0000-4000-8000-000000000017', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-00000000002e', N'de090000-0000-4000-8000-000000000017', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-00000000002f', N'de090000-0000-4000-8000-000000000018', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000030', N'de090000-0000-4000-8000-000000000018', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000031', N'de090000-0000-4000-8000-000000000019', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000032', N'de090000-0000-4000-8000-000000000019', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000033', N'de090000-0000-4000-8000-00000000001a', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000034', N'de090000-0000-4000-8000-00000000001a', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000035', N'de090000-0000-4000-8000-00000000001b', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000036', N'de090000-0000-4000-8000-00000000001b', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000037', N'de090000-0000-4000-8000-00000000001c', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000038', N'de090000-0000-4000-8000-00000000001c', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000039', N'de090000-0000-4000-8000-00000000001d', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-00000000003a', N'de090000-0000-4000-8000-00000000001d', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-00000000003b', N'de090000-0000-4000-8000-00000000001e', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-00000000003c', N'de090000-0000-4000-8000-00000000001e', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-00000000003d', N'de090000-0000-4000-8000-00000000001f', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-00000000003e', N'de090000-0000-4000-8000-00000000001f', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-00000000003f', N'de090000-0000-4000-8000-000000000020', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000040', N'de090000-0000-4000-8000-000000000020', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000041', N'de090000-0000-4000-8000-000000000021', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000042', N'de090000-0000-4000-8000-000000000021', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000043', N'de090000-0000-4000-8000-000000000022', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000044', N'de090000-0000-4000-8000-000000000022', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000045', N'de090000-0000-4000-8000-000000000023', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000046', N'de090000-0000-4000-8000-000000000023', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000047', N'de090000-0000-4000-8000-000000000024', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-000000000048', N'de090000-0000-4000-8000-000000000024', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-000000000049', N'de090000-0000-4000-8000-000000000025', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-00000000004a', N'de090000-0000-4000-8000-000000000025', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-00000000004b', N'de090000-0000-4000-8000-000000000025', N'de210000-0000-4000-8000-000000000006', 1),
  (N'de0b0000-0000-4000-8000-00000000004c', N'de090000-0000-4000-8000-000000000027', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-00000000004d', N'de090000-0000-4000-8000-000000000027', N'de210000-0000-4000-8000-00000000000a', 1),
  (N'de0b0000-0000-4000-8000-00000000004e', N'de090000-0000-4000-8000-000000000028', N'de210000-0000-4000-8000-000000000005', 1),
  (N'de0b0000-0000-4000-8000-00000000004f', N'de090000-0000-4000-8000-000000000028', N'de210000-0000-4000-8000-00000000000a', 1);

-- SongLists: 40 rows
INSERT INTO [SongLists] ([Id], [EventId], [Version], [Status], [ProposedBy], [PreviousVersionId], [SubmittedAt], [DecidedAt], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [ChoirId]) VALUES
  (N'de0c0000-0000-4000-8000-000000000001', N'de090000-0000-4000-8000-000000000001', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -13, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -12, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -13, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -12, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000002', N'de090000-0000-4000-8000-000000000002', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -20, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -19, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -20, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -19, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000003', N'de090000-0000-4000-8000-000000000003', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -27, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -26, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -27, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -26, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000004', N'de090000-0000-4000-8000-000000000004', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -34, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -33, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -34, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -33, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000005', N'de090000-0000-4000-8000-000000000005', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -41, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -40, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -41, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -40, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000006', N'de090000-0000-4000-8000-000000000006', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -48, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -47, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -48, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -47, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000007', N'de090000-0000-4000-8000-000000000007', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -55, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -54, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -55, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -54, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000008', N'de090000-0000-4000-8000-000000000008', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -62, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -61, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -62, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -61, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000009', N'de090000-0000-4000-8000-000000000009', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -69, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -68, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -69, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -68, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-00000000000a', N'de090000-0000-4000-8000-00000000000a', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -76, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -75, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -76, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -75, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-00000000000b', N'de090000-0000-4000-8000-00000000000b', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -83, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -82, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -83, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -82, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-00000000000c', N'de090000-0000-4000-8000-00000000000c', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -90, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -89, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -90, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -89, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-00000000000d', N'de090000-0000-4000-8000-00000000000d', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -97, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -96, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -97, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -96, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-00000000000e', N'de090000-0000-4000-8000-00000000000e', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -104, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -103, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -104, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -103, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-00000000000f', N'de090000-0000-4000-8000-00000000000f', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -111, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -110, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -111, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -110, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000010', N'de090000-0000-4000-8000-000000000010', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -118, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -117, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -118, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -117, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000011', N'de090000-0000-4000-8000-000000000011', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -125, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -124, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -125, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -124, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000012', N'de090000-0000-4000-8000-000000000012', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -132, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -131, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -132, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -131, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000013', N'de090000-0000-4000-8000-000000000013', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -139, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -138, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -139, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -138, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000014', N'de090000-0000-4000-8000-000000000014', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -146, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -145, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -146, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -145, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000015', N'de090000-0000-4000-8000-000000000015', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -153, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -152, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -153, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -152, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000016', N'de090000-0000-4000-8000-000000000016', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -160, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -159, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -160, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -159, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000017', N'de090000-0000-4000-8000-000000000017', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -167, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -166, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -167, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -166, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000018', N'de090000-0000-4000-8000-000000000018', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -174, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -173, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -174, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -173, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000019', N'de090000-0000-4000-8000-000000000019', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -181, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -180, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -181, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -180, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-00000000001a', N'de090000-0000-4000-8000-00000000001a', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -188, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -187, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -188, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -187, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-00000000001b', N'de090000-0000-4000-8000-00000000001b', 1, 2, N'de010000-0000-4000-8000-000000000003', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -13, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -12, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -13, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -12, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000003'),
  (N'de0c0000-0000-4000-8000-00000000001c', N'de090000-0000-4000-8000-00000000001c', 1, 2, N'de010000-0000-4000-8000-000000000003', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -20, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -19, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -20, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -19, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000003'),
  (N'de0c0000-0000-4000-8000-00000000001d', N'de090000-0000-4000-8000-00000000001d', 1, 2, N'de010000-0000-4000-8000-000000000003', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -27, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -26, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -27, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -26, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000003'),
  (N'de0c0000-0000-4000-8000-00000000001e', N'de090000-0000-4000-8000-00000000001e', 1, 2, N'de010000-0000-4000-8000-000000000003', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -34, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -33, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -34, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -33, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000003'),
  (N'de0c0000-0000-4000-8000-00000000001f', N'de090000-0000-4000-8000-00000000001f', 1, 2, N'de010000-0000-4000-8000-000000000003', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -41, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -40, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -41, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -40, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000003'),
  (N'de0c0000-0000-4000-8000-000000000020', N'de090000-0000-4000-8000-000000000020', 1, 2, N'de010000-0000-4000-8000-000000000003', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -48, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -47, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -48, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -47, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000003'),
  (N'de0c0000-0000-4000-8000-000000000021', N'de090000-0000-4000-8000-000000000021', 1, 2, N'de010000-0000-4000-8000-000000000003', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -55, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -54, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -55, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -54, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000003'),
  (N'de0c0000-0000-4000-8000-000000000022', N'de090000-0000-4000-8000-000000000022', 1, 2, N'de010000-0000-4000-8000-000000000003', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -62, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -61, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -62, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -61, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000003'),
  (N'de0c0000-0000-4000-8000-000000000023', N'de090000-0000-4000-8000-000000000023', 1, 2, N'de010000-0000-4000-8000-000000000003', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -69, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -68, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -69, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -68, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000003'),
  (N'de0c0000-0000-4000-8000-000000000024', N'de090000-0000-4000-8000-000000000024', 1, 2, N'de010000-0000-4000-8000-000000000003', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -76, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -75, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -76, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 120, CAST(DATEADD(day, -75, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000003'),
  (N'de0c0000-0000-4000-8000-000000000025', N'de090000-0000-4000-8000-000000000025', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -39, @Sun0) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -38, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -39, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -38, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000026', N'de090000-0000-4000-8000-000000000027', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -7, @DefenseDate) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -6, @DefenseDate) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -7, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -6, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001'),
  (N'de0c0000-0000-4000-8000-000000000027', N'de090000-0000-4000-8000-000000000028', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 840, CAST(DATEADD(day, -7, @DefenseDate) AS datetime2)), DATEADD(minute, 180, CAST(DATEADD(day, -6, @DefenseDate) AS datetime2)), DATEADD(minute, 840, CAST(DATEADD(day, -7, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 180, CAST(DATEADD(day, -6, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000002'),
  (N'de0c0000-0000-4000-8000-000000000028', N'de090000-0000-4000-8000-00000000002b', 1, 2, N'de010000-0000-4000-8000-000000000002', NULL, DATEADD(minute, 780, CAST(DATEADD(day, -9, @DefenseDate) AS datetime2)), DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -9, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000001', N'de030000-0000-4000-8000-000000000001');

-- SongListItems: 200 rows
INSERT INTO [SongListItems] ([Id], [SongListId], [SongId], [SlotId], [DisplayOrder], [Note]) VALUES
  (N'de0d0000-0000-4000-8000-000000000001', N'de0c0000-0000-4000-8000-000000000001', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000002', N'de0c0000-0000-4000-8000-000000000001', (SELECT Id FROM @Song WHERE K = N'DAP3'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000003', N'de0c0000-0000-4000-8000-000000000001', (SELECT Id FROM @Song WHERE K = N'DANG4'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000004', N'de0c0000-0000-4000-8000-000000000001', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000005', N'de0c0000-0000-4000-8000-000000000001', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000006', N'de0c0000-0000-4000-8000-000000000002', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000007', N'de0c0000-0000-4000-8000-000000000002', (SELECT Id FROM @Song WHERE K = N'DAP1'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000008', N'de0c0000-0000-4000-8000-000000000002', (SELECT Id FROM @Song WHERE K = N'DANG3'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000009', N'de0c0000-0000-4000-8000-000000000002', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-00000000000a', N'de0c0000-0000-4000-8000-000000000002', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-00000000000b', N'de0c0000-0000-4000-8000-000000000003', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-00000000000c', N'de0c0000-0000-4000-8000-000000000003', (SELECT Id FROM @Song WHERE K = N'DAP4'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-00000000000d', N'de0c0000-0000-4000-8000-000000000003', (SELECT Id FROM @Song WHERE K = N'DANG2'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-00000000000e', N'de0c0000-0000-4000-8000-000000000003', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-00000000000f', N'de0c0000-0000-4000-8000-000000000003', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000010', N'de0c0000-0000-4000-8000-000000000004', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000011', N'de0c0000-0000-4000-8000-000000000004', (SELECT Id FROM @Song WHERE K = N'DAP2'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000012', N'de0c0000-0000-4000-8000-000000000004', (SELECT Id FROM @Song WHERE K = N'DANG1'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000013', N'de0c0000-0000-4000-8000-000000000004', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000014', N'de0c0000-0000-4000-8000-000000000004', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000015', N'de0c0000-0000-4000-8000-000000000005', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000016', N'de0c0000-0000-4000-8000-000000000005', (SELECT Id FROM @Song WHERE K = N'DAP0'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000017', N'de0c0000-0000-4000-8000-000000000005', (SELECT Id FROM @Song WHERE K = N'DANG0'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000018', N'de0c0000-0000-4000-8000-000000000005', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000019', N'de0c0000-0000-4000-8000-000000000005', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-00000000001a', N'de0c0000-0000-4000-8000-000000000006', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-00000000001b', N'de0c0000-0000-4000-8000-000000000006', (SELECT Id FROM @Song WHERE K = N'DAP3'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-00000000001c', N'de0c0000-0000-4000-8000-000000000006', (SELECT Id FROM @Song WHERE K = N'DANG4'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-00000000001d', N'de0c0000-0000-4000-8000-000000000006', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-00000000001e', N'de0c0000-0000-4000-8000-000000000006', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-00000000001f', N'de0c0000-0000-4000-8000-000000000007', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000020', N'de0c0000-0000-4000-8000-000000000007', (SELECT Id FROM @Song WHERE K = N'DAP1'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000021', N'de0c0000-0000-4000-8000-000000000007', (SELECT Id FROM @Song WHERE K = N'DANG3'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000022', N'de0c0000-0000-4000-8000-000000000007', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000023', N'de0c0000-0000-4000-8000-000000000007', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000024', N'de0c0000-0000-4000-8000-000000000008', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000025', N'de0c0000-0000-4000-8000-000000000008', (SELECT Id FROM @Song WHERE K = N'DAP4'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000026', N'de0c0000-0000-4000-8000-000000000008', (SELECT Id FROM @Song WHERE K = N'DANG2'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000027', N'de0c0000-0000-4000-8000-000000000008', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000028', N'de0c0000-0000-4000-8000-000000000008', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000029', N'de0c0000-0000-4000-8000-000000000009', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-00000000002a', N'de0c0000-0000-4000-8000-000000000009', (SELECT Id FROM @Song WHERE K = N'DAP2'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-00000000002b', N'de0c0000-0000-4000-8000-000000000009', (SELECT Id FROM @Song WHERE K = N'DANG1'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-00000000002c', N'de0c0000-0000-4000-8000-000000000009', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-00000000002d', N'de0c0000-0000-4000-8000-000000000009', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-00000000002e', N'de0c0000-0000-4000-8000-00000000000a', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-00000000002f', N'de0c0000-0000-4000-8000-00000000000a', (SELECT Id FROM @Song WHERE K = N'DAP0'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000030', N'de0c0000-0000-4000-8000-00000000000a', (SELECT Id FROM @Song WHERE K = N'DANG0'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000031', N'de0c0000-0000-4000-8000-00000000000a', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000032', N'de0c0000-0000-4000-8000-00000000000a', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000033', N'de0c0000-0000-4000-8000-00000000000b', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000034', N'de0c0000-0000-4000-8000-00000000000b', (SELECT Id FROM @Song WHERE K = N'DAP3'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000035', N'de0c0000-0000-4000-8000-00000000000b', (SELECT Id FROM @Song WHERE K = N'DANG4'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000036', N'de0c0000-0000-4000-8000-00000000000b', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000037', N'de0c0000-0000-4000-8000-00000000000b', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000038', N'de0c0000-0000-4000-8000-00000000000c', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000039', N'de0c0000-0000-4000-8000-00000000000c', (SELECT Id FROM @Song WHERE K = N'DAP1'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-00000000003a', N'de0c0000-0000-4000-8000-00000000000c', (SELECT Id FROM @Song WHERE K = N'DANG3'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-00000000003b', N'de0c0000-0000-4000-8000-00000000000c', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-00000000003c', N'de0c0000-0000-4000-8000-00000000000c', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-00000000003d', N'de0c0000-0000-4000-8000-00000000000d', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-00000000003e', N'de0c0000-0000-4000-8000-00000000000d', (SELECT Id FROM @Song WHERE K = N'DAP4'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-00000000003f', N'de0c0000-0000-4000-8000-00000000000d', (SELECT Id FROM @Song WHERE K = N'DANG2'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000040', N'de0c0000-0000-4000-8000-00000000000d', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000041', N'de0c0000-0000-4000-8000-00000000000d', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000042', N'de0c0000-0000-4000-8000-00000000000e', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000043', N'de0c0000-0000-4000-8000-00000000000e', (SELECT Id FROM @Song WHERE K = N'DAP2'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000044', N'de0c0000-0000-4000-8000-00000000000e', (SELECT Id FROM @Song WHERE K = N'DANG1'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000045', N'de0c0000-0000-4000-8000-00000000000e', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000046', N'de0c0000-0000-4000-8000-00000000000e', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000047', N'de0c0000-0000-4000-8000-00000000000f', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000048', N'de0c0000-0000-4000-8000-00000000000f', (SELECT Id FROM @Song WHERE K = N'DAP0'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000049', N'de0c0000-0000-4000-8000-00000000000f', (SELECT Id FROM @Song WHERE K = N'DANG0'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-00000000004a', N'de0c0000-0000-4000-8000-00000000000f', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-00000000004b', N'de0c0000-0000-4000-8000-00000000000f', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-00000000004c', N'de0c0000-0000-4000-8000-000000000010', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-00000000004d', N'de0c0000-0000-4000-8000-000000000010', (SELECT Id FROM @Song WHERE K = N'DAP3'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-00000000004e', N'de0c0000-0000-4000-8000-000000000010', (SELECT Id FROM @Song WHERE K = N'DANG4'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-00000000004f', N'de0c0000-0000-4000-8000-000000000010', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000050', N'de0c0000-0000-4000-8000-000000000010', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000051', N'de0c0000-0000-4000-8000-000000000011', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000052', N'de0c0000-0000-4000-8000-000000000011', (SELECT Id FROM @Song WHERE K = N'DAP1'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000053', N'de0c0000-0000-4000-8000-000000000011', (SELECT Id FROM @Song WHERE K = N'DANG3'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000054', N'de0c0000-0000-4000-8000-000000000011', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000055', N'de0c0000-0000-4000-8000-000000000011', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000056', N'de0c0000-0000-4000-8000-000000000012', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000057', N'de0c0000-0000-4000-8000-000000000012', (SELECT Id FROM @Song WHERE K = N'DAP4'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000058', N'de0c0000-0000-4000-8000-000000000012', (SELECT Id FROM @Song WHERE K = N'DANG2'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000059', N'de0c0000-0000-4000-8000-000000000012', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-00000000005a', N'de0c0000-0000-4000-8000-000000000012', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-00000000005b', N'de0c0000-0000-4000-8000-000000000013', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-00000000005c', N'de0c0000-0000-4000-8000-000000000013', (SELECT Id FROM @Song WHERE K = N'DAP2'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-00000000005d', N'de0c0000-0000-4000-8000-000000000013', (SELECT Id FROM @Song WHERE K = N'DANG1'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-00000000005e', N'de0c0000-0000-4000-8000-000000000013', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-00000000005f', N'de0c0000-0000-4000-8000-000000000013', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000060', N'de0c0000-0000-4000-8000-000000000014', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000061', N'de0c0000-0000-4000-8000-000000000014', (SELECT Id FROM @Song WHERE K = N'DAP0'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000062', N'de0c0000-0000-4000-8000-000000000014', (SELECT Id FROM @Song WHERE K = N'DANG0'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000063', N'de0c0000-0000-4000-8000-000000000014', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000064', N'de0c0000-0000-4000-8000-000000000014', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000065', N'de0c0000-0000-4000-8000-000000000015', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000066', N'de0c0000-0000-4000-8000-000000000015', (SELECT Id FROM @Song WHERE K = N'DAP3'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000067', N'de0c0000-0000-4000-8000-000000000015', (SELECT Id FROM @Song WHERE K = N'DANG4'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000068', N'de0c0000-0000-4000-8000-000000000015', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000069', N'de0c0000-0000-4000-8000-000000000015', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-00000000006a', N'de0c0000-0000-4000-8000-000000000016', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-00000000006b', N'de0c0000-0000-4000-8000-000000000016', (SELECT Id FROM @Song WHERE K = N'DAP1'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-00000000006c', N'de0c0000-0000-4000-8000-000000000016', (SELECT Id FROM @Song WHERE K = N'DANG3'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-00000000006d', N'de0c0000-0000-4000-8000-000000000016', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-00000000006e', N'de0c0000-0000-4000-8000-000000000016', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-00000000006f', N'de0c0000-0000-4000-8000-000000000017', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000070', N'de0c0000-0000-4000-8000-000000000017', (SELECT Id FROM @Song WHERE K = N'DAP4'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000071', N'de0c0000-0000-4000-8000-000000000017', (SELECT Id FROM @Song WHERE K = N'DANG2'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000072', N'de0c0000-0000-4000-8000-000000000017', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000073', N'de0c0000-0000-4000-8000-000000000017', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000074', N'de0c0000-0000-4000-8000-000000000018', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000075', N'de0c0000-0000-4000-8000-000000000018', (SELECT Id FROM @Song WHERE K = N'DAP2'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000076', N'de0c0000-0000-4000-8000-000000000018', (SELECT Id FROM @Song WHERE K = N'DANG1'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000077', N'de0c0000-0000-4000-8000-000000000018', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000078', N'de0c0000-0000-4000-8000-000000000018', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000079', N'de0c0000-0000-4000-8000-000000000019', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-00000000007a', N'de0c0000-0000-4000-8000-000000000019', (SELECT Id FROM @Song WHERE K = N'DAP0'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-00000000007b', N'de0c0000-0000-4000-8000-000000000019', (SELECT Id FROM @Song WHERE K = N'DANG0'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-00000000007c', N'de0c0000-0000-4000-8000-000000000019', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-00000000007d', N'de0c0000-0000-4000-8000-000000000019', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-00000000007e', N'de0c0000-0000-4000-8000-00000000001a', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-00000000007f', N'de0c0000-0000-4000-8000-00000000001a', (SELECT Id FROM @Song WHERE K = N'DAP3'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000080', N'de0c0000-0000-4000-8000-00000000001a', (SELECT Id FROM @Song WHERE K = N'DANG4'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000081', N'de0c0000-0000-4000-8000-00000000001a', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000082', N'de0c0000-0000-4000-8000-00000000001a', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000083', N'de0c0000-0000-4000-8000-00000000001b', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000084', N'de0c0000-0000-4000-8000-00000000001b', (SELECT Id FROM @Song WHERE K = N'DAP2'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000085', N'de0c0000-0000-4000-8000-00000000001b', (SELECT Id FROM @Song WHERE K = N'DANG1'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000086', N'de0c0000-0000-4000-8000-00000000001b', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000087', N'de0c0000-0000-4000-8000-00000000001b', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000088', N'de0c0000-0000-4000-8000-00000000001c', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000089', N'de0c0000-0000-4000-8000-00000000001c', (SELECT Id FROM @Song WHERE K = N'DAP0'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-00000000008a', N'de0c0000-0000-4000-8000-00000000001c', (SELECT Id FROM @Song WHERE K = N'DANG0'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-00000000008b', N'de0c0000-0000-4000-8000-00000000001c', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-00000000008c', N'de0c0000-0000-4000-8000-00000000001c', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-00000000008d', N'de0c0000-0000-4000-8000-00000000001d', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-00000000008e', N'de0c0000-0000-4000-8000-00000000001d', (SELECT Id FROM @Song WHERE K = N'DAP3'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-00000000008f', N'de0c0000-0000-4000-8000-00000000001d', (SELECT Id FROM @Song WHERE K = N'DANG4'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000090', N'de0c0000-0000-4000-8000-00000000001d', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000091', N'de0c0000-0000-4000-8000-00000000001d', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000092', N'de0c0000-0000-4000-8000-00000000001e', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000093', N'de0c0000-0000-4000-8000-00000000001e', (SELECT Id FROM @Song WHERE K = N'DAP1'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000094', N'de0c0000-0000-4000-8000-00000000001e', (SELECT Id FROM @Song WHERE K = N'DANG3'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-000000000095', N'de0c0000-0000-4000-8000-00000000001e', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-000000000096', N'de0c0000-0000-4000-8000-00000000001e', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-000000000097', N'de0c0000-0000-4000-8000-00000000001f', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-000000000098', N'de0c0000-0000-4000-8000-00000000001f', (SELECT Id FROM @Song WHERE K = N'DAP4'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-000000000099', N'de0c0000-0000-4000-8000-00000000001f', (SELECT Id FROM @Song WHERE K = N'DANG2'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-00000000009a', N'de0c0000-0000-4000-8000-00000000001f', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-00000000009b', N'de0c0000-0000-4000-8000-00000000001f', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-00000000009c', N'de0c0000-0000-4000-8000-000000000020', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-00000000009d', N'de0c0000-0000-4000-8000-000000000020', (SELECT Id FROM @Song WHERE K = N'DAP2'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-00000000009e', N'de0c0000-0000-4000-8000-000000000020', (SELECT Id FROM @Song WHERE K = N'DANG1'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-00000000009f', N'de0c0000-0000-4000-8000-000000000020', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-0000000000a0', N'de0c0000-0000-4000-8000-000000000020', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-0000000000a1', N'de0c0000-0000-4000-8000-000000000021', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-0000000000a2', N'de0c0000-0000-4000-8000-000000000021', (SELECT Id FROM @Song WHERE K = N'DAP0'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-0000000000a3', N'de0c0000-0000-4000-8000-000000000021', (SELECT Id FROM @Song WHERE K = N'DANG0'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-0000000000a4', N'de0c0000-0000-4000-8000-000000000021', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-0000000000a5', N'de0c0000-0000-4000-8000-000000000021', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-0000000000a6', N'de0c0000-0000-4000-8000-000000000022', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-0000000000a7', N'de0c0000-0000-4000-8000-000000000022', (SELECT Id FROM @Song WHERE K = N'DAP3'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-0000000000a8', N'de0c0000-0000-4000-8000-000000000022', (SELECT Id FROM @Song WHERE K = N'DANG4'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-0000000000a9', N'de0c0000-0000-4000-8000-000000000022', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-0000000000aa', N'de0c0000-0000-4000-8000-000000000022', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-0000000000ab', N'de0c0000-0000-4000-8000-000000000023', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-0000000000ac', N'de0c0000-0000-4000-8000-000000000023', (SELECT Id FROM @Song WHERE K = N'DAP1'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-0000000000ad', N'de0c0000-0000-4000-8000-000000000023', (SELECT Id FROM @Song WHERE K = N'DANG3'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-0000000000ae', N'de0c0000-0000-4000-8000-000000000023', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-0000000000af', N'de0c0000-0000-4000-8000-000000000023', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-0000000000b0', N'de0c0000-0000-4000-8000-000000000024', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-0000000000b1', N'de0c0000-0000-4000-8000-000000000024', (SELECT Id FROM @Song WHERE K = N'DAP4'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-0000000000b2', N'de0c0000-0000-4000-8000-000000000024', (SELECT Id FROM @Song WHERE K = N'DANG2'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-0000000000b3', N'de0c0000-0000-4000-8000-000000000024', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-0000000000b4', N'de0c0000-0000-4000-8000-000000000024', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-0000000000b5', N'de0c0000-0000-4000-8000-000000000025', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-0000000000b6', N'de0c0000-0000-4000-8000-000000000025', (SELECT Id FROM @Song WHERE K = N'DAP0'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-0000000000b7', N'de0c0000-0000-4000-8000-000000000025', (SELECT Id FROM @Song WHERE K = N'DANG0'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-0000000000b8', N'de0c0000-0000-4000-8000-000000000025', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-0000000000b9', N'de0c0000-0000-4000-8000-000000000025', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-0000000000ba', N'de0c0000-0000-4000-8000-000000000026', (SELECT Id FROM @Song WHERE K = N'NHAP0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-0000000000bb', N'de0c0000-0000-4000-8000-000000000026', (SELECT Id FROM @Song WHERE K = N'DAP0'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-0000000000bc', N'de0c0000-0000-4000-8000-000000000026', (SELECT Id FROM @Song WHERE K = N'DANG0'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-0000000000bd', N'de0c0000-0000-4000-8000-000000000026', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-0000000000be', N'de0c0000-0000-4000-8000-000000000026', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-0000000000bf', N'de0c0000-0000-4000-8000-000000000027', (SELECT Id FROM @Song WHERE K = N'NHAP2'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-0000000000c0', N'de0c0000-0000-4000-8000-000000000027', (SELECT Id FROM @Song WHERE K = N'DAP3'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-0000000000c1', N'de0c0000-0000-4000-8000-000000000027', (SELECT Id FROM @Song WHERE K = N'DANG4'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-0000000000c2', N'de0c0000-0000-4000-8000-000000000027', (SELECT Id FROM @Song WHERE K = N'HIEP0'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-0000000000c3', N'de0c0000-0000-4000-8000-000000000027', (SELECT Id FROM @Song WHERE K = N'KET0'), @SlotRecessional, 5, NULL),
  (N'de0d0000-0000-4000-8000-0000000000c4', N'de0c0000-0000-4000-8000-000000000028', (SELECT Id FROM @Song WHERE K = N'XMAS0'), @SlotEntrance, 1, NULL),
  (N'de0d0000-0000-4000-8000-0000000000c5', N'de0c0000-0000-4000-8000-000000000028', (SELECT Id FROM @Song WHERE K = N'DAP0'), @SlotPsalm, 2, NULL),
  (N'de0d0000-0000-4000-8000-0000000000c6', N'de0c0000-0000-4000-8000-000000000028', (SELECT Id FROM @Song WHERE K = N'XMAS1'), @SlotOffertory, 3, NULL),
  (N'de0d0000-0000-4000-8000-0000000000c7', N'de0c0000-0000-4000-8000-000000000028', (SELECT Id FROM @Song WHERE K = N'XMAS3'), @SlotCommunion, 4, NULL),
  (N'de0d0000-0000-4000-8000-0000000000c8', N'de0c0000-0000-4000-8000-000000000028', (SELECT Id FROM @Song WHERE K = N'XMAS4'), @SlotRecessional, 5, NULL);

-- SongListReviews: 40 rows
INSERT INTO [SongListReviews] ([Id], [SongListId], [ReviewerId], [Decision], [Notes], [ReviewedAt]) VALUES
  (N'de0e0000-0000-4000-8000-000000000001', N'de0c0000-0000-4000-8000-000000000001', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -12, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000002', N'de0c0000-0000-4000-8000-000000000002', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -19, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000003', N'de0c0000-0000-4000-8000-000000000003', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -26, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000004', N'de0c0000-0000-4000-8000-000000000004', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -33, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000005', N'de0c0000-0000-4000-8000-000000000005', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -40, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000006', N'de0c0000-0000-4000-8000-000000000006', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -47, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000007', N'de0c0000-0000-4000-8000-000000000007', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -54, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000008', N'de0c0000-0000-4000-8000-000000000008', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -61, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000009', N'de0c0000-0000-4000-8000-000000000009', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -68, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-00000000000a', N'de0c0000-0000-4000-8000-00000000000a', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -75, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-00000000000b', N'de0c0000-0000-4000-8000-00000000000b', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -82, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-00000000000c', N'de0c0000-0000-4000-8000-00000000000c', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -89, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-00000000000d', N'de0c0000-0000-4000-8000-00000000000d', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -96, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-00000000000e', N'de0c0000-0000-4000-8000-00000000000e', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -103, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-00000000000f', N'de0c0000-0000-4000-8000-00000000000f', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -110, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000010', N'de0c0000-0000-4000-8000-000000000010', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -117, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000011', N'de0c0000-0000-4000-8000-000000000011', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -124, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000012', N'de0c0000-0000-4000-8000-000000000012', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -131, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000013', N'de0c0000-0000-4000-8000-000000000013', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -138, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000014', N'de0c0000-0000-4000-8000-000000000014', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -145, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000015', N'de0c0000-0000-4000-8000-000000000015', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -152, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000016', N'de0c0000-0000-4000-8000-000000000016', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -159, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000017', N'de0c0000-0000-4000-8000-000000000017', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -166, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000018', N'de0c0000-0000-4000-8000-000000000018', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -173, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000019', N'de0c0000-0000-4000-8000-000000000019', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -180, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-00000000001a', N'de0c0000-0000-4000-8000-00000000001a', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -187, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-00000000001b', N'de0c0000-0000-4000-8000-00000000001b', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -12, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-00000000001c', N'de0c0000-0000-4000-8000-00000000001c', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -19, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-00000000001d', N'de0c0000-0000-4000-8000-00000000001d', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -26, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-00000000001e', N'de0c0000-0000-4000-8000-00000000001e', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -33, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-00000000001f', N'de0c0000-0000-4000-8000-00000000001f', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -40, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000020', N'de0c0000-0000-4000-8000-000000000020', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -47, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000021', N'de0c0000-0000-4000-8000-000000000021', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -54, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000022', N'de0c0000-0000-4000-8000-000000000022', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -61, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000023', N'de0c0000-0000-4000-8000-000000000023', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -68, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000024', N'de0c0000-0000-4000-8000-000000000024', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -75, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000025', N'de0c0000-0000-4000-8000-000000000025', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -38, @Sun0) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000026', N'de0c0000-0000-4000-8000-000000000026', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -6, @DefenseDate) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000027', N'de0c0000-0000-4000-8000-000000000027', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 180, CAST(DATEADD(day, -6, @DefenseDate) AS datetime2))),
  (N'de0e0000-0000-4000-8000-000000000028', N'de0c0000-0000-4000-8000-000000000028', N'de010000-0000-4000-8000-000000000001', 0, N'Đồng ý.', DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)));

-- EventParticipations: 356 rows
INSERT INTO [EventParticipations] ([Id], [EventId], [MemberId], [Status], [RequestedAt], [RespondedAt], [Note], [LastReminderAt]) VALUES
  (N'de120000-0000-4000-8000-000000000001', N'de090000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -19, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000002', N'de090000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -18, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000003', N'de090000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -17, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000004', N'de090000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000004', 2, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -19, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-000000000005', N'de090000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -18, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000006', N'de090000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -17, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000007', N'de090000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -19, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000008', N'de090000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -18, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000009', N'de090000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -17, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000000a', N'de090000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -26, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000000b', N'de090000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -25, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000000c', N'de090000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -24, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000000d', N'de090000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -26, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000000e', N'de090000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -25, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000000f', N'de090000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -24, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000010', N'de090000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000007', 2, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -26, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-000000000011', N'de090000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000008', 2, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -25, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-000000000012', N'de090000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -24, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000013', N'de090000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -33, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000014', N'de090000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -32, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000015', N'de090000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -31, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000016', N'de090000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -33, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000017', N'de090000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -32, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000018', N'de090000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -31, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000019', N'de090000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -33, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000001a', N'de090000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -32, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000001b', N'de090000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -31, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000001c', N'de090000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -40, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000001d', N'de090000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -39, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000001e', N'de090000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -38, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000001f', N'de090000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -40, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000020', N'de090000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -39, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000021', N'de090000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -38, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000022', N'de090000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000007', 2, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -40, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-000000000023', N'de090000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -39, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000024', N'de090000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -38, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000025', N'de090000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -47, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000026', N'de090000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -46, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000027', N'de090000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -45, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000028', N'de090000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -47, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000029', N'de090000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -46, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000002a', N'de090000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -45, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000002b', N'de090000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -47, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000002c', N'de090000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -46, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000002d', N'de090000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -45, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000002e', N'de090000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -54, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000002f', N'de090000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -53, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000030', N'de090000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -52, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000031', N'de090000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -54, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000032', N'de090000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -53, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000033', N'de090000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -52, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000034', N'de090000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000007', 2, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -54, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-000000000035', N'de090000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -53, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000036', N'de090000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -52, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000037', N'de090000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -61, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000038', N'de090000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -60, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000039', N'de090000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -59, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000003a', N'de090000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -61, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000003b', N'de090000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -60, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000003c', N'de090000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -59, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000003d', N'de090000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -61, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000003e', N'de090000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -60, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000003f', N'de090000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -59, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000040', N'de090000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -68, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000041', N'de090000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -67, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000042', N'de090000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -66, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000043', N'de090000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -68, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000044', N'de090000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -67, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000045', N'de090000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -66, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000046', N'de090000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000007', 2, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -68, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-000000000047', N'de090000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -67, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000048', N'de090000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -66, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000049', N'de090000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -75, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000004a', N'de090000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -74, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000004b', N'de090000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -73, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000004c', N'de090000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -75, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000004d', N'de090000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -74, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000004e', N'de090000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -73, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000004f', N'de090000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -75, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000050', N'de090000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -74, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000051', N'de090000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -73, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000052', N'de090000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -82, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000053', N'de090000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -81, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000054', N'de090000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000003', 2, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -80, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-000000000055', N'de090000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -82, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000056', N'de090000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -81, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000057', N'de090000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -80, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000058', N'de090000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -82, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000059', N'de090000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -81, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000005a', N'de090000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -80, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000005b', N'de090000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -91, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -89, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000005c', N'de090000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -91, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -88, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000005d', N'de090000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -91, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -87, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000005e', N'de090000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -91, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -89, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000005f', N'de090000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000005', 2, DATEADD(minute, 120, CAST(DATEADD(day, -91, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -88, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-000000000060', N'de090000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -91, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -87, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000061', N'de090000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -91, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -89, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000062', N'de090000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -91, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -88, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000063', N'de090000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -91, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -87, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000064', N'de090000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -98, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -96, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000065', N'de090000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -98, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -95, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000066', N'de090000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -98, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -94, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000067', N'de090000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -98, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -96, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000068', N'de090000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -98, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -95, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000069', N'de090000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -98, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -94, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000006a', N'de090000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -98, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -96, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000006b', N'de090000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -98, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -95, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000006c', N'de090000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -98, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -94, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000006d', N'de090000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -105, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -103, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000006e', N'de090000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -105, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -102, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000006f', N'de090000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000003', 2, DATEADD(minute, 120, CAST(DATEADD(day, -105, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -101, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-000000000070', N'de090000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -105, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -103, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000071', N'de090000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -105, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -102, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000072', N'de090000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -105, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -101, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000073', N'de090000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -105, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -103, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000074', N'de090000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -105, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -102, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000075', N'de090000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -105, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -101, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000076', N'de090000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -112, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -110, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000077', N'de090000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -112, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -109, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000078', N'de090000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -112, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -108, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000079', N'de090000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -112, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -110, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000007a', N'de090000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -112, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -109, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000007b', N'de090000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -112, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -108, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000007c', N'de090000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -112, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -110, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000007d', N'de090000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -112, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -109, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000007e', N'de090000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -112, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -108, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000007f', N'de090000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -119, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -117, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000080', N'de090000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -119, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -116, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000081', N'de090000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -119, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -115, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000082', N'de090000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -119, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -117, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000083', N'de090000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -119, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -116, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000084', N'de090000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -119, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -115, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000085', N'de090000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -119, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -117, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000086', N'de090000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -119, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -116, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000087', N'de090000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -119, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -115, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000088', N'de090000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -126, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -124, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000089', N'de090000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000002', 2, DATEADD(minute, 120, CAST(DATEADD(day, -126, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -123, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-00000000008a', N'de090000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -126, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -122, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000008b', N'de090000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000004', 2, DATEADD(minute, 120, CAST(DATEADD(day, -126, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -124, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-00000000008c', N'de090000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -126, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -123, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000008d', N'de090000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -126, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -122, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000008e', N'de090000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -126, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -124, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000008f', N'de090000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -126, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -123, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000090', N'de090000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -126, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -122, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000091', N'de090000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -133, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -131, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000092', N'de090000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -133, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -130, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000093', N'de090000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -133, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -129, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000094', N'de090000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -133, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -131, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000095', N'de090000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -133, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -130, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000096', N'de090000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -133, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -129, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000097', N'de090000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -133, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -131, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000098', N'de090000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -133, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -130, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000099', N'de090000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -133, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -129, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000009a', N'de090000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -140, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -138, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000009b', N'de090000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -140, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -137, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000009c', N'de090000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -140, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -136, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000009d', N'de090000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000004', 2, DATEADD(minute, 120, CAST(DATEADD(day, -140, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -138, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-00000000009e', N'de090000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -140, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -137, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000009f', N'de090000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -140, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -136, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000a0', N'de090000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -140, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -138, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000a1', N'de090000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -140, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -137, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000a2', N'de090000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -140, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -136, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000a3', N'de090000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000001', 2, DATEADD(minute, 120, CAST(DATEADD(day, -147, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -145, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-0000000000a4', N'de090000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -147, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -144, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000a5', N'de090000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -147, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -143, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000a6', N'de090000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -147, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -145, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000a7', N'de090000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -147, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -144, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000a8', N'de090000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -147, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -143, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000a9', N'de090000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -147, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -145, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000aa', N'de090000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -147, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -144, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000ab', N'de090000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000009', 2, DATEADD(minute, 120, CAST(DATEADD(day, -147, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -143, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-0000000000ac', N'de090000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -154, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -152, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000ad', N'de090000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -154, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -151, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000ae', N'de090000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -154, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -150, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000af', N'de090000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -154, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -152, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000b0', N'de090000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -154, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -151, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000b1', N'de090000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -154, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -150, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000b2', N'de090000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -154, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -152, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000b3', N'de090000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -154, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -151, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000b4', N'de090000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -154, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -150, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000b5', N'de090000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -161, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -159, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000b6', N'de090000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -161, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -158, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000b7', N'de090000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -161, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -157, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000b8', N'de090000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -161, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -159, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000b9', N'de090000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -161, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -158, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000ba', N'de090000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -161, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -157, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000bb', N'de090000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -161, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -159, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000bc', N'de090000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000008', 2, DATEADD(minute, 120, CAST(DATEADD(day, -161, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -158, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-0000000000bd', N'de090000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -161, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -157, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000be', N'de090000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -168, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -166, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000bf', N'de090000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -168, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -165, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000c0', N'de090000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -168, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -164, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000c1', N'de090000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -168, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -166, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000c2', N'de090000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -168, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -165, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000c3', N'de090000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -168, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -164, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000c4', N'de090000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -168, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -166, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000c5', N'de090000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -168, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -165, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000c6', N'de090000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -168, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -164, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000c7', N'de090000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -175, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -173, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000c8', N'de090000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -175, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -172, @Sun0) AS datetime2)), NULL, NULL);
INSERT INTO [EventParticipations] ([Id], [EventId], [MemberId], [Status], [RequestedAt], [RespondedAt], [Note], [LastReminderAt]) VALUES
  (N'de120000-0000-4000-8000-0000000000c9', N'de090000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -175, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -171, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000ca', N'de090000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000004', 2, DATEADD(minute, 120, CAST(DATEADD(day, -175, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -173, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-0000000000cb', N'de090000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000005', 2, DATEADD(minute, 120, CAST(DATEADD(day, -175, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -172, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-0000000000cc', N'de090000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000006', 2, DATEADD(minute, 120, CAST(DATEADD(day, -175, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -171, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-0000000000cd', N'de090000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -175, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -173, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000ce', N'de090000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -175, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -172, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000cf', N'de090000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -175, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -171, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000d0', N'de090000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -182, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -180, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000d1', N'de090000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -182, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -179, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000d2', N'de090000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -182, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -178, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000d3', N'de090000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -182, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -180, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000d4', N'de090000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000005', 2, DATEADD(minute, 120, CAST(DATEADD(day, -182, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -179, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-0000000000d5', N'de090000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -182, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -178, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000d6', N'de090000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000007', 2, DATEADD(minute, 120, CAST(DATEADD(day, -182, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -180, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-0000000000d7', N'de090000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -182, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -179, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000d8', N'de090000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -182, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -178, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000d9', N'de090000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -189, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -187, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000da', N'de090000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -189, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -186, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000db', N'de090000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -189, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -185, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000dc', N'de090000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -189, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -187, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000dd', N'de090000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -189, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -186, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000de', N'de090000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -189, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -185, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000df', N'de090000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -189, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -187, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000e0', N'de090000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -189, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -186, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000e1', N'de090000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -189, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -185, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000e2', N'de090000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -196, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -194, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000e3', N'de090000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -196, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -193, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000e4', N'de090000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -196, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -192, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000e5', N'de090000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -196, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -194, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000e6', N'de090000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -196, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -193, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000e7', N'de090000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -196, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -192, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000e8', N'de090000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -196, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -194, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000e9', N'de090000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -196, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -193, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000ea', N'de090000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -196, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -192, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000eb', N'de090000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-00000000000a', 1, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -19, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000ec', N'de090000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-00000000000b', 1, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -18, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000ed', N'de090000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-00000000000c', 1, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -17, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000ee', N'de090000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-00000000000d', 1, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -19, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000ef', N'de090000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-00000000000e', 1, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -18, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000f0', N'de090000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-00000000000f', 1, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -17, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000f1', N'de090000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-000000000010', 1, DATEADD(minute, 120, CAST(DATEADD(day, -21, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -19, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000f2', N'de090000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-00000000000a', 1, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -26, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000f3', N'de090000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-00000000000b', 1, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -25, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000f4', N'de090000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-00000000000c', 1, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -24, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000f5', N'de090000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-00000000000d', 1, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -26, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000f6', N'de090000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-00000000000e', 1, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -25, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000f7', N'de090000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-00000000000f', 1, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -24, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000f8', N'de090000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-000000000010', 2, DATEADD(minute, 120, CAST(DATEADD(day, -28, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -26, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-0000000000f9', N'de090000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-00000000000a', 1, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -33, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000fa', N'de090000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-00000000000b', 1, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -32, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000fb', N'de090000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-00000000000c', 2, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -31, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-0000000000fc', N'de090000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-00000000000d', 1, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -33, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000fd', N'de090000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-00000000000e', 1, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -32, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000fe', N'de090000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-00000000000f', 1, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -31, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-0000000000ff', N'de090000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-000000000010', 1, DATEADD(minute, 120, CAST(DATEADD(day, -35, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -33, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000100', N'de090000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-00000000000a', 1, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -40, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000101', N'de090000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-00000000000b', 1, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -39, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000102', N'de090000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-00000000000c', 1, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -38, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000103', N'de090000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-00000000000d', 1, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -40, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000104', N'de090000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-00000000000e', 1, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -39, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000105', N'de090000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-00000000000f', 1, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -38, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000106', N'de090000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-000000000010', 1, DATEADD(minute, 120, CAST(DATEADD(day, -42, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -40, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000107', N'de090000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-00000000000a', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -47, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000108', N'de090000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-00000000000b', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -46, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000109', N'de090000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-00000000000c', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -45, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000010a', N'de090000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-00000000000d', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -47, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000010b', N'de090000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-00000000000e', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -46, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000010c', N'de090000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-00000000000f', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -45, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000010d', N'de090000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-000000000010', 2, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -47, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-00000000010e', N'de090000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-00000000000a', 1, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -54, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000010f', N'de090000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-00000000000b', 1, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -53, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000110', N'de090000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-00000000000c', 1, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -52, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000111', N'de090000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-00000000000d', 1, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -54, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000112', N'de090000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-00000000000e', 1, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -53, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000113', N'de090000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-00000000000f', 1, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -52, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000114', N'de090000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-000000000010', 1, DATEADD(minute, 120, CAST(DATEADD(day, -56, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -54, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000115', N'de090000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-00000000000a', 1, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -61, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000116', N'de090000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-00000000000b', 1, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -60, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000117', N'de090000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-00000000000c', 1, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -59, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000118', N'de090000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-00000000000d', 1, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -61, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000119', N'de090000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-00000000000e', 1, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -60, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000011a', N'de090000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-00000000000f', 1, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -59, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000011b', N'de090000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-000000000010', 1, DATEADD(minute, 120, CAST(DATEADD(day, -63, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -61, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000011c', N'de090000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-00000000000a', 1, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -68, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000011d', N'de090000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-00000000000b', 2, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -67, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-00000000011e', N'de090000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-00000000000c', 2, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -66, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-00000000011f', N'de090000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-00000000000d', 1, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -68, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000120', N'de090000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-00000000000e', 1, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -67, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000121', N'de090000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-00000000000f', 2, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -66, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-000000000122', N'de090000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-000000000010', 2, DATEADD(minute, 120, CAST(DATEADD(day, -70, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -68, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-000000000123', N'de090000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-00000000000a', 1, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -75, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000124', N'de090000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-00000000000b', 1, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -74, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000125', N'de090000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-00000000000c', 1, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -73, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000126', N'de090000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-00000000000d', 1, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -75, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000127', N'de090000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-00000000000e', 1, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -74, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000128', N'de090000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-00000000000f', 2, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -73, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-000000000129', N'de090000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-000000000010', 1, DATEADD(minute, 120, CAST(DATEADD(day, -77, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -75, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000012a', N'de090000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-00000000000a', 1, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -82, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000012b', N'de090000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-00000000000b', 1, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -81, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000012c', N'de090000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-00000000000c', 2, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -80, @Sun0) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-00000000012d', N'de090000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-00000000000d', 1, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -82, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000012e', N'de090000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-00000000000e', 1, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -81, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000012f', N'de090000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-00000000000f', 1, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -80, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000130', N'de090000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-000000000010', 1, DATEADD(minute, 120, CAST(DATEADD(day, -84, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -82, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000131', N'de090000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000001', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -47, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000132', N'de090000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -46, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000133', N'de090000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -45, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000134', N'de090000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000004', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -47, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000135', N'de090000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000005', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -46, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000136', N'de090000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -45, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000137', N'de090000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -47, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000138', N'de090000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -46, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000139', N'de090000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -45, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000013a', N'de090000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-00000000000a', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 789, CAST(DATEADD(day, -47, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000013b', N'de090000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-00000000000b', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 790, CAST(DATEADD(day, -46, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000013c', N'de090000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-00000000000c', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 791, CAST(DATEADD(day, -45, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000013d', N'de090000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-00000000000d', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 792, CAST(DATEADD(day, -47, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000013e', N'de090000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-00000000000e', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 793, CAST(DATEADD(day, -46, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000013f', N'de090000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-00000000000f', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 794, CAST(DATEADD(day, -45, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000140', N'de090000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000010', 1, DATEADD(minute, 120, CAST(DATEADD(day, -49, @Sun0) AS datetime2)), DATEADD(minute, 795, CAST(DATEADD(day, -47, @Sun0) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000141', N'de090000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000002', 0, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), NULL, NULL, NULL),
  (N'de120000-0000-4000-8000-000000000142', N'de090000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -6, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000143', N'de090000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000004', 2, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -5, @DefenseDate) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-000000000144', N'de090000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000005', 3, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -7, @DefenseDate) AS datetime2)), N'Có thể đến trễ.', NULL),
  (N'de120000-0000-4000-8000-000000000145', N'de090000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -6, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000146', N'de090000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -5, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000147', N'de090000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -7, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000148', N'de090000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -6, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000149', N'de090000-0000-4000-8000-000000000027', N'de020000-0000-4000-8000-000000000002', 1, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -7, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000014a', N'de090000-0000-4000-8000-000000000027', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -6, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000014b', N'de090000-0000-4000-8000-000000000027', N'de020000-0000-4000-8000-000000000004', 3, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -5, @DefenseDate) AS datetime2)), N'Có thể đến trễ.', NULL),
  (N'de120000-0000-4000-8000-00000000014c', N'de090000-0000-4000-8000-000000000027', N'de020000-0000-4000-8000-000000000005', 0, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), NULL, NULL, NULL),
  (N'de120000-0000-4000-8000-00000000014d', N'de090000-0000-4000-8000-000000000027', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -6, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000014e', N'de090000-0000-4000-8000-000000000027', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -5, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000014f', N'de090000-0000-4000-8000-000000000027', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -7, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000150', N'de090000-0000-4000-8000-000000000027', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -6, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000151', N'de090000-0000-4000-8000-000000000028', N'de020000-0000-4000-8000-000000000011', 1, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -7, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000152', N'de090000-0000-4000-8000-000000000028', N'de020000-0000-4000-8000-000000000012', 1, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 781, CAST(DATEADD(day, -6, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000153', N'de090000-0000-4000-8000-000000000028', N'de020000-0000-4000-8000-000000000013', 1, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -5, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000154', N'de090000-0000-4000-8000-000000000028', N'de020000-0000-4000-8000-000000000014', 0, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), NULL, NULL, NULL),
  (N'de120000-0000-4000-8000-000000000155', N'de090000-0000-4000-8000-000000000028', N'de020000-0000-4000-8000-000000000015', 1, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -6, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000156', N'de090000-0000-4000-8000-000000000028', N'de020000-0000-4000-8000-000000000016', 2, DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -5, @DefenseDate) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-000000000157', N'de090000-0000-4000-8000-000000000029', N'de020000-0000-4000-8000-000000000003', 1, DATEADD(minute, 120, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -9, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000158', N'de090000-0000-4000-8000-000000000029', N'de020000-0000-4000-8000-000000000004', 0, DATEADD(minute, 120, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2)), NULL, NULL, NULL),
  (N'de120000-0000-4000-8000-000000000159', N'de090000-0000-4000-8000-000000000029', N'de020000-0000-4000-8000-000000000005', 2, DATEADD(minute, 120, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2)), DATEADD(minute, 782, CAST(DATEADD(day, -7, @DefenseDate) AS datetime2)), N'Bận việc gia đình.', NULL),
  (N'de120000-0000-4000-8000-00000000015a', N'de090000-0000-4000-8000-000000000029', N'de020000-0000-4000-8000-000000000006', 1, DATEADD(minute, 120, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2)), DATEADD(minute, 783, CAST(DATEADD(day, -9, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000015b', N'de090000-0000-4000-8000-000000000029', N'de020000-0000-4000-8000-000000000007', 1, DATEADD(minute, 120, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2)), DATEADD(minute, 784, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000015c', N'de090000-0000-4000-8000-000000000029', N'de020000-0000-4000-8000-000000000008', 1, DATEADD(minute, 120, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2)), DATEADD(minute, 785, CAST(DATEADD(day, -7, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000015d', N'de090000-0000-4000-8000-000000000029', N'de020000-0000-4000-8000-000000000009', 1, DATEADD(minute, 120, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2)), DATEADD(minute, 786, CAST(DATEADD(day, -9, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000015e', N'de090000-0000-4000-8000-000000000029', N'de020000-0000-4000-8000-00000000000a', 1, DATEADD(minute, 120, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2)), DATEADD(minute, 787, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-00000000015f', N'de090000-0000-4000-8000-000000000029', N'de020000-0000-4000-8000-00000000000b', 1, DATEADD(minute, 120, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2)), DATEADD(minute, 788, CAST(DATEADD(day, -7, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000160', N'de090000-0000-4000-8000-000000000029', N'de020000-0000-4000-8000-00000000000c', 3, DATEADD(minute, 120, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2)), DATEADD(minute, 789, CAST(DATEADD(day, -9, @DefenseDate) AS datetime2)), N'Có thể đến trễ.', NULL),
  (N'de120000-0000-4000-8000-000000000161', N'de090000-0000-4000-8000-000000000029', N'de020000-0000-4000-8000-00000000000d', 1, DATEADD(minute, 120, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2)), DATEADD(minute, 790, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000162', N'de090000-0000-4000-8000-000000000029', N'de020000-0000-4000-8000-00000000000e', 1, DATEADD(minute, 120, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2)), DATEADD(minute, 791, CAST(DATEADD(day, -7, @DefenseDate) AS datetime2)), NULL, NULL),
  (N'de120000-0000-4000-8000-000000000163', N'de090000-0000-4000-8000-000000000029', N'de020000-0000-4000-8000-00000000000f', 0, DATEADD(minute, 120, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2)), NULL, NULL, NULL),
  (N'de120000-0000-4000-8000-000000000164', N'de090000-0000-4000-8000-000000000029', N'de020000-0000-4000-8000-000000000010', 1, DATEADD(minute, 120, CAST(DATEADD(day, -10, @DefenseDate) AS datetime2)), DATEADD(minute, 793, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), NULL, NULL);

-- ServiceRosters: 38 rows
INSERT INTO [ServiceRosters] ([Id], [EventId], [Status], [GeneratedAt], [GeneratedBy], [FinalizedAt], [FinalizedBy], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [WholeServiceFinalizedAt]) VALUES
  (N'de100000-0000-4000-8000-000000000001', N'de090000-0000-4000-8000-000000000001', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -9, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -9, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -9, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -9, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000002', N'de090000-0000-4000-8000-000000000002', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -16, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -16, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -16, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -16, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000003', N'de090000-0000-4000-8000-000000000003', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -23, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -23, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -23, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -23, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000004', N'de090000-0000-4000-8000-000000000004', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -30, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -30, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -30, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -30, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000005', N'de090000-0000-4000-8000-000000000005', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -37, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -37, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -37, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -37, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000006', N'de090000-0000-4000-8000-000000000006', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -44, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -44, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -44, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -44, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000007', N'de090000-0000-4000-8000-000000000007', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -51, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -51, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -51, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -51, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000008', N'de090000-0000-4000-8000-000000000008', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -58, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -58, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -58, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -58, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000009', N'de090000-0000-4000-8000-000000000009', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -65, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -65, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -65, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -65, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-00000000000a', N'de090000-0000-4000-8000-00000000000a', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -72, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -72, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -72, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -72, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-00000000000b', N'de090000-0000-4000-8000-00000000000b', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -79, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -79, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -79, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -79, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-00000000000c', N'de090000-0000-4000-8000-00000000000c', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -86, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -86, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -86, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -86, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-00000000000d', N'de090000-0000-4000-8000-00000000000d', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -93, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -93, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -93, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -93, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-00000000000e', N'de090000-0000-4000-8000-00000000000e', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -100, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -100, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -100, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -100, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-00000000000f', N'de090000-0000-4000-8000-00000000000f', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -107, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -107, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -107, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -107, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000010', N'de090000-0000-4000-8000-000000000010', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -114, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -114, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -114, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -114, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000011', N'de090000-0000-4000-8000-000000000011', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -121, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -121, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -121, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -121, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000012', N'de090000-0000-4000-8000-000000000012', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -128, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -128, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -128, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -128, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000013', N'de090000-0000-4000-8000-000000000013', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -135, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -135, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -135, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -135, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000014', N'de090000-0000-4000-8000-000000000014', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -142, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -142, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -142, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -142, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000015', N'de090000-0000-4000-8000-000000000015', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -149, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -149, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -149, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -149, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000016', N'de090000-0000-4000-8000-000000000016', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -156, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -156, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -156, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -156, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000017', N'de090000-0000-4000-8000-000000000017', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -163, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -163, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -163, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -163, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000018', N'de090000-0000-4000-8000-000000000018', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -170, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -170, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -170, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -170, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000019', N'de090000-0000-4000-8000-000000000019', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -177, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -177, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -177, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -177, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-00000000001a', N'de090000-0000-4000-8000-00000000001a', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -184, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -184, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -184, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -184, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-00000000001b', N'de090000-0000-4000-8000-00000000001b', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -9, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -9, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -9, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -9, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-00000000001c', N'de090000-0000-4000-8000-00000000001c', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -16, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -16, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -16, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -16, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-00000000001d', N'de090000-0000-4000-8000-00000000001d', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -23, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -23, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -23, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -23, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-00000000001e', N'de090000-0000-4000-8000-00000000001e', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -30, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -30, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -30, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -30, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-00000000001f', N'de090000-0000-4000-8000-00000000001f', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -37, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -37, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -37, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -37, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000020', N'de090000-0000-4000-8000-000000000020', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -44, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -44, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -44, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -44, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000021', N'de090000-0000-4000-8000-000000000021', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -51, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -51, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -51, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -51, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000022', N'de090000-0000-4000-8000-000000000022', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -58, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -58, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -58, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -58, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000023', N'de090000-0000-4000-8000-000000000023', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -65, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -65, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -65, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -65, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000024', N'de090000-0000-4000-8000-000000000024', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -72, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -72, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -72, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 840, CAST(DATEADD(day, -72, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000025', N'de090000-0000-4000-8000-000000000025', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -31, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -31, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -31, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -31, @Sun0) AS datetime2))),
  (N'de100000-0000-4000-8000-000000000026', N'de090000-0000-4000-8000-000000000027', 2, NULL, NULL, DATEADD(minute, 840, CAST(DATEADD(day, -3, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -3, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -3, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 840, CAST(DATEADD(day, -3, @DefenseDate) AS datetime2)));

-- RosterAssignments: 116 rows
INSERT INTO [RosterAssignments] ([Id], [RosterId], [MemberId], [SkillId], [SongListItemId], [Source], [NotifiedAt], [ReplacedByAssignmentId], [Status], [Note]) VALUES
  (N'de110000-0000-4000-8000-000000000001', N'de100000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -9, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000002', N'de100000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -9, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000003', N'de100000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000007', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000002', 1, DATEADD(minute, 840, CAST(DATEADD(day, -9, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000004', N'de100000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -16, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000005', N'de100000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -16, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000006', N'de100000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000007', 1, DATEADD(minute, 840, CAST(DATEADD(day, -16, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000007', N'de100000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -23, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000008', N'de100000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -23, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000009', N'de100000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000007', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-00000000000c', 1, DATEADD(minute, 840, CAST(DATEADD(day, -23, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000000a', N'de100000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -30, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000000b', N'de100000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -30, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000000c', N'de100000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000011', 1, DATEADD(minute, 840, CAST(DATEADD(day, -30, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000000d', N'de100000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -37, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000000e', N'de100000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000008', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -37, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000000f', N'de100000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000007', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000016', 1, DATEADD(minute, 840, CAST(DATEADD(day, -37, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000010', N'de100000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -44, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000011', N'de100000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -44, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000012', N'de100000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-00000000001b', 1, DATEADD(minute, 840, CAST(DATEADD(day, -44, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000013', N'de100000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -51, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000014', N'de100000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -51, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000015', N'de100000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000007', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000020', 1, DATEADD(minute, 840, CAST(DATEADD(day, -51, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000016', N'de100000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -58, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000017', N'de100000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -58, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000018', N'de100000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000025', 1, DATEADD(minute, 840, CAST(DATEADD(day, -58, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000019', N'de100000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -65, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000001a', N'de100000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -65, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000001b', N'de100000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000007', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-00000000002a', 1, DATEADD(minute, 840, CAST(DATEADD(day, -65, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000001c', N'de100000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -72, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000001d', N'de100000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -72, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000001e', N'de100000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-00000000002f', 1, DATEADD(minute, 840, CAST(DATEADD(day, -72, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000001f', N'de100000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -79, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000020', N'de100000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -79, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000021', N'de100000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000007', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000034', 1, DATEADD(minute, 840, CAST(DATEADD(day, -79, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000022', N'de100000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -86, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000023', N'de100000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000008', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -86, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000024', N'de100000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000039', 1, DATEADD(minute, 840, CAST(DATEADD(day, -86, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000025', N'de100000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -93, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000026', N'de100000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -93, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000027', N'de100000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000007', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-00000000003e', 1, DATEADD(minute, 840, CAST(DATEADD(day, -93, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000028', N'de100000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -100, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000029', N'de100000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -100, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000002a', N'de100000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000043', 1, DATEADD(minute, 840, CAST(DATEADD(day, -100, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000002b', N'de100000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -107, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000002c', N'de100000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -107, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000002d', N'de100000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000007', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000048', 1, DATEADD(minute, 840, CAST(DATEADD(day, -107, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000002e', N'de100000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -114, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000002f', N'de100000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -114, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000030', N'de100000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-00000000004d', 1, DATEADD(minute, 840, CAST(DATEADD(day, -114, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000031', N'de100000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -121, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000032', N'de100000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -121, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000033', N'de100000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000007', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000052', 1, DATEADD(minute, 840, CAST(DATEADD(day, -121, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000034', N'de100000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -128, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000035', N'de100000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -128, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000036', N'de100000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000057', 1, DATEADD(minute, 840, CAST(DATEADD(day, -128, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000037', N'de100000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -135, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000038', N'de100000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000008', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -135, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000039', N'de100000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000007', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-00000000005c', 1, DATEADD(minute, 840, CAST(DATEADD(day, -135, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000003a', N'de100000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -142, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000003b', N'de100000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -142, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000003c', N'de100000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000061', 1, DATEADD(minute, 840, CAST(DATEADD(day, -142, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000003d', N'de100000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -149, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000003e', N'de100000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -149, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000003f', N'de100000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000007', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000066', 1, DATEADD(minute, 840, CAST(DATEADD(day, -149, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000040', N'de100000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -156, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000041', N'de100000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -156, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000042', N'de100000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-00000000006b', 1, DATEADD(minute, 840, CAST(DATEADD(day, -156, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000043', N'de100000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -163, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000044', N'de100000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -163, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000045', N'de100000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000007', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000070', 1, DATEADD(minute, 840, CAST(DATEADD(day, -163, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000046', N'de100000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -170, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000047', N'de100000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -170, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000048', N'de100000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000075', 1, DATEADD(minute, 840, CAST(DATEADD(day, -170, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000049', N'de100000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -177, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000004a', N'de100000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -177, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000004b', N'de100000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000007', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-00000000007a', 1, DATEADD(minute, 840, CAST(DATEADD(day, -177, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000004c', N'de100000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -184, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000004d', N'de100000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -184, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000004e', N'de100000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-00000000007f', 1, DATEADD(minute, 840, CAST(DATEADD(day, -184, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000004f', N'de100000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-00000000000d', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -9, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000050', N'de100000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-00000000000a', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -9, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000051', N'de100000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-00000000000e', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000084', 1, DATEADD(minute, 840, CAST(DATEADD(day, -9, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000052', N'de100000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-00000000000d', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -16, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000053', N'de100000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-00000000000a', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -16, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000054', N'de100000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-00000000000e', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000089', 1, DATEADD(minute, 840, CAST(DATEADD(day, -16, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000055', N'de100000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-00000000000d', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -23, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000056', N'de100000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-00000000000a', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -23, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000057', N'de100000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-00000000000e', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-00000000008e', 1, DATEADD(minute, 840, CAST(DATEADD(day, -23, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000058', N'de100000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-00000000000d', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -30, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000059', N'de100000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-00000000000a', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -30, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000005a', N'de100000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-00000000000e', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000093', 1, DATEADD(minute, 840, CAST(DATEADD(day, -30, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000005b', N'de100000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-00000000000d', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -37, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000005c', N'de100000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-00000000000a', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -37, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000005d', N'de100000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-00000000000e', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-000000000098', 1, DATEADD(minute, 840, CAST(DATEADD(day, -37, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000005e', N'de100000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-00000000000d', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -44, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000005f', N'de100000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-00000000000a', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -44, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000060', N'de100000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-00000000000e', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-00000000009d', 1, DATEADD(minute, 840, CAST(DATEADD(day, -44, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000061', N'de100000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-00000000000d', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -51, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000062', N'de100000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-00000000000a', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -51, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000063', N'de100000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-00000000000e', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-0000000000a2', 1, DATEADD(minute, 840, CAST(DATEADD(day, -51, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000064', N'de100000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-00000000000d', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -58, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000065', N'de100000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-00000000000a', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -58, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000066', N'de100000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-00000000000e', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-0000000000a7', 1, DATEADD(minute, 840, CAST(DATEADD(day, -58, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000067', N'de100000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-00000000000d', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -65, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000068', N'de100000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-00000000000a', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -65, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000069', N'de100000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-00000000000e', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-0000000000ac', 1, DATEADD(minute, 840, CAST(DATEADD(day, -65, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000006a', N'de100000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-00000000000d', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -72, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000006b', N'de100000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-00000000000a', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -72, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000006c', N'de100000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-00000000000e', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-0000000000b1', 1, DATEADD(minute, 840, CAST(DATEADD(day, -72, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000006d', N'de100000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000006', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -31, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000006e', N'de100000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000001', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -31, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-00000000006f', N'de100000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000010', N'de210000-0000-4000-8000-000000000006', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -31, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000070', N'de100000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-0000000000b6', 1, DATEADD(minute, 840, CAST(DATEADD(day, -31, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000071', N'de100000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-00000000000b', N'de210000-0000-4000-8000-000000000008', N'de0d0000-0000-4000-8000-0000000000b8', 1, DATEADD(minute, 840, CAST(DATEADD(day, -31, @Sun0) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000072', N'de100000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000002', N'de210000-0000-4000-8000-000000000005', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -3, @DefenseDate) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000073', N'de100000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000008', N'de210000-0000-4000-8000-00000000000a', NULL, 1, DATEADD(minute, 840, CAST(DATEADD(day, -3, @DefenseDate) AS datetime2)), NULL, 0, NULL),
  (N'de110000-0000-4000-8000-000000000074', N'de100000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000009', N'de210000-0000-4000-8000-000000000009', N'de0d0000-0000-4000-8000-0000000000bb', 1, DATEADD(minute, 840, CAST(DATEADD(day, -3, @DefenseDate) AS datetime2)), NULL, 0, NULL);

-- Rehearsals: 42 rows
INSERT INTO [Rehearsals] ([Id], [EventId], [LocationId], [StartTime], [EndTime], [Note], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [ChoirId], [IsJoint]) VALUES
  (N'de130000-0000-4000-8000-000000000001', N'de090000-0000-4000-8000-000000000001', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -10, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -10, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -17, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000002', N'de090000-0000-4000-8000-000000000002', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -17, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -17, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -24, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000003', N'de090000-0000-4000-8000-000000000003', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -24, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -24, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -31, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000004', N'de090000-0000-4000-8000-000000000004', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -38, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000005', N'de090000-0000-4000-8000-000000000005', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -38, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -38, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -45, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000006', N'de090000-0000-4000-8000-000000000006', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -45, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -45, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -52, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000007', N'de090000-0000-4000-8000-000000000007', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -52, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -52, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -59, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000008', N'de090000-0000-4000-8000-000000000008', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -59, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -59, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -66, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000009', N'de090000-0000-4000-8000-000000000009', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -66, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -66, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -73, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-00000000000a', N'de090000-0000-4000-8000-00000000000a', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -73, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -73, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -80, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-00000000000b', N'de090000-0000-4000-8000-00000000000b', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -80, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -80, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -87, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-00000000000c', N'de090000-0000-4000-8000-00000000000c', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -87, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -87, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -94, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-00000000000d', N'de090000-0000-4000-8000-00000000000d', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -94, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -94, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -101, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-00000000000e', N'de090000-0000-4000-8000-00000000000e', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -101, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -101, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -108, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-00000000000f', N'de090000-0000-4000-8000-00000000000f', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -108, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -108, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -115, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000010', N'de090000-0000-4000-8000-000000000010', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -115, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -115, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -122, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000011', N'de090000-0000-4000-8000-000000000011', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -122, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -122, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -129, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000012', N'de090000-0000-4000-8000-000000000012', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -129, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -129, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -136, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000013', N'de090000-0000-4000-8000-000000000013', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -136, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -136, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -143, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000014', N'de090000-0000-4000-8000-000000000014', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -143, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -143, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -150, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000015', N'de090000-0000-4000-8000-000000000015', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -150, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -150, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -157, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000016', N'de090000-0000-4000-8000-000000000016', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -157, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -157, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -164, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000017', N'de090000-0000-4000-8000-000000000017', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -164, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -164, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -171, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000018', N'de090000-0000-4000-8000-000000000018', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -171, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -171, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -178, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000019', N'de090000-0000-4000-8000-000000000019', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -178, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -178, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -185, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-00000000001a', N'de090000-0000-4000-8000-00000000001a', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -185, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -185, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -192, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-00000000001b', N'de090000-0000-4000-8000-00000000001b', N'de220000-0000-4000-8000-000000000001', DATEADD(minute, 750, CAST(DATEADD(day, -11, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -11, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -18, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', NULL, NULL, N'de030000-0000-4000-8000-000000000003', 0),
  (N'de130000-0000-4000-8000-00000000001c', N'de090000-0000-4000-8000-00000000001c', N'de220000-0000-4000-8000-000000000001', DATEADD(minute, 750, CAST(DATEADD(day, -18, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -18, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -25, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', NULL, NULL, N'de030000-0000-4000-8000-000000000003', 0),
  (N'de130000-0000-4000-8000-00000000001d', N'de090000-0000-4000-8000-00000000001d', N'de220000-0000-4000-8000-000000000001', DATEADD(minute, 750, CAST(DATEADD(day, -25, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -25, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -32, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', NULL, NULL, N'de030000-0000-4000-8000-000000000003', 0),
  (N'de130000-0000-4000-8000-00000000001e', N'de090000-0000-4000-8000-00000000001e', N'de220000-0000-4000-8000-000000000001', DATEADD(minute, 750, CAST(DATEADD(day, -32, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -32, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -39, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', NULL, NULL, N'de030000-0000-4000-8000-000000000003', 0),
  (N'de130000-0000-4000-8000-00000000001f', N'de090000-0000-4000-8000-00000000001f', N'de220000-0000-4000-8000-000000000001', DATEADD(minute, 750, CAST(DATEADD(day, -39, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -39, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -46, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', NULL, NULL, N'de030000-0000-4000-8000-000000000003', 0),
  (N'de130000-0000-4000-8000-000000000020', N'de090000-0000-4000-8000-000000000020', N'de220000-0000-4000-8000-000000000001', DATEADD(minute, 750, CAST(DATEADD(day, -46, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -46, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -53, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', NULL, NULL, N'de030000-0000-4000-8000-000000000003', 0),
  (N'de130000-0000-4000-8000-000000000021', N'de090000-0000-4000-8000-000000000021', N'de220000-0000-4000-8000-000000000001', DATEADD(minute, 750, CAST(DATEADD(day, -53, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -53, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -60, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', NULL, NULL, N'de030000-0000-4000-8000-000000000003', 0),
  (N'de130000-0000-4000-8000-000000000022', N'de090000-0000-4000-8000-000000000022', N'de220000-0000-4000-8000-000000000001', DATEADD(minute, 750, CAST(DATEADD(day, -60, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -60, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -67, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', NULL, NULL, N'de030000-0000-4000-8000-000000000003', 0),
  (N'de130000-0000-4000-8000-000000000023', N'de090000-0000-4000-8000-000000000023', N'de220000-0000-4000-8000-000000000001', DATEADD(minute, 750, CAST(DATEADD(day, -67, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -67, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -74, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', NULL, NULL, N'de030000-0000-4000-8000-000000000003', 0),
  (N'de130000-0000-4000-8000-000000000024', N'de090000-0000-4000-8000-000000000024', N'de220000-0000-4000-8000-000000000001', DATEADD(minute, 750, CAST(DATEADD(day, -74, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -74, @Sun0) AS datetime2))), NULL, DATEADD(minute, 120, CAST(DATEADD(day, -81, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000003', NULL, NULL, N'de030000-0000-4000-8000-000000000003', 0),
  (N'de130000-0000-4000-8000-000000000025', N'de090000-0000-4000-8000-000000000025', N'de220000-0000-4000-8000-000000000001', DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)), DATEADD(minute, 150, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2))), N'Tổng dượt hai ca đoàn.', DATEADD(minute, 120, CAST(DATEADD(day, -38, @Sun0) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, NULL, 1),
  (N'de130000-0000-4000-8000-000000000026', N'de090000-0000-4000-8000-000000000028', N'de220000-0000-4000-8000-000000000003', DATEADD(minute, 750, CAST(DATEADD(day, -5, @DefenseDate) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -5, @DefenseDate) AS datetime2))), N'Đọc bài mới.', DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000002', 0),
  (N'de130000-0000-4000-8000-000000000027', N'de090000-0000-4000-8000-000000000028', N'de220000-0000-4000-8000-000000000003', DATEADD(minute, 750, CAST(DATEADD(day, 4, @Sun0) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, 4, @Sun0) AS datetime2))), N'Ráp bè, chạy thử toàn bộ.', DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000002', 0),
  (N'de130000-0000-4000-8000-000000000028', N'de090000-0000-4000-8000-000000000029', N'de220000-0000-4000-8000-000000000002', DATEADD(minute, 750, CAST(DATEADD(day, -11, @Xmas) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -11, @Xmas) AS datetime2))), N'Cecilia tập riêng bài Giáng Sinh.', DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001', 0),
  (N'de130000-0000-4000-8000-000000000029', N'de090000-0000-4000-8000-000000000029', N'de220000-0000-4000-8000-000000000001', DATEADD(minute, 750, CAST(DATEADD(day, -10, @Xmas) AS datetime2)), DATEADD(minute, 90, DATEADD(minute, 750, CAST(DATEADD(day, -10, @Xmas) AS datetime2))), N'Giuse tập riêng bài Giáng Sinh.', DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000003', NULL, NULL, N'de030000-0000-4000-8000-000000000003', 0),
  (N'de130000-0000-4000-8000-00000000002a', N'de090000-0000-4000-8000-000000000029', N'de220000-0000-4000-8000-000000000001', DATEADD(minute, 750, CAST(DATEADD(day, -3, @Xmas) AS datetime2)), DATEADD(minute, 150, DATEADD(minute, 750, CAST(DATEADD(day, -3, @Xmas) AS datetime2))), N'Tổng dượt hai ca đoàn, có organ.', DATEADD(minute, 120, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, NULL, 1);

-- RehearsalSongs: 206 rows
INSERT INTO [RehearsalSongs] ([Id], [RehearsalId], [SongId], [DisplayOrder], [Note]) VALUES
  (N'de140000-0000-4000-8000-000000000001', N'de130000-0000-4000-8000-000000000001', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000002', N'de130000-0000-4000-8000-000000000001', (SELECT Id FROM @Song WHERE K = N'DAP3'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000003', N'de130000-0000-4000-8000-000000000001', (SELECT Id FROM @Song WHERE K = N'DANG4'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000004', N'de130000-0000-4000-8000-000000000001', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000005', N'de130000-0000-4000-8000-000000000001', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000006', N'de130000-0000-4000-8000-000000000002', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000007', N'de130000-0000-4000-8000-000000000002', (SELECT Id FROM @Song WHERE K = N'DAP1'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000008', N'de130000-0000-4000-8000-000000000002', (SELECT Id FROM @Song WHERE K = N'DANG3'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000009', N'de130000-0000-4000-8000-000000000002', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-00000000000a', N'de130000-0000-4000-8000-000000000002', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-00000000000b', N'de130000-0000-4000-8000-000000000003', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-00000000000c', N'de130000-0000-4000-8000-000000000003', (SELECT Id FROM @Song WHERE K = N'DAP4'), 2, NULL),
  (N'de140000-0000-4000-8000-00000000000d', N'de130000-0000-4000-8000-000000000003', (SELECT Id FROM @Song WHERE K = N'DANG2'), 3, NULL),
  (N'de140000-0000-4000-8000-00000000000e', N'de130000-0000-4000-8000-000000000003', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-00000000000f', N'de130000-0000-4000-8000-000000000003', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000010', N'de130000-0000-4000-8000-000000000004', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000011', N'de130000-0000-4000-8000-000000000004', (SELECT Id FROM @Song WHERE K = N'DAP2'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000012', N'de130000-0000-4000-8000-000000000004', (SELECT Id FROM @Song WHERE K = N'DANG1'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000013', N'de130000-0000-4000-8000-000000000004', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000014', N'de130000-0000-4000-8000-000000000004', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000015', N'de130000-0000-4000-8000-000000000005', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000016', N'de130000-0000-4000-8000-000000000005', (SELECT Id FROM @Song WHERE K = N'DAP0'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000017', N'de130000-0000-4000-8000-000000000005', (SELECT Id FROM @Song WHERE K = N'DANG0'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000018', N'de130000-0000-4000-8000-000000000005', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000019', N'de130000-0000-4000-8000-000000000005', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-00000000001a', N'de130000-0000-4000-8000-000000000006', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-00000000001b', N'de130000-0000-4000-8000-000000000006', (SELECT Id FROM @Song WHERE K = N'DAP3'), 2, NULL),
  (N'de140000-0000-4000-8000-00000000001c', N'de130000-0000-4000-8000-000000000006', (SELECT Id FROM @Song WHERE K = N'DANG4'), 3, NULL),
  (N'de140000-0000-4000-8000-00000000001d', N'de130000-0000-4000-8000-000000000006', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-00000000001e', N'de130000-0000-4000-8000-000000000006', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-00000000001f', N'de130000-0000-4000-8000-000000000007', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000020', N'de130000-0000-4000-8000-000000000007', (SELECT Id FROM @Song WHERE K = N'DAP1'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000021', N'de130000-0000-4000-8000-000000000007', (SELECT Id FROM @Song WHERE K = N'DANG3'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000022', N'de130000-0000-4000-8000-000000000007', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000023', N'de130000-0000-4000-8000-000000000007', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000024', N'de130000-0000-4000-8000-000000000008', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000025', N'de130000-0000-4000-8000-000000000008', (SELECT Id FROM @Song WHERE K = N'DAP4'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000026', N'de130000-0000-4000-8000-000000000008', (SELECT Id FROM @Song WHERE K = N'DANG2'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000027', N'de130000-0000-4000-8000-000000000008', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000028', N'de130000-0000-4000-8000-000000000008', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000029', N'de130000-0000-4000-8000-000000000009', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-00000000002a', N'de130000-0000-4000-8000-000000000009', (SELECT Id FROM @Song WHERE K = N'DAP2'), 2, NULL),
  (N'de140000-0000-4000-8000-00000000002b', N'de130000-0000-4000-8000-000000000009', (SELECT Id FROM @Song WHERE K = N'DANG1'), 3, NULL),
  (N'de140000-0000-4000-8000-00000000002c', N'de130000-0000-4000-8000-000000000009', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-00000000002d', N'de130000-0000-4000-8000-000000000009', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-00000000002e', N'de130000-0000-4000-8000-00000000000a', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-00000000002f', N'de130000-0000-4000-8000-00000000000a', (SELECT Id FROM @Song WHERE K = N'DAP0'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000030', N'de130000-0000-4000-8000-00000000000a', (SELECT Id FROM @Song WHERE K = N'DANG0'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000031', N'de130000-0000-4000-8000-00000000000a', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000032', N'de130000-0000-4000-8000-00000000000a', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000033', N'de130000-0000-4000-8000-00000000000b', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000034', N'de130000-0000-4000-8000-00000000000b', (SELECT Id FROM @Song WHERE K = N'DAP3'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000035', N'de130000-0000-4000-8000-00000000000b', (SELECT Id FROM @Song WHERE K = N'DANG4'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000036', N'de130000-0000-4000-8000-00000000000b', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000037', N'de130000-0000-4000-8000-00000000000b', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000038', N'de130000-0000-4000-8000-00000000000c', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000039', N'de130000-0000-4000-8000-00000000000c', (SELECT Id FROM @Song WHERE K = N'DAP1'), 2, NULL),
  (N'de140000-0000-4000-8000-00000000003a', N'de130000-0000-4000-8000-00000000000c', (SELECT Id FROM @Song WHERE K = N'DANG3'), 3, NULL),
  (N'de140000-0000-4000-8000-00000000003b', N'de130000-0000-4000-8000-00000000000c', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-00000000003c', N'de130000-0000-4000-8000-00000000000c', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-00000000003d', N'de130000-0000-4000-8000-00000000000d', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-00000000003e', N'de130000-0000-4000-8000-00000000000d', (SELECT Id FROM @Song WHERE K = N'DAP4'), 2, NULL),
  (N'de140000-0000-4000-8000-00000000003f', N'de130000-0000-4000-8000-00000000000d', (SELECT Id FROM @Song WHERE K = N'DANG2'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000040', N'de130000-0000-4000-8000-00000000000d', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000041', N'de130000-0000-4000-8000-00000000000d', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000042', N'de130000-0000-4000-8000-00000000000e', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000043', N'de130000-0000-4000-8000-00000000000e', (SELECT Id FROM @Song WHERE K = N'DAP2'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000044', N'de130000-0000-4000-8000-00000000000e', (SELECT Id FROM @Song WHERE K = N'DANG1'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000045', N'de130000-0000-4000-8000-00000000000e', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000046', N'de130000-0000-4000-8000-00000000000e', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000047', N'de130000-0000-4000-8000-00000000000f', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000048', N'de130000-0000-4000-8000-00000000000f', (SELECT Id FROM @Song WHERE K = N'DAP0'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000049', N'de130000-0000-4000-8000-00000000000f', (SELECT Id FROM @Song WHERE K = N'DANG0'), 3, NULL),
  (N'de140000-0000-4000-8000-00000000004a', N'de130000-0000-4000-8000-00000000000f', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-00000000004b', N'de130000-0000-4000-8000-00000000000f', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-00000000004c', N'de130000-0000-4000-8000-000000000010', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-00000000004d', N'de130000-0000-4000-8000-000000000010', (SELECT Id FROM @Song WHERE K = N'DAP3'), 2, NULL),
  (N'de140000-0000-4000-8000-00000000004e', N'de130000-0000-4000-8000-000000000010', (SELECT Id FROM @Song WHERE K = N'DANG4'), 3, NULL),
  (N'de140000-0000-4000-8000-00000000004f', N'de130000-0000-4000-8000-000000000010', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000050', N'de130000-0000-4000-8000-000000000010', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000051', N'de130000-0000-4000-8000-000000000011', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000052', N'de130000-0000-4000-8000-000000000011', (SELECT Id FROM @Song WHERE K = N'DAP1'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000053', N'de130000-0000-4000-8000-000000000011', (SELECT Id FROM @Song WHERE K = N'DANG3'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000054', N'de130000-0000-4000-8000-000000000011', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000055', N'de130000-0000-4000-8000-000000000011', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000056', N'de130000-0000-4000-8000-000000000012', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000057', N'de130000-0000-4000-8000-000000000012', (SELECT Id FROM @Song WHERE K = N'DAP4'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000058', N'de130000-0000-4000-8000-000000000012', (SELECT Id FROM @Song WHERE K = N'DANG2'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000059', N'de130000-0000-4000-8000-000000000012', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-00000000005a', N'de130000-0000-4000-8000-000000000012', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-00000000005b', N'de130000-0000-4000-8000-000000000013', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-00000000005c', N'de130000-0000-4000-8000-000000000013', (SELECT Id FROM @Song WHERE K = N'DAP2'), 2, NULL),
  (N'de140000-0000-4000-8000-00000000005d', N'de130000-0000-4000-8000-000000000013', (SELECT Id FROM @Song WHERE K = N'DANG1'), 3, NULL),
  (N'de140000-0000-4000-8000-00000000005e', N'de130000-0000-4000-8000-000000000013', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-00000000005f', N'de130000-0000-4000-8000-000000000013', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000060', N'de130000-0000-4000-8000-000000000014', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000061', N'de130000-0000-4000-8000-000000000014', (SELECT Id FROM @Song WHERE K = N'DAP0'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000062', N'de130000-0000-4000-8000-000000000014', (SELECT Id FROM @Song WHERE K = N'DANG0'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000063', N'de130000-0000-4000-8000-000000000014', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000064', N'de130000-0000-4000-8000-000000000014', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000065', N'de130000-0000-4000-8000-000000000015', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000066', N'de130000-0000-4000-8000-000000000015', (SELECT Id FROM @Song WHERE K = N'DAP3'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000067', N'de130000-0000-4000-8000-000000000015', (SELECT Id FROM @Song WHERE K = N'DANG4'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000068', N'de130000-0000-4000-8000-000000000015', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000069', N'de130000-0000-4000-8000-000000000015', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-00000000006a', N'de130000-0000-4000-8000-000000000016', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-00000000006b', N'de130000-0000-4000-8000-000000000016', (SELECT Id FROM @Song WHERE K = N'DAP1'), 2, NULL),
  (N'de140000-0000-4000-8000-00000000006c', N'de130000-0000-4000-8000-000000000016', (SELECT Id FROM @Song WHERE K = N'DANG3'), 3, NULL),
  (N'de140000-0000-4000-8000-00000000006d', N'de130000-0000-4000-8000-000000000016', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-00000000006e', N'de130000-0000-4000-8000-000000000016', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-00000000006f', N'de130000-0000-4000-8000-000000000017', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000070', N'de130000-0000-4000-8000-000000000017', (SELECT Id FROM @Song WHERE K = N'DAP4'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000071', N'de130000-0000-4000-8000-000000000017', (SELECT Id FROM @Song WHERE K = N'DANG2'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000072', N'de130000-0000-4000-8000-000000000017', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000073', N'de130000-0000-4000-8000-000000000017', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000074', N'de130000-0000-4000-8000-000000000018', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000075', N'de130000-0000-4000-8000-000000000018', (SELECT Id FROM @Song WHERE K = N'DAP2'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000076', N'de130000-0000-4000-8000-000000000018', (SELECT Id FROM @Song WHERE K = N'DANG1'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000077', N'de130000-0000-4000-8000-000000000018', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000078', N'de130000-0000-4000-8000-000000000018', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000079', N'de130000-0000-4000-8000-000000000019', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-00000000007a', N'de130000-0000-4000-8000-000000000019', (SELECT Id FROM @Song WHERE K = N'DAP0'), 2, NULL),
  (N'de140000-0000-4000-8000-00000000007b', N'de130000-0000-4000-8000-000000000019', (SELECT Id FROM @Song WHERE K = N'DANG0'), 3, NULL),
  (N'de140000-0000-4000-8000-00000000007c', N'de130000-0000-4000-8000-000000000019', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-00000000007d', N'de130000-0000-4000-8000-000000000019', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-00000000007e', N'de130000-0000-4000-8000-00000000001a', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-00000000007f', N'de130000-0000-4000-8000-00000000001a', (SELECT Id FROM @Song WHERE K = N'DAP3'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000080', N'de130000-0000-4000-8000-00000000001a', (SELECT Id FROM @Song WHERE K = N'DANG4'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000081', N'de130000-0000-4000-8000-00000000001a', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000082', N'de130000-0000-4000-8000-00000000001a', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000083', N'de130000-0000-4000-8000-00000000001b', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000084', N'de130000-0000-4000-8000-00000000001b', (SELECT Id FROM @Song WHERE K = N'DAP2'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000085', N'de130000-0000-4000-8000-00000000001b', (SELECT Id FROM @Song WHERE K = N'DANG1'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000086', N'de130000-0000-4000-8000-00000000001b', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000087', N'de130000-0000-4000-8000-00000000001b', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000088', N'de130000-0000-4000-8000-00000000001c', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000089', N'de130000-0000-4000-8000-00000000001c', (SELECT Id FROM @Song WHERE K = N'DAP0'), 2, NULL),
  (N'de140000-0000-4000-8000-00000000008a', N'de130000-0000-4000-8000-00000000001c', (SELECT Id FROM @Song WHERE K = N'DANG0'), 3, NULL),
  (N'de140000-0000-4000-8000-00000000008b', N'de130000-0000-4000-8000-00000000001c', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-00000000008c', N'de130000-0000-4000-8000-00000000001c', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-00000000008d', N'de130000-0000-4000-8000-00000000001d', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-00000000008e', N'de130000-0000-4000-8000-00000000001d', (SELECT Id FROM @Song WHERE K = N'DAP3'), 2, NULL),
  (N'de140000-0000-4000-8000-00000000008f', N'de130000-0000-4000-8000-00000000001d', (SELECT Id FROM @Song WHERE K = N'DANG4'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000090', N'de130000-0000-4000-8000-00000000001d', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000091', N'de130000-0000-4000-8000-00000000001d', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000092', N'de130000-0000-4000-8000-00000000001e', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000093', N'de130000-0000-4000-8000-00000000001e', (SELECT Id FROM @Song WHERE K = N'DAP1'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000094', N'de130000-0000-4000-8000-00000000001e', (SELECT Id FROM @Song WHERE K = N'DANG3'), 3, NULL),
  (N'de140000-0000-4000-8000-000000000095', N'de130000-0000-4000-8000-00000000001e', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-000000000096', N'de130000-0000-4000-8000-00000000001e', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-000000000097', N'de130000-0000-4000-8000-00000000001f', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-000000000098', N'de130000-0000-4000-8000-00000000001f', (SELECT Id FROM @Song WHERE K = N'DAP4'), 2, NULL),
  (N'de140000-0000-4000-8000-000000000099', N'de130000-0000-4000-8000-00000000001f', (SELECT Id FROM @Song WHERE K = N'DANG2'), 3, NULL),
  (N'de140000-0000-4000-8000-00000000009a', N'de130000-0000-4000-8000-00000000001f', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-00000000009b', N'de130000-0000-4000-8000-00000000001f', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-00000000009c', N'de130000-0000-4000-8000-000000000020', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-00000000009d', N'de130000-0000-4000-8000-000000000020', (SELECT Id FROM @Song WHERE K = N'DAP2'), 2, NULL),
  (N'de140000-0000-4000-8000-00000000009e', N'de130000-0000-4000-8000-000000000020', (SELECT Id FROM @Song WHERE K = N'DANG1'), 3, NULL),
  (N'de140000-0000-4000-8000-00000000009f', N'de130000-0000-4000-8000-000000000020', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-0000000000a0', N'de130000-0000-4000-8000-000000000020', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-0000000000a1', N'de130000-0000-4000-8000-000000000021', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-0000000000a2', N'de130000-0000-4000-8000-000000000021', (SELECT Id FROM @Song WHERE K = N'DAP0'), 2, NULL),
  (N'de140000-0000-4000-8000-0000000000a3', N'de130000-0000-4000-8000-000000000021', (SELECT Id FROM @Song WHERE K = N'DANG0'), 3, NULL),
  (N'de140000-0000-4000-8000-0000000000a4', N'de130000-0000-4000-8000-000000000021', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-0000000000a5', N'de130000-0000-4000-8000-000000000021', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-0000000000a6', N'de130000-0000-4000-8000-000000000022', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-0000000000a7', N'de130000-0000-4000-8000-000000000022', (SELECT Id FROM @Song WHERE K = N'DAP3'), 2, NULL),
  (N'de140000-0000-4000-8000-0000000000a8', N'de130000-0000-4000-8000-000000000022', (SELECT Id FROM @Song WHERE K = N'DANG4'), 3, NULL),
  (N'de140000-0000-4000-8000-0000000000a9', N'de130000-0000-4000-8000-000000000022', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-0000000000aa', N'de130000-0000-4000-8000-000000000022', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-0000000000ab', N'de130000-0000-4000-8000-000000000023', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-0000000000ac', N'de130000-0000-4000-8000-000000000023', (SELECT Id FROM @Song WHERE K = N'DAP1'), 2, NULL),
  (N'de140000-0000-4000-8000-0000000000ad', N'de130000-0000-4000-8000-000000000023', (SELECT Id FROM @Song WHERE K = N'DANG3'), 3, NULL),
  (N'de140000-0000-4000-8000-0000000000ae', N'de130000-0000-4000-8000-000000000023', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-0000000000af', N'de130000-0000-4000-8000-000000000023', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-0000000000b0', N'de130000-0000-4000-8000-000000000024', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-0000000000b1', N'de130000-0000-4000-8000-000000000024', (SELECT Id FROM @Song WHERE K = N'DAP4'), 2, NULL),
  (N'de140000-0000-4000-8000-0000000000b2', N'de130000-0000-4000-8000-000000000024', (SELECT Id FROM @Song WHERE K = N'DANG2'), 3, NULL),
  (N'de140000-0000-4000-8000-0000000000b3', N'de130000-0000-4000-8000-000000000024', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-0000000000b4', N'de130000-0000-4000-8000-000000000024', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-0000000000b5', N'de130000-0000-4000-8000-000000000025', (SELECT Id FROM @Song WHERE K = N'NHAP0'), 1, NULL),
  (N'de140000-0000-4000-8000-0000000000b6', N'de130000-0000-4000-8000-000000000025', (SELECT Id FROM @Song WHERE K = N'DAP0'), 2, NULL),
  (N'de140000-0000-4000-8000-0000000000b7', N'de130000-0000-4000-8000-000000000025', (SELECT Id FROM @Song WHERE K = N'DANG0'), 3, NULL),
  (N'de140000-0000-4000-8000-0000000000b8', N'de130000-0000-4000-8000-000000000025', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-0000000000b9', N'de130000-0000-4000-8000-000000000025', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-0000000000ba', N'de130000-0000-4000-8000-000000000026', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-0000000000bb', N'de130000-0000-4000-8000-000000000026', (SELECT Id FROM @Song WHERE K = N'DAP3'), 2, NULL),
  (N'de140000-0000-4000-8000-0000000000bc', N'de130000-0000-4000-8000-000000000026', (SELECT Id FROM @Song WHERE K = N'DANG4'), 3, NULL),
  (N'de140000-0000-4000-8000-0000000000bd', N'de130000-0000-4000-8000-000000000026', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-0000000000be', N'de130000-0000-4000-8000-000000000026', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-0000000000bf', N'de130000-0000-4000-8000-000000000027', (SELECT Id FROM @Song WHERE K = N'NHAP2'), 1, NULL),
  (N'de140000-0000-4000-8000-0000000000c0', N'de130000-0000-4000-8000-000000000027', (SELECT Id FROM @Song WHERE K = N'DAP3'), 2, NULL),
  (N'de140000-0000-4000-8000-0000000000c1', N'de130000-0000-4000-8000-000000000027', (SELECT Id FROM @Song WHERE K = N'DANG4'), 3, NULL),
  (N'de140000-0000-4000-8000-0000000000c2', N'de130000-0000-4000-8000-000000000027', (SELECT Id FROM @Song WHERE K = N'HIEP0'), 4, NULL),
  (N'de140000-0000-4000-8000-0000000000c3', N'de130000-0000-4000-8000-000000000027', (SELECT Id FROM @Song WHERE K = N'KET0'), 5, NULL),
  (N'de140000-0000-4000-8000-0000000000c4', N'de130000-0000-4000-8000-000000000028', (SELECT Id FROM @Song WHERE K = N'XMAS0'), 1, NULL),
  (N'de140000-0000-4000-8000-0000000000c5', N'de130000-0000-4000-8000-000000000028', (SELECT Id FROM @Song WHERE K = N'XMAS1'), 2, NULL),
  (N'de140000-0000-4000-8000-0000000000c6', N'de130000-0000-4000-8000-000000000028', (SELECT Id FROM @Song WHERE K = N'XMAS2'), 3, NULL),
  (N'de140000-0000-4000-8000-0000000000c7', N'de130000-0000-4000-8000-000000000029', (SELECT Id FROM @Song WHERE K = N'XMAS2'), 1, NULL),
  (N'de140000-0000-4000-8000-0000000000c8', N'de130000-0000-4000-8000-000000000029', (SELECT Id FROM @Song WHERE K = N'XMAS3'), 2, NULL);
INSERT INTO [RehearsalSongs] ([Id], [RehearsalId], [SongId], [DisplayOrder], [Note]) VALUES
  (N'de140000-0000-4000-8000-0000000000c9', N'de130000-0000-4000-8000-000000000029', (SELECT Id FROM @Song WHERE K = N'XMAS4'), 3, NULL),
  (N'de140000-0000-4000-8000-0000000000ca', N'de130000-0000-4000-8000-00000000002a', (SELECT Id FROM @Song WHERE K = N'XMAS0'), 1, NULL),
  (N'de140000-0000-4000-8000-0000000000cb', N'de130000-0000-4000-8000-00000000002a', (SELECT Id FROM @Song WHERE K = N'XMAS1'), 2, NULL),
  (N'de140000-0000-4000-8000-0000000000cc', N'de130000-0000-4000-8000-00000000002a', (SELECT Id FROM @Song WHERE K = N'XMAS2'), 3, NULL),
  (N'de140000-0000-4000-8000-0000000000cd', N'de130000-0000-4000-8000-00000000002a', (SELECT Id FROM @Song WHERE K = N'XMAS3'), 4, NULL),
  (N'de140000-0000-4000-8000-0000000000ce', N'de130000-0000-4000-8000-00000000002a', (SELECT Id FROM @Song WHERE K = N'XMAS4'), 5, NULL);

-- RehearsalAttendances: 326 rows
INSERT INTO [RehearsalAttendances] ([Id], [RehearsalId], [MemberId], [Status], [CheckedBy], [CheckedAt]) VALUES
  (N'de150000-0000-4000-8000-000000000001', N'de130000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -10, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000002', N'de130000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -10, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000003', N'de130000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -10, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000004', N'de130000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -10, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000005', N'de130000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000005', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -10, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000006', N'de130000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -10, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000007', N'de130000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -10, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000008', N'de130000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000008', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -10, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000009', N'de130000-0000-4000-8000-000000000001', N'de020000-0000-4000-8000-000000000009', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -10, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000000a', N'de130000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -17, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000000b', N'de130000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -17, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000000c', N'de130000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -17, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000000d', N'de130000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -17, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000000e', N'de130000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000005', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -17, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000000f', N'de130000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -17, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000010', N'de130000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -17, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000011', N'de130000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000008', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -17, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000012', N'de130000-0000-4000-8000-000000000002', N'de020000-0000-4000-8000-000000000009', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -17, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000013', N'de130000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -24, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000014', N'de130000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -24, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000015', N'de130000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -24, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000016', N'de130000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -24, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000017', N'de130000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000005', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -24, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000018', N'de130000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -24, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000019', N'de130000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -24, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000001a', N'de130000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000008', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -24, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000001b', N'de130000-0000-4000-8000-000000000003', N'de020000-0000-4000-8000-000000000009', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -24, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000001c', N'de130000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000001d', N'de130000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000001e', N'de130000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000001f', N'de130000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000004', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000020', N'de130000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000005', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000021', N'de130000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000022', N'de130000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000023', N'de130000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000008', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000024', N'de130000-0000-4000-8000-000000000004', N'de020000-0000-4000-8000-000000000009', 3, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000025', N'de130000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -38, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000026', N'de130000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -38, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000027', N'de130000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -38, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000028', N'de130000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -38, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000029', N'de130000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000005', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -38, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000002a', N'de130000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -38, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000002b', N'de130000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -38, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000002c', N'de130000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000008', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -38, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000002d', N'de130000-0000-4000-8000-000000000005', N'de020000-0000-4000-8000-000000000009', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -38, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000002e', N'de130000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -45, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000002f', N'de130000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -45, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000030', N'de130000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -45, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000031', N'de130000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000004', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -45, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000032', N'de130000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000005', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -45, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000033', N'de130000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -45, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000034', N'de130000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000007', 3, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -45, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000035', N'de130000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000008', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -45, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000036', N'de130000-0000-4000-8000-000000000006', N'de020000-0000-4000-8000-000000000009', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -45, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000037', N'de130000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -52, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000038', N'de130000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -52, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000039', N'de130000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000003', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -52, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000003a', N'de130000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -52, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000003b', N'de130000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000005', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -52, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000003c', N'de130000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -52, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000003d', N'de130000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -52, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000003e', N'de130000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000008', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -52, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000003f', N'de130000-0000-4000-8000-000000000007', N'de020000-0000-4000-8000-000000000009', 3, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -52, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000040', N'de130000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -59, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000041', N'de130000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -59, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000042', N'de130000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -59, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000043', N'de130000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000004', 3, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -59, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000044', N'de130000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000005', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -59, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000045', N'de130000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -59, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000046', N'de130000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -59, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000047', N'de130000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000008', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -59, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000048', N'de130000-0000-4000-8000-000000000008', N'de020000-0000-4000-8000-000000000009', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -59, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000049', N'de130000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000001', 3, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -66, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000004a', N'de130000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -66, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000004b', N'de130000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -66, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000004c', N'de130000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -66, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000004d', N'de130000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000005', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -66, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000004e', N'de130000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -66, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000004f', N'de130000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -66, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000050', N'de130000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000008', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -66, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000051', N'de130000-0000-4000-8000-000000000009', N'de020000-0000-4000-8000-000000000009', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -66, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000052', N'de130000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -73, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000053', N'de130000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -73, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000054', N'de130000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -73, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000055', N'de130000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -73, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000056', N'de130000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000005', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -73, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000057', N'de130000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000006', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -73, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000058', N'de130000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -73, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000059', N'de130000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000008', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -73, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000005a', N'de130000-0000-4000-8000-00000000000a', N'de020000-0000-4000-8000-000000000009', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -73, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000005b', N'de130000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -80, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000005c', N'de130000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -80, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000005d', N'de130000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000003', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -80, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000005e', N'de130000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -80, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000005f', N'de130000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000005', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -80, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000060', N'de130000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -80, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000061', N'de130000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -80, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000062', N'de130000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000008', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -80, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000063', N'de130000-0000-4000-8000-00000000000b', N'de020000-0000-4000-8000-000000000009', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -80, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000064', N'de130000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -87, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000065', N'de130000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000002', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -87, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000066', N'de130000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000003', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -87, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000067', N'de130000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -87, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000068', N'de130000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000005', 3, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -87, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000069', N'de130000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000006', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -87, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000006a', N'de130000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -87, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000006b', N'de130000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000008', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -87, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000006c', N'de130000-0000-4000-8000-00000000000c', N'de020000-0000-4000-8000-000000000009', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -87, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000006d', N'de130000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -94, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000006e', N'de130000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -94, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000006f', N'de130000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -94, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000070', N'de130000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -94, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000071', N'de130000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000005', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -94, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000072', N'de130000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -94, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000073', N'de130000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -94, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000074', N'de130000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000008', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -94, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000075', N'de130000-0000-4000-8000-00000000000d', N'de020000-0000-4000-8000-000000000009', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -94, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000076', N'de130000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -101, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000077', N'de130000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -101, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000078', N'de130000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -101, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000079', N'de130000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -101, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000007a', N'de130000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000005', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -101, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000007b', N'de130000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -101, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000007c', N'de130000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000007', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -101, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000007d', N'de130000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000008', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -101, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000007e', N'de130000-0000-4000-8000-00000000000e', N'de020000-0000-4000-8000-000000000009', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -101, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000007f', N'de130000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -108, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000080', N'de130000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -108, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000081', N'de130000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -108, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000082', N'de130000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000004', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -108, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000083', N'de130000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000005', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -108, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000084', N'de130000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -108, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000085', N'de130000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -108, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000086', N'de130000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000008', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -108, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000087', N'de130000-0000-4000-8000-00000000000f', N'de020000-0000-4000-8000-000000000009', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -108, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000088', N'de130000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -115, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000089', N'de130000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -115, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000008a', N'de130000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -115, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000008b', N'de130000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000004', 3, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -115, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000008c', N'de130000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000005', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -115, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000008d', N'de130000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -115, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000008e', N'de130000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -115, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000008f', N'de130000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000008', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -115, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000090', N'de130000-0000-4000-8000-000000000010', N'de020000-0000-4000-8000-000000000009', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -115, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000091', N'de130000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -122, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000092', N'de130000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -122, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000093', N'de130000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -122, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000094', N'de130000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -122, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000095', N'de130000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000005', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -122, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000096', N'de130000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -122, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000097', N'de130000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -122, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000098', N'de130000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000008', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -122, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000099', N'de130000-0000-4000-8000-000000000011', N'de020000-0000-4000-8000-000000000009', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -122, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000009a', N'de130000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -129, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000009b', N'de130000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -129, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000009c', N'de130000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -129, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000009d', N'de130000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -129, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000009e', N'de130000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000005', 3, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -129, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000009f', N'de130000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -129, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000a0', N'de130000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000007', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -129, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000a1', N'de130000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000008', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -129, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000a2', N'de130000-0000-4000-8000-000000000012', N'de020000-0000-4000-8000-000000000009', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -129, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000a3', N'de130000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -136, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000a4', N'de130000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000002', 3, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -136, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000a5', N'de130000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -136, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000a6', N'de130000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000004', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -136, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000a7', N'de130000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000005', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -136, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000a8', N'de130000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000006', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -136, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000a9', N'de130000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -136, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000aa', N'de130000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000008', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -136, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000ab', N'de130000-0000-4000-8000-000000000013', N'de020000-0000-4000-8000-000000000009', 3, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -136, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000ac', N'de130000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -143, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000ad', N'de130000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -143, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000ae', N'de130000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -143, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000af', N'de130000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -143, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000b0', N'de130000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000005', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -143, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000b1', N'de130000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000006', 3, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -143, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000b2', N'de130000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000007', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -143, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000b3', N'de130000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000008', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -143, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000b4', N'de130000-0000-4000-8000-000000000014', N'de020000-0000-4000-8000-000000000009', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -143, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000b5', N'de130000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -150, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000b6', N'de130000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000002', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -150, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000b7', N'de130000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -150, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000b8', N'de130000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -150, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000b9', N'de130000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000005', 3, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -150, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000ba', N'de130000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -150, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000bb', N'de130000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000007', 3, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -150, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000bc', N'de130000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000008', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -150, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000bd', N'de130000-0000-4000-8000-000000000015', N'de020000-0000-4000-8000-000000000009', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -150, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000be', N'de130000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -157, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000bf', N'de130000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -157, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000c0', N'de130000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -157, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000c1', N'de130000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -157, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000c2', N'de130000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000005', 3, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -157, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000c3', N'de130000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -157, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000c4', N'de130000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -157, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000c5', N'de130000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000008', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -157, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000c6', N'de130000-0000-4000-8000-000000000016', N'de020000-0000-4000-8000-000000000009', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -157, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000c7', N'de130000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -164, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000c8', N'de130000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -164, @Sun0) AS datetime2))));
INSERT INTO [RehearsalAttendances] ([Id], [RehearsalId], [MemberId], [Status], [CheckedBy], [CheckedAt]) VALUES
  (N'de150000-0000-4000-8000-0000000000c9', N'de130000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000003', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -164, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000ca', N'de130000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -164, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000cb', N'de130000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000005', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -164, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000cc', N'de130000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -164, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000cd', N'de130000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -164, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000ce', N'de130000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000008', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -164, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000cf', N'de130000-0000-4000-8000-000000000017', N'de020000-0000-4000-8000-000000000009', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -164, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000d0', N'de130000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -171, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000d1', N'de130000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -171, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000d2', N'de130000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -171, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000d3', N'de130000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000004', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -171, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000d4', N'de130000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000005', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -171, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000d5', N'de130000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -171, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000d6', N'de130000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000007', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -171, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000d7', N'de130000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000008', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -171, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000d8', N'de130000-0000-4000-8000-000000000018', N'de020000-0000-4000-8000-000000000009', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -171, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000d9', N'de130000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -178, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000da', N'de130000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -178, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000db', N'de130000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000003', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -178, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000dc', N'de130000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -178, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000dd', N'de130000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000005', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -178, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000de', N'de130000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -178, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000df', N'de130000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -178, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000e0', N'de130000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000008', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -178, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000e1', N'de130000-0000-4000-8000-000000000019', N'de020000-0000-4000-8000-000000000009', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -178, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000e2', N'de130000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -185, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000e3', N'de130000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -185, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000e4', N'de130000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000003', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -185, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000e5', N'de130000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -185, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000e6', N'de130000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000005', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -185, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000e7', N'de130000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -185, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000e8', N'de130000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -185, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000e9', N'de130000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000008', 1, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -185, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000ea', N'de130000-0000-4000-8000-00000000001a', N'de020000-0000-4000-8000-000000000009', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -185, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000eb', N'de130000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-00000000000a', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -11, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000ec', N'de130000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-00000000000b', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -11, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000ed', N'de130000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-00000000000c', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -11, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000ee', N'de130000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-00000000000d', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -11, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000ef', N'de130000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-00000000000e', 1, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -11, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000f0', N'de130000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-00000000000f', 1, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -11, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000f1', N'de130000-0000-4000-8000-00000000001b', N'de020000-0000-4000-8000-000000000010', 2, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -11, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000f2', N'de130000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-00000000000a', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -18, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000f3', N'de130000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-00000000000b', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -18, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000f4', N'de130000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-00000000000c', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -18, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000f5', N'de130000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-00000000000d', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -18, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000f6', N'de130000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-00000000000e', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -18, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000f7', N'de130000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-00000000000f', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -18, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000f8', N'de130000-0000-4000-8000-00000000001c', N'de020000-0000-4000-8000-000000000010', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -18, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000f9', N'de130000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-00000000000a', 2, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -25, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000fa', N'de130000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-00000000000b', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -25, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000fb', N'de130000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-00000000000c', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -25, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000fc', N'de130000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-00000000000d', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -25, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000fd', N'de130000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-00000000000e', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -25, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000fe', N'de130000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-00000000000f', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -25, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-0000000000ff', N'de130000-0000-4000-8000-00000000001d', N'de020000-0000-4000-8000-000000000010', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -25, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000100', N'de130000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-00000000000a', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -32, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000101', N'de130000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-00000000000b', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -32, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000102', N'de130000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-00000000000c', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -32, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000103', N'de130000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-00000000000d', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -32, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000104', N'de130000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-00000000000e', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -32, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000105', N'de130000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-00000000000f', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -32, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000106', N'de130000-0000-4000-8000-00000000001e', N'de020000-0000-4000-8000-000000000010', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -32, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000107', N'de130000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-00000000000a', 3, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -39, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000108', N'de130000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-00000000000b', 1, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -39, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000109', N'de130000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-00000000000c', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -39, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000010a', N'de130000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-00000000000d', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -39, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000010b', N'de130000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-00000000000e', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -39, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000010c', N'de130000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-00000000000f', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -39, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000010d', N'de130000-0000-4000-8000-00000000001f', N'de020000-0000-4000-8000-000000000010', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -39, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000010e', N'de130000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-00000000000a', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -46, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000010f', N'de130000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-00000000000b', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -46, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000110', N'de130000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-00000000000c', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -46, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000111', N'de130000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-00000000000d', 2, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -46, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000112', N'de130000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-00000000000e', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -46, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000113', N'de130000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-00000000000f', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -46, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000114', N'de130000-0000-4000-8000-000000000020', N'de020000-0000-4000-8000-000000000010', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -46, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000115', N'de130000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-00000000000a', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -53, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000116', N'de130000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-00000000000b', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -53, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000117', N'de130000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-00000000000c', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -53, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000118', N'de130000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-00000000000d', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -53, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000119', N'de130000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-00000000000e', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -53, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000011a', N'de130000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-00000000000f', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -53, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000011b', N'de130000-0000-4000-8000-000000000021', N'de020000-0000-4000-8000-000000000010', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -53, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000011c', N'de130000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-00000000000a', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -60, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000011d', N'de130000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-00000000000b', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -60, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000011e', N'de130000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-00000000000c', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -60, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000011f', N'de130000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-00000000000d', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -60, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000120', N'de130000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-00000000000e', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -60, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000121', N'de130000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-00000000000f', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -60, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000122', N'de130000-0000-4000-8000-000000000022', N'de020000-0000-4000-8000-000000000010', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -60, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000123', N'de130000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-00000000000a', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -67, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000124', N'de130000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-00000000000b', 2, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -67, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000125', N'de130000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-00000000000c', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -67, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000126', N'de130000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-00000000000d', 3, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -67, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000127', N'de130000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-00000000000e', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -67, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000128', N'de130000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-00000000000f', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -67, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000129', N'de130000-0000-4000-8000-000000000023', N'de020000-0000-4000-8000-000000000010', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -67, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000012a', N'de130000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-00000000000a', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -74, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000012b', N'de130000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-00000000000b', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -74, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000012c', N'de130000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-00000000000c', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -74, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000012d', N'de130000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-00000000000d', 2, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -74, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000012e', N'de130000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-00000000000e', 3, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -74, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000012f', N'de130000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-00000000000f', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -74, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000130', N'de130000-0000-4000-8000-000000000024', N'de020000-0000-4000-8000-000000000010', 0, N'de010000-0000-4000-8000-000000000003', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -74, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000131', N'de130000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000001', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000132', N'de130000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000002', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000133', N'de130000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000003', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000134', N'de130000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000004', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000135', N'de130000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000005', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000136', N'de130000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000006', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000137', N'de130000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000007', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000138', N'de130000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000008', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000139', N'de130000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000009', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000013a', N'de130000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-00000000000a', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000013b', N'de130000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-00000000000b', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000013c', N'de130000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-00000000000c', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000013d', N'de130000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-00000000000d', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000013e', N'de130000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-00000000000e', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-00000000013f', N'de130000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-00000000000f', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000140', N'de130000-0000-4000-8000-000000000025', N'de020000-0000-4000-8000-000000000010', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -31, @Sun0) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000141', N'de130000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000011', 2, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 35, DATEADD(minute, 750, CAST(DATEADD(day, -5, @DefenseDate) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000142', N'de130000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000012', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -5, @DefenseDate) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000143', N'de130000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000013', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -5, @DefenseDate) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000144', N'de130000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000014', 3, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -5, @DefenseDate) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000145', N'de130000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000015', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -5, @DefenseDate) AS datetime2)))),
  (N'de150000-0000-4000-8000-000000000146', N'de130000-0000-4000-8000-000000000026', N'de020000-0000-4000-8000-000000000016', 0, N'de010000-0000-4000-8000-000000000002', DATEADD(minute, 10, DATEADD(minute, 750, CAST(DATEADD(day, -5, @DefenseDate) AS datetime2))));

-- PracticeAssignments: 2 rows
INSERT INTO [PracticeAssignments] ([Id], [EventId], [SongId], [MaterialId], [Title], [Instruction], [Scope], [DueDate], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [ChoirId]) VALUES
  (N'de160000-0000-4000-8000-000000000001', N'de090000-0000-4000-8000-000000000029', (SELECT Id FROM @Song WHERE K = N'XMAS2'), NULL, N'Tập bè Đêm Thánh Vô Cùng', N'Thu âm điệp khúc theo bè của mình.', 0, DATEADD(minute, 840, CAST(DATEADD(day, -1, @DefenseDate) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -9, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001'),
  (N'de160000-0000-4000-8000-000000000002', N'de090000-0000-4000-8000-00000000002b', (SELECT Id FROM @Song WHERE K = N'XMAS0'), NULL, N'Học thuộc Mừng Ngôi Hai Hạ Sinh', N'Thu âm cả bài theo bè của mình.', 0, DATEADD(minute, 840, CAST(DATEADD(day, -2, @DefenseDate) AS datetime2)), DATEADD(minute, 780, CAST(DATEADD(day, -8, @DefenseDate) AS datetime2)), N'de010000-0000-4000-8000-000000000002', NULL, NULL, N'de030000-0000-4000-8000-000000000001');

-- Psalm and Gospel acclamation need a psalmist (DataSeeder skips this while no Psalm skill is active)
IF NOT EXISTS (SELECT 1 FROM LiturgicalSlotRequirements)
    INSERT INTO LiturgicalSlotRequirements (Id, SlotId, SkillId, RequiredCount) VALUES
      ('de240000-0000-4000-8000-000000000001', @SlotPsalm, 'de210000-0000-4000-8000-000000000009', 1),
      ('de240000-0000-4000-8000-000000000002', @SlotGospel, 'de210000-0000-4000-8000-000000000009', 1);

COMMIT TRANSACTION;
PRINT 'Demo data inserted.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

/* ===================== CLEANUP (bỏ comment để xoá toàn bộ dữ liệu demo) =====================
   Rows the app created during a demo run (notifications, new participations, new song lists...) that point at
   demo rows may block a delete; restoring a fresh database is the simpler reset.
BEGIN TRANSACTION;
DELETE FROM LiturgicalSlotRequirements WHERE CAST(Id AS varchar(36)) LIKE 'de240000-0000-4000-8000-%';
DELETE FROM [PracticeAssignments] WHERE CAST(Id AS varchar(36)) LIKE 'de160000-0000-4000-8000-%';
DELETE FROM [RehearsalAttendances] WHERE CAST(Id AS varchar(36)) LIKE 'de150000-0000-4000-8000-%';
DELETE FROM [RehearsalSongs] WHERE CAST(Id AS varchar(36)) LIKE 'de140000-0000-4000-8000-%';
DELETE FROM [Rehearsals] WHERE CAST(Id AS varchar(36)) LIKE 'de130000-0000-4000-8000-%';
DELETE FROM [RosterAssignments] WHERE CAST(Id AS varchar(36)) LIKE 'de110000-0000-4000-8000-%';
DELETE FROM [ServiceRosters] WHERE CAST(Id AS varchar(36)) LIKE 'de100000-0000-4000-8000-%';
DELETE FROM [EventParticipations] WHERE CAST(Id AS varchar(36)) LIKE 'de120000-0000-4000-8000-%';
DELETE FROM [SongListReviews] WHERE CAST(Id AS varchar(36)) LIKE 'de0e0000-0000-4000-8000-%';
DELETE FROM [SongListItems] WHERE CAST(Id AS varchar(36)) LIKE 'de0d0000-0000-4000-8000-%';
DELETE FROM [SongLists] WHERE CAST(Id AS varchar(36)) LIKE 'de0c0000-0000-4000-8000-%';
DELETE FROM [EventPersonnelRequirements] WHERE CAST(Id AS varchar(36)) LIKE 'de0b0000-0000-4000-8000-%';
DELETE FROM [LiturgicalEventChoirs] WHERE CAST(Id AS varchar(36)) LIKE 'de0a0000-0000-4000-8000-%';
DELETE FROM [LiturgicalEvents] WHERE CAST(Id AS varchar(36)) LIKE 'de090000-0000-4000-8000-%';
DELETE FROM [MassSchedules] WHERE CAST(Id AS varchar(36)) LIKE 'de080000-0000-4000-8000-%';
DELETE FROM [MemberRegistrations] WHERE CAST(Id AS varchar(36)) LIKE 'de070000-0000-4000-8000-%';
DELETE FROM [ChoirJoinRequests] WHERE CAST(Id AS varchar(36)) LIKE 'de060000-0000-4000-8000-%';
DELETE FROM [MemberSkills] WHERE CAST(Id AS varchar(36)) LIKE 'de050000-0000-4000-8000-%';
DELETE FROM [ChoirMemberships] WHERE CAST(Id AS varchar(36)) LIKE 'de040000-0000-4000-8000-%';
DELETE FROM [MemberProfiles] WHERE CAST(Id AS varchar(36)) LIKE 'de020000-0000-4000-8000-%';
DELETE FROM [Choirs] WHERE CAST(Id AS varchar(36)) LIKE 'de030000-0000-4000-8000-%';
DELETE FROM [Users] WHERE CAST(Id AS varchar(36)) LIKE 'de010000-0000-4000-8000-%';
DELETE FROM [EventCategories] WHERE CAST(Id AS varchar(36)) LIKE 'de230000-0000-4000-8000-%';
DELETE FROM [WorshipLocations] WHERE CAST(Id AS varchar(36)) LIKE 'de220000-0000-4000-8000-%';
DELETE FROM [Skills] WHERE CAST(Id AS varchar(36)) LIKE 'de210000-0000-4000-8000-%';
COMMIT TRANSACTION;
   ============================================================================================ */