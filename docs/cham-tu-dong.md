# Chấm tự động bản thu bài tập trong Harmonia

Ca viên dùng điểm tự động để chọn đoạn cần tập lại trước khi nộp bài. Ca trưởng nghe bản nộp, xem các mốc cần chú ý và quyết định **Đạt** hoặc **Cần sửa**. Hệ thống không tự duyệt theo ngưỡng điểm.

Harmonia so sánh bản thu với các nốt trong MIDI hoặc MusicXML để tính điểm. Gemini nhận số đo và yêu cầu bài tập để viết nhận xét. Nếu Gemini không trả được nhận xét, người dùng vẫn xem được điểm và các mốc lỗi.

[1. Giao bài](#giao) · [2. Chấm thử và nộp](#nop) · [3. Đọc điểm](#diem) · [4. Duyệt và thống kê](#duyet) · [5. Xử lý lỗi](#loi) · [6. Thuật toán](#tinh) · [7. Hiệu năng và vận hành](#test)

| Thao tác | Dữ liệu sau thao tác | Bước tiếp theo |
|---|---|---|
| Ca viên chấm thử | Trả điểm và nhận xét nếu có. Không lưu file thử hay tạo lần nộp | Thu lại hoặc chủ động nộp file đã chọn |
| Ca viên nộp bài | Lưu bản thu riêng tư, tạo `submissionId` và trạng thái `Submitted` | Ca trưởng mở hàng chờ |
| Ca trưởng gọi chấm tự động | Trả điểm, có thể lưu phân tích ô nhịp. Trạng thái duyệt vẫn giữ nguyên | Nghe lại và gửi đánh giá |
| Ca trưởng gửi đánh giá | Lưu `PracticeFeedback`, chuyển sang `Passed` hoặc `NeedsRevision`, thông báo ca viên | Ca viên đọc phản hồi và luyện lại nếu cần |

Mỗi lượt chấm thử hoặc chấm bản nộp có thể phát sinh một lượt gọi Gemini. Điểm và lời nhận xét khi chấm thử không đi kèm bản nộp. Phạm vi chấm chỉ gồm bài tập về nhà của ca viên, không bao gồm bản thu cả buổi tập của ca trưởng.

<a id="giao"></a>

## 1. Chuẩn bị bài tập trên Web

Ca trưởng quản lý bài của ca đoàn mình phụ trách. Bài chưa gắn ca đoàn cho phép mọi ca trưởng quản lý. Truy cập bản nộp ngoài phạm vi trả 404. Ca viên chỉ tự chấm bài được giao. Admin cấu hình nộp trễ và theo dõi lượt dùng AI.

1. Ca trưởng chọn ca đoàn mình quản lý, bài hát, người nhận và hạn nộp. Nếu cần chấm theo bè, kiểm tra kỹ năng hát đã duyệt của người nhận.
2. Gắn tư liệu MIDI hoặc bản nhạc tương tác MusicXML (`InteractiveScore`) đã có dữ liệu phát nốt `notes.json`. PDF, lời bài hát hay file nghe mẫu đơn lẻ chưa đủ. Khi không ghim tư liệu, backend lấy tư liệu đang hoạt động có dữ liệu phát nốt đầu tiên theo `DisplayOrder`.
3. Với MusicXML, kiểm tra từng dòng nhạc và bè. Nếu tên chung chung như “Voice 1”, gán `trackVoiceParts` qua `PUT /api/music-materials/{id}`. Mỗi cặp gồm `partId` từ timeline v2 và `skillId` của kỹ năng Vocal đang hoạt động. Gửi kèm `fileRevision` hiện tại và các trường cập nhật tư liệu. Thay file sẽ xóa ánh xạ cũ.
4. Chọn loại bài theo bảng dưới. Ghi cụ thể yêu cầu có thể nghe và kiểm tra, chẳng hạn “Hát bè Alto từ ô 9 đến 16, giữ nhịp đều ở cuối câu”. Tránh đưa thông tin cá nhân vào tiêu đề, hướng dẫn hoặc tên track vì các nội dung này có thể được gửi tới Gemini.
5. Tạo bài qua `POST /api/practice-assignments`. Với đoạn 9–16, gửi cả `fromMeasure` = 9 và `toMeasure` = 16, tính từ 1 và gồm hai đầu theo bản viết. Chỉ định `referenceMaterialId` khi có nhiều bản MusicXML phù hợp. Kiểm tra phiên bản `referenceFileRevision` trả về. MIDI chỉ chấm toàn bài.

| `kind` | Cách chấm cho cả hai luồng |
|---|---|
| `Vocal` | Chấm cao độ và nhịp cho mọi người nhận |
| `Instrument` | Chấm hợp âm và nhịp cho mọi người nhận |
| `Any` | Với `SkillGroup`, nếu người nhận chỉ khớp qua kỹ năng nhạc cụ đã duyệt thì chấm nhạc cụ. Các trường hợp còn lại chấm hát |
| `Other` | Ẩn nút chấm tự động. Vẫn cho nộp và nghe duyệt thủ công |

**Tình huống dễ nhầm** — Giao riêng cho một người chơi guitar bằng `Individual` và để `Any` sẽ chấm theo giọng hát. Chọn `Instrument` nếu mục đích là kiểm tra đệm đàn.

Trước khi có bản nộp, có thể sửa đoạn bằng `PUT /api/practice-assignments/{id}` hoặc gửi `clearPassage: true` để quay về toàn bài. Sau khi có bản nộp, thay đổi đoạn bị chặn. Nên kiểm tra bản mẫu bằng một lượt chấm thử trước khi cả nhóm nộp.

| Phạm vi chấm | Cách chọn tư liệu |
|---|---|
| Toàn bài | Bỏ cả ba trường `fromMeasure`, `toMeasure`, `referenceMaterialId`. Kiểm tra thứ tự tư liệu gắn với bài |
| Theo đoạn | Cần `1 ≤ fromMeasure ≤ toMeasure` và đúng một MusicXML hợp lệ sau khi lọc theo ID nếu có. Gửi riêng ID thiếu hai mốc sẽ bị từ chối |
| Sửa đoạn | Gửi đủ hai mốc. Nếu bỏ ID khi sửa, backend ưu tiên ID đã ghim. Không gửi `clearPassage: true` cùng thông tin đoạn mới |

<a id="nop"></a>

## 2. Ca viên thu, tự chấm và nộp trên Mobile

Các API dưới đây dùng Bearer token của đúng vai trò. `assignmentId` là ID bài tập, `submissionId` là ID của từng lần nộp. Các ID đều là GUID.

1. Mở `GET /api/practice-assignments/mine` rồi `GET /api/practice-assignments/mine/{assignmentId}`. Đọc yêu cầu, kiểm tra đoạn tập, hạn và `canSubmit`. Chấm thử vẫn được khi đã qua hạn hoặc đã đạt.
2. Nghe đúng bè và đoạn mẫu. Nên đeo tai nghe để nhạc nền không lọt vào micro. Thu riêng một giọng hoặc phần đệm, nghe lại để phát hiện im lặng, mất tiếng và tiếng rè.
3. Gọi `POST /api/practice-assignments/mine/{assignmentId}/score` với `multipart/form-data`, trường `file`. Chấp nhận `.wav`, `.mp3`, `.m4a`, `.mp4` tối đa 100 MiB. Giữ file trên thiết bị nếu định nộp sau khi xem điểm.
4. Đọc độ phủ trước, kiểm tra đúng bè, sau đó nghe lại các khoảng trong `issues`. Có thể thu lại và chấm thử. Nếu thiếu lời AI nhưng đã có điểm, vẫn có thể nộp.
5. Khi `canSubmit` cho phép, gửi lại **file đã chọn** đến `POST /api/practice-assignments/{assignmentId}/submissions`. Có thể kèm `durationSeconds` từ 1 đến 3600 để hiển thị. Chỉ báo nộp thành công sau khi nhận bản nộp có ID, `attemptNo` và `status`.
6. Xem lịch sử qua `GET /api/practice-submissions/mine?assignmentId={assignmentId}`. Mỗi lần nộp tạo bản mới. Sau `Passed` không thể nộp thêm. Quá hạn chỉ nộp được nếu Admin cho phép qua `Practice.AllowLateSubmission`.

Giới hạn 100 MiB áp dụng cho từng file ở cả hai API tải lên. Controller dành thêm 1 MiB cho phần bao multipart. Yêu cầu vượt 101 MiB có thể bị máy chủ chặn trước khi ứng dụng trả mã lỗi nghiệp vụ.

### Ví dụ gọi thử bằng PowerShell

Dùng môi trường thử đã chạy API. Đặt `$assignmentId`, `$memberToken` trong phiên làm việc và chọn một file WAV có sẵn. Ví dụ này chỉ chấm thử, có thể sử dụng hạn mức Gemini. Để curl tự tạo multipart boundary.

```powershell
$baseUrl = "http://localhost:5259/api"
curl.exe -sS -H "Authorization: Bearer $memberToken" -F "file=@alto.wav" "$baseUrl/practice-assignments/mine/$assignmentId/score"
```

<a id="diem"></a>

## 3. Đọc kết quả và chọn đoạn cần tập lại

Ví dụ minh họa phản hồi HTTP 200 khi Gemini hết hạn mức.

```json
{
  "recordingKind": "Vocal",
  "score": 75,
  "pitchScore": 80,
  "rhythmScore": 90,
  "chordScore": null,
  "coveragePercent": 90,
  "trackName": "Alto",
  "matchedTrackName": null,
  "isTrackVoicePartUnknown": false,
  "issues": [
    { "startSeconds": 12.4, "endSeconds": 17.2, "kind": "Flat", "amount": 0.6 }
  ],
  "aiComment": null,
  "aiCommentError": "AI_QUOTA_EXCEEDED"
}
```

Ca viên nghe lại từ giây 12,4 đến 17,2 của **bản thu**, đối chiếu bè Alto rồi tập riêng câu bị thấp trung bình 0,6 nửa cung. Điểm 75 đến từ `(80 × 0,70 + 90 × 0,30) × 0,90 = 74,7` làm tròn. Kiểm tra thêm đoạn đầu và cuối vì bản thu chỉ khớp 90% khung tham chiếu.

| Chỉ số | Diễn giải |
|---|---|
| `score` | Thang 0–100. Hát lấy 70% cao độ + 30% nhịp. Đệm lấy 60% hợp âm + 40% nhịp. Cả hai nhân với tỷ lệ phủ trước khi làm tròn. Dùng số server trả vì từng thành phần hiển thị cũng đã làm tròn |
| `coveragePercent` | Phần trăm khung tham chiếu ghép được trong phạm vi giao. Độ phủ thấp có thể kéo điểm xuống dù hát đúng một đoạn ngắn |
| `pitchScore` | Bỏ qua quãng tám. Khung lệch đến 0,5 nửa cung được 1 điểm, trên 0,5 đến 1 được 0,5 điểm, trên 1 được 0 điểm. Lấy trung bình rồi nhân 100. Với nhạc cụ, trường này và `trackName` là `null` |
| `chordScore` | So gốc và trưởng/thứ trên các track gộp lại. Không phân biệt thế đảo, hợp âm 7 hay sus. Với giọng hát, trường này là `null` |
| `rhythmScore` | Đo độ đều trong và giữa các đoạn khoảng 5 giây. Duy trì tempo khác mẫu một cách ổn định vẫn có thể được điểm nhịp cao |

**Kiểm tra bè trước khi kết luận hát sai.** Backend ưu tiên ánh xạ bè, sau đó nhận diện tên track theo kỹ năng đã duyệt và phạm vi giao. Nếu không ghép được bè dự kiến, hệ thống có thể chọn track khớp nhất. Khi `isTrackVoicePartUnknown` bật, cần kiểm tra ánh xạ trước khi diễn giải điểm theo bè.

`issues` hiển thị tối đa 5 lỗi nổi bật. Dùng `startSeconds` và `endSeconds` để tua bản thu. Danh sách rỗng không đảm bảo toàn bài hoàn hảo.

| `kind` | Đơn vị của `amount` và cách xử lý |
|---|---|
| `Flat` / `Sharp` | Số nửa cung thấp / cao trung bình từ 0,4. Nghe nốt chuẩn rồi hát lại chậm |
| `Rushing` / `Dragging` | % nhanh / chậm so với mẫu từ 20%. Kiểm tra xem tempo thay đổi đột ngột hay cả bài chủ ý đổi tốc độ |
| `WrongChord` | % hợp âm sai trong đoạn từ 40%. Kiểm tra nốt gốc và trưởng/thứ |
| `Stopped` | Số giây ngừng đệm từ 1 giây khi mẫu vẫn vang. Kiểm tra cả khả năng mất tiếng |
| `KeyShift` | Số nửa cung chuyển tông toàn bài, dương là cao hơn. Xác nhận tông ca trưởng đã chọn trước khi yêu cầu thu lại |
| `WrongPart` | Chênh lệch điểm khi bè khác cao hơn ít nhất 15 điểm và điểm cao độ bè đó đạt ít nhất 60. So `matchedTrackName` với `trackName` và nghe lại hai bè |

Khi có `aiComment`, hiển thị riêng 2–3 câu gợi ý tiếng Việt. Gemini không nghe file gốc nên lời này không đủ để kết luận về phát âm, lời bài hát, âm sắc hay kỹ thuật lấy hơi.

<a id="duyet"></a>

## 4. Ca trưởng nghe và duyệt trên Web

Ca trưởng có thể chấm lại bản cũ hoặc bản đã duyệt trong phạm vi quản lý. Điều kiện “mới nhất và đang Submitted” áp dụng khi gửi đánh giá lần đầu qua `/feedback`. Chấm lại không đổi quyết định đã gửi.

1. Mở `GET /api/practice-submissions?status=Submitted` hoặc danh sách theo bài tại `GET /api/practice-assignments/{assignmentId}/submissions`. Mặc định xem lần mới nhất. Kiểm tra số lần nộp trước khi phản hồi.
2. Gọi `GET /api/practice-submissions/{submissionId}` ngay trước khi nghe. Nếu `audioUrl` hết hạn, tải lại chi tiết để có URL ký mới.
3. Gọi `POST /api/practice-submissions/{submissionId}/score` không kèm body. Backend đọc bản thu đã lưu. Đối chiếu kết quả với yêu cầu bài và nghe các mốc lỗi. Có thể duyệt thủ công nếu chấm tự động không khả dụng.
4. Gửi `POST /api/practice-submissions/{submissionId}/feedback` cho lần mới nhất còn `Submitted`. Chỉ chấp nhận `Passed` hoặc `NeedsRevision`. Nhận xét tối đa 1.000 ký tự, bắt buộc khi yêu cầu sửa. Có thể duyệt sau hạn.

```json
{
  "result": "NeedsRevision",
  "comment": "Nhịp khá đều. Hãy nghe lại bè Alto ở giây 12–17, tập chậm câu này rồi thu lại đoạn 9–16."
}
```

5. Kiểm tra trạng thái mới và `feedbacks`. Ca viên nhận thông báo `PracticeFeedback` và mở `GET /api/practice-submissions/mine/{referenceId}` với ID bản nộp. Nếu cần bổ sung nhận xét sau duyệt, dùng `POST /api/practice-submissions/{submissionId}/comments` với `comment` và `result` tùy chọn. Chỉ đổi kết quả ở lần nộp mới nhất.

### Dùng thống kê ô nhịp để lên kế hoạch tập chung

Khi ca trưởng chấm thành công bản hát MusicXML, backend lưu thời điểm, tư liệu, phiên bản và phân tích nếu xác định được bè và ô nhịp. Chấm lại thay phân tích cũ. Dữ liệu phân tích nội bộ không xuất hiện trong JSON điểm. Không có bước tự lưu lời Gemini thành phản hồi chính thức.

Gọi `GET /api/practice-submissions/measure-statistics` theo một trong hai cách.

- Một bài tập dùng `assignmentId` và `skillId` của bè.
- Gộp nhiều bài tập cùng bài hát dùng `songId`, `materialId`, `fileRevision` và `skillId`.

Mỗi người đóng góp lần nộp mới nhất đã chấm phù hợp bè và phiên bản. Mỗi ô cần ít nhất 3 người hát khớp. Ví dụ ô 12 có 6 trong 10 người gặp lỗi thì `errorRate` là 60%. Một người có thể vừa thấp vừa chậm nên không cộng số lỗi từng loại để suy ra số người. `WrongPart` và `KeyShift` không tính vào lỗi cục bộ.

Nếu nhận `200` với `measures: []`, kiểm tra số người thực sự hát từng ô, ánh xạ bè, phiên bản và việc ca trưởng đã gọi chấm hay chưa. Bản cũ có thể cần chấm lại. Chấm thử, MIDI, nhạc cụ và giọng hát chưa xác định bè đều không đóng góp.

### Dữ liệu lưu và ví dụ thống kê

Khi ca trưởng chấm thành công bản hát MusicXML, `PracticeSubmission` ghi `ScoredAt` (UTC), `ScoreMaterialId`, `ScoreFileRevision`. Hai trường `ScoreVoiceSkillId` và `ScoreAnalysisJson` có thể rỗng khi không xác định được duy nhất một kỹ năng bè hoặc thiếu dữ liệu ô nhịp. Phân tích chứa các ô đã khớp và lỗi trước khi giới hạn 5 lỗi hiển thị. Điểm tổng, điểm thành phần và lời AI chỉ trả trong phản hồi chấm.

Sau khi lọc theo quyền, bài tập hoặc bài hát, tư liệu, phiên bản và bè, hệ thống nhóm theo ca viên và chọn `submittedAt` mới nhất, sau đó xét `attemptNo` và ID giảm dần. Chấm lại bản cũ không đẩy bản đó lên trước bản mới đã chấm. Nếu bản mới chưa có phân tích phù hợp, bản trước vẫn có thể được tính.

Ví dụ ô 12 có 4 người hát thấp và 3 người hát chậm, trong đó 1 người gặp cả hai lỗi. Có 6 người cần tập lại trên 10 người hát qua ô.

```json
{
  "skillName": "Alto",
  "fileRevision": 2,
  "minimumMemberCount": 3,
  "measures": [
    {
      "measure": 12,
      "coveredMemberCount": 10,
      "affectedMemberCount": 6,
      "errorRate": 60,
      "issues": { "flat": 4, "dragging": 3 }
    }
  ]
}
```

Mỗi người chỉ được tính một lần cho mỗi loại lỗi trên mỗi ô. `errorRate` bằng 100 × số người mắc lỗi / số người hát qua ô, làm tròn đến hai chữ số thập phân.

<a id="loi"></a>

## 5. Xử lý sự cố theo dấu hiệu

| HTTP và mã | Hành động |
|---|---|
| 200 · `aiCommentError = AI_QUOTA_EXCEEDED` | Gemini trả 429. Giữ điểm và các mốc nghe lại, báo tạm hết hạn mức. Tránh gọi chấm liên tục |
| 200 · `aiCommentError = EXTERNAL_AI_FAILED` | Giữ điểm, cho phép tiếp tục. Kiểm tra thời gian chờ, kết nối, model và cảnh báo của dịch vụ Gemini |
| 400 · `PRACTICE_AUDIO_REQUIRED` / `PRACTICE_AUDIO_TYPE_NOT_ALLOWED` | Kiểm tra trường multipart `file`, dung lượng khác 0 và đúng đuôi. Xuất lại âm thanh đúng định dạng |
| 413 · `PRACTICE_AUDIO_TOO_LARGE` | Giảm dung lượng xuống tối đa 100 MiB, giữ đủ đoạn cần chấm |
| 400 · `PRACTICE_PASSAGE_INVALID` | Kiểm tra đủ hai đầu mút, thứ tự, giới hạn ô và tư liệu MusicXML thuộc bài |
| 404 · `MEMBER_NOT_FOUND`, `PRACTICE_ASSIGNMENT_NOT_FOUND` hoặc `PRACTICE_SUBMISSION_NOT_FOUND` | Kiểm tra hồ sơ, đúng loại ID, người nhận và phạm vi ca đoàn của tài khoản |
| 409 · `PRACTICE_REFERENCE_CHANGED` | Tư liệu ghim đã đổi hoặc không còn khả dụng. Nếu chưa có bản nộp, chọn lại đoạn với phiên bản đúng. Khi đã có bản nộp, nghe duyệt thủ công hoặc giao bài mới |
| 422 · `PRACTICE_REFERENCE_MISSING` | Kiểm tra tư liệu đang hoạt động và dữ liệu nốt phát được. Thống kê yêu cầu MusicXML |
| 422 · `PRACTICE_AUDIO_UNREADABLE` | Nghe thử file, kiểm tra codec, độ dài có tiếng và môi trường giải mã. Thử lại với WAV có giọng hoặc phần đệm rõ |
| 422 · `PRACTICE_SCORING_NOT_APPLICABLE` | Bài `Other` dùng quy trình nghe và nhận xét thủ công |
| 502 · `EXTERNAL_STORAGE_FAILED` | Kiểm tra khả năng truy cập kho file, bản mẫu và bản nộp. Lỗi tải dữ liệu có thể xảy ra trước khi gọi Gemini |
| 409 · `PRACTICE_SUBMISSION_CONFLICT` / `PRACTICE_SUBMISSION_SUPERSEDED` / `PRACTICE_SUBMISSION_ALREADY_REVIEWED` | Tải lại danh sách và trạng thái mới nhất trước khi nộp hoặc duyệt tiếp. Tránh gửi lại yêu cầu cũ |
| 409 · `PRACTICE_ASSIGNMENT_HAS_SUBMISSIONS` | Tạo bài khác nếu cần đổi đoạn sau khi có người nộp |
| 409 · `PRACTICE_SUBMISSION_PAST_DUE` / `PRACTICE_SUBMISSION_ALREADY_PASSED` | Kiểm tra hạn, cấu hình nộp muộn và kết quả. Chấm thử thành công không mở quyền nộp |
| 409 · `PRACTICE_SUBMISSION_NOT_REVIEWED` | Gửi đánh giá đầu tiên qua `/feedback` trước khi dùng `/comments` |

<a id="tinh"></a>

## 6. Thuật toán chấm tự động

### Chuẩn bị bản thu và bản mẫu

Khi ca viên chấm thử, bộ chấm đọc luồng âm thanh gửi trong yêu cầu. Khi ca trưởng chấm bản nộp, backend tải bản thu riêng tư từ kho lưu trữ. Nếu cần tải cả bản thu và `notes.json`, hai lượt tải chạy song song.

Mỗi tiến trình dành tối đa 32 MiB cho bộ nhớ đệm (cache) của bản mẫu. Mỗi mục hết hạn sau tối đa 10 phút.

| Dữ liệu dùng lại | Cách xác định đúng bản mẫu |
|---|---|
| Nốt gốc trong `notes.json` | ID tư liệu, phiên bản file, ID dữ liệu nốt và mã băm khi có |
| Cao độ của từng bè | Khóa nốt gốc, hai mốc ô nhịp và ID track |
| Hợp âm đệm | Khóa nốt gốc và hai mốc ô nhịp. Hệ thống gộp mọi track để tính chroma |

Bộ chấm xác định lại bè của ca viên ở mỗi yêu cầu. Khi ca trưởng sửa ánh xạ bè, hệ thống vẫn dùng được các khung cao độ đã tính cho track đó. Cache không chứa bản thu, điểm cá nhân hay lời Gemini.

### Ghép các khung âm thanh

1. Khi giao một đoạn, backend giữ phần nốt giao với cửa sổ thời gian của đoạn, cắt các nốt ở hai biên và đưa đầu đoạn về giây 0. Mốc lỗi trả về vẫn theo thời gian bản thu.
2. Sau khi giải mã về mono 16 kHz, bộ chấm lấy một khung mỗi 100 ms và bỏ khung im lặng. Cả hai chế độ cần ít nhất 20 khung hợp lệ (khoảng 2 giây) và giữ tối đa 3.000 khung.
3. DTW (Dynamic Time Warping) ghép các khung dù tốc độ trình diễn thay đổi. Bản thu có thể bắt đầu và kết thúc ở giữa mẫu. Độ phủ bằng số khung mẫu **khác nhau** được ghép chia cho tổng số khung mẫu có tiếng trong phạm vi chấm. Hát lặp một câu không bù được phần còn thiếu.

Với WAV, bộ chấm dự trù dung lượng theo thời lượng file và đọc trực tiếp vùng nhớ chứa các mẫu mono. DTW dùng lại bộ đệm truy vết qua `ArrayPool`. Khi nhiều khung mẫu liên tiếp có cùng cao độ hoặc cùng vector chroma, bộ chấm chỉ tính khoảng cách một lần cho mỗi hàng. DTW vẫn xét từng ô để giữ đúng mốc thời gian và độ phủ.

### Giọng hát, chuyển tông và sai bè

YIN ước tính cao độ giọng đơn. Thuật toán dừng tìm khi xác định được cực tiểu đầu tiên dưới ngưỡng và có đủ điểm lân cận để nội suy. Nếu CPU hỗ trợ SIMD, bộ chấm tính đồng thời nhiều hiệu bình phương. Trên máy khác, bộ chấm tính lần lượt từng giá trị.

- **Chọn bè.** Bộ chấm xét tuần tự từng track. Mỗi track mẫu lấy nốt cao nhất đang vang ở giữa khung. Nên tách từng bè thành track riêng. Nếu có nhiều track khớp kỹ năng của ca viên, lấy track có điểm tổng cao nhất trong nhóm đó.
- Từ 30 khung hát và 3 lớp cao độ khác nhau, hệ thống thử dịch từ −5 đến +6 nửa cung trên mẫu lấy mỗi 4 khung. Ứng viên cần đạt tích điểm cao độ và độ phủ từ 0,55 và cải thiện ít nhất 0,20 so với tông gốc.
- Khi căn lại toàn bộ, chỉ giữ chuyển tông nếu phủ ít nhất 55%, điểm cao độ tăng ít nhất 20 điểm phần trăm và ít nhất 65% khung lệch tối đa 0,3 nửa cung. Điểm tính sau bù tông nên điểm cao vẫn có thể kèm `KeyShift`.
- Nếu bè dự kiến khớp sau chuyển tông nhưng một bè khác đã nhận diện khớp tông gốc với tổng từ 80, cao độ từ 85 và hơn bè dự kiến ở tông gốc ít nhất 15 điểm, ưu tiên cảnh báo sai bè. Khi có `WrongPart`, điểm trả về vẫn là điểm bè dự kiến. Track chưa xác định bè không được dùng làm bằng chứng hát nhầm.
- Với `Flat` và `Sharp`, chỉ tính trung bình các cặp lệch tối đa 2 nửa cung và phải còn ít nhất một nửa số cặp trong đoạn. Một nốt sai hẳn vẫn làm giảm điểm cao độ.

### Nhạc cụ

Bộ chấm dùng lại bộ đệm FFT cho các khung âm thanh. Phép biến đổi FFT trên 4.096 mẫu gom năng lượng từ 80 đến 2.000 Hz thành 12 lớp cao độ (chroma). Bộ chấm gộp các track mẫu, thử 12 tông và bù chuyển tông khi độ tương đồng cải thiện ít nhất 0,05. DTW dùng khoảng cách cosine. Mỗi khung được so với 24 hợp âm ba trưởng/thứ, cần độ tương đồng ít nhất 0,6.

Điểm hợp âm là tỷ lệ khớp trong các cặp có hợp âm mẫu nhận diện được. Nếu không có cặp đủ điều kiện, điểm hợp âm bằng 0. Cảnh báo `WrongChord` cần ít nhất 5 cặp đủ điều kiện trong đoạn. Với bản độc tấu từng nốt hoặc mẫu chỉ có giai điệu, ca trưởng nên nghe lại trước khi kết luận.

### Nhịp

Bộ chấm xét thời điểm vào nốt hoặc đổi hợp âm. Mỗi đoạn 5 giây theo mẫu cần ít nhất 1 giây bản thu và 3 mốc trải trên ít nhất 2 giây mẫu. Nếu không có đoạn đủ điều kiện, hệ thống xét cả bản. Dưới 2 mốc thì điểm nhịp bằng 0.

| Thành phần | Cách tính |
|---|---|
| Độ đều trong đoạn | Khớp đường thẳng giữa thời gian mẫu và bản thu. Sai số RMS trung bình đến 0,08 giây được trọn điểm, giảm tuyến tính về 0 ở 0,38 giây |
| Độ ổn định giữa các đoạn | Đo độ lệch RMS của tỷ số độ dốc từng đoạn so với trung vị. Đến 10% được trọn điểm, giảm tuyến tính về 0 ở 50% |
| Điểm nhịp | Nhân hai hệ số trên (mỗi hệ số từ 0 đến 1) rồi nhân 100 |

Ví dụ hát đều nhưng cần 6,5 giây cho mỗi 5 giây mẫu có thể nhận `Dragging` 30% mà vẫn đạt điểm nhịp cao. Con số 30% đo thời gian kéo dài thêm so với mẫu.

<a id="test"></a>

## 7. Hiệu năng, vận hành và kiểm thử

### Thời gian từ lúc gửi bản thu đến khi thấy điểm

Cả hai API chấm đều đợi bước tạo nhận xét kết thúc trước khi trả điểm. Nếu phân tích âm thanh thất bại, backend trả lỗi ngay và bỏ qua Gemini. Khi người dùng phải chờ lâu, hãy đối chiếu thời gian trên thiết bị với các dòng log của cùng yêu cầu.

| Dòng log | Thời gian được đo | Cách đọc |
|---|---|---|
| `Practice scoring downloads` | Tải dữ liệu phía server | Xem `CacheHit` để biết có dùng lại dữ liệu nốt hay không. Hai lượt tải song song có thể trùng thời gian |
| `Practice scoring: decode` | Giải mã, đọc bản mẫu và phân tích | So sánh `DecodeMs`, `ReferenceMs` và `AnalysisMs` theo định dạng, độ dài bản thu và số bè |
| `Practice score comment took` | Tạo nhận xét Gemini | Nếu phần này chiếm nhiều thời gian, tối ưu DTW chỉ rút ngắn được phần phân tích |

Đo riêng chấm thử trên Mobile và chấm bản nộp trên Web. Thời gian tải file lên từ thiết bị, truy vấn dữ liệu và trả phản hồi có thể nằm ngoài các mốc trên. So sánh trung vị và phân vị 95% khi một người chấm và khi nhiều người chấm đồng thời. Tách lượt có cache và lượt phải tải mẫu.

<a id="hieu-nang"></a>

### Hiệu năng của bộ chấm

Bảng so sánh hai phiên bản trên ba mẫu WAV giả lập. Mỗi ô có mũi tên trình bày **bản đối chiếu → bản hiện hành**. Phép đo dùng dữ liệu mẫu trong bộ nhớ, chưa tính thời gian truyền file qua mạng và gọi Gemini.

| Mẫu thu | Thời gian trung vị (ms) | Giảm | Cấp phát mỗi lượt (MB) | Kết quả cả hai bản |
|---|---:|---:|---:|---|
| Hát 60 giây, 4 bè | 268,3 → 174,6 | 34,9% | 14,37 → 5,58 | 99/100, phủ 99% |
| Hát 180 giây, 4 bè, tăng 2 nửa cung | 1.249,95 → 674,45 | 46,0% | 50,45 → 15,42 | 100/100, phủ 100%, `KeyShift` +2 |
| Đệm đàn 60 giây | 228,6 → 161,6 | 29,3% | 13,44 → 4,95 | 87/100, phủ 87% |

**Điều kiện đo.** Bản đối chiếu `075a8e0` và bản `5d1abae` chạy xen kẽ qua `ScoreAsync` trong cùng tiến trình Release, mỗi bản có cache riêng. Với mỗi mẫu, mỗi bản chạy hai đợt, mỗi đợt 10 lượt và bỏ 3 lượt đầu. Bảng dùng trung vị 14 lượt còn lại. Cấu hình `DOTNET_PROCESSOR_COUNT=1` để .NET nhận một CPU logic. Kết quả có thể khác trên Azure hoặc khi chấm file nén.

Hai bản trả cùng điểm, độ phủ, bè và cảnh báo trên cả ba mẫu. Lượng cấp phát đo bằng `GC.GetAllocatedBytesForCurrentThread` giảm 61–69%. Chỉ số này không đo mức RAM tối đa của máy chủ.

### Đánh giá phương án giảm thời gian chờ

Nếu thời gian chờ tăng, xác định bước chiếm nhiều thời gian nhất trước khi chọn cách xử lý. Các phương án dưới đây cần được thử nghiệm trước khi triển khai.

| Dấu hiệu | Phương án cần đánh giá | Điều kiện cần kiểm tra |
|---|---|---|
| Gemini phản hồi chậm | Trả điểm trước, tạo nhận xét nền và gửi qua SignalR | FE ghép đúng lượt chấm, xác thực người nhận, xử lý mất kết nối và mất hàng đợi khi khởi động lại |
| Cùng bản thu được chấm nhiều lần | Gộp yêu cầu trùng đang chạy | Kiểm tra quyền, bản thu, phiên bản mẫu, đoạn, bè, loại bài và nội dung yêu cầu |
| CPU quá tải | Giới hạn lượt đồng thời và đo tác động của việc chấm nhiều bè song song | Theo dõi cả thời gian chờ và số lượt hoàn thành mỗi phút |
| DTW chiếm phần lớn thời gian | Thử thu hẹp vùng tìm kiếm hoặc căn từ thô đến chi tiết | So sánh độ phủ, mốc lỗi, thống kê ô nhịp và khả năng nhận ra sai bè, chuyển tông hoặc hát từ giữa bài |

### Cấu hình và theo dõi dịch vụ

- **Giải mã** — WAV được đọc trực tiếp. Các định dạng khác phụ thuộc Windows Media Foundation. Trên máy chủ ngoài Windows, dùng WAV để kiểm thử. Bộ chấm giải mã tối đa khoảng 10 phút đầu. Nên chia bài dài thành đoạn ngắn.
- **Gemini** — Kiểm tra sự hiện diện của `Gemini__ApiKey` và `Gemini__Model` ở cấu hình môi trường. Cả hai bắt buộc khi khởi động. Dịch vụ gửi số đo, tên track, lỗi, tiêu đề và hướng dẫn qua một lần gọi văn bản, không đính kèm âm thanh hay trường định danh ca viên. Thời gian chờ HTTP cho Gemini là 20 giây, không phải giới hạn của toàn bộ yêu cầu. Model dự phòng trích lời không áp dụng cho chấm bài.
- **Theo dõi** — Admin xem từng lượt qua `GET /api/reports/ai-usage-logs?fromDate=2026-12-01&toDate=2026-12-14&feature=PracticeScoreComment`. Dùng `GET /api/reports/ai-usage` với cùng bộ lọc và `groupBy=Month` để tổng hợp. Ngày theo giờ Việt Nam. Chi phí chỉ là ước tính. Lỗi trước khi nhận phản hồi HTTP có thể không tạo dòng log. Không suy ra số bài nộp từ số lượt AI.
- **Báo lỗi** — Ghi thời điểm kèm múi giờ, môi trường, vai trò, endpoint, ID bài và lần nộp nếu có, phiên bản tư liệu, loại bài, đuôi file, dung lượng, HTTP, mã lỗi và bước tái hiện. Không đính kèm token, API key, URL ký hay bản thu riêng tư vào phiếu lỗi.

### Kiểm tra nghiệm thu

| Thao tác thử | Kết quả cần thấy |
|---|---|
| Chấm thử WAV đúng bè rồi mở lịch sử | Có điểm, số lần nộp giữ nguyên |
| Nộp cùng WAV, ca trưởng gọi chấm tự động | Có lần nộp mới, vẫn `Submitted` đến khi gửi feedback |
| Giao `Instrument` rồi thử bản đệm | Có `chordScore`, `pitchScore` và `trackName` đều null |
| Mô phỏng Gemini hết hạn mức hoặc timeout bằng test double | HTTP 200 có điểm và mã lỗi nhận xét tương ứng |
| Thử bài `Other` | Chấm tự động trả 422, vẫn nộp và duyệt được nếu đủ điều kiện |
| Yêu cầu sửa, nộp lại trong hạn rồi duyệt đạt | `attemptNo` tăng, ca viên nhận phản hồi, không thể nộp thêm sau khi đạt |
| Chấm 3 ca viên cùng bè, cùng phiên bản MusicXML và cùng hát qua một ô | Ô đủ dữ liệu xuất hiện trong thống kê. Chấm lại một bản không làm tăng số người |

### Kiểm thử tự động

Chạy từ thư mục gốc khi đã có các gói phụ thuộc. Bộ kiểm thử xác minh chức năng, bao gồm đổi đoạn, đổi ánh xạ bè và chấm bản đệm chuyển tông khi có cache. Các lệnh này không chạy phép đo hiệu năng.

```powershell
dotnet build Harmonia.Solution.slnx -c Release --no-restore
dotnet test Harmonia.Solution.slnx -c Release --no-build --filter "FullyQualifiedName~Practice"
```

### Nơi tra cứu khi bảo trì

- [Hợp đồng API, mục 7 và báo cáo AI](api.md) · [Mã lỗi](error-codes.md)
- [Chấm thử và nộp](../src/Harmonia.Application/Services/PracticeAssignmentService.cs) · [Chấm bản nộp và thống kê](../src/Harmonia.Application/Services/PracticeSubmissionService.cs)
- [Phân tích giọng hát](../src/Harmonia.Infrastructure/ExternalServices/PracticeAudioScorer.cs) · [Phân tích hợp âm](../src/Harmonia.Infrastructure/ExternalServices/PracticeAudioScorer.Chords.cs)
- [Nhận xét và ghi lượt sử dụng](../src/Harmonia.Application/Services/PracticeScoreCommentService.cs) · [Dữ liệu gửi Gemini](../src/Harmonia.Infrastructure/ExternalServices/GeminiPracticeScoreCommenter.cs)
- [Test thuật toán](../test/Harmonia.Infrastructure.Tests/PracticeAudioScorerTests.cs) · [Test nhận xét](../test/Harmonia.Application.Tests/PracticeScoreCommentServiceTests.cs) · [Test API bản nộp](../test/Harmonia.API.Tests/PracticeSubmissionsEndpointsTests.cs)
