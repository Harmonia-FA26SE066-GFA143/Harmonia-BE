# Harmonia — Hệ thống quản lý điều phối ca đoàn và Thánh nhạc phụng vụ

Đồ án capstone FA26SE066 (09/2026–03/2027). Backend .NET 9, Clean Architecture.
Giúp ca đoàn giáo xứ: quản lý thành viên + kỹ năng, lên lịch tập, quản lý thư viện
thánh ca, đề xuất/duyệt danh sách bài hát, phân công phục vụ, điểm danh.

Trả lời bằng tiếng Việt. Tiếng Anh trong file `.cs`: comment, XML doc, tên biến, tên method, message của exception, message của log.

## Rule bắt buộc

Đọc các file sau trước khi thay đổi repo:

- [Ranh giới layer](.agents/rules/01-layer-boundaries.md)
- [Quy ước đặt tên](.agents/rules/02-naming.md)
- [Bảo mật](.agents/rules/03-security.md)
- [Quy trình làm việc](.agents/rules/04-workflow.md)
- [Vị trí đặt file](.agents/rules/05-file-placement.md)

## 4 actor

| Actor | Nền tảng | Vai trò |
|---|---|---|
| ParishPriest | Web | Duyệt/từ chối danh sách bài hát, khai báo chương trình phụng vụ |
| ChoirDirector | Web | Quản lý thành viên, duyệt kỹ năng, đề xuất bài hát, phân công phục vụ |
| ChoirMember | Mobile | Khai báo kỹ năng, xác nhận tham gia, nộp bản thu tập hát |
| Admin | Web | Quản lý tài khoản, cấu hình danh mục, xem báo cáo |

## Quy ước

- Truy cập dữ liệu qua Repository Pattern. Repository trả entity, service trả DTO.
- Entity ↔ DTO bằng AutoMapper, profile đặt ở `Application/Mappings/`.
- Validate request bằng FluentValidation ở `Application/Validators/`.
- Lỗi nghiệp vụ thường trả qua `Result<T>`, không ném exception.
  `NotFoundException` / `ValidationException` dành cho trường hợp thật sự bất thường,
  do `GlobalExceptionHandlingMiddleware` bắt.

## Trạng thái hiện tại

Dùng số liệu từ hook `SessionStart` nếu có. Kiểm tra cây thư mục và mã nguồn
khi cần xác nhận class nào đang tồn tại.

Đã chốt: khóa chính mọi entity là `Guid`, khai ở `BaseEntity`.
Entity có audit thì kế thừa `BaseAuditableEntity` (`CreatedAt/By`, `UpdatedAt/By`).
Domain đã dựng đủ 59 entity + 32 enum theo `docs/harmonia-domain-entity-list.md`.
Nhiều ca đoàn (D7, chốt 2026-10-17): sự kiện có nhiều `Choir` qua `LiturgicalEventChoir`. **Mỗi ca viên ở tối đa một `Choir` đang hoạt động** (D9, chốt 2026-11-18, thay nửa "ca viên nhiều ca đoàn" của D7): ca viên tự xin vào / xin chuyển, ca trưởng mời — đều qua `ChoirJoinRequest` chờ bên kia đồng ý; Admin xếp thẳng được; ca viên tự rời không cần duyệt; ca viên chưa ở ca đoàn nào là "rổ chung" mọi ca trưởng thấy. Mỗi `Choir` có **một** ca trưởng (`Choir.DirectorId`, Admin gán); một `ChoirDirector` phụ trách được nhiều ca đoàn và chỉ quản lý ca đoàn của mình — ca đoàn của người khác trả 404 (D8, chốt 2026-10-25). Sự kiện nhiều ca đoàn do **ca đoàn phụ trách** (`LiturgicalEventChoir.IsLead`, cha xứ chọn) lập danh sách bài, mời và phân công; ca đoàn phục vụ khác chỉ xem. Mọi service kiểm phạm vi qua `IChoirScopeService`; buổi tập / bài tập chưa gắn ca đoàn thì ca trưởng nào cũng quản lý được. Sự kiện bắt buộc có ca đoàn khi tạo tay và khi công bố; sự kiện chưa gắn ca đoàn thì ca trưởng chỉ xem, không lập danh sách bài, mời hay phân công (chốt 2026-11-05).

Database provider: SQL Server. Gặp việc cần nó thì HỎI, đừng tự chọn.

## Luật làm việc

- Không cài package mới nếu chưa hỏi.
- Không chạy `dotnet ef migrations` hay `database update` nếu chưa được yêu cầu rõ.
- Không sửa `.env`.
- Không refactor ngoài phạm vi được giao.

## Lệnh

```bash
dotnet build Harmonia.Solution.slnx
dotnet run --project src/Harmonia.API                         # http://localhost:5259
dotnet run --project src/Harmonia.API --launch-profile https  # https://localhost:7112
dotnet test
```
