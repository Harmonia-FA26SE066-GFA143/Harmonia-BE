# Harmonia – Error Code Catalogue (BE ↔ FE contract)

BE trả `code`, FE tra bảng này để hiển thị tiếng Việt.

## Hình dạng response lỗi

```json
{
  "code": "SONG_LIST_ALREADY_APPROVED",
  "message": "Song list has already been approved",
  "errors": { "title": ["SONG_LIST_TITLE_REQUIRED"] },
  "details": { "assignmentId": "guid" }
}
```

`code` — FE dùng để tra bảng. `message` tiếng Anh, cho lập trình viên đọc log và hiển
thị tạm khi FE chưa có bản dịch cho mã mới. `errors` chỉ có ở lỗi validation (400). `details` chỉ có ở lỗi cần chỉ ra
bản ghi gây lỗi — hiện là chốt phân công (`details.assignmentId`); lỗi khác không có trường này.

Mã khai thành hằng trong `Domain/Common/ErrorCodes.cs`, không gõ chuỗi trực tiếp.
Đặt ở Domain vì cả `DomainException` (Domain) lẫn Service/Validator (Application) đều
dùng, mà Domain không được tham chiếu Application.
Validation dùng `.WithErrorCode(ErrorCodes.X)` của FluentValidation.

## Cách lỗi đi từ BE tới response (phương án A — đã chốt 2026-09-21)

Error code là hợp đồng với FE — mọi response lỗi đều có `code`. Bên trong BE, lỗi đi
tới response theo đúng một trong năm đường:

| Lỗi phát hiện ở đâu | Cách truyền | Ai trả response |
|---|---|---|
| Request sai định dạng / thiếu trường | FluentValidation `.WithErrorCode(...)` | Pipeline validation → 400 + `errors` |
| Service kiểm tra, lỗi **lường trước được**: không tìm thấy, trùng, sai trạng thái giữa nhiều aggregate, cần query DB | `Result<T>.Failure(ErrorCodes.X)` | Controller map `code` → HTTP |
| Entity bị gọi vi phạm luật của chính nó | **ném** `DomainException` (có `Code`) | `GlobalExceptionHandlingMiddleware` bắt → HTTP theo bảng dưới |
| Hai request cùng qua một bước kiểm tra rồi cùng ghi (bấm hai lần), DB chặn bằng unique index / concurrency token | `DbUpdateConcurrencyException`, hoặc `DbUpdateException` do vi phạm unique | Middleware → 409 `CONFLICT`; FE tải lại dữ liệu rồi thử lại |
| Sự cố không lường trước (bug, DB sập) | exception tự nhiên | Middleware → 500 `INTERNAL_ERROR`, không lộ message gốc ở Production |

Quy tắc ngắn: **Service chủ động kiểm tra → `Result<T>`; luật trong entity → throw.**
Service **không** `try/catch` `DomainException` — để nó bay lên middleware.
Dịch vụ ngoài: Infrastructure bắt exception của thư viện, trả `Result.Failure(EXTERNAL_*)`.

`DomainException` không biết HTTP. Bảng tra `code` → status nằm ở
`API/Middlewares/ErrorStatusMap.cs`, chép từ cột HTTP của file này, dùng chung cho cả
middleware lẫn controller. Mã không có trong bảng lấy mặc định của nơi gọi: 409 cho
`DomainException`, 400 cho `Result.Failure`.
Danh sách exception nào ném mã nào: xem `domain-exceptions.md`.

`NotFoundException` (Application) chỉ dùng khi dữ liệu **lẽ ra phải có** mà mất (lỗi
hệ thống). Người dùng gửi id không tồn tại → `Result.Failure(XXX_NOT_FOUND)`.

**Toàn bộ mã trong file này đã được khai sẵn** trong `Domain/Common/ErrorCodes.cs` và
`API/Middlewares/ErrorStatusMap.cs` (chốt 2026-09-22) — làm tới chức năng nào thì cứ
`Result.Failure(ErrorCodes.X)`, không phải khai thêm gì. Ngược lại, thêm mã mới thì phải
cập nhật cả ba chỗ trong cùng PR: file này, `ErrorCodes.cs`, `ErrorStatusMap.cs`.
Thiếu dòng trong `ErrorStatusMap` là lỗi âm thầm: mã rơi về mặc định, một
`XXX_NOT_FOUND` sẽ trả 400 thay vì 404.

---

## 0. Dùng chung

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `VALIDATION_FAILED` | 400 | Dữ liệu không hợp lệ |
| `UNAUTHORIZED` | 401 | Bạn cần đăng nhập |
| `FORBIDDEN` | 403 | Bạn không có quyền thực hiện thao tác này |
| `NOT_FOUND` | 404 | Không tìm thấy dữ liệu |
| `CONFLICT` | 409 | Thao tác xung đột với trạng thái hiện tại |
| `INTERNAL_ERROR` | 500 | Lỗi hệ thống, vui lòng thử lại |
| `RATE_LIMIT_EXCEEDED` | 429 | Bạn gửi quá nhiều lần, vui lòng thử lại sau ít phút |

Bốn mã lookup dùng chung cho 9 bảng danh mục (`Role`, `SkillCategory`,
`LiturgicalSeason`, `MassType`, `CeremonyType`, `EventCategory`, `WorshipLocation`,
`SongTheme`, `LiturgicalSlot`):

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `LOOKUP_NOT_FOUND` | 404 | Không tìm thấy mục danh mục |
| `LOOKUP_NAME_DUPLICATE` | 409 | Tên này đã tồn tại |
| `LOOKUP_IN_USE` | 409 | Mục này đang được sử dụng, không thể vô hiệu hoá |
| `LOOKUP_INACTIVE` | 409 | Mục này đã bị vô hiệu hoá |

## 1. Auth & tài khoản

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `AUTH_INVALID_CREDENTIALS` | 401 | Sai tài khoản hoặc mật khẩu |
| `AUTH_ACCOUNT_INACTIVE` | 403 | Tài khoản đã bị vô hiệu hoá |
| `AUTH_PASSWORD_CHANGE_REQUIRED` | 403 | Bạn cần đổi mật khẩu trước khi tiếp tục |
| `AUTH_TOKEN_INVALID` | 401 | Phiên đăng nhập không hợp lệ |
| `AUTH_TOKEN_EXPIRED` | 401 | Phiên đăng nhập đã hết hạn |
| `AUTH_REFRESH_TOKEN_NOT_FOUND` | 401 | Phiên đăng nhập không tồn tại |
| `AUTH_REFRESH_TOKEN_REVOKED` | 401 | Phiên đăng nhập đã bị thu hồi |
| `AUTH_REFRESH_TOKEN_EXPIRED` | 401 | Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại |
| `AUTH_CURRENT_PASSWORD_INVALID` | 400 | Mật khẩu hiện tại không đúng |
| `AUTH_PASSWORD_TOO_WEAK` | 400 | Mật khẩu chưa đủ mạnh |
| `AUTH_RESET_TOKEN_INVALID` | 400 | Liên kết đặt lại mật khẩu không hợp lệ |
| `AUTH_RESET_TOKEN_EXPIRED` | 400 | Liên kết đặt lại mật khẩu đã hết hạn |
| `AUTH_RESET_TOKEN_USED` | 400 | Liên kết đặt lại mật khẩu đã được sử dụng |
| `AUTH_GOOGLE_TOKEN_INVALID` | 401 | Đăng nhập Google không hợp lệ, vui lòng thử lại |

**Không có mã cho "email không tồn tại".** `forgot-password` luôn trả 204 dù email có
thật hay không — theo `.claude/rules/03-security.md`, để không lộ email nào đã đăng ký.

Mã lỗi validate field của `LoginRequest`/`RefreshTokenRequest`/`LogoutRequest`
(`FluentValidation.WithErrorCode(...)`, đi kèm 400 + `errors`):

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `AUTH_EMAIL_REQUIRED` | 400 | Vui lòng nhập email |
| `AUTH_EMAIL_INVALID_FORMAT` | 400 | Email không đúng định dạng |
| `AUTH_PASSWORD_REQUIRED` | 400 | Vui lòng nhập mật khẩu |
| `AUTH_REFRESH_TOKEN_REQUIRED` | 400 | Thiếu refresh token |
| `AUTH_GOOGLE_TOKEN_REQUIRED` | 400 | Thiếu Google ID token |

## 2. User & Role (Admin)

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `USER_NOT_FOUND` | 404 | Không tìm thấy tài khoản |
| `USER_EMAIL_ALREADY_EXISTS` | 409 | Email này đã được sử dụng |
| `USER_ALREADY_INACTIVE` | 409 | Tài khoản đã ở trạng thái vô hiệu |
| `USER_ALREADY_ACTIVE` | 409 | Tài khoản đang hoạt động |
| `USER_CANNOT_MODIFY_SELF` | 409 | Không thể tự đổi quyền hoặc vô hiệu hoá chính mình |
| `USER_LAST_ADMIN` | 409 | Không thể xoá quyền của quản trị viên cuối cùng |
| `USER_STILL_DIRECTING` | 409 | Người này còn đang phụ trách ca đoàn hoặc là ca trưởng thay thế của sự kiện sắp tới, hãy giao cho người khác trước |
| `ROLE_NOT_FOUND` | 404 | Không tìm thấy vai trò |
| `MEMBER_REGISTRATION_NOT_FOUND` | 404 | Không tìm thấy đăng ký gia nhập |
| `AVATAR_FILE_REQUIRED` | 400 | Vui lòng chọn ảnh đại diện |
| `AVATAR_FILE_TYPE_NOT_ALLOWED` | 400 | Ảnh đại diện chỉ nhận JPG, PNG hoặc WEBP |
| `AVATAR_FILE_TOO_LARGE` | 413 | Ảnh đại diện tối đa 2 MB |

## 3. MemberProfile

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `MEMBER_NOT_FOUND` | 404 | Không tìm thấy ca viên |
| `MEMBER_PROFILE_ALREADY_EXISTS` | 409 | Tài khoản này đã có hồ sơ ca viên |
| `MEMBER_NOT_ACTIVE` | 409 | Ca viên không còn hoạt động |
| `MEMBER_JOINED_DATE_IN_FUTURE` | 400 | Ngày gia nhập không được ở tương lai |

## 4. Skill & MemberSkill

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `SKILL_NOT_FOUND` | 404 | Không tìm thấy kỹ năng |
| `SKILL_NAME_DUPLICATE` | 409 | Kỹ năng này đã tồn tại trong nhóm |
| `SKILL_INACTIVE` | 409 | Kỹ năng đã bị vô hiệu hoá |
| `SKILL_IN_USE` | 409 | Kỹ năng đang được bài hát sử dụng, không thể đổi nhóm |
| `SKILL_CATEGORY_NOT_FOUND` | 404 | Không tìm thấy nhóm kỹ năng |
| `MEMBER_SKILL_NOT_FOUND` | 404 | Không tìm thấy kỹ năng đã khai báo |
| `MEMBER_SKILL_ALREADY_DECLARED` | 409 | Bạn đã khai báo kỹ năng này rồi |
| `MEMBER_SKILL_ALREADY_REVIEWED` | 409 | Kỹ năng này đã được duyệt hoặc từ chối |
| `MEMBER_SKILL_REJECT_REASON_REQUIRED` | 400 | Vui lòng nhập lý do từ chối |
| `MEMBER_SKILL_REVOKE_REASON_REQUIRED` | 400 | Vui lòng nhập lý do thu hồi |
| `MEMBER_SKILL_NOT_APPROVED` | 409 | Kỹ năng chưa được duyệt |
| `MEMBER_SKILL_EVIDENCE_REQUIRED` | 400 | Vui lòng chọn tệp minh chứng |
| `MEMBER_SKILL_EVIDENCE_TYPE_NOT_ALLOWED` | 400 | Minh chứng chỉ nhận ghi âm .mp3, .m4a, .wav hoặc clip .mp4, .mov |
| `MEMBER_SKILL_EVIDENCE_TOO_LARGE` | 413 | Ghi âm tối đa 20 MB, clip tối đa 100 MB |
| `MEMBER_SKILL_GENDER_REQUIRED` | 409 | Vui lòng cập nhật giới tính trong hồ sơ trước khi khai báo kỹ năng này |
| `MEMBER_SKILL_GENDER_MISMATCH` | 409 | Kỹ năng này không dành cho giới tính của bạn |

## 5. Lịch phụng vụ

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `CALENDAR_DAY_NOT_FOUND` | 404 | Không tìm thấy ngày phụng vụ |
| `LITURGICAL_NAME_TRANSLATION_NOT_FOUND` | 404 | Không tìm thấy bản dịch tên phụng vụ |
| `LITURGICAL_NAME_TRANSLATION_DUPLICATE` | 409 | Tên tiếng Anh này đã có bản dịch |
| `LITURGICAL_EVENT_NOT_FOUND` | 404 | Không tìm thấy sự kiện |
| `LITURGICAL_EVENT_SLOT_TAKEN` | 409 | Đã có sự kiện khác vào giờ này tại địa điểm này |
| `LITURGICAL_EVENT_ALREADY_PUBLISHED` | 409 | Sự kiện đã công bố, không thể sửa |
| `LITURGICAL_EVENT_NOT_PUBLISHED` | 409 | Sự kiện chưa được công bố |
| `LITURGICAL_EVENT_CANCELLED` | 409 | Sự kiện đã bị huỷ |
| `LITURGICAL_EVENT_ALREADY_PASSED` | 409 | Sự kiện đã diễn ra |
| `LITURGICAL_EVENT_TYPE_REQUIRED` | 400 | Phải chọn loại lễ hoặc loại nghi thức |
| `LITURGICAL_EVENT_DATE_OUTSIDE_LITURGICAL_SEASON` | 400 | Ngày sự kiện không thuộc mùa phụng vụ đã chọn (được phép sớm hơn ngày bắt đầu mùa 1 ngày cho lễ vọng) |
| `LITURGICAL_EVENT_SEASON_REQUIRED` | 400 | Phải chọn mùa phụng vụ trước khi công bố sự kiện |
| `LITURGICAL_EVENT_CHOIR_REQUIRED` | 400 | Sự kiện phải có ca đoàn phục vụ và ca đoàn phụ trách |
| `LITURGICAL_EVENT_GENERATION_RANGE_INVALID` | 400 | Khoảng ngày không hợp lệ: không bắt đầu trong quá khứ và dài tối đa 62 ngày |
| `LITURGICAL_SEASON_DATE_OVERLAP` | 409 | Khoảng thời gian trùng với mùa phụng vụ khác |
| `LITURGICAL_SEASON_DATE_INVALID` | 400 | Ngày kết thúc phải sau ngày bắt đầu |
| `LITURGICAL_SEASON_CALENDAR_KEY_INVALID` | 400 | Loại mùa không hợp lệ |
| `LITURGICAL_SEASON_CALENDAR_KEY_DUPLICATE` | 409 | Đã có mùa phụng vụ đang hoạt động cho loại mùa này |

## 6. Thư viện thánh ca

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `SONG_NOT_FOUND` | 404 | Không tìm thấy bài hát |
| `SONG_INACTIVE` | 409 | Bài hát đã bị vô hiệu hoá |
| `SONG_TITLE_DUPLICATE` | 409 | Bài hát cùng tên đã tồn tại |
| `SONG_IN_USE` | 409 | Bài hát đã được dùng trong danh sách bài hát, buổi tập hoặc bài luyện tập, không thể xoá |
| `SONG_CLASSIFICATION_DUPLICATE` | 400 | Bài hát đã được phân loại theo mục này |
| `SONG_CLASSIFICATION_TARGET_INVALID` | 400 | Đối tượng phân loại không hợp lệ |
| `SONG_THEME_PARENT_INVALID` | 400 | Chủ đề cha không hợp lệ |
| `SONG_THEME_HAS_ACTIVE_CHILDREN` | 409 | Chủ đề còn chủ đề con đang hoạt động, hãy tắt chủ đề con trước |
| `SONG_SKILL_REQUIREMENT_DUPLICATE` | 400 | Kỹ năng này đã được khai báo cho bài hát |
| `SONG_SKILL_REQUIREMENT_CATEGORY_INVALID` | 400 | Kỹ năng không thuộc đúng nhóm bè / nhạc cụ |
| `MATERIAL_NOT_FOUND` | 404 | Không tìm thấy tài liệu |
| `MATERIAL_FILE_REQUIRED` | 400 | Vui lòng chọn tệp |
| `MATERIAL_FILE_TYPE_NOT_ALLOWED` | 400 | Định dạng tệp không được hỗ trợ |
| `MATERIAL_FILE_TOO_LARGE` | 413 | Tệp vượt quá dung lượng cho phép |
| `MATERIAL_LYRICS_SOURCE_INVALID` | 400 | Lời bài hát cần đúng một trong hai: tệp Word hoặc nội dung gõ trực tiếp |
| `MATERIAL_LEARNING_STATUS_INVALID` | 400 | Trạng thái học tập không hợp lệ |
| `MATERIAL_PLAYBACK_UNAVAILABLE` | 409 | Tài liệu chưa có bản phát nhạc. Hãy tải lại tệp MIDI |
| `MATERIAL_NOT_SHEET_MUSIC` | 400 | Chỉ trích được lời từ bản nhạc |
| `MATERIAL_SCORE_INVALID` | 422 | Tệp MusicXML / MXL bị hỏng hoặc quá lớn khi giải nén |
| `MATERIAL_SCORE_UNSUPPORTED` | 422 | Bản nhạc không có nốt nào phát được hoặc định dạng chưa hỗ trợ |
| `MATERIAL_NOT_INTERACTIVE_SCORE` | 409 | Tài liệu này không phải bản nhạc tương tác |
| `MATERIAL_AUDIO_INVALID` | 422 | Không đọc được độ dài tệp âm thanh. Tệp bị hỏng hoặc không đúng định dạng |
| `MATERIAL_NOT_AUDIO` | 409 | Chỉ gắn lời có mốc thời gian vào audio mẫu hoặc bản nhạc tương tác |
| `MATERIAL_NOT_LYRICS` | 400 | Tài liệu lời không tồn tại, không phải lời bài hát hoặc thuộc bài hát khác |
| `TIMED_LYRICS_NOT_FOUND` | 404 | Audio này chưa có lời theo mốc thời gian |
| `TIMED_LYRICS_EXCEEDS_DURATION` | 400 | Mốc thời gian vượt quá độ dài của audio |
| `TIMED_LYRICS_LINES_INVALID` | 400 | Các dòng lời phải theo thứ tự, kết thúc sau khi bắt đầu và không chồng nhau |
| `LYRICS_EXTRACTION_NOT_FOUND` | 404 | Không tìm thấy lượt trích lời hoặc kết quả đã hết hạn |
| `LYRICS_EXTRACTION_INTERRUPTED` | — | Máy chủ khởi động lại khi đang trích lời, vui lòng thử lại (chỉ có trong `errorCode` của lượt trích lời) |
| `MIDI_INVALID_FILE` | 422 | Tệp MIDI không hợp lệ |
| `MIDI_FORMAT_UNSUPPORTED` | 422 | Định dạng MIDI chưa được hỗ trợ |
| `MIDI_NO_PLAYABLE_NOTES` | 422 | Tệp MIDI không có nốt nào để phát |
| `MIDI_LIMIT_EXCEEDED` | 422 | Tệp MIDI quá dài hoặc quá nhiều nốt |

## 7. Danh sách bài hát & duyệt

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `SONG_LIST_NOT_FOUND` | 404 | Không tìm thấy danh sách bài hát |
| `SONG_LIST_NOT_EDITABLE` | 409 | Danh sách đã gửi duyệt, không thể sửa |
| `SONG_LIST_NOT_LATEST_VERSION` | 409 | Chỉ được thao tác trên phiên bản mới nhất |
| `SONG_LIST_EMPTY` | 400 | Danh sách phải có ít nhất một bài hát |
| `SONG_LIST_ALREADY_SUBMITTED` | 409 | Danh sách đã được gửi duyệt |
| `SONG_LIST_NOT_SUBMITTED` | 409 | Danh sách chưa được gửi duyệt |
| `SONG_LIST_ALREADY_APPROVED` | 409 | Danh sách đã được phê duyệt |
| `SONG_LIST_EVENT_HAS_APPROVED_VERSION` | 409 | Sự kiện này đã có danh sách được duyệt |
| `SONG_LIST_ITEM_NOT_FOUND` | 404 | Không tìm thấy bài hát trong danh sách |
| `SONG_LIST_SLOT_DUPLICATE` | 409 | Bài hát này đã có trong vị trí phụng vụ này |
| `SLOT_NOT_FOUND` | 404 | Không tìm thấy vị trí phụng vụ |
| `SONG_LIST_CANNOT_BE_REVISED` | 409 | Chỉ tạo phiên bản mới khi danh sách bị từ chối hoặc cần sửa |
| `REVIEW_NOTES_REQUIRED` | 400 | Vui lòng nhập ghi chú khi từ chối hoặc yêu cầu sửa |

Duyệt một phiên bản đã được quyết định → `SONG_LIST_NOT_SUBMITTED` (mỗi phiên bản chỉ có
một quyết định; đã quyết thì `Status` không còn `Submitted`).

## 8. Xác nhận tham gia

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `EVENT_PARTICIPATION_NOT_FOUND` | 404 | Không tìm thấy yêu cầu tham gia |
| `EVENT_PARTICIPATION_ALREADY_REQUESTED` | 409 | Đã gửi yêu cầu cho ca viên này |
| `EVENT_PARTICIPATION_ALREADY_RESPONDED` | 409 | Bạn đã phản hồi yêu cầu này |
| `EVENT_PARTICIPATION_CLOSED` | 409 | Sự kiện đã diễn ra, không thể phản hồi |
| `EVENT_PARTICIPATION_CHANGE_CLOSED` | 409 | Đã quá hạn đổi câu trả lời, vui lòng liên hệ ca trưởng |
| `EVENT_PARTICIPATION_REMINDER_TOO_SOON` | 409 | Vừa nhắc mọi người chưa trả lời, vui lòng thử lại sau |
| `EVENT_PARTICIPATION_NOT_INVITED` | 409 | Bạn chưa được mời tham gia sự kiện này |

## 9. Phân công phục vụ

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `ROSTER_NOT_FOUND` | 404 | Không tìm thấy bảng phân công |
| `ROSTER_ALREADY_EXISTS` | 409 | Sự kiện này đã có bảng phân công |
| `ROSTER_ALREADY_FINALIZED` | 409 | Bảng phân công đã chốt |
| `ROSTER_NOT_FINALIZED` | 409 | Bảng phân công chưa chốt, chưa thể gửi thông báo |
| `ROSTER_SONG_LIST_NOT_APPROVED` | 409 | Phải duyệt danh sách bài hát trước khi chốt phân công |
| `ROSTER_NO_PERSONNEL_REQUIREMENT` | 409 | Chưa khai báo nhân sự cần cho các bài hát |
| `ROSTER_INSUFFICIENT_MEMBERS` | 409 | Không đủ người cho một số bè hoặc nhạc cụ |
| `ROSTER_ASSIGNMENT_NOT_FOUND` | 404 | Không tìm thấy dòng phân công |
| `ROSTER_ASSIGNMENT_MEMBER_SKILL_NOT_APPROVED` | 409 | Ca viên được gợi ý không còn kỹ năng đã duyệt (chỉ trả khi chốt phân công) |
| `ROSTER_ASSIGNMENT_MEMBER_NOT_CONFIRMED` | 409 | Ca viên chưa xác nhận tham gia (chưa phản hồi hoặc đã từ chối) |
| `ROSTER_ASSIGNMENT_DUPLICATE` | 409 | Ca viên đã được phân công vị trí này hoặc đã giữ bè khác trong cùng bài |
| `ROSTER_MEMBER_TIME_CONFLICT` | 409 | Ca viên đã được phân công ở một lễ khác gần giờ này |
| `PERSONNEL_REQUIREMENT_NOT_FOUND` | 404 | Không tìm thấy yêu cầu nhân sự |
| `PERSONNEL_REQUIREMENT_IN_USE` | 409 | Yêu cầu nhân sự này đang có người được phân công, hãy gỡ phân công trước |
| `PERSONNEL_REQUIRED_COUNT_INVALID` | 400 | Số lượng người phải lớn hơn 0 |
| `PERSONNEL_REQUIREMENT_DUPLICATE` | 409 | Kỹ năng này đã được khai báo cho bài hát |
| `PERSONNEL_REQUIREMENT_INSTRUMENT_WHOLE_SERVICE_ONLY` | 400 | Nhạc cụ được khai cho cả buổi lễ, không khai theo từng bài |
| `PERSONNEL_REQUIREMENT_VOCAL_SONG_ONLY` | 400 | Hãy khai yêu cầu bè hát theo từng bài thay vì cả buổi lễ |
| `ROSTER_ASSIGNMENT_INSTRUMENT_WHOLE_SERVICE_ONLY` | 409 | Nhạc công được phân công cho cả buổi lễ, không phân công theo từng bài |
| `ROSTER_ASSIGNMENT_VOCAL_SONG_ONLY` | 409 | Hãy gỡ phân công bè hát cả buổi lễ và xếp bè theo từng bài |

## 10. Buổi tập & điểm danh

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `REHEARSAL_NOT_FOUND` | 404 | Không tìm thấy buổi tập |
| `REHEARSAL_TIME_INVALID` | 400 | Giờ kết thúc phải sau giờ bắt đầu |
| `REHEARSAL_START_IN_PAST` | 400 | Không đặt được giờ bắt đầu buổi tập trong quá khứ |
| `REHEARSAL_AFTER_EVENT` | 409 | Buổi tập phải kết thúc trước giờ lễ (khi tạo / sửa buổi tập, hoặc khi dời lễ sớm hơn buổi tập của nó) |
| `REHEARSAL_TIME_CONFLICT` | 409 | Địa điểm đã có buổi tập khác vào giờ này |
| `REHEARSAL_CHOIR_TIME_CONFLICT` | 409 | Ca đoàn đã có buổi tập khác vào giờ này |
| `REHEARSAL_ALREADY_PASSED` | 409 | Buổi tập đã diễn ra |
| `REHEARSAL_ATTENDANCE_NOT_FOUND` | 404 | Không tìm thấy bản ghi điểm danh |
| `REHEARSAL_ATTENDANCE_ALREADY_RECORDED` | 409 | Ca viên này đã được điểm danh |
| `REHEARSAL_NOT_STARTED` | 409 | Buổi tập chưa bắt đầu, chưa thể điểm danh |
| `REHEARSAL_ATTENDANCE_LOCKED` | 409 | Đã quá hạn điểm danh buổi tập này |
| `REHEARSAL_ATTENDANCE_MEMBER_DUPLICATE` | 400 | Một ca viên xuất hiện nhiều lần trong danh sách điểm danh |
| `REHEARSAL_SONG_DUPLICATE` | 400 | Một bài hát xuất hiện nhiều lần trong danh sách bài của buổi tập |
| `REHEARSAL_HAS_ATTENDANCE` | 409 | Buổi tập đã có điểm danh, không thể xoá |
| `REHEARSAL_JOINT_EVENT_LOCKED` | 409 | Buổi tập chung không thể chuyển sang sự kiện khác |
| `REHEARSAL_RECORDING_NOT_FOUND` | 404 | Không tìm thấy bản thu buổi tập |
| `REHEARSAL_RECORDING_REQUIRED` | 400 | Vui lòng chọn tệp ghi âm |
| `REHEARSAL_RECORDING_TYPE_NOT_ALLOWED` | 400 | Định dạng ghi âm không được hỗ trợ (chỉ nhận .webm, .ogg, .m4a, .mp3, .wav) |
| `REHEARSAL_RECORDING_TOO_LARGE` | 413 | Tệp ghi âm vượt quá 20 MB |

## 11. Bài tập & bản thu

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `PRACTICE_ASSIGNMENT_NOT_FOUND` | 404 | Không tìm thấy bài tập |
| `PRACTICE_ASSIGNMENT_NO_RECIPIENTS` | 422 | Không có ca viên nào nhận bài tập này |
| `PRACTICE_ASSIGNMENT_HAS_SUBMISSIONS` | 409 | Bài tập đã có bài nộp, không thể huỷ |
| `PRACTICE_DUE_DATE_IN_PAST` | 400 | Hạn nộp không được ở quá khứ |
| `PRACTICE_DUE_DATE_AFTER_EVENT` | 400 | Hạn nộp phải trước giờ bắt đầu sự kiện của bài tập |
| `PRACTICE_TARGET_REQUIRED` | 400 | Vui lòng chọn ca viên hoặc nhóm kỹ năng nhận bài tập |
| `PRACTICE_NOT_ASSIGNED_TO_MEMBER` | 409 | Bài tập này không dành cho bạn |
| `PRACTICE_SUBMISSION_NOT_FOUND` | 404 | Không tìm thấy bản thu |
| `PRACTICE_SUBMISSION_PAST_DUE` | 409 | Đã quá hạn nộp |
| `PRACTICE_SUBMISSION_ALREADY_REVIEWED` | 409 | Bản thu này đã được nhận xét |
| `PRACTICE_SUBMISSION_ALREADY_PASSED` | 409 | Bài tập này đã đạt, không cần nộp lại |
| `PRACTICE_SUBMISSION_SUPERSEDED` | 409 | Ca viên đã nộp bản thu mới hơn, vui lòng chấm bản mới nhất |
| `PRACTICE_SUBMISSION_NOT_REVIEWED` | 409 | Bản thu chưa được chấm, vui lòng chấm trước khi nhận xét thêm |
| `PRACTICE_SUBMISSION_CONFLICT` | 409 | Bản thu vừa được nộp từ thao tác khác, vui lòng tải lại |
| `PRACTICE_AUDIO_REQUIRED` | 400 | Vui lòng chọn tệp ghi âm |
| `PRACTICE_AUDIO_TYPE_NOT_ALLOWED` | 400 | Định dạng ghi âm không được hỗ trợ |
| `PRACTICE_AUDIO_TOO_LARGE` | 413 | Tệp ghi âm vượt quá dung lượng cho phép |
| `PRACTICE_AUDIO_UNREADABLE` | 422 | Không đọc được bản thu hoặc bản thu quá ít tiếng hát để chấm |
| `PRACTICE_REFERENCE_MISSING` | 422 | Bài tập chưa có bản mẫu khả dụng để chấm |
| `PRACTICE_PASSAGE_INVALID` | 400 | Đoạn tập hoặc bản nhạc MusicXML được chọn không hợp lệ |
| `PRACTICE_REFERENCE_CHANGED` | 409 | Bản nhạc tham chiếu của đoạn tập đã đổi phiên bản hoặc không còn khả dụng |
| `MATERIAL_TRACK_VOICE_PARTS_INVALID` | 400 | Bè hát hoặc định danh nhóm bè trong bản nhạc không hợp lệ |
| `MATERIAL_FILE_REVISION_CONFLICT` | 409 | Tệp đã đổi phiên bản, hãy tải lại trước khi sửa ánh xạ bè |
| `PRACTICE_SCORING_NOT_APPLICABLE` | 422 | Bài tập loại "Khác" không chấm tự động, ca trưởng sẽ nghe và nhận xét |

## 12. Thông báo

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `NOTIFICATION_NOT_FOUND` | 404 | Không tìm thấy thông báo |
| `DIRECTOR_NOTE_TARGET_REQUIRED` | 400 | Phải chọn ngày hoặc sự kiện để gửi ghi chú |
| `DIRECTOR_NOTE_NOT_FOUND` | 404 | Không tìm thấy ghi chú |
| `DIRECTOR_NOTE_RECIPIENT_INVALID` | 400 | Người nhận không hợp lệ — ghi chú chỉ gửi ca trưởng đang hoạt động, chat chỉ giữa cha xứ và ca trưởng |

**Không có mã "thông báo không dành cho bạn".** Thông báo của người khác trả
`NOTIFICATION_NOT_FOUND` (404), vì 403 sẽ xác nhận bản ghi đó có thật. Truy vấn luôn
lọc theo cặp `(NotificationId, UserId)` nên "không tồn tại" và "của người khác" là một.

## 13. Hệ thống & báo cáo

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `SETTING_NOT_FOUND` | 404 | Không tìm thấy cấu hình |
| `SETTING_VALUE_TYPE_MISMATCH` | 400 | Giá trị không đúng kiểu dữ liệu đã khai báo |
| `SETTING_VALUE_OUT_OF_RANGE` | 400 | Giá trị nằm ngoài khoảng cho phép |
| `REPORT_TYPE_NOT_SUPPORTED` | 400 | Loại báo cáo không được hỗ trợ |
| `REPORT_DATE_RANGE_INVALID` | 400 | Khoảng thời gian không hợp lệ |
| `REPORT_DATE_RANGE_TOO_LARGE` | 400 | Khoảng thời gian quá dài |
| `REPORT_NO_DATA` | 404 | Không có dữ liệu trong khoảng thời gian này |

## 14. Dịch vụ ngoài

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `EXTERNAL_EMAIL_FAILED` | 502 | Không gửi được email, vui lòng thử lại |
| `EXTERNAL_STORAGE_FAILED` | 502 | Không tải được tệp lên, vui lòng thử lại |
| `EXTERNAL_STORAGE_FILE_TOO_LARGE` | 413 | Tệp vượt giới hạn dung lượng của kho lưu trữ |
| `EXTERNAL_AI_FAILED` | 502 | Dịch vụ AI không phản hồi, vui lòng thử lại |
| `AI_QUOTA_EXCEEDED` | 429 | Đã hết lượt dùng AI miễn phí, vui lòng thử lại sau |
| `EXTERNAL_CALENDAR_FAILED` | 502 | Không lấy được lịch phụng vụ, vui lòng thử lại |

## 15. Ca đoàn

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `CHOIR_NOT_FOUND` | 404 | Không tìm thấy ca đoàn |
| `CHOIR_NAME_ALREADY_EXISTS` | 409 | Tên ca đoàn đã tồn tại |
| `CHOIR_MEMBER_INVALID` | 400 | Ca viên không tồn tại hoặc không còn hoạt động |
| `CHOIR_INACTIVE` | 409 | Ca đoàn đã ngừng hoạt động, không thêm ca viên hoặc sự kiện mới được |
| `CHOIR_MEMBERSHIP_NOT_FOUND` | 404 | Ca viên không thuộc ca đoàn này |
| `CHOIR_DIRECTOR_INVALID` | 400 | Người được chọn không phải ca trưởng đang hoạt động |
| `CHOIR_NOT_SERVING_EVENT` | 409 | Ca đoàn này không phục vụ sự kiện đã chọn |
| `CHOIR_LEAD_INVALID` | 400 | Ca đoàn phụ trách phải là một trong các ca đoàn phục vụ sự kiện |
| `CHOIR_NOT_LEAD` | 403 | Chỉ ca trưởng của ca đoàn phụ trách mới được thực hiện thao tác này |
| `CHOIR_CHANGE_REASON_REQUIRED` | 400 | Vui lòng nhập lý do thay đổi ca trưởng / ca đoàn |
| `MEMBER_ALREADY_IN_CHOIR` | 409 | Ca viên đang ở một ca đoàn khác — mỗi ca viên chỉ thuộc một ca đoàn |
| `CHOIR_JOIN_REQUEST_NOT_FOUND` | 404 | Không tìm thấy yêu cầu / lời mời vào ca đoàn |
| `CHOIR_JOIN_REQUEST_ALREADY_PENDING` | 409 | Đã có yêu cầu hoặc lời mời đang chờ xử lý |
| `CHOIR_JOIN_REQUEST_NOT_PENDING` | 409 | Yêu cầu / lời mời này đã được xử lý |
| `CHOIR_JOIN_REQUEST_ALREADY_MEMBER` | 409 | Bạn đã ở trong ca đoàn này |
| `CHOIR_JOIN_REQUEST_REJECT_REASON_REQUIRED` | 400 | Vui lòng nhập lý do từ chối |

## 16. Giờ lễ cố định

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `MASS_SCHEDULE_NOT_FOUND` | 404 | Không tìm thấy giờ lễ cố định |
| `MASS_SCHEDULE_SLOT_TAKEN` | 409 | Đã có giờ lễ cố định khác vào thứ, giờ và nơi cử hành này |

## 17. Đề cử ca trưởng

| Mã | HTTP | Tiếng Việt |
|---|---|---|
| `DIRECTOR_NOMINATION_NOT_FOUND` | 404 | Không tìm thấy đề cử |
| `DIRECTOR_NOMINATION_ALREADY_OPEN` | 409 | Ca viên này đang có một đề cử chưa xử lý xong |
| `DIRECTOR_NOMINATION_INVALID_STATUS` | 409 | Không thực hiện được thao tác này ở trạng thái hiện tại của đề cử |
| `DIRECTOR_NOMINATION_NOTE_REQUIRED` | 400 | Vui lòng nhập lý do |
| `DIRECTOR_TRAINING_NOT_FOUND` | 404 | Không tìm thấy khoá học |
| `DIRECTOR_TRAINING_IN_PROGRESS` | 409 | Ca viên đang có một khoá học chưa có kết quả |
| `DIRECTOR_TRAINING_ALREADY_RECORDED` | 409 | Khoá học này đã có kết quả, không sửa hoặc xoá được |
| `DIRECTOR_TRAINING_CERTIFICATE_REQUIRED` | 400 | Vui lòng chọn file chứng chỉ |
| `DIRECTOR_TRAINING_CERTIFICATE_TYPE_NOT_ALLOWED` | 400 | Chứng chỉ chỉ nhận PDF, JPG hoặc PNG |
| `DIRECTOR_TRAINING_CERTIFICATE_TOO_LARGE` | 413 | Chứng chỉ tối đa 20 MB |
| `DIRECTOR_TRAINING_CERTIFICATE_MISSING` | 409 | Người học chưa nộp chứng chỉ, chưa ghi kết quả Đạt được |

---

## Quy ước chọn HTTP status

| Status | Khi nào |
|---|---|
| 400 | Dữ liệu đầu vào sai định dạng hoặc vi phạm ràng buộc đơn giản |
| 401 | Chưa đăng nhập, token sai hoặc hết hạn |
| 403 | Đã đăng nhập nhưng không đủ quyền |
| 404 | Không tìm thấy — **kể cả khi tài nguyên tồn tại nhưng không thuộc phạm vi của người gọi** |
| 409 | Trạng thái hiện tại không cho phép thao tác, hoặc vi phạm ràng buộc unique |
| 413 | Tệp vượt dung lượng |
| 502 | Dịch vụ ngoài lỗi (email, lưu trữ, AI) |
| 500 | Lỗi không lường trước |

Phân biệt 400 và 409: 400 là "dữ liệu bạn gửi sai", 409 là "dữ liệu đúng nhưng trạng
thái hệ thống không cho phép". Gửi tên bài hát rỗng là 400; gửi duyệt danh sách đã
duyệt rồi là 409.

Không bao giờ trả 403 cho trường hợp tài nguyên tồn tại nhưng người gọi không được
xem — trả 404, để không lộ sự tồn tại của bản ghi.

## Nguồn
- 2026-09-20: tạo từ `harmonia-domain-entity-list.md` (42 entity, 21 enum) và các ràng
  buộc unique / chuyển trạng thái trong đó.
- 2026-09-21: chốt phương án A (entity ném `DomainException`, middleware bắt). Thêm mục
  "Cách lỗi đi từ BE tới response"; dời `ErrorCodes.cs` sang `Domain/Common`; thêm
  `SONG_LIST_CANNOT_BE_REVISED`; bỏ `REVIEW_ALREADY_DECIDED` (trùng
  `SONG_LIST_NOT_SUBMITTED`). Đồng bộ với `domain-exceptions.md`.
- 2026-09-22: dựng tính năng Login/Refresh/Logout. Thêm 4 mã validate field
  (`AUTH_EMAIL_REQUIRED`, `AUTH_EMAIL_INVALID_FORMAT`, `AUTH_PASSWORD_REQUIRED`,
  `AUTH_REFRESH_TOKEN_REQUIRED`) — các mã Auth khác trong mục 1 đã có sẵn từ trước.
- 2026-09-22: khai sẵn toàn bộ catalogue vào `ErrorCodes.cs` và gộp hai bảng tra status
  (middleware + controller) thành `API/Middlewares/ErrorStatusMap.cs`.
- 2026-09-22: bỏ `NOTIFICATION_NOT_FOR_USER` (403). Mọi tình huống dùng tới nó đều là
  tình huống mà quy tắc "tài nguyên của người khác → 404" cấm trả 403. Đừng thêm lại.
- 2026-09-29: đăng nhập Google (`api/auth/google`). Thêm `AUTH_GOOGLE_TOKEN_INVALID` (401) và
  mã validate `AUTH_GOOGLE_TOKEN_REQUIRED`. Email Google chưa có tài khoản trả
  `AUTH_INVALID_CREDENTIALS` — không tự tạo tài khoản, không lộ email đã đăng ký.
- 2026-10-02: đồng bộ `ErrorCodes.cs` với D6 — bỏ `WEEK_NOT_FOUND`, `WEEK_ALREADY_EXISTS`,
  `WEEK_START_NOT_MONDAY`, `WEEK_ALREADY_PUBLISHED`, `WEEK_NOT_PUBLISHED`, `EVENT_DATE_OUTSIDE_WEEK`
  cùng 4 exception tương ứng; khai `LITURGICAL_EVENT_ALREADY_PUBLISHED`, `LITURGICAL_EVENT_NOT_PUBLISHED`,
  `EXTERNAL_CALENDAR_FAILED`. Thêm `SONG_SKILL_REQUIREMENT_CATEGORY_INVALID` (FE-29).
  `SONG_CLASSIFICATION_DUPLICATE`, `SONG_SKILL_REQUIREMENT_DUPLICATE` đổi 409 → 400: là mã validate field.
  
- 2026-10-11: thêm `SKILL_IN_USE` (đổi nhóm của kỹ năng đang được bài hát dùng). `LOOKUP_IN_USE` và
  `LOOKUP_INACTIVE` bắt đầu được dùng cho danh mục kỹ năng (UC-32 / FE-49).
- 2026-10-11: thêm `LITURGICAL_EVENT_DATE_OUTSIDE_LITURGICAL_SEASON`. Tạo / sửa sự kiện bắt đầu trả `LOOKUP_NOT_FOUND`,
  `LOOKUP_INACTIVE` khi Id danh mục (mùa, loại lễ, nghi thức, loại sự kiện, nơi cử hành) sai hoặc đã tắt.
- 2026-10-11: thêm `SETTING_VALUE_OUT_OF_RANGE` (UC-33 / FE-51).
- 2026-10-13: đổi tiền tố `PARTICIPATION_*` thành `EVENT_PARTICIPATION_*` cho 5 mã (`_NOT_FOUND`, `_ALREADY_REQUESTED`,
  `_ALREADY_RESPONDED`, `_CLOSED`, `_NOT_INVITED`) theo từ điển `EventParticipation`. FE cần đổi khoá trong bảng dịch.
- 2026-10-17: thêm mục 15 Ca đoàn (D7) — `CHOIR_NOT_FOUND`, `CHOIR_NAME_ALREADY_EXISTS`, `CHOIR_MEMBER_INVALID`
  cho API tạo ca đoàn và gán ca viên. Thêm `CHOIR_INACTIVE`, `CHOIR_MEMBERSHIP_NOT_FOUND` cho sửa/tắt ca đoàn, rút ca viên,
  gán ca đoàn vào sự kiện. Gán ca đoàn vào sự kiện dùng lại `LITURGICAL_EVENT_NOT_FOUND`, `_CANCELLED`, `_ALREADY_PASSED`.
- 2026-10-17: lịch phụng vụ lấy từ Liturgical Calendar API thay cho file .ics của GCatholic.org — bỏ
  `CALENDAR_FILE_REQUIRED`, `CALENDAR_FILE_TYPE_NOT_ALLOWED`, `CALENDAR_FILE_TOO_LARGE`, `CALENDAR_FILE_INVALID`;
  `POST /api/liturgical-days/sync` trả `EXTERNAL_CALENDAR_FAILED` (502) khi API lỗi.
- 2026-10-20: thêm `LITURGICAL_EVENT_SEASON_REQUIRED`. `PATCH /api/liturgical-events/{id}/publish` kiểm lại sự kiện
  trước khi công bố: chưa qua ngày (`LITURGICAL_EVENT_ALREADY_PASSED`), có loại lễ hoặc nghi thức
  (`LITURGICAL_EVENT_TYPE_REQUIRED`), có mùa phụng vụ, mọi danh mục còn hoạt động (`LOOKUP_INACTIVE` — kể cả danh mục
  bị tắt sau lần lưu cuối), ngày nằm trong mùa, giờ + nơi cử hành chưa bị chiếm (`LITURGICAL_EVENT_SLOT_TAKEN`).
- 2026-10-20: thêm mục 16 Giờ lễ cố định — `MASS_SCHEDULE_NOT_FOUND`, `MASS_SCHEDULE_SLOT_TAKEN` cho
  `api/mass-schedules`; `LITURGICAL_EVENT_GENERATION_RANGE_INVALID` cho `POST /api/liturgical-events/generation`.
- 2026-10-20: một vị trí phụng vụ được có nhiều bài trong danh sách bài hát. `SONG_LIST_SLOT_DUPLICATE` đổi nghĩa:
  chỉ báo khi **cùng một bài** lặp lại trong cùng một vị trí (trước: khi một vị trí có hơn một bài). FE đổi câu dịch.
- 2026-10-25: thêm `CHOIR_DIRECTOR_INVALID` (D8) — Admin gán ca trưởng cho ca đoàn mà người được chọn không phải
  tài khoản `ChoirDirector` đang hoạt động. Ca trưởng gọi API của ca đoàn không thuộc mình nhận `CHOIR_NOT_FOUND`.
- 2026-10-25: thêm `CHOIR_NOT_SERVING_EVENT`, `CHOIR_LEAD_INVALID`, `CHOIR_NOT_LEAD` (D8). Ca trưởng chỉ quản lý ca đoàn
  của mình; bản ghi ngoài phạm vi trả mã `_NOT_FOUND` sẵn có của từng tài nguyên. Ca trưởng ca đoàn phục vụ nhưng
  không phụ trách mà sửa danh sách bài / phân công / lời mời nhận 403 `CHOIR_NOT_LEAD`.
- 2026-10-26: thêm `SONG_THEME_PARENT_INVALID` — `POST`/`PUT /api/lookups/song-themes` chọn chủ đề cha không tồn tại,
  đã tắt, hoặc là chính nó / chủ đề con cháu của nó (chủ đề bài hát thành cây nhiều cấp).
- 2026-10-26: thêm `SONG_THEME_HAS_ACTIVE_CHILDREN` — tắt chủ đề còn con đang hoạt động (mã riêng, không dùng chung
  `LOOKUP_IN_USE` của nhóm kỹ năng). `ROSTER_ASSIGNMENT_DUPLICATE` còn trả khi một người vừa giữ kỹ năng cho cả buổi lễ
  vừa được gán cùng kỹ năng đó ở một bài (hoặc ngược lại).
- 2026-10-26: thêm `PERSONNEL_REQUIREMENT_IN_USE` — `PUT` yêu cầu nhân sự (của bài hoặc cả buổi lễ) bỏ một kỹ năng
  đang có dòng phân công `Active`. `ROSTER_ALREADY_FINALIZED` còn trả khi sửa dòng / yêu cầu cả buổi lễ đã chốt sớm.
- 2026-10-27: thêm `ROSTER_MEMBER_TIME_CONFLICT` — thêm / thay người vào phân công khi ca viên đang có dòng `Active` ở một
  lễ khác (chưa huỷ, mọi ca đoàn) cùng ngày, bắt đầu cách nhau ít hơn `Roster.EventOverlapMinutes` phút.
- 2026-11-05: thêm `LITURGICAL_EVENT_CHOIR_REQUIRED` — tạo sự kiện hoặc `PUT .../choirs` với danh sách ca đoàn rỗng, công bố
  sự kiện chưa có ca đoàn phụ trách. `CHOIR_NOT_LEAD` còn trả khi ca trưởng lập kế hoạch cho sự kiện chưa gán ca đoàn.
- 2026-11-07: thêm `CHOIR_CHANGE_REASON_REQUIRED` — cha xứ gán ca trưởng thay thế cho một sự kiện
  (`PUT .../choirs/{choirId}/substitute-director`) hoặc gỡ ca đoàn khỏi sự kiện đã công bố (`PUT .../choirs`) mà không nhập lý do.
  Người thay không phải ca trưởng đang hoạt động, hoặc trùng ca trưởng chính của ca đoàn, trả `CHOIR_DIRECTOR_INVALID`.
- 2026-11-16: thêm `PRACTICE_ASSIGNMENT_NO_RECIPIENTS` — giao bài tập mà không ai nhận (ca đoàn chưa có ca viên đang
  hoạt động, hoặc không ai trong ca đoàn có kỹ năng đã chọn); không tạo bài. Thay người (`POST .../assignments/{id}/replacement`)
  không còn trả `ROSTER_ALREADY_FINALIZED` khi bảng phân công đã chốt — vẫn chặn khi sự kiện đã huỷ hoặc đã qua.
- 2026-11-17: thêm `PRACTICE_ASSIGNMENT_HAS_SUBMISSIONS` — huỷ bài tập (`DELETE /api/practice-assignments/{id}`) đã có
  ca viên nộp bài.
- 2026-11-17: thêm `LITURGICAL_SEASON_CALENDAR_KEY_INVALID`, `LITURGICAL_SEASON_CALENDAR_KEY_DUPLICATE` — mùa phụng vụ gắn
  với mùa của lịch (`calendarKey`). `LITURGICAL_EVENT_DATE_OUTSIDE_LITURGICAL_SEASON` còn trả khi mùa có key khác mùa của ngày
  cử hành trong lịch đã đồng bộ.
- 2026-11-18: thêm `MEMBER_ALREADY_IN_CHOIR` — mỗi ca viên chỉ ở một ca đoàn đang hoạt động. `POST /api/choirs/{id}/members`
  chọn ca viên đang ở ca đoàn khác bị chặn, không lưu gì.
- 2026-11-18: thêm `CHOIR_JOIN_REQUEST_NOT_FOUND`, `_ALREADY_PENDING`, `_NOT_PENDING`, `_ALREADY_MEMBER`,
  `_REJECT_REASON_REQUIRED` cho `api/choir-join-requests` (D9). `POST /api/choirs/{id}/members` do ca trưởng gọi còn trả
  `CHOIR_JOIN_REQUEST_ALREADY_PENDING` khi ca viên đã tự xin vào chính ca đoàn đó.
- 2026-12-03: `ROSTER_ALREADY_FINALIZED` chỉ còn trả khi gợi ý lại hoặc chốt lại bảng đã chốt; sửa tay dòng phân công và yêu cầu
  nhân sự không còn trả mã này, khoá từ giờ lễ bằng `LITURGICAL_EVENT_ALREADY_PASSED`. Bản dịch bỏ phần "không thể sửa".
- 2026-12-11: thêm `PERSONNEL_REQUIREMENT_INSTRUMENT_WHOLE_SERVICE_ONLY` (thêm kỹ năng nhóm Nhạc cụ vào yêu cầu nhân sự của
  bài) và `ROSTER_ASSIGNMENT_INSTRUMENT_WHOLE_SERVICE_ONLY` (phân công tay nhạc cụ vào một bài). Nhạc cụ chỉ khai và phân công
  cho cả buổi lễ.
