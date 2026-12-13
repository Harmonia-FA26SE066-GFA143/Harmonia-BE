# Harmonia – Domain Entity List & Attributes (for ERD, Report 3/4)

59 entities derived from FE-01→FE-54 (`claude/functional-requirements-by-actor.md`), the canonical use cases (`claude/use-case-list.md`) and the daily liturgical program model (D6). Diagram: `harmonia-erd.mmd`.

Conceptual/logical level: attribute names, types and constraints. No indexes, no migration syntax.

## Modelling decisions

| # | Decision | Date | Effect |
|---|---|---|---|
| D1 | **No Instrumentalist role.** An instrument player is a Choir Member holding an approved `MemberSkill` with `SkillCategory = Instrument`. Rostering works off `Skill`, never role. | 2026-09-19 | `Role` has 4 values |
| D2 | **One account = one role.** | 2026-09-20 | `UserRole` dropped; `roleId` on `User` |
| D3 | **Several worship sites.** | 2026-09-20 | `WorshipLocation` is an entity; event key = `(eventDate, time, locationId)` |
| D4 | **A rejected song list is superseded by a new version**; old versions stay as history. | 2026-09-20 | `LiturgicalEvent` 1—n `SongList`, current = highest `version` |
| D5 | **Admin configures FE-49/FE-50 categories at runtime.** | 2026-09-20 | 9 lookup entities stay entities, not enums |
| D6 | **Liturgical program is planned by day, not by week.** The liturgical day (celebration name, rank, season) comes from an external Catholic calendar API; the priest creates the Masses/events of each day himself; each event is published on its own. Admin still configures `LiturgicalSeason` (FE-50) — the API season only pre-fills the event's season. | 2026-09-30 | `LiturgicalWeek` removed, `LiturgicalDay` (API cache) added; publish moves to `LiturgicalEvent`; `DirectorNote.weekId` → `noteDate` |
| D7 | **Several choirs.** A member can join several choirs and an event can be served by several choirs. The Choir Director manages every choir — no per-choir director. Schema only for now: services do not yet filter by choir. | 2026-10-17 | `Choir`, `ChoirMembership`, `LiturgicalEventChoir` added; `SongList`, `Rehearsal`, `PracticeAssignment` gain `choirId?` |
| D9 | **One choir per member.** A member is in at most one active choir (parish rule). They ask to join or transfer, or a director invites them; the other side accepts (`ChoirJoinRequest`). Until approved they stay in their current choir; on approval they leave it and join the new one in one save. The Admin may place a member directly; a member may leave on their own. Supersedes the "member can join several choirs" part of D7; events keep several choirs. | 2026-11-18 | `ChoirJoinRequest` + enum `ChoirJoinRequestStatus` added; filtered unique `ChoirMembership(memberId) where isActive` |
| D8 | **One director per choir.** Each choir has one Choir Director, assigned by the Admin; a director may lead several choirs and manages only their own. An event served by several choirs is planned by its lead choir (`LiturgicalEventChoir.isLead`), chosen by the Parish Priest; directors of the other serving choirs only read it. Records with no choir (data from before D8) are open to every director. Supersedes the "manages every choir" part of D7. | 2026-10-25 | `Choir` gains `directorId?`; `LiturgicalEventChoir` gains `isLead` |

## Attribute conventions

Written once here instead of repeated 47 times:

- **`BaseEntity`** — every entity has `id` (Guid, PK). Swap to `int` if the team prefers; nothing else changes.
- **`BaseAuditableEntity`** — entities marked ***auditable*** also carry `createdAt`, `createdBy`, `updatedAt`, `updatedBy`. Matches `Harmonia.Domain/Common/`.
- **Lookup entities** carry `isActive` (bool) — Admin disables instead of deleting, so historical rows keep pointing at something.
- **FK naming**: `<entity>Id`. `?` after a type = nullable/optional.
- Statuses are **enums** (listed at the bottom), not entities.
- Skipped: soft delete (`isDeleted`) everywhere — `isActive` on lookups + `AuditLog` already cover it. Add when a real "restore deleted record" requirement shows up.

---

## A. Identity & Access

**1. `User`** — login account, exactly one role (D2) ***auditable***
`email` string(256) unique · `fullName` string(100) · `phone` string(20)? · `saintName` string(50)? · `gender` Gender? · `passwordHash` string · `roleId` Guid → Role · `isActive` bool = true · `isPasswordChangeRequired` bool = false · `lastLoginAt` DateTime? · `avatarUrl` string(500)? · `avatarPublicId` string(255)?

**2. `Role`** — 4 seeded roles: Admin, ParishPriest, ChoirDirector, ChoirMember (D1)
`name` string(50) unique · `description` string(300)?

**3. ⚪ `MemberProfile`** — choir member record ***auditable***
`userId` Guid → User (unique, 1–1) · `dateOfBirth` DateOnly? · `joinedDate` DateOnly · `status` MemberStatus

**4. ⚪ `RefreshToken`** — session refresh + mobile push token
`userId` Guid → User · `tokenHash` string(500) unique · `expiresAt` DateTime · `revokedAt` DateTime? · `deviceId` string(100)? · `platform` DevicePlatform?

**43. `PasswordResetToken`** — one-time password reset link sent by forgot-password (S-03)
`userId` Guid → User · `tokenHash` string(500) unique · `expiresAt` DateTime (issued + 1 hour) · `usedAt` DateTime?

**45. `Choir`** — one choir of the parish (D7) ***auditable***
`name` string(100) unique · `description` string(500)? · `isActive` bool · `directorId` Guid? → User (D8)

**46. `ChoirMembership`** — a member belongs to a choir (D7)
`memberId` Guid → MemberProfile · `choirId` Guid → Choir · `joinedDate` DateOnly · `isActive` bool (false = left the choir) · unique `(memberId, choirId)` · unique `memberId` where `isActive` (D9)

**57. `ChoirJoinRequest`** — a member's request to join or transfer to a choir, or a director's invitation; waits for the other side (D9) ***auditable***
`memberId` Guid → MemberProfile · `choirId` Guid → Choir · `isInvitation` bool · `status` ChoirJoinRequestStatus · `message` string(500)? · `rejectReason` string(500)? · `reviewedById` Guid? → User · `reviewedAt` DateTime? · unique `memberId` where Pending and not invitation · unique `(memberId, choirId)` where Pending · every FK restrict

**52. `MemberRegistration`** — request to join sent from the public home page without signing in; deleted once the Admin creates the account or rejects it ***auditable***
`fullName` string(100) · `email` string(256) (indexed, not unique) · `phone` string(20)? · `saintName` string(50)? · `gender` Gender? · `note` string(500)? · `preferredChoirId` Guid? → Choir (set null; D9)

**53. `DirectorNomination`** — a member put forward to become a Choir Director: nominated by a Choir Director or the Parish Priest, decided by the Parish Priest, appointed by the Admin (UC-46) ***auditable***
`memberId` Guid → MemberProfile · `nominatedById` Guid → User · `reason` string(1000) · `proposedChoirId` Guid? → Choir · `status` DirectorNominationStatus · `reviewedById` Guid? → User · `reviewedAt` DateTime? · `reviewNote` string(500)? · `trainingWaiverReason` string(500)? · `appointedChoirId` Guid? → Choir · `appointedAt` DateTime? · index `(memberId, status)` · every FK restrict

**54. `DirectorTraining`** — one course a nominated member is sent to; several per nomination (retake, basic → advanced) ***auditable***
`nominationId` Guid → DirectorNomination (cascade) · `courseName` string(200) · `organizer` string(200)? · `startDate` DateOnly · `endDate` DateOnly? · `result` DirectorTrainingResult · `resultNote` string(500)? · `resultRecordedAt` DateTime? · `certificatePublicId` string(255)? · `certificateFileName` string(255)? · `certificateSizeBytes` long?

⚪ `MemberProfile`: merge into `User` unless member records without a login are needed.

## B. Skills

**5. `SkillCategory`** — Vocal / Instrument / Solo / Psalm / Conducting support (FE-49)
`name` string(50) unique · `description` string(300)? · `isActive` bool

**6. `Skill`** — Soprano, Alto, Tenor, Bass, Guitar, Organ, Solo, Psalmist
`categoryId` Guid → SkillCategory · `name` string(50) · `description` string(300)? · `gender` Gender? (voice part limited to one gender; null = anyone) · `isActive` bool · unique `(categoryId, name)`

**7. `MemberSkill`** — declared skill + approval outcome (FE-03/04/25)
`memberId` Guid → MemberProfile · `skillId` Guid → Skill · `status` ApprovalStatus · `declaredAt` DateTime · `approvedBy` Guid? → User · `approvedAt` DateTime? · `rejectReason` string(500)? · `revokedBy` Guid? → User · `revokedAt` DateTime? · `revokeReason` string(500)? (Choir Director withdraws an approved skill) · `evidencePublicId` string(255)? · `evidenceFileName` string(255)? · `evidenceSizeBytes` long? · `evidenceUploadedAt` DateTime? · unique `(memberId, skillId)` where `status ≠ Rejected` — rejected rows stay as history and the skill can be declared again as a new Pending row

## C. Liturgical calendar

**8. `LiturgicalDay`** — cached result of the external Catholic calendar API ([Liturgical Calendar API](https://litcal.johnromanodorazio.com/), General Roman Calendar) for one date (FE-15, D6)
`date` DateOnly unique · `celebrationName` string(200) (English — the API has no Vietnamese) · `rank` string(50)? (Solemnity | Feast | Obligatory Memorial | Optional Memorial; null on a weekday) · `seasonName` string(50)? (Advent | Christmas | Lent | Easter | OrdinaryTime) · `color` string(20)? (white | red | green | purple | rose | black — first colour the API lists; null until the year is synced again) · `fetchedAt` DateTime · no FK — `LiturgicalEvent` is matched by `eventDate = date`

**50. `LiturgicalNameTranslation`** — Vietnamese wording of an English calendar name, kept by the Admin (2026-10-25) ***auditable***
`kind` LiturgicalNameKind · `englishName` string(200) · `vietnameseName` string(200) · unique `(kind, englishName)` · no FK — matched by text against `LiturgicalDay`. Weekdays and numbered Sundays are worded by code (`LiturgicalNamePatterns`) and need no row.

**9. `LiturgicalEvent`** — one Mass / ceremony / special event of a day (FE-16, D6) ***auditable***
`eventDate` DateOnly · `liturgicalSeasonId` Guid? → LiturgicalSeason (pre-filled from `LiturgicalDay.seasonName`) · `time` TimeOnly · `massTypeId` Guid? → MassType · `ceremonyTypeId` Guid? → CeremonyType · `categoryId` Guid? → EventCategory · `locationId` Guid → WorshipLocation · `title` string(200)? · `specialRequirements` string(1000)? · `status` EventStatus · `publishedAt` DateTime? · `cancelledAt` DateTime? · `cancelReason` string(500)? (B65, 2026-11-29) · unique `(eventDate, time, locationId)` (D3)

**47. `LiturgicalEventChoir`** — a choir serving an event (D7)
`eventId` Guid → LiturgicalEvent · `choirId` Guid → Choir · `isLead` bool (D8, at most one per event) · `substituteDirectorId` Guid? → User (Choir Director standing in for this choir's director at this event only, chosen by the Parish Priest) · `reason` string(500)? · unique `(eventId, choirId)`

**10. `LiturgicalSeason`** — Advent, Lent, Ordinary Time… (FE-50)
`name` string(100) · `calendarKey` string(20)? (links the season to the calendar API's season; unique among active rows) · `startDate` DateOnly? · `endDate` DateOnly? (null when `calendarKey` is set) · `colorHex` string(7)? · `isActive` bool

**11. `MassType`** · **12. `CeremonyType`** · **13. `EventCategory`** — same shape (FE-50)
`name` string(100) unique · `description` string(300)? · `isActive` bool

**14. `WorshipLocation`** — main church, chapel… (D3)
`name` string(100) unique · `address` string(300)? · `isActive` bool

**48. `MassSchedule`** — a fixed weekly Mass time of the parish (e.g. Sunday 04:00); kept by the Admin, used by the priest to generate Draft events ***auditable***
`dayOfWeek` DayOfWeek · `time` TimeOnly · `massTypeId` Guid → MassType · `locationId` Guid → WorshipLocation · `title` string(200)? · `isActive` bool · unique `(dayOfWeek, time, locationId)`

## D. Music library

**15. `Song`** — song in the library (FE-27) ***auditable***
`title` string(200) · `composer` string(150)? · `lyricist` string(150)? · `musicalKey` string(10)? · `tempo` string(50)? · `notes` string(1000)? · `isActive` bool

**16. `SongTheme`** — theme taxonomy (FE-29/50)
`name` string(100) unique · `description` string(300)? · `isActive` bool · `parentId` Guid? → SongTheme (tree of any depth, restrict delete)

**17. `SongClassification`** — song ↔ season / Mass type / ceremony type / theme / Mass part (FE-29)
`songId` Guid → Song · `targetType` ClassificationTarget · `targetId` Guid · unique `(songId, targetType, targetId)`

**18. `SongVocalRequirement`** · **19. `SongInstrumentRequirement`** — skills the song needs (FE-29)
`songId` Guid → Song · `skillId` Guid → Skill · `isMandatory` bool · `requiredCount` int = 1 · unique `(songId, skillId)`

**20. `MusicMaterial`** — sheet music / lyrics / sample audio / rehearsal material (FE-08/28) ***auditable***
`songId` Guid → Song · `materialType` MaterialType · `title` string(200) · `filePublicId` string(255)? (private, signed URL on read) · `fileName` string(200)? · `lyricsText` string(max)? (Lyrics typed as text — exactly one of file or text) · `fileSizeBytes` long? · `fileRevision` int (1, +1 per file replacement) · `audioDurationSeconds` double? (.mp3/.m4a/.wav) · `playbackAudioPublicId` string(255)? · `playbackNotesPublicId` string(255)? · `playbackDurationSeconds` double? · `playbackInstrument` PlaybackInstrument? (rendering of a MIDI or InteractiveScore file) · `playbackNotesSha256` string(64)? · `scoreRevision` int? · `scoreSha256` string(64)? · `playbackAudioSha256` string(64)? (the last three for InteractiveScore only) · `targetSkillId` Guid? → Skill · `isActive` bool

**21. `MaterialLearningProgress`** — Learned / Needs practice (FE-09)
`memberId` Guid → MemberProfile · `materialId` Guid → MusicMaterial · `status` LearningStatus · `updatedAt` DateTime · unique `(memberId, materialId)`

**`TimedLyrics`** — karaoke timing of a Lyrics material against one revision of an audio material ***auditable***
`audioMaterialId` Guid → MusicMaterial (cascade, unique) · `lyricsMaterialId` Guid → MusicMaterial (restrict) · `audioRevision` int · `granularity` TimedLyricsGranularity · `lines` JSON list of value object `TimedLyricLine` (`order` int · `text` string(500) · `startSeconds` double · `endSeconds` double)

**`LyricsExtractionJob`** — one background AI lyrics extraction from a sheet music material; the draft is kept 24 h after it finishes ***auditable***
`musicMaterialId` Guid → MusicMaterial (cascade) · `status` LyricsExtractionStatus · `lyricsText` string(max)? · `errorCode` string(100)? · `completedAt` DateTime? · `expiresAt` DateTime?

`SongVocalRequirement` + `SongInstrumentRequirement` can be one `SongSkillRequirement` — `SkillCategory` already separates vocal from instrument.

## E. Song list & approval

**22. `SongList`** — song list of one event, one row per version (D4) ***auditable***
`eventId` Guid → LiturgicalEvent · `version` int (from 1) · `status` SongListStatus · `proposedBy` Guid → User · `previousVersionId` Guid? → SongList · `submittedAt` DateTime? · `decidedAt` DateTime? · `choirId` Guid? → Choir (D7) · unique `(eventId, version)`

**23. `SongListItem`** — one song at one liturgical slot
`songListId` Guid → SongList · `songId` Guid → Song · `slotId` Guid → LiturgicalSlot · `displayOrder` int · `note` string(500)?

**24. `LiturgicalSlot`** — Entrance / Responsorial Psalm / Offertory / Communion / Recessional (D5)
`name` string(100) unique · `defaultOrder` int · `isActive` bool

**25. `SongListReview`** — priest's decision + notes (FE-17/18/19)
`songListId` Guid → SongList · `reviewerId` Guid → User · `decision` ReviewDecision · `notes` string(1000)? · `reviewedAt` DateTime

**Versioning rules (D4)**
- Current list of an event = highest `version`; older rows are frozen, never edited.
- Rejected / Needs-revision → director creates `version + 1` with `previousVersionId` pointing back.
- `SongListReview` attaches to the version it judged, so the decision trail stays readable.
- At most one version per event may be `Approved`.

## F. Participation & service roster

**26. `EventParticipation`** — request + member response (FE-06/33/34)
`eventId` Guid → LiturgicalEvent · `memberId` Guid → MemberProfile · `status` ParticipationStatus · `requestedAt` DateTime · `respondedAt` DateTime? · `note` string(300)? · `lastReminderAt` DateTime? · unique `(eventId, memberId)`

**27. `SongPersonnelRequirement`** — people needed per song of an event (FE-35)
`songListItemId` Guid → SongListItem · `skillId` Guid → Skill · `requiredCount` int · unique `(songListItemId, skillId)`

**28. `ServiceRoster`** — roster of one event (FE-36/39) ***auditable***
`eventId` Guid → LiturgicalEvent (unique, 1–1) · `status` RosterStatus · `generatedAt` DateTime? · `generatedBy` Guid? → User · `finalizedAt` DateTime? · `finalizedBy` Guid? → User · `wholeServiceFinalizedAt` DateTime?

**29. `RosterAssignment`** — one assignment line (FE-38/40)
`rosterId` Guid → ServiceRoster · `memberId` Guid → MemberProfile · `skillId` Guid → Skill · `songListItemId` Guid? → SongListItem · `source` AssignmentSource · `notifiedAt` DateTime? · `status` RosterAssignmentStatus · `replacedByAssignmentId` Guid? → RosterAssignment (self; set when Replaced) · `note` string(200)? · `songListItemId` null = whole-service line

**30. ~~`RosterShortage`~~** — removed 2026-10-26: shortages are computed at runtime (`RosterShortageDto`), never stored.

## G. Rehearsal & practice

**31. `Rehearsal`** — rehearsal session (FE-26) ***auditable***
`eventId` Guid? → LiturgicalEvent · `locationId` Guid? → WorshipLocation · `startTime` DateTime · `endTime` DateTime · `note` string(500)? · `choirId` Guid? → Choir (D7) · `isJoint` bool (rehearsal of every choir serving the event, planned by the lead choir; has `eventId`, no `choirId`)

**32. `RehearsalAttendance`** — attendance record (FE-45/46)
`rehearsalId` Guid → Rehearsal · `memberId` Guid → MemberProfile · `status` AttendanceStatus · `checkedBy` Guid → User · `checkedAt` DateTime · unique `(rehearsalId, memberId)`

**44. `RehearsalSong`** — one song on the programme of a rehearsal
`rehearsalId` Guid → Rehearsal · `songId` Guid → Song · `displayOrder` int · `note` string(500)? · unique `(rehearsalId, songId)`
Not a `SongList`: no version, no review, no liturgical slot. The director edits it freely.

**51. `RehearsalRecording`** — a take the director records in the rehearsal practice room (Web B43, 2026-11-01) ***auditable***
`rehearsalId` Guid → Rehearsal (cascade) · `songId` Guid? → Song (restrict; null = whole session) · `title` string(200)? · `audioPublicId` string(255) (private storage) · `fileName` string(255) · `fileSizeBytes` long · `durationSeconds` int? · index `(rehearsalId, createdAt)`
Not a `PracticeSubmission`: recorded by the director, not graded. Members of the rehearsal's choir can listen to it.

**33. `PracticeAssignment`** — practice task from the director (FE-41) ***auditable***
`eventId` Guid? → LiturgicalEvent · `songId` Guid? → Song · `materialId` Guid? → MusicMaterial (first of the attached materials, kept for older clients) · `title` string(200) · `instruction` string(1000)? · `scope` AssignmentScope · `kind` PracticeKind (how recordings are scored; Any = by the member's skills) · `dueDate` DateTime · `choirId` Guid? → Choir (D7)

**49. `PracticeAssignmentMaterial`** — one material attached to a practice assignment (e.g. sheet music + sample audio, 2026-10-25)
`practiceAssignmentId` Guid → PracticeAssignment (cascade) · `materialId` Guid → MusicMaterial (restrict) · `displayOrder` int · unique `(practiceAssignmentId, materialId)`

**34. ⚪ `PracticeAssignmentTarget`** — resolves scope All / SkillGroup / Individual
`practiceAssignmentId` Guid → PracticeAssignment · `targetType` TargetType · `memberId` Guid? → MemberProfile · `skillId` Guid? → Skill

**35. `PracticeSubmission`** — member's recorded audio (FE-11/12)
`practiceAssignmentId` Guid → PracticeAssignment · `memberId` Guid → MemberProfile · `audioPublicId` string(255) (private, signed URL on read) · `durationSeconds` int? · `attemptNo` int (from 1) · `submittedAt` DateTime · `status` SubmissionStatus

**36. ⚪ `PracticeFeedback`** — director's evaluation (FE-13/43/44)
`submissionId` Guid → PracticeSubmission · `reviewerId` Guid → User · `result` SubmissionStatus (Passed / NeedsRevision only) · `comment` string(1000)? · `reviewedAt` DateTime

⚪ `PracticeAssignmentTarget`: unnecessary if assignments always go to everyone.
⚪ `PracticeFeedback`: merge into `PracticeSubmission` when one submission carries at most one review — `result` then just mirrors `status`.

## H. Communication

**37. `Notification`** — system notification (S-05, scaffolded in `Domain/Entities`)
`type` NotificationType · `title` string(200) · `content` string(1000) · `referenceType` string(50)? · `referenceId` Guid? · `createdAt` DateTime

**38. ⚪ `NotificationRecipient`** — recipient + read state
`notificationId` Guid → Notification · `userId` Guid → User · `isRead` bool = false · `readAt` DateTime? · unique `(notificationId, userId)`

**39. ⚪ `DirectorNote`** — priest → director note about a day/event, or a chat message priest ↔ director (FE-23)
`noteDate` DateOnly? · `eventId` Guid? → LiturgicalEvent · `fromUserId` Guid → User · `toUserId` Guid → User · `content` string(2000) · `sentAt` DateTime · `readAt` DateTime?

⚪ `NotificationRecipient`: needed only for broadcast notifications.
⚪ `DirectorNote`: reuse `Notification` if no reply thread is required.

## I. System

**40. `SystemSetting`** — key–value settings (FE-51)
`key` string(100) unique · `value` string(1000) · `dataType` SettingDataType · `description` string(300)?

**41. `AuditLog`** — important activity history (FE-54)
`userId` Guid? → User · `action` string(100) · `entityType` string(100) · `entityId` Guid? · `oldValue` string? (JSON) · `newValue` string? (JSON) · `ipAddress` string(45)? · `createdAt` DateTime

**42. `ReportExport`** — record of exported report files (FE-53)
`reportType` ReportType · `parameters` string(1000) (JSON) · `fileUrl` string(500) · `exportedBy` Guid → User · `exportedAt` DateTime

Kept (2026-10-11): every export is stored privately and recorded here. `fileUrl` holds the storage id a signed URL is built from, not a URL; `parameters` holds the `ReportFormat` and the filters.

**59. `AiUsageLog`** — one call to the AI model (lyrics extraction, practice score comment), for the Admin's AI usage reports
`feature` AiFeature · `model` string(100) · `inputTokens` int · `outputTokens` int (thinking included) · `estimatedCostUsd` decimal(18,8)? (paid-tier price at call time, null = unknown model) · `isSuccess` bool · `errorCode` string(100)? · `userId` Guid? → User · `createdAt` DateTime (indexed)

---

## Enums

| Enum | Values |
|---|---|
| `MemberStatus` | Active, Inactive, Left |
| `Gender` | Male = 1, Female = 2 |
| `TimedLyricsGranularity` | Line |
| `LyricsExtractionStatus` | Queued, Running, Succeeded, Failed |
| `DirectorNominationStatus` | Pending, Approved, InTraining, Trained, Appointed, Rejected, Cancelled |
| `ChoirJoinRequestStatus` | Pending, Approved, Rejected, Cancelled |
| `DirectorTrainingResult` | InProgress, Passed, Failed |
| `DevicePlatform` | Android, iOS, Web |
| `ApprovalStatus` | Pending, Approved, Rejected |
| `EventStatus` | Draft, Published, Cancelled |
| `ClassificationTarget` | LiturgicalSeason, MassType, CeremonyType, SongTheme, LiturgicalSlot |
| `MaterialType` | SheetMusic, Lyrics, SampleAudio, RehearsalMaterial, InteractiveScore |
| `LearningStatus` | NotStarted, NeedsPractice, Learned |
| `SongListStatus` | Draft, Submitted, Approved, Rejected, NeedsRevision |
| `ReviewDecision` | Approve, Reject, RequestRevision |
| `ParticipationStatus` | Invited, Confirmed, Declined, Unsure |
| `RosterStatus` | Draft, Suggested, Finalized |
| `AssignmentSource` | Suggested, Manual |
| `RosterAssignmentStatus` | Active, Replaced |
| `AttendanceStatus` | Present, Absent, Late, Excused |
| `AssignmentScope` | All, SkillGroup, Individual |
| `TargetType` | Member, Skill |
| `SubmissionStatus` | Submitted, Passed, NeedsRevision, Overdue |
| `NotificationType` | EventPublished, SongListDecision, ParticipationRequest, AssignmentNotice, PracticeFeedback, DirectorNote, SkillReview, EventCancelled, SongListSubmitted, RehearsalChanged |
| `SettingDataType` | String, Int, Bool, Json |
| `ReportType` | UserActivity, RehearsalAttendance, Participation, AssignmentCompletion, SongUsage, ServiceHistory |
| `ReportFormat` | Csv, Xlsx, Pdf, Xml, Json |
| `ReportPeriod` | Week, Month, Year |
| `LiturgicalNameKind` | Celebration, Rank, Season |
| `PlaybackInstrument` | Piano, Organ, Guitar, StringEnsemble |
| `AiFeature` | LyricsExtraction, PracticeScoreComment |
| `PracticeKind` | Any, Vocal, Instrument, Other |

32 enums. `PracticeFeedback.result` reuses `SubmissionStatus` rather than adding a near-duplicate enum.

---

## Relationships for the ERD

**Identity**
- `Role` 1 — n `User` *(D2)*
- `User` 1 — 1 `MemberProfile`
- `User` 1 — n `RefreshToken`
- `User` 1 — n `PasswordResetToken`

**Choirs** *(D7)*
- `MemberProfile` 1 — n `ChoirMembership` n — 1 `Choir`
- `MemberProfile` 1 — n `ChoirJoinRequest` n — 1 `Choir` *(D9)*
- `LiturgicalEvent` 1 — n `LiturgicalEventChoir` n — 1 `Choir`
- `Choir` 1 — n `SongList` / `Rehearsal` / `PracticeAssignment` *(optional)*

**Skills**
- `SkillCategory` 1 — n `Skill`
- `MemberProfile` 1 — n `MemberSkill` n — 1 `Skill`
- `MemberSkill` n — 1 `User` *(approvedBy)*

**Calendar**
- `LiturgicalSeason` 1 — n `LiturgicalEvent`
- `LiturgicalDay` 1 — n `LiturgicalEvent` *(matched by date, no FK)*
- `LiturgicalEvent` n — 1 `MassType` / `CeremonyType` / `EventCategory` / `WorshipLocation`
- `MassSchedule` n — 1 `MassType` / `WorshipLocation` *(template only, no FK to the events it generates)*

**Music library**
- `Song` 1 — n `SongClassification` → `LiturgicalSeason` | `MassType` | `CeremonyType` | `SongTheme` | `LiturgicalSlot`
- `SongTheme` 1 — n `SongTheme` (parent → children)
- `Song` 1 — n `SongVocalRequirement` n — 1 `Skill`
- `Song` 1 — n `SongInstrumentRequirement` n — 1 `Skill`
- `Song` 1 — n `MusicMaterial` 1 — n `MaterialLearningProgress` n — 1 `MemberProfile`
- `MusicMaterial` (audio) 1 — 0..1 `TimedLyrics` n — 1 `MusicMaterial` (lyrics)
- `MusicMaterial` 1 — n `LyricsExtractionJob`

**Song list**
- `LiturgicalEvent` 1 — n `SongList` *(D4: one row per version)*, `SongList` 0..1 — 1 `SongList` *(previousVersionId)*
- `SongList` 1 — n `SongListItem` n — 1 `Song`, n — 1 `LiturgicalSlot`
- `SongList` 1 — n `SongListReview` n — 1 `User`

**Participation & roster**
- `LiturgicalEvent` 1 — n `EventParticipation` n — 1 `MemberProfile`
- `SongListItem` 1 — n `SongPersonnelRequirement` n — 1 `Skill`
- `LiturgicalEvent` 1 — 1 `ServiceRoster` 1 — n `RosterAssignment`
- `RosterAssignment` n — 1 `MemberProfile`, n — 1 `Skill`, n — 0..1 `SongListItem`

**Rehearsal & practice**
- `LiturgicalEvent` 1 — n `Rehearsal` n — 1 `WorshipLocation`
- `Rehearsal` 1 — n `RehearsalAttendance` n — 1 `MemberProfile`
- `Rehearsal` 1 — n `RehearsalSong` n — 1 `Song`
- `PracticeAssignment` n — 0..1 `LiturgicalEvent` / `Song` / `MusicMaterial`
- `PracticeAssignment` 1 — n `PracticeAssignmentTarget` → `MemberProfile` | `Skill`
- `PracticeAssignment` 1 — n `PracticeAssignmentMaterial` → `MusicMaterial`
- `PracticeAssignment` 1 — n `PracticeSubmission` n — 1 `MemberProfile`
- `PracticeSubmission` 1 — n `PracticeFeedback` n — 1 `User`

**Communication & system**
- `Notification` 1 — n `NotificationRecipient` n — 1 `User`
- `DirectorNote` n — 1 `LiturgicalEvent` (optional; or a `noteDate`), n — 1 `User` (from), n — 1 `User` (to)
- `AuditLog` n — 1 `User`

## Reading the diagram

- **Hubs** (most edges, put them in the middle): `LiturgicalEvent`, `MemberProfile`, `Song`, `Skill`.
- **Associative** (n–n resolvers): `MemberSkill`, `SongClassification`, `SongVocalRequirement`, `SongInstrumentRequirement`, `MaterialLearningProgress`, `SongPersonnelRequirement`, `RosterAssignment`, `PracticeAssignmentTarget`, `PracticeAssignmentMaterial`, `NotificationRecipient`, `ChoirMembership`, `LiturgicalEventChoir`.
- **Lookup** (Admin-configured per D5, leaves): `Role`, `SkillCategory`, `LiturgicalSeason`, `MassType`, `CeremonyType`, `EventCategory`, `WorshipLocation`, `SongTheme`, `LiturgicalSlot`.
- **Standalone** (no FK into the core): `SystemSetting`, `AuditLog`, `ReportExport`, `AiUsageLog`.

## Source & history
- 2026-09-19: created from FE-01→FE-54 + the canonical use case list (D1).
- 2026-09-20: D2–D5 applied — `UserRole` removed (43 → 42); `WorshipLocation`, `EventCategory`, `SongTheme`, `LiturgicalSlot` promoted to core; song-list versioning rules added.
- 2026-09-20: attributes expanded to typed form with conventions + 21 enums.
- 2026-09-26: Cloudinary storage — `User` gains `avatarUrl`/`avatarPublicId`; `PracticeSubmission.audioUrl` → `audioPublicId`, `MusicMaterial.fileUrl` → `filePublicId` (private files, served by signed URL).
- 2026-09-27: `PasswordResetToken` added for S-03 Change / Forgot Password (42 → 43).
- 2026-09-30: D6 — daily program. `LiturgicalWeek` replaced by `LiturgicalDay` (count stays 43); `LiturgicalEvent` gains `liturgicalSeasonId`, `publishedAt`; `DirectorNote.weekId` → `noteDate`; enum `PublishStatus` dropped; `NotificationType.WeekPublished` → `EventPublished`.
- 2026-10-01: `ReportType.Attendance` → `RehearsalAttendance` (naming rule: no bare `Attendance`); enum count corrected to 20.
- 2026-10-05: `MemberSkill` unique `(memberId, skillId)` becomes a filtered index (`status ≠ Rejected`), so a member can re-declare a rejected skill (UC-03).
- 2026-10-05: `NotificationType.SkillReview` added — member is notified when the Choir Director approves or rejects a declared skill (UC-19). Appended last, stored as int, no migration.
- 2026-10-06: UC-25b — `RosterAssignment` gains `status` (enum `RosterAssignmentStatus`, 20 → 21) and `replacedByAssignmentId`: replacing a member keeps the old line as Replaced, linked to the new line.
- 2026-10-07: `NotificationType.EventCancelled` added — Choir Directors and members are notified when the priest cancels a published event (UC-12). Appended last, stored as int, no migration.
- 2026-10-07: `PracticeSubmission.status` becomes a concurrency token (UC-29): a review saves only while the row is still Submitted, so two directors cannot both grade it. No column change; needs an empty migration that updates the model snapshot.
- 2026-10-07: `phone` moves from `MemberProfile` to `User` so every role has one; `User` gains `isPasswordChangeRequired` (set when the Admin creates the account and emails the password, cleared on change / reset). Needs a migration that copies existing phones.
- 2026-10-10: `RehearsalSong` added — the songs a rehearsal will practise (43 → 44).
- 2026-10-10: `NotificationType.SongListSubmitted` added — Parish Priests are notified when a song list is submitted for review (F6). Appended last, stored as int, no migration.
- 2026-10-11: `ReportFormat` enum added (21 → 22) for report export (UC-34E); `ReportExport` is now in use, no column change, no migration.
- 2026-10-17: D7 — several choirs. `Choir`, `ChoirMembership`, `LiturgicalEventChoir` added (44 → 47); `SongList`, `Rehearsal`, `PracticeAssignment` gain nullable `choirId`. Schema only, needs a migration; `SongList` unique `(eventId, version)` unchanged until song lists are split per choir.
- 2026-10-17: `LiturgicalDay` is filled from the Liturgical Calendar API instead of an uploaded GCatholic.org `.ics` file. The priest syncs one civil year and that year's cached days are overwritten; names are English, Epiphany / Ascension / Corpus Christi are moved to Sunday as in Vietnam. No column change, no migration.
- 2026-10-20: `MassSchedule` added (47 → 48) — the parish's fixed weekly Mass times; `POST api/liturgical-events/generation` creates Draft events from them. Publishing an event now requires a season and active catalogs. Needs a migration.
- 2026-10-25: `PracticeAssignmentMaterial` added (48 → 49) — several materials per practice assignment; `PracticeAssignment.materialId` stays as the first one for older clients, and DataSeeder copies it into the new table. `LiturgicalNameTranslation` added (49 → 50) with enum `LiturgicalNameKind` — Vietnamese calendar names kept by the Admin, seeded once from the Web's table. Enum `ReportPeriod` for the activity trend report (22 → 24). Needs a migration.
- 2026-11-01: `RehearsalRecording` added (50 → 51) — the director's takes from the practice room, heard by the choir's members. Needs a migration.
- 2026-11-01: `LiturgicalDay` gains `color` string(20)? — the liturgical colour the calendar API lists for the day (Web B45). Needs a migration; cached years are filled on the next sync.
- 2026-11-03: `MemberSkill` gains `evidencePublicId`, `evidenceFileName`, `evidenceSizeBytes`, `evidenceUploadedAt` — one private voice or clip file per declaration, shown to the Choir Director for review. Needs a migration.
- 2026-11-07: Web B47 — `MaterialType.InteractiveScore` (MusicXML/MXL, appended last, stored as int) and `MusicMaterial` gains `scoreRevision`, `scoreSha256`, `playbackAudioSha256`: the score and the WAV rendered from it form one revision. Count stays 51. Needs migration `AddInteractiveScore`.
- 2026-11-07: `DirectorNote` gains `readAt` — the same table now also carries chat messages Parish Priest ↔ Choir Director (no `noteDate`/`eventId`), pushed over `NotificationHub`. Count stays 51. Needs a migration.
- 2026-11-09: `MemberRegistration` added — join request from the public home page, step 1 of the member → director process (`docs/harmonia-director-nomination-process.md`) (51 → 52). `NotificationType.MemberRegistrationSubmitted` appended last. Needs a migration.
- 2026-11-09: `DirectorNomination` + enum `DirectorNominationStatus` added — UC-46, member → Choir Director nomination (52 → 53 entities, 24 → 25 enums). `NotificationType.DirectorNomination` appended last. Needs a migration.
- 2026-11-09: `DirectorTraining` + enum `DirectorTrainingResult` added — step 9, courses of a nomination with a private certificate (53 → 54 entities, 25 → 26 enums). Needs migration `AddDirectorTraining`.
- 2026-11-10: Web karaoke + score timeline — `TimedLyrics` + enum `TimedLyricsGranularity` added (54 → 55 entities, 26 → 27 enums), lines kept as a JSON column; `MusicMaterial` gains `fileRevision`, `audioDurationSeconds`, `playbackNotesSha256`. Needs a migration.
- 2026-11-10: `User` and `MemberRegistration` gain `saintName` string(50)? (Catholic baptismal name, e.g. "Giuse"); copied to `User` when the Admin accepts a registration. Count unchanged. Needs a migration.
- 2026-11-12: `LyricsExtractionJob` + enum `LyricsExtractionStatus` added (55 → 56 entities, 27 → 28 enums) — AI lyrics extraction runs as a background job that survives a reload or restart. Needs a migration.
- 2026-11-13: `User` and `MemberRegistration` gain `gender` Gender? + enum `Gender` (28 → 29 enums). Required when the Admin creates an account and on the public registration form; nullable in the DB for accounts created before it and the seeded Admin. Optional on update (null keeps the current value). Copied to `User` when the Admin accepts a registration. Needs migration `AddGender`.
- 2026-11-18: `MemberSkill.level` and enum `SkillLevel` removed (29 → 28 enums) — skills are declared without a proficiency level; roster suggestions rank candidates by recent services only. Needs migration `RemoveMemberSkillLevel`.

**Bổ sung 2026-10-26 — phân công 3 tầng**

**`EventPersonnelRequirement`** — người sự kiện cần cho cả buổi lễ (organ, guitar, bắt nhịp)
`eventId` Guid → LiturgicalEvent (cascade) · `skillId` Guid → Skill (restrict) · `requiredCount` int · unique `(eventId, skillId)`

**`LiturgicalSlotRequirement`** — người một vị trí trong lễ luôn cần (Đáp ca → 1 người xướng), điền sẵn vào danh sách bài
`slotId` Guid → LiturgicalSlot (cascade) · `skillId` Guid → Skill (restrict) · `requiredCount` int · unique `(slotId, skillId)`

Sửa: `SongVocalRequirement`, `SongInstrumentRequirement` thêm `requiredCount` int (mặc định 1) · `RosterAssignment` thêm
`note` string(200)?; `songListItemId` null = dòng cả buổi lễ.
`ServiceRoster` thêm `wholeServiceFinalizedAt` DateTime? (chốt sớm vai cả buổi lễ). Bỏ bảng `RosterShortage`.
- 2026-11-18: D9 — one choir per member. `ChoirJoinRequest` + enum `ChoirJoinRequestStatus` added (56 → 57 entities, 28 → 29 enums); `ChoirMembership` gains filtered unique index on `memberId` where active. Needs migration `AddChoirJoinRequest`.
- 2026-11-18: `MemberRegistration` gains `preferredChoirId` — the choir the applicant would like to join; creating the account turns it into a `ChoirJoinRequest`. Count stays 57. Needs a migration.
- 2026-11-18: synced with the code — count corrected to 58 entities (the 2026-10-26 change added `EventPersonnelRequirement` + `LiturgicalSlotRequirement` and dropped `RosterShortage`, net +1, never counted) and 30 enums (`PlaybackInstrument` was missing). Attributes already in the code added to their entity: `Skill.gender`, `LiturgicalSeason.calendarKey`, `MemberSkill.revoked*`, `MusicMaterial.playback*`, `LiturgicalEventChoir.substituteDirectorId`/`reason`, `Rehearsal.isJoint`, `EventParticipation.lastReminderAt`, `requiredCount`, `RosterAssignment.note`, `ServiceRoster.wholeServiceFinalizedAt`. No schema change.
- 2026-12-11: `AiUsageLog` added (58 → 59 entities) for the Admin's AI usage and estimated cost reports. Enums stay 30. Needs a migration.
- 2026-12-11: `AiUsageLog.feature` + enum `AiFeature` (30 → 31 enums), now that practice scoring also calls the AI for a comment. Existing rows read as `LyricsExtraction` (0). Needs a migration.
- 2026-12-13: `PracticeAssignment.kind` + enum `PracticeKind` (31 → 32 enums): the director says whether an assignment is singing, an instrument or something else, which picks how recordings are scored (Other = no automatic score). Existing rows read as `Any` (0). Needs a migration.
