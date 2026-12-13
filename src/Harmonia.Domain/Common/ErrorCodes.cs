namespace Harmonia.Domain.Common;

/// <summary>
/// Business error codes returned to clients. The full catalogue and the Vietnamese wording
/// live in docs/error-codes.md, which is the contract with the frontend.
/// Every code in that catalogue is declared here up front, and every code that reaches a
/// client through a status other than its layer's default is listed in <c>ErrorStatusMap</c>.
/// Sections below follow the sections of docs/error-codes.md.
/// </summary>
public static class ErrorCodes
{
    // 0. Shared by every endpoint.
    public const string ValidationFailed = "VALIDATION_FAILED";

    public const string Unauthorized = "UNAUTHORIZED";

    public const string Forbidden = "FORBIDDEN";

    public const string NotFound = "NOT_FOUND";

    public const string Conflict = "CONFLICT";

    public const string InternalError = "INTERNAL_ERROR";

    public const string RateLimitExceeded = "RATE_LIMIT_EXCEEDED";

    // Shared by the nine Admin-configured lookup tables.
    public const string LookupNotFound = "LOOKUP_NOT_FOUND";

    public const string LookupNameDuplicate = "LOOKUP_NAME_DUPLICATE";

    public const string LookupInUse = "LOOKUP_IN_USE";

    public const string LookupInactive = "LOOKUP_INACTIVE";

    // 1. Auth.
    public const string AuthInvalidCredentials = "AUTH_INVALID_CREDENTIALS";

    public const string AuthAccountInactive = "AUTH_ACCOUNT_INACTIVE";

    public const string AuthPasswordChangeRequired = "AUTH_PASSWORD_CHANGE_REQUIRED";

    public const string AuthTokenInvalid = "AUTH_TOKEN_INVALID";

    public const string AuthTokenExpired = "AUTH_TOKEN_EXPIRED";

    public const string AuthRefreshTokenNotFound = "AUTH_REFRESH_TOKEN_NOT_FOUND";

    public const string AuthRefreshTokenRevoked = "AUTH_REFRESH_TOKEN_REVOKED";

    public const string AuthRefreshTokenExpired = "AUTH_REFRESH_TOKEN_EXPIRED";

    public const string AuthCurrentPasswordInvalid = "AUTH_CURRENT_PASSWORD_INVALID";

    public const string AuthPasswordTooWeak = "AUTH_PASSWORD_TOO_WEAK";

    public const string AuthResetTokenInvalid = "AUTH_RESET_TOKEN_INVALID";

    public const string AuthResetTokenExpired = "AUTH_RESET_TOKEN_EXPIRED";

    public const string AuthResetTokenUsed = "AUTH_RESET_TOKEN_USED";

    public const string AuthGoogleTokenInvalid = "AUTH_GOOGLE_TOKEN_INVALID";

    // Field-level codes raised by FluentValidation; they always travel inside a 400 response's
    // "errors" map, so they never appear in ErrorStatusMap.
    public const string AuthEmailRequired = "AUTH_EMAIL_REQUIRED";

    public const string AuthEmailInvalidFormat = "AUTH_EMAIL_INVALID_FORMAT";

    public const string AuthPasswordRequired = "AUTH_PASSWORD_REQUIRED";

    public const string AuthRefreshTokenRequired = "AUTH_REFRESH_TOKEN_REQUIRED";

    public const string AuthGoogleTokenRequired = "AUTH_GOOGLE_TOKEN_REQUIRED";

    // 2. User & Role (Admin).
    public const string UserNotFound = "USER_NOT_FOUND";

    public const string UserEmailAlreadyExists = "USER_EMAIL_ALREADY_EXISTS";

    public const string UserAlreadyInactive = "USER_ALREADY_INACTIVE";

    public const string UserCannotModifySelf = "USER_CANNOT_MODIFY_SELF";

    public const string UserLastAdmin = "USER_LAST_ADMIN";

    public const string RoleNotFound = "ROLE_NOT_FOUND";

    public const string UserAlreadyActive = "USER_ALREADY_ACTIVE";

    public const string UserStillDirecting = "USER_STILL_DIRECTING";

    public const string MemberRegistrationNotFound = "MEMBER_REGISTRATION_NOT_FOUND";

    // 3. MemberProfile.
    public const string MemberNotFound = "MEMBER_NOT_FOUND";

    public const string MemberProfileAlreadyExists = "MEMBER_PROFILE_ALREADY_EXISTS";

    public const string MemberNotActive = "MEMBER_NOT_ACTIVE";

    public const string MemberJoinedDateInFuture = "MEMBER_JOINED_DATE_IN_FUTURE";

    // 4. Skill & MemberSkill.
    public const string SkillNotFound = "SKILL_NOT_FOUND";

    public const string SkillNameDuplicate = "SKILL_NAME_DUPLICATE";

    public const string SkillInactive = "SKILL_INACTIVE";

    public const string SkillInUse = "SKILL_IN_USE";

    public const string SkillCategoryNotFound = "SKILL_CATEGORY_NOT_FOUND";

    public const string MemberSkillNotFound = "MEMBER_SKILL_NOT_FOUND";

    public const string MemberSkillAlreadyDeclared = "MEMBER_SKILL_ALREADY_DECLARED";

    public const string MemberSkillAlreadyReviewed = "MEMBER_SKILL_ALREADY_REVIEWED";

    public const string MemberSkillRejectReasonRequired = "MEMBER_SKILL_REJECT_REASON_REQUIRED";

    public const string MemberSkillRevokeReasonRequired = "MEMBER_SKILL_REVOKE_REASON_REQUIRED";

    public const string MemberSkillNotApproved = "MEMBER_SKILL_NOT_APPROVED";

    public const string MemberSkillEvidenceRequired = "MEMBER_SKILL_EVIDENCE_REQUIRED";

    public const string MemberSkillEvidenceTypeNotAllowed = "MEMBER_SKILL_EVIDENCE_TYPE_NOT_ALLOWED";

    public const string MemberSkillEvidenceTooLarge = "MEMBER_SKILL_EVIDENCE_TOO_LARGE";

    public const string MemberSkillGenderRequired = "MEMBER_SKILL_GENDER_REQUIRED";

    public const string MemberSkillGenderMismatch = "MEMBER_SKILL_GENDER_MISMATCH";

    // 5. Liturgical calendar.
    public const string CalendarDayNotFound = "CALENDAR_DAY_NOT_FOUND";

    public const string LiturgicalNameTranslationNotFound = "LITURGICAL_NAME_TRANSLATION_NOT_FOUND";

    public const string LiturgicalNameTranslationDuplicate = "LITURGICAL_NAME_TRANSLATION_DUPLICATE";

    public const string LiturgicalEventNotFound = "LITURGICAL_EVENT_NOT_FOUND";

    public const string LiturgicalEventSlotTaken = "LITURGICAL_EVENT_SLOT_TAKEN";

    public const string LiturgicalEventAlreadyPublished = "LITURGICAL_EVENT_ALREADY_PUBLISHED";

    public const string LiturgicalEventNotPublished = "LITURGICAL_EVENT_NOT_PUBLISHED";

    public const string LiturgicalEventCancelled = "LITURGICAL_EVENT_CANCELLED";

    public const string LiturgicalEventAlreadyPassed = "LITURGICAL_EVENT_ALREADY_PASSED";

    public const string LiturgicalEventTypeRequired = "LITURGICAL_EVENT_TYPE_REQUIRED";

    public const string LiturgicalEventDateOutsideLiturgicalSeason = "LITURGICAL_EVENT_DATE_OUTSIDE_LITURGICAL_SEASON";

    public const string LiturgicalEventSeasonRequired = "LITURGICAL_EVENT_SEASON_REQUIRED";

    public const string LiturgicalEventChoirRequired = "LITURGICAL_EVENT_CHOIR_REQUIRED";

    public const string LiturgicalEventGenerationRangeInvalid = "LITURGICAL_EVENT_GENERATION_RANGE_INVALID";

    public const string LiturgicalSeasonCalendarKeyInvalid = "LITURGICAL_SEASON_CALENDAR_KEY_INVALID";

    public const string LiturgicalSeasonCalendarKeyDuplicate = "LITURGICAL_SEASON_CALENDAR_KEY_DUPLICATE";

    public const string LiturgicalSeasonDateOverlap = "LITURGICAL_SEASON_DATE_OVERLAP";

    public const string LiturgicalSeasonDateInvalid = "LITURGICAL_SEASON_DATE_INVALID";

    // 6. Song library.
    public const string SongNotFound = "SONG_NOT_FOUND";

    public const string SongInactive = "SONG_INACTIVE";

    public const string SongTitleDuplicate = "SONG_TITLE_DUPLICATE";

    public const string SongInUse = "SONG_IN_USE";

    // Field-level: raised by UpdateSongClassificationRequestValidator, never in ErrorStatusMap.
    public const string SongClassificationDuplicate = "SONG_CLASSIFICATION_DUPLICATE";

    public const string SongClassificationTargetInvalid = "SONG_CLASSIFICATION_TARGET_INVALID";

    // Parent theme missing, switched off, the theme itself or one of its descendants.
    public const string SongThemeParentInvalid = "SONG_THEME_PARENT_INVALID";

    // Switching off a theme whose children are still active; the children go first.
    public const string SongThemeHasActiveChildren = "SONG_THEME_HAS_ACTIVE_CHILDREN";

    // Field-level, same as above.
    public const string SongSkillRequirementDuplicate = "SONG_SKILL_REQUIREMENT_DUPLICATE";

    public const string SongSkillRequirementCategoryInvalid = "SONG_SKILL_REQUIREMENT_CATEGORY_INVALID";

    public const string AvatarFileRequired = "AVATAR_FILE_REQUIRED";

    public const string AvatarFileTypeNotAllowed = "AVATAR_FILE_TYPE_NOT_ALLOWED";

    public const string AvatarFileTooLarge = "AVATAR_FILE_TOO_LARGE";

    public const string MaterialNotFound = "MATERIAL_NOT_FOUND";

    public const string MaterialFileRequired = "MATERIAL_FILE_REQUIRED";

    public const string MaterialFileTypeNotAllowed = "MATERIAL_FILE_TYPE_NOT_ALLOWED";

    public const string MaterialFileTooLarge = "MATERIAL_FILE_TOO_LARGE";

    // Lyrics need exactly one of a .docx file or text; text is only for Lyrics; a text material has no file to replace.
    public const string MaterialLyricsSourceInvalid = "MATERIAL_LYRICS_SOURCE_INVALID";

    public const string MaterialLearningStatusInvalid = "MATERIAL_LEARNING_STATUS_INVALID";

    // Not a MIDI material, or a MIDI uploaded before MIDI rendering existed: replace the file to render it.
    public const string MaterialPlaybackUnavailable = "MATERIAL_PLAYBACK_UNAVAILABLE";

    // Lyrics extraction reads sheet music only.
    public const string MaterialNotSheetMusic = "MATERIAL_NOT_SHEET_MUSIC";

    // Broken XML or ZIP, an entity reference (DTDs are ignored), or an MXL past the decompression limits.
    public const string MaterialScoreInvalid = "MATERIAL_SCORE_INVALID";

    // Well-formed but not playable: score-timewise, no part, or no pitched note.
    public const string MaterialScoreUnsupported = "MATERIAL_SCORE_UNSUPPORTED";

    // GET .../score on a material that is not an interactive score.
    public const string MaterialNotInteractiveScore = "MATERIAL_NOT_INTERACTIVE_SCORE";

    // An .mp3/.m4a/.wav whose length cannot be read: broken or not really that format.
    public const string MaterialAudioInvalid = "MATERIAL_AUDIO_INVALID";

    // Timed lyrics hang on a SampleAudio or InteractiveScore material only.
    public const string MaterialNotAudio = "MATERIAL_NOT_AUDIO";

    // The lyrics side of timed lyrics must be an active Lyrics material of the same song.
    public const string MaterialNotLyrics = "MATERIAL_NOT_LYRICS";

    public const string TimedLyricsNotFound = "TIMED_LYRICS_NOT_FOUND";

    // The last line ends after the audio does.
    public const string TimedLyricsExceedsDuration = "TIMED_LYRICS_EXCEEDS_DURATION";

    // Field-level: a line ends before it starts, overlaps the next one, or the orders are not strictly increasing.
    public const string TimedLyricsLinesInvalid = "TIMED_LYRICS_LINES_INVALID";

    // Unknown job, a job of another material, or one past its retention.
    public const string LyricsExtractionNotFound = "LYRICS_EXTRACTION_NOT_FOUND";

    // Stored on a job only, never returned as a response: the server restarted while the job was running.
    public const string LyricsExtractionInterrupted = "LYRICS_EXTRACTION_INTERRUPTED";

    public const string MidiInvalidFile = "MIDI_INVALID_FILE";

    // Format 2 or SMPTE time division.
    public const string MidiFormatUnsupported = "MIDI_FORMAT_UNSUPPORTED";

    // Nothing left once percussion is dropped.
    public const string MidiNoPlayableNotes = "MIDI_NO_PLAYABLE_NOTES";

    // Longer than the timeline limit or more notes than the renderer accepts.
    public const string MidiLimitExceeded = "MIDI_LIMIT_EXCEEDED";

    // 7. Song list & review.
    public const string SongListNotFound = "SONG_LIST_NOT_FOUND";

    public const string SongListNotEditable = "SONG_LIST_NOT_EDITABLE";

    public const string SongListNotLatestVersion = "SONG_LIST_NOT_LATEST_VERSION";

    public const string SongListEmpty = "SONG_LIST_EMPTY";

    public const string SongListAlreadySubmitted = "SONG_LIST_ALREADY_SUBMITTED";

    public const string SongListNotSubmitted = "SONG_LIST_NOT_SUBMITTED";

    public const string SongListAlreadyApproved = "SONG_LIST_ALREADY_APPROVED";

    public const string SongListEventHasApprovedVersion = "SONG_LIST_EVENT_HAS_APPROVED_VERSION";

    public const string SongListItemNotFound = "SONG_LIST_ITEM_NOT_FOUND";

    public const string SongListSlotDuplicate = "SONG_LIST_SLOT_DUPLICATE";

    public const string SlotNotFound = "SLOT_NOT_FOUND";

    public const string SongListCannotBeRevised = "SONG_LIST_CANNOT_BE_REVISED";

    public const string ReviewNotesRequired = "REVIEW_NOTES_REQUIRED";

    // 8. Event participation.
    public const string EventParticipationNotFound = "EVENT_PARTICIPATION_NOT_FOUND";

    public const string EventParticipationAlreadyRequested = "EVENT_PARTICIPATION_ALREADY_REQUESTED";

    public const string EventParticipationAlreadyResponded = "EVENT_PARTICIPATION_ALREADY_RESPONDED";

    public const string EventParticipationClosed = "EVENT_PARTICIPATION_CLOSED";

    public const string EventParticipationChangeClosed = "EVENT_PARTICIPATION_CHANGE_CLOSED";

    // Every member still to answer was reminded less than Participation.ReminderCooldownHours ago.
    public const string EventParticipationReminderTooSoon = "EVENT_PARTICIPATION_REMINDER_TOO_SOON";

    public const string EventParticipationNotInvited = "EVENT_PARTICIPATION_NOT_INVITED";

    // 9. Service roster.
    public const string RosterNotFound = "ROSTER_NOT_FOUND";

    public const string RosterAlreadyExists = "ROSTER_ALREADY_EXISTS";

    public const string RosterAlreadyFinalized = "ROSTER_ALREADY_FINALIZED";

    public const string RosterNotFinalized = "ROSTER_NOT_FINALIZED";

    public const string RosterSongListNotApproved = "ROSTER_SONG_LIST_NOT_APPROVED";

    public const string RosterNoPersonnelRequirement = "ROSTER_NO_PERSONNEL_REQUIREMENT";

    public const string RosterInsufficientMembers = "ROSTER_INSUFFICIENT_MEMBERS";

    public const string RosterAssignmentNotFound = "ROSTER_ASSIGNMENT_NOT_FOUND";

    public const string RosterAssignmentMemberSkillNotApproved = "ROSTER_ASSIGNMENT_MEMBER_SKILL_NOT_APPROVED";

    public const string RosterAssignmentMemberNotConfirmed = "ROSTER_ASSIGNMENT_MEMBER_NOT_CONFIRMED";

    public const string RosterAssignmentDuplicate = "ROSTER_ASSIGNMENT_DUPLICATE";

    // The member already serves another event starting within Roster.EventOverlapMinutes of this one.
    public const string RosterMemberTimeConflict = "ROSTER_MEMBER_TIME_CONFLICT";

    public const string PersonnelRequirementNotFound = "PERSONNEL_REQUIREMENT_NOT_FOUND";

    // Removing a requirement someone is still assigned to; remove or move the assignment first.
    public const string PersonnelRequirementInUse = "PERSONNEL_REQUIREMENT_IN_USE";

    public const string PersonnelRequiredCountInvalid = "PERSONNEL_REQUIRED_COUNT_INVALID";

    public const string PersonnelRequirementDuplicate = "PERSONNEL_REQUIREMENT_DUPLICATE";

    // An instrumentalist plays the whole service: instruments are required and assigned on the event, never per song.
    public const string PersonnelRequirementInstrumentWholeServiceOnly = "PERSONNEL_REQUIREMENT_INSTRUMENT_WHOLE_SERVICE_ONLY";
    public const string PersonnelRequirementVocalSongOnly = "PERSONNEL_REQUIREMENT_VOCAL_SONG_ONLY";
    public const string RosterAssignmentVocalSongOnly = "ROSTER_ASSIGNMENT_VOCAL_SONG_ONLY";

    public const string RosterAssignmentInstrumentWholeServiceOnly = "ROSTER_ASSIGNMENT_INSTRUMENT_WHOLE_SERVICE_ONLY";

    // 10. Rehearsal & attendance.
    public const string RehearsalNotFound = "REHEARSAL_NOT_FOUND";

    public const string RehearsalTimeInvalid = "REHEARSAL_TIME_INVALID";

    public const string RehearsalStartInPast = "REHEARSAL_START_IN_PAST";

    public const string RehearsalAfterEvent = "REHEARSAL_AFTER_EVENT";

    public const string RehearsalTimeConflict = "REHEARSAL_TIME_CONFLICT";

    public const string RehearsalChoirTimeConflict = "REHEARSAL_CHOIR_TIME_CONFLICT";

    public const string RehearsalAlreadyPassed = "REHEARSAL_ALREADY_PASSED";

    public const string RehearsalAttendanceNotFound = "REHEARSAL_ATTENDANCE_NOT_FOUND";

    public const string RehearsalAttendanceAlreadyRecorded = "REHEARSAL_ATTENDANCE_ALREADY_RECORDED";

    public const string RehearsalNotStarted = "REHEARSAL_NOT_STARTED";

    public const string RehearsalAttendanceLocked = "REHEARSAL_ATTENDANCE_LOCKED";

    public const string RehearsalAttendanceMemberDuplicate = "REHEARSAL_ATTENDANCE_MEMBER_DUPLICATE";

    public const string RehearsalSongDuplicate = "REHEARSAL_SONG_DUPLICATE";

    public const string RehearsalHasAttendance = "REHEARSAL_HAS_ATTENDANCE";

    public const string RehearsalJointEventLocked = "REHEARSAL_JOINT_EVENT_LOCKED";

    public const string RehearsalRecordingNotFound = "REHEARSAL_RECORDING_NOT_FOUND";

    public const string RehearsalRecordingRequired = "REHEARSAL_RECORDING_REQUIRED";

    public const string RehearsalRecordingTypeNotAllowed = "REHEARSAL_RECORDING_TYPE_NOT_ALLOWED";

    public const string RehearsalRecordingTooLarge = "REHEARSAL_RECORDING_TOO_LARGE";

    // 11. Practice assignment & submission.
    public const string PracticeAssignmentNotFound = "PRACTICE_ASSIGNMENT_NOT_FOUND";

    public const string PracticeAssignmentNoRecipients = "PRACTICE_ASSIGNMENT_NO_RECIPIENTS";

    public const string PracticeAssignmentHasSubmissions = "PRACTICE_ASSIGNMENT_HAS_SUBMISSIONS";

    public const string PracticeDueDateInPast = "PRACTICE_DUE_DATE_IN_PAST";
    public const string PracticeDueDateAfterEvent = "PRACTICE_DUE_DATE_AFTER_EVENT";

    public const string PracticeTargetRequired = "PRACTICE_TARGET_REQUIRED";

    public const string PracticeNotAssignedToMember = "PRACTICE_NOT_ASSIGNED_TO_MEMBER";

    public const string PracticeSubmissionNotFound = "PRACTICE_SUBMISSION_NOT_FOUND";

    public const string PracticeSubmissionPastDue = "PRACTICE_SUBMISSION_PAST_DUE";

    public const string PracticeSubmissionAlreadyReviewed = "PRACTICE_SUBMISSION_ALREADY_REVIEWED";

    public const string PracticeSubmissionAlreadyPassed = "PRACTICE_SUBMISSION_ALREADY_PASSED";

    // The member submitted a newer attempt; only the newest attempt of an assignment is reviewed.
    public const string PracticeSubmissionSuperseded = "PRACTICE_SUBMISSION_SUPERSEDED";

    // Extra feedback needs a first review: grade the submission through its feedback endpoint first.
    public const string PracticeSubmissionNotReviewed = "PRACTICE_SUBMISSION_NOT_REVIEWED";

    // Two submissions of the same assignment raced for the same attempt number; the client reloads and retries.
    public const string PracticeSubmissionConflict = "PRACTICE_SUBMISSION_CONFLICT";

    public const string PracticeAudioRequired = "PRACTICE_AUDIO_REQUIRED";

    public const string PracticeAudioTypeNotAllowed = "PRACTICE_AUDIO_TYPE_NOT_ALLOWED";

    public const string PracticeAudioTooLarge = "PRACTICE_AUDIO_TOO_LARGE";

    // The recording cannot be decoded, or has too little singing in it to score.
    public const string PracticeAudioUnreadable = "PRACTICE_AUDIO_UNREADABLE";

    // Automatic scoring compares against a MIDI material; the assignment has none attached.
    public const string PracticeReferenceMissing = "PRACTICE_REFERENCE_MISSING";
    public const string PracticePassageInvalid = "PRACTICE_PASSAGE_INVALID";
    public const string PracticeReferenceChanged = "PRACTICE_REFERENCE_CHANGED";
    public const string MaterialTrackVoicePartsInvalid = "MATERIAL_TRACK_VOICE_PARTS_INVALID";
    public const string MaterialFileRevisionConflict = "MATERIAL_FILE_REVISION_CONFLICT";

    // The director marked the assignment PracticeKind.Other: nothing the scorer can measure, the director listens.
    public const string PracticeScoringNotApplicable = "PRACTICE_SCORING_NOT_APPLICABLE";

    // 12. Notification.
    // A notification belonging to someone else is reported as NOTIFICATION_NOT_FOUND, so there is
    // deliberately no "not for you" code: a 403 would confirm the record exists.
    public const string NotificationNotFound = "NOTIFICATION_NOT_FOUND";

    public const string DirectorNoteTargetRequired = "DIRECTOR_NOTE_TARGET_REQUIRED";

    // A note the caller neither sent nor received is reported as not found, for the same reason as above.
    public const string DirectorNoteNotFound = "DIRECTOR_NOTE_NOT_FOUND";

    public const string DirectorNoteRecipientInvalid = "DIRECTOR_NOTE_RECIPIENT_INVALID";

    // 13. System settings & reports.
    public const string SettingNotFound = "SETTING_NOT_FOUND";

    public const string SettingValueTypeMismatch = "SETTING_VALUE_TYPE_MISMATCH";

    public const string SettingValueOutOfRange = "SETTING_VALUE_OUT_OF_RANGE";

    public const string ReportTypeNotSupported = "REPORT_TYPE_NOT_SUPPORTED";

    public const string ReportDateRangeInvalid = "REPORT_DATE_RANGE_INVALID";

    public const string ReportDateRangeTooLarge = "REPORT_DATE_RANGE_TOO_LARGE";

    public const string ReportNoData = "REPORT_NO_DATA";

    // 14. External services.
    public const string ExternalEmailFailed = "EXTERNAL_EMAIL_FAILED";

    public const string ExternalStorageFailed = "EXTERNAL_STORAGE_FAILED";
    public const string ExternalStorageFileTooLarge = "EXTERNAL_STORAGE_FILE_TOO_LARGE";

    public const string ExternalAiFailed = "EXTERNAL_AI_FAILED";

    public const string AiQuotaExceeded = "AI_QUOTA_EXCEEDED";

    public const string ExternalCalendarFailed = "EXTERNAL_CALENDAR_FAILED";

    // 15. Choir.
    public const string ChoirNotFound = "CHOIR_NOT_FOUND";

    public const string ChoirNameAlreadyExists = "CHOIR_NAME_ALREADY_EXISTS";

    public const string ChoirMemberInvalid = "CHOIR_MEMBER_INVALID";

    public const string ChoirInactive = "CHOIR_INACTIVE";

    public const string ChoirMembershipNotFound = "CHOIR_MEMBERSHIP_NOT_FOUND";

    public const string ChoirDirectorInvalid = "CHOIR_DIRECTOR_INVALID";

    public const string ChoirNotServingEvent = "CHOIR_NOT_SERVING_EVENT";

    public const string ChoirLeadInvalid = "CHOIR_LEAD_INVALID";

    public const string ChoirNotLead = "CHOIR_NOT_LEAD";

    public const string ChoirChangeReasonRequired = "CHOIR_CHANGE_REASON_REQUIRED";

    public const string MemberAlreadyInChoir = "MEMBER_ALREADY_IN_CHOIR";

    public const string ChoirJoinRequestNotFound = "CHOIR_JOIN_REQUEST_NOT_FOUND";

    public const string ChoirJoinRequestAlreadyPending = "CHOIR_JOIN_REQUEST_ALREADY_PENDING";

    public const string ChoirJoinRequestNotPending = "CHOIR_JOIN_REQUEST_NOT_PENDING";

    public const string ChoirJoinRequestAlreadyMember = "CHOIR_JOIN_REQUEST_ALREADY_MEMBER";

    public const string ChoirJoinRequestRejectReasonRequired = "CHOIR_JOIN_REQUEST_REJECT_REASON_REQUIRED";

    // 16. Mass schedule.
    public const string MassScheduleNotFound = "MASS_SCHEDULE_NOT_FOUND";

    public const string MassScheduleSlotTaken = "MASS_SCHEDULE_SLOT_TAKEN";

    // 17. Director nomination.
    public const string DirectorNominationNotFound = "DIRECTOR_NOMINATION_NOT_FOUND";

    public const string DirectorNominationAlreadyOpen = "DIRECTOR_NOMINATION_ALREADY_OPEN";

    public const string DirectorNominationInvalidStatus = "DIRECTOR_NOMINATION_INVALID_STATUS";

    public const string DirectorNominationNoteRequired = "DIRECTOR_NOMINATION_NOTE_REQUIRED";

    public const string DirectorTrainingNotFound = "DIRECTOR_TRAINING_NOT_FOUND";

    public const string DirectorTrainingInProgress = "DIRECTOR_TRAINING_IN_PROGRESS";

    public const string DirectorTrainingAlreadyRecorded = "DIRECTOR_TRAINING_ALREADY_RECORDED";

    public const string DirectorTrainingCertificateRequired = "DIRECTOR_TRAINING_CERTIFICATE_REQUIRED";

    public const string DirectorTrainingCertificateTypeNotAllowed = "DIRECTOR_TRAINING_CERTIFICATE_TYPE_NOT_ALLOWED";

    public const string DirectorTrainingCertificateTooLarge = "DIRECTOR_TRAINING_CERTIFICATE_TOO_LARGE";

    public const string DirectorTrainingCertificateMissing = "DIRECTOR_TRAINING_CERTIFICATE_MISSING";
}
