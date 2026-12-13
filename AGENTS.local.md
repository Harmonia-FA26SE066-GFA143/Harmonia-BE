# Ghi chú riêng máy tôi (không commit)

## Môi trường
- Windows, Visual Studio 2026, .NET 9 SDK
- SQL Server chạy local, database `Harmonia_Dev`   ← sửa nếu dùng provider khác

## Chạy API
- Profile `https`: https://localhost:7112
- Profile `http`:  http://localhost:5259
- `dotnet run --project src/Harmonia.API` lấy profile `http` (profile đầu trong file)
  → muốn HTTPS thì thêm `--launch-profile https`
- Cả hai profile đều `launchBrowser: false` — tự mở Swagger tay ở `/swagger`
- `ASPNETCORE_ENVIRONMENT=Development` ở cả hai profile

## Thói quen làm việc của tôi
- Giải thích bằng tiếng Việt, ngắn gọn.
- Đừng tự sinh code C# khi tôi chỉ hỏi về cấu trúc.
- Trước khi sửa nhiều file, liệt kê dự định rồi chờ tôi duyệt.
- Chỉ đụng BE không đụng Web và Mobile trong tất ca các trường hợp.

## Phần tôi đang phụ trách


## Ghi chú tạm
