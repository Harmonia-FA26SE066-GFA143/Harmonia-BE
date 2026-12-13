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

- [ ] **B99.** Trong `RosterService`, kiểm tra khóa nghiệp vụ `(SongListItemId, MemberId)` cho các dòng `Active` thuộc `SkillCategoryIds.Vocal`. Áp dụng cho thêm tay, thay người và `FillByRules`; giữ chỗ đã gán tay khi chạy lại gợi ý. Dùng phản hồi `409` kèm mã lỗi nghiệp vụ thống nhất với Web. Khi chốt toàn bộ bảng, phát hiện dữ liệu cũ vi phạm và trả `details.assignmentId` để ca trưởng sửa. Soát đường lưu đồng thời của hai yêu cầu để việc cả hai đọc cùng trạng thái không vượt qua ràng buộc.
- [ ] **B84.** Trong `SongListRepository.GetSongDefaultRequirementsAsync`, lấy thêm các bè hát bắt buộc. `SongListService.FillPersonnelRequirementsAsync` giữ nguyên chỉnh sửa cho cặp bài/vị trí đã có, kể cả khi ca trưởng đã bỏ hết yêu cầu. Tiếp tục đưa nhạc cụ lên cả buổi; lưu số lượng yêu cầu của từng bài theo ngữ nghĩa hiện tại để `RosterService.CollectNeeds` trừ phần đã bố trí cả buổi đúng một lần. Không tự điền lại các danh sách đã chốt trước đây.
- [ ] **Kiểm thử** trong `RosterServiceTests` và `SongListServiceTests`, bổ sung kiểm tra truy vấn thực khi cần. Một ca viên biết hai bè của cùng bài chỉ lấp được một chỗ, bè còn lại hiện thiếu. Đổi người và chạy lại gợi ý tôn trọng dòng gán tay. Cùng người hát ở hai bài hoặc vừa chơi nhạc cụ vừa hát vẫn hợp lệ. Bài mới lấy đủ bè bắt buộc, bài giữ lại giữ phần chỉnh tay, nhạc cụ vẫn thuộc cả buổi.

### B98 · Tiến độ tập và lịch sử cá nhân

- [ ] Trong `EventPreparationService.GetProgressAsync`, đếm những buổi đã bắt đầu thuộc ca đoàn của ca viên hoặc buổi chung của lễ. Đếm `Present`/`Late` trên đúng tập buổi đó. Trong `GetStatusAsync`, tính `AttendanceExpected = rows.Sum(r => r.RehearsalsHeld)` và giữ `RehearsalsHeld` cấp sự kiện là số buổi đã bắt đầu của cả lễ. Cập nhật mô tả trong `EventPreparationStatusDto`.
- [ ] Đối chiếu `MemberProfileService.GetMyHistoryAsync` và `LiturgicalEventRepository.GetHistoryForMemberAsync` trước khi áp dụng cùng quy tắc cho lịch sử. `ChoirMembership` có `JoinedDate` và `IsActive`, thiếu ngày rời, và `JoinedDate` bị ghi lại khi tham gia lại. Cần chốt cách tính lịch sử khi ca viên chuyển ca đoàn. Đề xuất sửa tiến độ hiện tại trước và giữ phần lịch sử ở trạng thái chờ quyết định nếu chưa có dữ liệu xác định tư cách tại thời điểm buổi tập.
- [ ] **Kiểm thử** trong `EventPreparationServiceTests` và `MemberProfileServiceTests`. Với hai ca viên thuộc hai ca đoàn và ba buổi đã bắt đầu gồm hai buổi riêng và một buổi chung, mỗi ca viên có mẫu số 2, tổng kỳ vọng là 4, tổng số buổi của lễ là 3. Kiểm tra thêm buổi tương lai, dữ liệu cũ `ChoirId = null` và ca viên chuyển ca đoàn.

### B97 → B96 · Xung đột buổi tập

- [ ] **B97.** Mở rộng truy vấn `IRehearsalRepository`/`RehearsalRepository` từ cờ xung đột sang kết quả có ca đoàn và khung giờ. `RehearsalService` giữ `409 REHEARSAL_CHOIR_TIME_CONFLICT`, bổ sung `details.choirName`, `details.startTime`, `details.endTime` cho xung đột đầu tiên theo thứ tự ổn định. Giữ quy tắc khoảng `[start, end)` và bỏ chính buổi đang sửa. Với buổi thuộc ca đoàn khác, chỉ trả dữ liệu cần giải thích trùng lịch theo quyền hiện có.
- [ ] **B96.** Dùng lại truy vấn khi `ChoirService.UpdateEventChoirsAsync` thêm ca đoàn. So buổi chung chưa kết thúc của lễ với lịch tập của ca đoàn mới, bỏ các buổi chung đang được đối chiếu với chính chúng. `PUT /api/liturgical-events/{id}/choirs` vẫn lưu thành công và trả thêm `rehearsalConflicts[]`, gồm thời gian buổi chung và ca đoàn/khung giờ bị trùng. Giữ mã trạng thái và các trường phản hồi hiện có.
- [ ] **Kiểm thử** trong `RehearsalServiceTests` và `ChoirServiceTests`. Tạo/dời buổi trùng giờ trả 409 có chi tiết, hai buổi sát nhau được phép, sửa ghi chú không đổi hành vi. Thêm ca đoàn có lịch trùng vẫn lưu và trả cảnh báo; gửi lại danh sách ca đoàn cũ không sinh cảnh báo thêm mới.

### B82 · Minh chứng kỹ năng trên Azure

- [ ] Đối chiếu log của `PUT /api/member-skills/{id}/evidence` trên Azure với giới hạn `MemberSkillsController`, `web.config` và kết quả từ `CloudinaryFileStorageService`. Web ghi nhận tệp đúng 104.857.600 byte trả 500 trên Azure và log local từng ghi Cloudinary trả 413. Hiện chưa xác minh nguyên nhân 500 trên Azure.
- [ ] Nếu gói lưu trữ nhận được dung lượng này qua upload theo từng phần, dùng khả năng sẵn có của SDK cho clip lớn. Nếu giới hạn nằm ở gói lưu trữ, chốt mức công bố theo dung lượng đã xác minh và trả `413 MEMBER_SKILL_EVIDENCE_TOO_LARGE` trước khi gửi. Upload thất bại phải giữ minh chứng cũ và không để tệp mới bị bỏ lại.
- [ ] **Kiểm thử** trong `MemberSkillServiceTests` và xác nhận lại qua đường upload trên Azure với clip nhỏ, đúng giới hạn và vượt 1 byte. Kiểm tra URL ký, quyền xem và lỗi khi thay tệp.

### B92 → B93 · Nhận xét AI khi chấm điểm

- [ ] **B92.** Đối chiếu các lần `aiComment = null` với log Gemini và timeout phía BE. Từ `GeminiPracticeScoreCommenter` qua `PracticeScoreCommentService`, giữ kết quả chấm thành công và trả thêm `aiCommentError` khi nhận xét thất bại. Tận dụng mã `AI_QUOTA_EXCEEDED` và `EXTERNAL_AI_FAILED`; chỉ tách mã timeout/cấu hình nếu tầng gọi phân biệt được đáng tin cậy. Giữ hủy yêu cầu theo `CancellationToken` và ghi log không chứa dữ liệu nhạy cảm.
- [ ] **B93.** Truyền đối tượng nhận lời từ hai điểm gọi vào `AddCommentAsync` và prompt Gemini. Luồng `PracticeAssignmentService` viết trực tiếp cho ca viên, luồng `PracticeSubmissionService` viết cho ca trưởng và nhắc đoạn nên nghe dựa trên mốc chấm. Web có thể bỏ tiêu đề tạm sau khi nối phản hồi mới.
- [ ] **Kiểm thử** trong `PracticeScoreCommentServiceTests` và các test của hai service gọi chấm. Hết quota hoặc timeout vẫn có điểm và mã lý do, thành công có nhận xét, yêu cầu bị hủy dừng đúng. Xác nhận cả hai điểm gọi truyền đúng đối tượng nhận lời.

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

- [ ] **B86, ghép tối ưu.** Thay phần điền lần lượt trong `RosterService` bằng bài toán ghép có trọng số. Giữ các dòng cố định, sức chứa một bè trên mỗi ca viên/bài và luật trùng lịch. Thứ tự mục tiêu đề xuất là giảm thiếu theo tầng ưu tiên, sau đó dùng tải trong lễ và lịch phục vụ từng kỹ năng để phá hòa. Kiểm tra tình huống thuật toán lần lượt bỏ sót một cách ghép hợp lệ, hết người thật, và dữ liệu lớn. So kết quả và thời gian xử lý trước khi thay mặc định.
- [ ] **B95, thống kê ô nhịp.** Khi chấm bài nộp, lưu kết quả theo phiên bản tham chiếu và lần nộp, gồm toàn bộ lỗi và các ô được phủ. Tổng hợp lần chấm mới nhất của mỗi ca viên theo bài tập hoặc bài hát, bè và ô nhịp. API giới hạn theo quyền xem bài, trả số ca viên có dữ liệu, số có lỗi theo loại và tỷ lệ. Chốt ngưỡng hiển thị nhóm nhỏ trước khi mở API. Cần thay schema. Kiểm thử một người nộp lại không bị đếm hai lần, ô ít người hát vẫn có mẫu số riêng, hai phiên bản bản nhạc không bị trộn và không lộ danh tính.

## Bàn giao và xác minh

- [ ] Sửa mô tả `KeyShift.amount` từ “số cung” thành “số nửa cung” trong `docs/api.md` và `docs/api-changelog.md` vì code hiện hành đã tính theo nửa cung. Rà thêm mô tả `Flat`/`Sharp` theo `PracticeScoreIssue`.
- [ ] Trước khi phát hành phần chấm, xác minh môi trường mục tiêu đã áp dụng migration `AddPracticeAssignmentKind` đang có. Với màu phụng vụ còn `null`, kiểm tra sau khi đồng bộ dữ liệu năm 2026 trước khi mở việc sửa code. Việc `confirm-all` sau lễ đã có quyết định giữ cho demo.
- [ ] Mỗi đợt chạy `dotnet build Harmonia.Solution.slnx` và `dotnet test`, kiểm tra các ca hồi quy nêu trên và ghi hợp đồng vào `docs/api.md`, `docs/api-changelog.md`, `docs/error-codes.md` khi có mã lỗi mới. Bàn giao cho Web/Mobile tên trường, mã lỗi và ví dụ phản hồi mà màn hình của họ cần đọc.
