# Quy trình ca viên → ca trưởng

Bản đề xuất ngày 2026-11-09, chưa triển khai. Phần **Còn phải chốt** ở cuối file chưa có quyết định.

## 1. Các bước

| # | Bước | Người làm | Trạng thái |
|---|---|---|---|
| 1 | **Đăng ký qua trang chính**: họ tên, email, số điện thoại, lời nhắn, ca đoàn muốn vào (tuỳ chọn) | Người muốn gia nhập (chưa đăng nhập) | Đã làm BE (UC-45), chờ migration |
| 2 | **Xem danh sách đăng ký**, bấm tạo tài khoản `ChoirMember` từ đăng ký (thông tin điền sẵn), server gửi mật khẩu qua email. Đăng ký không hợp lệ thì xoá | Admin | Đã làm BE (UC-45), chờ migration |
| 3 | Đăng nhập lần đầu, đổi mật khẩu | Ca viên | Đã có |
| 4 | **Vào ca đoàn** — mỗi ca viên tối đa một ca đoàn (D9): ca đoàn chọn ở bước 1 thành yêu cầu chờ ca trưởng duyệt; hoặc ca viên tự xin vào / xin chuyển; hoặc ca trưởng mời người chưa có ca đoàn và ca viên đồng ý. Admin xếp thẳng được khi chờ lâu | Ca viên, ca trưởng, Admin | Đã làm BE (UC-47, UC-48), chờ migration |
| 5 | Khai báo kỹ năng, nộp minh chứng → ca trưởng duyệt | Ca viên, ca trưởng | Đã có |
| 6 | Đi tập, làm bài tập, phục vụ lễ: tích lũy thành tích | Ca viên | Đã có |
| 7 | **Tạo đề cử**, kèm bảng thành tích và cảnh báo nếu chưa đủ ngưỡng | Ca trưởng (ca viên của ca đoàn mình) hoặc cha xứ (ca viên bất kỳ) | Đã làm BE (UC-46), chờ migration |
| 8 | **Duyệt hoặc từ chối** | Cha xứ | Đã làm BE (UC-46), chờ migration |
| 9 | **Cử đi học** lớp ca trưởng; học xong người học nộp chứng chỉ, cha xứ duyệt bằng việc ghi kết quả; được học nhiều lần hoặc được miễn (bắt buộc ghi lý do) | Cha xứ, người học (nộp chứng chỉ) | Đã làm BE (UC-46), chờ migration |
| 10 | **Bổ nhiệm**: đổi role sang ca trưởng, chưa gán ca đoàn. Admin gán `Choir.DirectorId` sau, ở màn quản lý ca đoàn | Admin | Đã làm BE (UC-46), chờ migration |
| 11 | **Bàn giao tự động** (xem bên dưới) | Hệ thống | Đã làm BE |

Đơn offline (điền giấy tại giáo xứ) được chuyển cho Admin. Admin tạo tài khoản trực tiếp (`POST /api/users`), không cần qua bước 1, và chọn luôn ca đoàn người đó muốn vào (`preferredChoirId`). Dù đơn online hay giấy, ca đoàn đã chọn đều thành yêu cầu vào ca đoàn chờ ca trưởng duyệt ở bước 4 — Admin không xếp thẳng.

Ở bước 11, hệ thống tự làm các việc sau (hai dòng đầu khi bổ nhiệm, hai dòng sau khi Admin gán ca đoàn):

- Người mới bị đăng xuất khỏi mọi thiết bị ngay lập tức, phải đăng nhập lại để nhận quyền ca trưởng.
- Người mới rời ca đoàn với tư cách ca viên; ca trưởng ca đoàn đó nhận thông báo. Yêu cầu / lời mời vào ca đoàn đang chờ của người đó bị huỷ.
- Ca trưởng cũ của ca đoàn được giao nhận thông báo và vẫn giữ các ca đoàn khác của mình.
- Buổi tập, danh sách bài và phân công của ca đoàn tự chuyển sang người mới, vì quyền đi theo `Choir.DirectorId`.

## 2. Trạng thái

### Đề cử — `DirectorNomination`

```mermaid
stateDiagram-v2
    [*] --> Pending: Ca trưởng / cha xứ tạo
    Pending --> Approved: Cha xứ duyệt
    Pending --> Rejected: Cha xứ từ chối
    Pending --> Cancelled: Người tạo rút
    Approved --> InTraining: Cha xứ cử đi học
    InTraining --> Approved: Không đạt
    InTraining --> Trained: Đạt
    Approved --> Trained: Miễn đào tạo (có lý do)
    Approved --> Cancelled: Cha xứ huỷ
    Trained --> Appointed: Admin bổ nhiệm
    Rejected --> [*]
    Cancelled --> [*]
    Appointed --> [*]
```

| Mã | Ý nghĩa |
|---|---|
| `Pending` | Chờ duyệt |
| `Approved` | Đã duyệt, chưa đi học hoặc vừa học không đạt |
| `InTraining` | Đang đào tạo |
| `Trained` | Hoàn thành đào tạo hoặc được miễn |
| `Appointed` | Đã bổ nhiệm |
| `Rejected` | Bị từ chối |
| `Cancelled` | Đã huỷ |

### Mỗi lần học — `DirectorTraining`

```mermaid
stateDiagram-v2
    [*] --> InProgress: Cha xứ cử đi học
    InProgress --> Passed: Đạt
    InProgress --> Failed: Không đạt
    Passed --> [*]
    Failed --> [*]
```

Mỗi lần học gồm: đề cử, tên khoá, nơi tổ chức, ngày bắt đầu, ngày kết thúc, kết quả, nhận xét, chứng chỉ (người học nộp; ghi kết quả Đạt bắt buộc đã có).

## 3. Luật chính

- Người được đề cử phải có role `ChoirMember` và hồ sơ `Active`. Mỗi người chỉ có **một đề cử đang mở** (`Pending`, `Approved`, `InTraining`, `Trained`).
- Ca trưởng đề cử ca viên ngoài ca đoàn của mình thì trả 404, kiểm qua `IChoirScopeService`.
- Cha xứ tự tạo đề cử thì vẫn đi qua bước `Pending`.
- Mỗi đề cử chỉ có **một lần học đang diễn ra** tại một thời điểm. Kết quả các lần trước được giữ lại.
- Chỉ bổ nhiệm khi đề cử ở `Trained`.
- Người đang học **không** làm được ca trưởng thay thế của sự kiện, vì chức năng `substitute-director` đòi role `ChoirDirector`.
- Hệ thống không tự hạ role ca trưởng cũ, và chặn việc hạ role ca trưởng khi người đó vẫn còn phụ trách ca đoàn.
- Hệ thống không quản lý lớp học. Lớp do giáo phận tổ chức, hệ thống chỉ ghi lại việc cử đi học và kết quả.

**Ngưỡng thành tích** — chỉ cảnh báo, không chặn; Admin chỉnh được trong `SystemSetting`:

| Tiêu chí | Ngưỡng | Lấy từ |
|---|---|---|
| Thâm niên ở ca đoàn đề cử | ≥ 2 năm | `ChoirMembership.JoinedDate` |
| Tỷ lệ đi tập, 12 tháng gần nhất | ≥ 80% | `RehearsalAttendance` |
| Số lễ đã phục vụ | ≥ 20 | `RosterAssignment` |
| Kỹ năng hỗ trợ điều khiển | Đã duyệt | `MemberSkill` thuộc `SkillCategory` = Conducting support |

**Chứng chỉ:** nhận `.pdf`, `.jpg`, `.png`, tối đa 20 MB, lưu private. Chỉ người học nộp, khi khoá còn `InProgress`;
nộp lại thì thay file cũ. Nộp xong hệ thống báo cho cha xứ. Đã có kết quả thì không nộp lại được.

## 4. Phân quyền

| Thao tác | Admin | Cha xứ | Ca trưởng | Ca viên |
|---|---|---|---|---|
| Tạo đề cử | | ✓ | ✓ (ca đoàn mình) | |
| Rút đề cử | | ✓ (của mình) | ✓ (của mình) | |
| Duyệt, từ chối, huỷ, miễn đào tạo | | ✓ | | |
| Cử đi học, ghi kết quả (duyệt chứng chỉ) | | ✓ | | |
| Nộp chứng chỉ | | | | ✓ (khoá mình đang học) |
| Bổ nhiệm | ✓ | | | |
| Xem đề cử và lịch sử học | ✓ | ✓ | ✓ (đề cử mình tạo) | ✓ (của chính mình) |
