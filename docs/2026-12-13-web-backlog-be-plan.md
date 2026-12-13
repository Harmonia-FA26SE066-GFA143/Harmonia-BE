# Kế hoạch triển khai backlog Web cho backend Harmonia

**Mục tiêu** — Xử lý các mục Web còn chờ BE về phân công, buổi tập, minh chứng kỹ năng và chấm bản thu.

**Nguồn** — [Backlog Harmonia-Web](../../Harmonia-Web/docs/tbd-backlog.md), đối chiếu mã BE `2e36915` ngày 13/12/2026. Phạm vi gồm 15 mã còn mở hoặc làm dở. B86 chỉ còn phần ghép tối ưu, vì phần xoay vòng theo kỹ năng đã có.

**Kiến trúc** — .NET 9, Clean Architecture, repository trả entity, service trả DTO, kiểm quyền qua `IChoirScopeService`. Mỗi nhóm có thể kiểm thử độc lập. Phần cần thay schema ghi rõ bên dưới và chỉ chạy migration khi có yêu cầu rõ ràng.

## Thứ tự thực hiện

| Đợt | Hạng mục | Điều kiện chuyển tiếp |
|---|---|---|
| 1 | B99 → B84, B98, B97 → B96 | Phân công không đếm thừa người và tiến độ tập đúng theo ca đoàn. Hai nhánh phân công và buổi tập độc lập. |
| 1, song song nếu có log | B82, B92 → B93 | Xác định nguyên nhân trên Azure. B93 dùng cùng chỗ truyền dữ liệu cho AI nhưng có thể giao riêng nếu log B92 chưa sẵn sàng. |
| 2 | B89 → B91, B90, B94, B85 | Chốt quy tắc tính điểm và hợp đồng API trước khi triển khai. B90 dùng cùng bộ mẫu kiểm thử với B89. B85 đổi cách chọn trong gợi ý, dùng tiếp luật B99. |
| 3 | B86 sau B85 và B99, B95 sau B89–B91 | Chỉ đưa thuật toán ghép mới vào khi so được với cách hiện tại. B95 còn cần dữ liệu bè đủ tin cậy theo B94. |

## Đợt 1

### B99 → B84 · Phân công bè theo từng bài

- [x] Bè Vocal chỉ khai theo bài. Kiểm tra thêm, thay, gợi ý, chốt sớm và chốt cả bảng. Giữ dòng tay và dòng đã khóa để ca trưởng xử lý. Bỏ yêu cầu Vocal toàn lễ cũ khi tính số còn thiếu và khi điền yêu cầu cho bài mới.
- [x] Bài mới nhận bè bắt buộc từ thư viện. Giữ chỉnh sửa tay của bài cùng vị trí, kể cả khi đã gỡ hết yêu cầu. Nhạc cụ thuộc toàn lễ.

### B98 · Tiến độ tập và lịch sử cá nhân

- [x] Lưu khoảng tham gia theo UTC, tính buổi riêng theo thời điểm bắt đầu và giữ buổi chung. Tổng kỳ vọng là tổng mẫu số của các ca viên. Bài tập vẫn dùng tư cách hiện tại.
- [x] Kiểm tra chuyển ca đoàn, gia nhập lại và dữ liệu cũ. Khi không biết ngày rời, chỉ tính buổi có điểm danh trong lượt cũ. Không khôi phục được các lượt đã bị ghi đè trước đây.
- [ ] Áp dụng migration `AddChoirMembershipHistory` ở môi trường triển khai.

### B97 → B96 · Xung đột buổi tập

- [x] Giữ lỗi 409 có ca đoàn và khung giờ khi tạo hoặc dời buổi trùng. Hai buổi sát nhau được phép.
- [x] Khi thêm ca đoàn, truy vấn một lần cho cả danh sách và các buổi chung chưa kết thúc. Lưu thành công kèm cảnh báo. Không cảnh báo lại ca đoàn đã có.

### B82 · Minh chứng kỹ năng

- [x] Upload video lớn theo từng phần, ánh xạ lỗi 413 và dọn file của lượt thua khi hai yêu cầu thay minh chứng đồng thời.
- [x] Kiểm thử multipart qua API local với lưu trữ giả ở 16 MiB, 100 MiB và 100 MiB + 1 byte. Swagger Azure có endpoint upload.
- [ ] Chưa xác minh upload thật qua Azure và Cloudinary. Theo lựa chọn của người dùng chỉ thử dữ liệu giả ở local.

### B92 → B93 · Nhận xét AI khi chấm điểm

- [x] Giữ điểm khi Gemini lỗi, trả `aiCommentError` và phân biệt quota với lỗi dịch vụ. Truyền đúng đối tượng nhận nhận xét cho luồng ca viên và ca trưởng.

## Đợt 2

| Mã | Phương án và nơi sửa | Tiêu chí nghiệm thu |
|---|---|---|
| B89 | Trong `PracticeAudioScorer.Compare` và nhánh hợp âm tương ứng, đo độ phủ bằng phần tham chiếu thực sự được ghép, tránh kéo một nốt thành một đoạn. Đề xuất dùng độ phủ để giảm điểm và quyết định ngưỡng từ tập mẫu trước khi chốt hợp đồng. Nếu chọn từ chối bản quá ngắn, chốt mã lỗi với Web. | Bản đầy đủ đúng vẫn đạt điểm cao; 3 giây đầu hoặc ngân một nốt không đạt điểm cao. Có mẫu nghỉ đúng nhịp, giọng ngẫu nhiên và bài giao một đoạn. |
| B90 | Trong `PracticeAudioScorer`, thử bù dịch tông cố định cho phần hát, chọn khi tốt hơn đủ rõ. Giữ đánh giá nhịp, chỉ báo `KeyShift` theo số **nửa cung** có dấu. So điểm trên cả bè dự kiến và bè có khả năng hát nhầm để bù tông không che mất `WrongPart`. | Bản cùng giai điệu cao hơn hai nửa cung có điểm gần bản đúng tông và báo `amount = 2`; sai nốt từng đoạn không bị coi thành đổi tông. Kiểm thử thêm bản ngắn để tránh nhận nhầm. |
| B91 | Mở rộng `CreatePracticeAssignmentRequest`, `UpdatePracticeAssignmentRequest`, DTO đọc và entity với `fromMeasure`/`toMeasure` tùy chọn theo chỉ số ô nhịp ổn định. Dùng dữ liệu MusicXML từ `MusicXmlScoreConverter` để cắt tham chiếu ở cả hai điểm chấm và đo độ phủ theo đoạn. Cần thay schema. | Gửi đủ hai đầu mút, đúng thứ tự và nằm trong bản nhạc. Bài cũ chấm toàn bài. MIDI thuần chấm toàn bài, yêu cầu giao theo ô nhịp trả lỗi rõ. Chốt cách xử lý đổi đoạn sau khi đã có bản nộp và cách chọn timeline khi gắn nhiều tư liệu. |
| B94 | Chốt hợp đồng lưu ánh xạ track/bè cho MusicXML có tên mơ hồ như `P1`, gắn theo định danh track ổn định của phiên bản tư liệu. Đưa ánh xạ vào bước chọn bè của `PracticeAudioScorer`. Khi chưa map, giữ khả năng chấm và trả tín hiệu rõ về track chưa xác định bè. | Track `P1` đã map nhận ra đúng và sai bè; track chưa map không báo sai bè dựa trên phỏng đoán. Thay tệp không dùng mapping cũ sai phiên bản. Có thể cần thay schema. |
| B85 | Tách thứ tự điền gợi ý trong `RosterService` khỏi thứ tự hiển thị danh sách thiếu. Xếp nhạc cụ → Nam/Nữ trầm → Nam/Nữ cao → đơn ca, đáp ca, hỗ trợ điều phối; trong cùng tầng điền chỗ ít ứng viên hợp lệ trước. Đề xuất cấu hình ưu tiên theo kỹ năng do Admin quản lý qua `Skill`/`SaveSkillRequest`; chốt mặc định cho kỹ năng cũ và kỹ năng mới trước khi đổi schema. | Nhạc cụ luôn được xét trước, nhóm có ít ứng viên đi trước trong cùng tầng. Kết quả lặp lại ổn định, vẫn xoay vòng theo lịch phục vụ từng kỹ năng và giữ các dòng đã chốt hoặc gán tay. |

Dùng `PracticeAudioScorerTests` cho số liệu chấm, test của hai service chấm cho hợp đồng và biên quyền, `RosterServiceTests` cho thứ tự và xoay vòng.

## Đợt 3

- [x] **B86, ghép tối ưu.** Dùng Min-Cost Max-Flow theo tầng ưu tiên, tải trong lễ và lịch phục vụ theo kỹ năng. Giữ dòng tay và dòng đã khóa. Khi cùng kỹ năng có yêu cầu ở cả hai cấp, xếp toàn lễ trước phần bổ sung từng bài. Bộ thử 80 ca viên, 12 bài lấp 240/240 vị trí so với 220/240 khi chọn lần lượt.
- [x] **B95, thống kê ô nhịp.** Lưu phân tích bản hát MusicXML khi ca trưởng chấm. API `GET /api/practice-submissions/measure-statistics` chỉ tính lần nộp mới nhất đã chấm của từng người trong phạm vi, tách bè và phiên bản, ẩn ô dưới 3 người. Xem hợp đồng trong `docs/api.md`. Đã tạo migration `AddPracticeSubmissionScoreAnalysis`, chưa áp dụng vào database.

## Bàn giao và xác minh

- [ ] Sửa mô tả `KeyShift.amount` từ “số cung” thành “số nửa cung” trong `docs/api.md` và `docs/api-changelog.md` vì code hiện hành đã tính theo nửa cung. Rà thêm mô tả `Flat`/`Sharp` theo `PracticeScoreIssue`.
- [ ] Trước khi phát hành phần chấm, xác minh môi trường mục tiêu đã áp dụng migration `AddPracticeAssignmentKind` đang có. Với màu phụng vụ còn `null`, kiểm tra sau khi đồng bộ dữ liệu năm 2026 trước khi mở việc sửa code. Việc `confirm-all` sau lễ đã có quyết định giữ cho demo.
- [ ] Mỗi đợt chạy `dotnet build Harmonia.Solution.slnx` và `dotnet test`, kiểm tra các ca hồi quy nêu trên và ghi hợp đồng vào `docs/api.md`, `docs/api-changelog.md`, `docs/error-codes.md` khi có mã lỗi mới. Bàn giao cho Web/Mobile tên trường, mã lỗi và ví dụ phản hồi mà màn hình của họ cần đọc.
