# Bảo mật — không có ngoại lệ

## Secret

- `appsettings.json` chỉ chứa config KHÔNG nhạy cảm. Không connection string thật, không JWT key.
- Secret dev nằm trong `src/Harmonia.API/.env` (đã gitignore). Production KHÔNG có file
  `.env` — giá trị đặt ở App Settings của App Service.
- **Tên key dùng cú pháp lồng cấp của ASP.NET Core**: hai gạch dưới `__` tương đương dấu
  hai chấm. `Jwt__Key` đọc ra bằng `configuration["Jwt:Key"]`,
  `ConnectionStrings__DefaultConnection` đọc bằng
  `configuration.GetConnectionString("DefaultConnection")`.
  Nhờ vậy cùng một tên key chạy được cả ở `.env` lẫn App Settings trên Azure — không phải
  viết hai nhánh code cho hai môi trường.
- **Thứ tự nạp trong `Program.cs`, không được đảo:**

  ```csharp
  var builder = WebApplication.CreateBuilder(args);
  DotNetEnv.Env.Load(Path.Combine(builder.Environment.ContentRootPath, ".env"));
  builder.Configuration.AddEnvironmentVariables();
  ```

  Hai chỗ dễ sai:
  - Phải truyền đường dẫn dựng từ `ContentRootPath`. `Env.Load()` không tham số đi tìm
    `.env` ở thư mục làm việc, mà `dotnet ef` chạy từ gốc solution nên sẽ không thấy file
    — hậu quả là lệnh migration chết với lỗi thiếu connection string.
  - Phải gọi lại `AddEnvironmentVariables()` SAU `Env.Load`. `CreateBuilder` đã đọc xong
    biến môi trường trước khi `.env` kịp nạp, bỏ dòng này thì `IConfiguration` không có
    key nào của `.env`.
- Đọc secret qua `IConfiguration`, không rải `Environment.GetEnvironmentVariable` khắp nơi.
  Thiếu key thì ném ngay lúc khởi động kèm tên key trong message — đừng để `null` trôi
  xuống rồi vỡ ở chỗ khác với lỗi khó hiểu.
- Thêm key mới thì PHẢI thêm key rỗng tương ứng vào `.env.example`.
- Không hardcode secret trong code, không in ra log, không đọc ra chat, không commit.

## Tài khoản & mật khẩu

- Tài khoản do `Admin` tạo và gán role. Người ngoài **không tự tạo được tài khoản** —
  chỉ `login`, `google`, `refresh`, `forgot-password`, `reset-password`, `GET api/system-settings/public`,
  `GET api/choirs/public`, `GET api/lookups/skills/public` và `POST api/member-registrations` là `[AllowAnonymous]` (`reset-password`: người dùng đã quên mật khẩu, danh tính xác
  minh bằng token trong email; `system-settings/public`: trang chủ và trang đăng nhập cần tên giáo xứ và email liên hệ,
  chốt 2026-10-25; `choirs/public`: form đăng ký chọn ca đoàn muốn vào, chỉ trả tên + mô tả ca đoàn đang hoạt động,
  policy `public-read` 30 lần / phút / IP, chốt 2026-11-18; `lookups/skills/public`: form đăng ký chọn nhiều kỹ năng, chỉ trả
  kỹ năng đang hoạt động, cùng policy `public-read`, chốt 2026-12-11).
- Đăng ký gia nhập (`POST api/member-registrations`, chốt 2026-11-09) chỉ lưu một `MemberRegistration` để Admin xem;
  Admin bấm tạo tài khoản thì mới có `User`. Email đã có tài khoản trả 409 `USER_EMAIL_ALREADY_EXISTS`, không lưu đơn
  (chốt 2026-12-10, thay cho "luôn trả 204" — chấp nhận lộ email nào đã có tài khoản để người dùng biết mà đăng nhập).
  Email đã có đơn đang chờ thì ghi đè đơn cũ, vẫn 204. Giới hạn 5 lần / 10 phút / IP (policy `member-registration`, quá thì 429 `RATE_LIMIT_EXCEEDED`).
  Endpoint ẩn danh mới phải có rate limit tương tự.
  Đơn có `PreferredChoirId` (tuỳ chọn) thì lúc Admin tạo tài khoản, hệ thống sinh `ChoirJoinRequest` gửi ca trưởng ca
  đoàn đó duyệt — Admin không xếp thẳng (D9, chốt 2026-11-18).
- Đăng nhập Google (`api/auth/google`) chỉ khớp `User` có sẵn theo email đã xác minh —
  KHÔNG tự tạo tài khoản. Email chưa có tài khoản trả `AUTH_INVALID_CREDENTIALS`.
- Mật khẩu lưu ở `User.passwordHash`, dùng `PasswordHasher<T>` hoặc BCrypt.
  Không bao giờ lưu plaintext, không bao giờ trả mật khẩu ra response.
- Token reset mật khẩu: ngẫu nhiên đủ dài, hết hạn trong 1 giờ, dùng một lần.
  Lưu ở `PasswordResetToken.TokenHash` — lưu hash, không lưu token gốc; dùng xong đánh
  dấu `usedAt`. Link gửi qua email dựng từ `PasswordReset__WebUrl` hoặc
  `PasswordReset__MobileUrl` tuỳ `Platform` của request.
  Phát token mới thì xoá mọi token chưa dùng của user — chỉ link mới nhất còn hiệu lực.
- Đổi hoặc đặt lại mật khẩu thành công → thu hồi toàn bộ `RefreshToken` của user.
- Admin tạo tài khoản → server tự sinh mật khẩu đầu tiên (Admin không nhập, không thấy) và gửi tới email
  người dùng (chốt 2026-10-07); mật khẩu không có trong response. Đồng thời
  `User.IsPasswordChangeRequired = true`; đổi hoặc đặt lại mật khẩu thì về `false`. Không ghi mật khẩu
  vào log. Gửi mail lỗi thì người dùng vào bằng `forgot-password`. Cờ đi trong access token
  (claim `pwd_change_required`); `PasswordChangeRequiredFilter` trả
  403 `AUTH_PASSWORD_CHANGE_REQUIRED` cho mọi action, trừ action gắn `[AllowWhenPasswordChangeRequired]`
  (change-password, logout, logout-all, me). Thêm action mới cho người chưa đổi mật khẩu thì gắn attribute này.
- `forgot-password` luôn trả 204 dù email có tồn tại hay không — không tiết lộ
  email nào đã đăng ký. Không có mã lỗi cho trường hợp này.
- Đăng nhập sai luôn trả `AUTH_INVALID_CREDENTIALS`, không phân biệt sai email hay sai mật khẩu.

## JWT & RefreshToken

- Khóa ký lấy từ `.env`, tối thiểu 256 bit. Luôn validate `Issuer`, `Audience`,
  `Lifetime`, `SigningKey` — không tắt cái nào cho "tiện test".
- Access token 15–60 phút. Claim bắt buộc: user id, role. Mỗi request so role trong token với DB (`OnTokenValidated`):
  role đã đổi hoặc tài khoản bị vô hiệu hoá thì trả 401 `AUTH_TOKEN_INVALID` ngay, không chờ hết hạn (chốt 2026-12-02,
  thêm vô hiệu hoá 2026-12-03).
- `RefreshToken` lưu DB ở cột `TokenHash` — **lưu hash, không lưu token gốc**.
  Token gốc chỉ xuất hiện một lần trong response trả về client, không ghi log, không lưu lại.
  Tra cứu bằng cách hash token client gửi lên rồi so với `TokenHash`.
- Mỗi lần refresh phải xoay vòng: thu hồi token cũ (`revokedAt`), phát token mới.
- Logout = đánh dấu `revokedAt`, không phải chỉ xoá ở client.
- Đăng xuất mọi thiết bị = thu hồi toàn bộ `RefreshToken` của user đó.

## Phân quyền

- Mọi endpoint PHẢI có `[Authorize]`. Endpoint cho **mọi role** đã đăng nhập thì dùng
  `[Authorize]` trần — KHÔNG liệt kê đủ 4 role vào `Roles` (chốt 2026-10-02).
  Chỉ dùng `[Authorize(Roles = ...)]` khi giới hạn một phần role. Controller mở cho mọi role
  nhưng có action chỉ dành cho một role: `[Authorize]` ở controller, `[Authorize(Roles = ...)]`
  ở action (các attribute cộng dồn theo AND).
- **4 role**: `Admin`, `ParishPriest`, `ChoirDirector`, `ChoirMember`.
  Không có role `Instrumentalist` — nhạc công là `ChoirMember` có `MemberSkill`
  thuộc `SkillCategory` = Instrument.
- Chỉ `ChoirDirector` duyệt `MemberSkill`, tạo `Rehearsal`, chốt `ServiceRoster`.
  Chỉ `ParishPriest` tạo `SongListReview`. Chỉ `Admin` đụng `User`, `Role`,
  `SystemSetting`, `MassSchedule` và 9 bảng lookup. Ngoại lệ: `ChoirDirector` cũng tạo / sửa được
  `LiturgicalSlot` để thêm mục riêng cho danh sách bài hát; `ParishPriest` đọc được `MassSchedule` và sinh
  sự kiện nháp từ nó (chốt 2026-10-20). Ngoại lệ: mọi role tự sửa `User.FullName` và `User.Phone`
  của chính mình qua `PUT api/auth/me` (ca viên còn qua `PUT api/member-profiles/me`) (chốt 2026-10-07).
  Mọi role **đọc** được các `SystemSetting` công khai qua `GET api/system-settings/public`; key nào công khai
  do `SystemSettingKeys` trong code quyết định, không phải dữ liệu trong bảng (chốt 2026-10-11).
  Người chưa đăng nhập chỉ đọc được key có `IsAnonymous` (tên giáo xứ, tên ca đoàn, email liên hệ) — không đặt
  `IsAnonymous` cho key chứa thông tin nội bộ như thông báo hệ thống (chốt 2026-10-25).
- Đề cử ca trưởng (`DirectorNomination`, chốt 2026-11-09): `ChoirDirector` đề cử ca viên ở ca đoàn mình phụ trách
  (khác → 404), `ParishPriest` đề cử ca viên bất kỳ; chỉ `ParishPriest` duyệt / từ chối / huỷ / miễn đào tạo; chỉ
  `Admin` bổ nhiệm. Ca trưởng chỉ xem đề cử mình tạo, ca viên chỉ xem đề cử của mình đã được duyệt; ngoài phạm vi → 404.
- Không để ca đoàn mồ côi (chốt 2026-11-09): ca trưởng còn là `Choir.DirectorId` hoặc ca trưởng thay thế ở sự kiện
  sắp tới thì không đổi role khỏi `ChoirDirector` và không vô hiệu hoá được — trả 409 `USER_STILL_DIRECTING`.
- Chỉ `Admin` tạo / sửa `Choir` và gán ca trưởng. `ChoirDirector` chỉ xem và quản lý ca viên của ca đoàn có
  `DirectorId` là mình; ca đoàn của ca trưởng khác trả **404** `CHOIR_NOT_FOUND` (D8, chốt 2026-10-25).
  Ca trưởng **quản lý** ca viên đang ở ca đoàn của mình hoặc chưa ở ca đoàn nào
  (`IMemberProfileRepository.IsManagedByDirectorAsync`): chỉ xem / sửa hồ sơ và duyệt kỹ năng của những ca viên đó,
  còn lại trả 404. Tìm kiếm ca viên vẫn trả toàn giáo xứ để thêm người vào ca đoàn.
  Vào ca đoàn (D9, chốt 2026-11-18): ca trưởng gọi `POST api/choirs/{id}/members` chỉ sinh **lời mời**, chỉ Admin thêm
  thẳng; người đang ở ca đoàn khác → 409 `MEMBER_ALREADY_IN_CHOIR`. `ChoirJoinRequest`: ca viên chỉ thấy dòng của mình,
  ca trưởng chỉ thấy dòng của ca đoàn mình; bên trả lời (ca viên với lời mời, ca trưởng / Admin với yêu cầu) và bên
  tạo (huỷ) kiểm trong service, ngoài phạm vi → 404 `CHOIR_JOIN_REQUEST_NOT_FOUND`.
  Buổi tập, bài tập, sự kiện, danh sách bài, phân công, lời mời: kiểm qua `IChoirScopeService` — ngoài phạm vi
  trả 404, ca đoàn phục vụ nhưng không phụ trách mà sửa trả 403 `CHOIR_NOT_LEAD`. Chỉ `ParishPriest` gán ca đoàn
  và ca đoàn phụ trách cho sự kiện. Thêm endpoint mới cho ca trưởng thì phải gọi scope service tương ứng.
- **Kiểm quyền hai tầng**: attribute chặn theo role, service chặn theo quyền sở hữu bản ghi.
  `ICurrentUserService` cho biết ai đang gọi.
- Ca viên chỉ đọc/sửa bản ghi **của chính mình**: `MemberSkill`, `EventParticipation`,
  `PracticeSubmission`, `MaterialLearningProgress`, `MemberProfile`.
  Truy cập bản ghi của người khác → trả **404**, không trả 403, để không lộ sự tồn tại.
- Ca viên chỉ xem được `SongList` ở trạng thái `Approved`, và `LiturgicalEvent`
  ở trạng thái `Published` (mỗi sự kiện publish riêng — D6).

## SignalR

- `NotificationHub` phải có `[Authorize]`. Hub KHÔNG tự bảo vệ.
- Gửi theo user hoặc group, KHÔNG broadcast `Clients.All`.
- Cấu hình đọc JWT từ query string chỉ áp cho đúng path của Hub
  (`context.Request.Path.StartsWithSegments("/hubs/...")`), không bật toàn cục.

## Upload file

- Whitelist phần mở rộng, chặn theo whitelist, không blacklist:
  - `MusicMaterial` theo `MaterialType` (chốt 2026-10-02): `SheetMusic` nhận
    `.pdf`, `.png`, `.jpg`; `Lyrics` chỉ nhận `.docx` (lưu Cloudinary dạng raw) hoặc lời gõ thẳng
    `LyricsText`, không có file (chốt 2026-10-30); `SampleAudio` nhận `.mp3`, `.m4a`, `.wav`, `.mid`, `.midi`
    (MIDI thêm 2026-10-29, lưu Cloudinary dạng raw);
    `RehearsalMaterial` nhận nhóm của `SheetMusic` và `SampleAudio`; `InteractiveScore` nhận `.musicxml`, `.mxl`
    (MusicXML, lưu Cloudinary dạng raw, chốt 2026-11-07). Tối đa 20 MB một file.
  - `PracticeSubmission` nhận `.mp3`, `.m4a`, `.mp4`, `.wav` (`.mp4`: mobile ghi AAC trong vỏ MP4, chốt 2026-11-15).
  - Avatar (`User.AvatarUrl`) nhận `.jpg`, `.jpeg`, `.png`, `.webp`, tối đa 2 MB, lưu Cloudinary **public**
    — chỉ người dùng tự đổi qua `PUT/DELETE api/auth/me/avatar` (chốt 2026-11-01).
  - `RehearsalRecording` (bản thu ca trưởng ghi ở phòng tập) nhận `.webm`, `.ogg`, `.m4a`, `.mp3`, `.wav` — trình duyệt
    thu ra `.webm`/`.ogg` (Chrome, Firefox) hoặc `.m4a` (Safari). Tối đa 20 MB, lưu private (chốt 2026-11-01).
  - Minh chứng `MemberSkill` nhận ghi âm `.mp3`, `.m4a`, `.wav` tối đa 20 MB hoặc clip `.mp4`, `.mov` tối đa 100 MB, lưu private
    (chốt 2026-11-03). Chỉ action này nới giới hạn request lên 101 MB; IIS nâng tương ứng trong `src/Harmonia.API/web.config`.
  - Chứng chỉ khoá học ca trưởng (`DirectorTraining`) nhận `.pdf`, `.jpg`, `.png` tối đa 20 MB, lưu private. Chỉ
    người được đề cử đang đi học upload, khi khoá còn `InProgress`; cha xứ duyệt bằng việc ghi kết quả, ghi Đạt
    bắt buộc đã có chứng chỉ (chốt 2026-12-11, thay "chỉ `ParishPriest` upload" của 2026-11-09).
- Không tin `Content-Type` client gửi — kiểm phần mở rộng lẫn dung lượng ở server.
- Lưu bằng tên sinh mới (GUID), không dùng tên gốc — tránh path traversal và ghi đè.
  `fileName` gốc chỉ để hiển thị.
- Không phục vụ file trực tiếp từ thư mục upload; trả URL có kiểm quyền.

## Dữ liệu

- Không trả entity thẳng ra API, luôn qua DTO.
- Không nhận entity làm tham số action, luôn qua `Request` — tránh over-posting.
- Không dùng `FromSqlRaw` với chuỗi nối.
- Không log `phone`, `email`, `dateOfBirth` của ca viên ở mức Information.
- `AuditLog.oldValue` / `newValue` không được chứa `passwordHash` hay token.
- `GlobalExceptionHandlingMiddleware` không trả stack trace hay message gốc của
  exception ra client ở Production — chỉ trả `INTERNAL_ERROR`.

## CORS

- Liệt kê origin cụ thể của web và mobile. KHÔNG dùng `AllowAnyOrigin()`.
- SignalR cần `AllowCredentials()`, mà `AllowAnyOrigin()` + `AllowCredentials()`
  là cấu hình sai — ASP.NET Core ném lỗi lúc chạy.