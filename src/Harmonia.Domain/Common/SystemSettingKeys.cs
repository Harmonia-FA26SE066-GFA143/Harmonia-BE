using Harmonia.Domain.Enums;

namespace Harmonia.Domain.Common;

/// <summary>
/// Every setting the system reads (UC-33 / FE-51). The Admin edits values, never the set of keys: a key no
/// code reads would change nothing. DataSeeder adds the rows missing from the database at startup.
/// </summary>
public static class SystemSettingKeys
{
    public const string ParishName = "Parish.Name";

    public const string ChoirName = "Choir.Name";

    public const string ContactEmail = "Contact.Email";

    public const string SystemAnnouncement = "System.Announcement";

    public const string RosterRecentServiceDays = "Roster.RecentServiceDays";

    public const string RosterAiSuggestionEnabled = "Roster.AiSuggestionEnabled";

    public const string RosterEventOverlapMinutes = "Roster.EventOverlapMinutes";

    public const string RosterDifferentLocationExtraMinutes = "Roster.DifferentLocationExtraMinutes";

    public const string ParticipationChangeCutoffHours = "Participation.ChangeCutoffHours";

    public const string ParticipationReminderCooldownHours = "Participation.ReminderCooldownHours";

    public const string ParticipationAutoReminderDaysBefore = "Participation.AutoReminderDaysBefore";

    public const string PracticeAllowLateSubmission = "Practice.AllowLateSubmission";

    public const string RehearsalAttendanceOpensMinutesBefore = "Rehearsal.AttendanceOpensMinutesBefore";

    public const string RehearsalAttendanceLockDaysAfter = "Rehearsal.AttendanceLockDaysAfter";

    public const string RehearsalAttendanceStartCheckEnabled = "Rehearsal.AttendanceStartCheckEnabled";

    public const string SongListLeadDays = "SongList.LeadDays";

    public const string NominationMinTenureMonths = "Nomination.MinTenureMonths";

    public const string NominationMinAttendancePercent = "Nomination.MinAttendancePercent";

    public const string NominationMinServedEvents = "Nomination.MinServedEvents";

    public const string NominationRequireConductingSkill = "Nomination.RequireConductingSkill";

    private const string GeneralGroup = "Thông tin chung";

    private const string NominationGroup = "Đề cử ca trưởng";

    // In the order the settings page shows them; the index is SystemSettingDto.Order.
    public static readonly IReadOnlyList<SystemSettingDefinition> All =
    [
        new(ParishName, SettingDataType.String, string.Empty, "Tên giáo xứ", GeneralGroup,
            "Tên giáo xứ, hiển thị trên ứng dụng.", IsPublic: true, IsAnonymous: true),
        new(ChoirName, SettingDataType.String, string.Empty, "Tên ca đoàn", GeneralGroup,
            "Tên ca đoàn, hiển thị trên ứng dụng.", IsPublic: true, IsAnonymous: true),
        new(ContactEmail, SettingDataType.String, string.Empty, "Email liên hệ", GeneralGroup,
            "Email liên hệ hiển thị ở trang chủ và trang đăng nhập.", IsPublic: true, IsAnonymous: true),
        new(SystemAnnouncement, SettingDataType.String, string.Empty, "Thông báo hệ thống", GeneralGroup,
            "Thông báo hiển thị cho mọi người dùng; để trống thì không hiển thị.", IsPublic: true),
        new(RosterRecentServiceDays, SettingDataType.Int, "60", "Số ngày tính là phục vụ gần đây", "Phân công",
            "Số ngày gần nhất được tính là đã phục vụ gần đây khi đề xuất phân công.", MinValue: 1, MaxValue: 365),
        new(RosterAiSuggestionEnabled, SettingDataType.Bool, "true", "Đề xuất phân công bằng AI", "Phân công",
            "Có dùng AI để đề xuất phân công không; tắt thì chỉ dùng quy tắc có sẵn."),
        new(RosterEventOverlapMinutes, SettingDataType.Int, "120", "Khoảng cách tối thiểu giữa hai lễ (phút)", "Phân công",
            "Không phân công một ca viên vào hai lễ cùng ngày bắt đầu cách nhau ít hơn số phút này; 0 thì chỉ chặn hai lễ cùng giờ.",
            MinValue: 0, MaxValue: 720),
        new(RosterDifferentLocationExtraMinutes, SettingDataType.Int, "0", "Thời gian di chuyển giữa hai nơi cử hành (phút)",
            "Phân công", "Cộng thêm vào khoảng cách tối thiểu giữa hai lễ khi hai lễ ở hai nơi khác nhau; 0 thì không cộng.",
            MinValue: 0, MaxValue: 240),
        new(ParticipationChangeCutoffHours, SettingDataType.Int, "24", "Hạn đổi câu trả lời tham gia (giờ trước lễ)",
            "Phân công", "Ca viên đã trả lời lời mời được đổi ý đến trước giờ lễ số giờ này; 0 thì đổi được đến giờ lễ.",
            MinValue: 0, MaxValue: 168),
        new(ParticipationReminderCooldownHours, SettingDataType.Int, "12", "Khoảng cách giữa hai lần nhắc xác nhận (giờ)",
            "Phân công", "Một ca viên chưa trả lời lời mời không bị nhắc lại trong số giờ này, dù nhắc tay hay nhắc tự động.",
            MinValue: 1, MaxValue: 168),
        new(ParticipationAutoReminderDaysBefore, SettingDataType.Int, "3", "Tự nhắc xác nhận trước lễ (ngày)", "Phân công",
            "Mỗi ngày một lần, từ 7 giờ sáng khi có người đầu tiên dùng hệ thống, nhắc ca viên chưa trả lời lời mời của các lễ trong số ngày tới này; 0 thì tắt nhắc tự động.",
            MinValue: 0, MaxValue: 14),
        new(PracticeAllowLateSubmission, SettingDataType.Bool, "false", "Cho nộp bản thu trễ hạn", "Luyện tập",
            "Cho phép ca viên nộp bản thu sau hạn của bài tập."),
        new(RehearsalAttendanceOpensMinutesBefore, SettingDataType.Int, "0", "Mở điểm danh trước giờ tập (phút)",
            "Buổi tập", "Số phút trước giờ bắt đầu buổi tập được phép điểm danh.", IsPublic: true, MinValue: 0, MaxValue: 120),
        new(RehearsalAttendanceLockDaysAfter, SettingDataType.Int, "0", "Khóa điểm danh sau ngày tập (ngày)", "Buổi tập",
            "Số ngày sau ngày tập còn được điểm danh hoặc sửa điểm danh; 0 thì khóa ngay khi qua ngày tập.",
            IsPublic: true, MinValue: 0, MaxValue: 30),
        new(RehearsalAttendanceStartCheckEnabled, SettingDataType.Bool, "true", "Giới hạn thời gian điểm danh", "Buổi tập",
            "Bật thì chỉ điểm danh được từ giờ của buổi tập đến khi bị khóa; tắt thì điểm danh được bất cứ lúc nào (dùng khi demo).",
            IsPublic: true),
        new(SongListLeadDays, SettingDataType.Int, "7", "Hạn nộp danh sách bài hát (số ngày trước lễ)", "Danh sách bài hát",
            "Ca trưởng nên gửi danh sách bài hát trước ngày cử hành ít nhất số ngày này; chỉ để nhắc, không chặn gửi trễ.",
            MinValue: 0, MaxValue: 60),
        new(NominationMinTenureMonths, SettingDataType.Int, "24", "Thâm niên tối thiểu (tháng)", NominationGroup,
            "Số tháng tối thiểu từ khi ca viên gia nhập ca đoàn đầu tiên; chưa đủ thì đề cử hiện cảnh báo, không chặn.",
            MinValue: 0, MaxValue: 240),
        new(NominationMinAttendancePercent, SettingDataType.Int, "80", "Tỷ lệ đi tập tối thiểu (%)", NominationGroup,
            "Tỷ lệ buổi tập có mặt hoặc đi trễ trong 12 tháng gần nhất; chưa đủ thì đề cử hiện cảnh báo, không chặn.",
            MinValue: 0, MaxValue: 100),
        new(NominationMinServedEvents, SettingDataType.Int, "20", "Số lễ đã phục vụ tối thiểu", NominationGroup,
            "Số lễ ca viên đã được phân công phục vụ; chưa đủ thì đề cử hiện cảnh báo, không chặn.",
            MinValue: 0, MaxValue: 500),
        new(NominationRequireConductingSkill, SettingDataType.Bool, "true", "Cần kỹ năng hỗ trợ điều khiển",
            NominationGroup, "Bật thì đề cử hiện cảnh báo khi ca viên chưa có kỹ năng hỗ trợ điều khiển được duyệt."),
    ];

    public static SystemSettingDefinition? Find(string key) => All.FirstOrDefault(x => x.Key == key);
}
