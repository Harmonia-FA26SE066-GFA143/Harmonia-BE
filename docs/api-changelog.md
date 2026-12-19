# Changelog hợp đồng API

Những thay đổi Web và Mobile cần biết, mới nhất ở trên. Chi tiết từng endpoint ở `api.md`, mã lỗi ở `error-codes.md`.

## Quy ước

- **Thay đổi phá vỡ** (breaking): bỏ hoặc đổi tên endpoint / trường, đổi kiểu hay ý nghĩa của trường, thêm trường
  **bắt buộc** vào request, siết quyền (role cũ bị 403/404), đổi mã lỗi đang trả. Ghi rõ **[Phá vỡ]** và báo nhóm FE
  trước khi merge.
- **Không phá vỡ**: thêm endpoint, thêm trường vào response, thêm trường tuỳ chọn vào request, thêm mã lỗi mới cho tình
  huống trước đây chưa có. FE bỏ qua trường lạ, hiển thị câu chung cho mã lạ.
- Mỗi PR đổi hợp đồng thêm một dòng vào mục ngày tương ứng ở đây, cùng PR cập nhật `api.md` / `error-codes.md`.

## 2026-12-19

- Không phá vỡ — Thêm `isRhythmAvailable` cho kết quả chấm thử và chấm bản nộp. Khi bằng `false`, hiển thị “Chưa đủ dữ liệu” thay cho điểm nhịp. Giọng hát được chấm nhịp theo từng đoạn đủ tin cậy.

- Không phá vỡ — Chấm bản thu giọng hát và nhạc cụ tính `Rushing`/`Dragging` theo tốc độ so với mẫu, bỏ cảnh báo tốc độ cho đoạn dừng hoặc khớp thiếu tin cậy. Giữ nguyên cấu trúc phản hồi.

## 2026-12-15

### [Phá vỡ]

- Web ca trưởng và mobile hỗ trợ bè hát và nhạc cụ ở cả hai phạm vi. Bài mới giữ nhu cầu nhạc cụ theo bài.
  Bỏ bốn lỗi giới hạn phạm vi. Khi thêm, thay hoặc chốt, trùng kỹ năng vẫn trả 409 `ROSTER_ASSIGNMENT_DUPLICATE`,
  khác bè hoặc khác nhạc cụ chồng lấn trả 409 `ROSTER_ASSIGNMENT_VOCAL_CONFLICT` hoặc `ROSTER_ASSIGNMENT_INSTRUMENT_CONFLICT`.
  Web hiển thị `hasRoleConflict` khi xếp tay vừa đàn vừa hát. Gợi ý tránh kiêm nhiệm này, tính tải theo số bài
  và trừ người thực tế đã đảm nhiệm cả lễ khi tính thiếu theo bài. Không đổi route, quyền hay request.

## 2026-12-14

### Không phá vỡ

- Mobile · Tăng giới hạn file bản thu từ 20 MB lên 100 MB (104.857.600 byte) cho cả `POST /api/practice-assignments/{id}/submissions` và `POST /api/practice-assignments/mine/{id}/score`. Giữ nguyên định dạng và mã lỗi `PRACTICE_AUDIO_TOO_LARGE`.

- `POST /api/practice-assignments/mine/{id}/score` và `POST /api/practice-submissions/{id}/score` cùng dùng cách viết trung lập cho `aiComment` để ca viên và ca trưởng đều dễ đọc. Chi tiết theo thời gian vẫn nằm trong `issues`.

## 2026-12-13

### Phá vỡ

- **[Phá vỡ] B99/B84** — Bè Vocal chỉ khai theo bài. Web ca trưởng cần loại Vocal khỏi yêu cầu toàn lễ
  (`400 PERSONNEL_REQUIREMENT_VOCAL_SONG_ONLY`). Thêm, thay, gợi ý có dòng cố định hoặc chốt phân công Vocal
  toàn lễ trả `409 ROSTER_ASSIGNMENT_VOCAL_SONG_ONLY`. Gỡ dòng cũ trước khi xếp lại.
- **[Phá vỡ] B98** — Lịch sử cá nhân và tiến độ dùng khoảng tham gia ca đoàn tại thời điểm bắt đầu buổi tập.
  Cần áp dụng migration `AddChoirMembershipHistory` trước khi triển khai. Không suy đoán ngày rời của dữ liệu cũ.
- **[Phá vỡ] B82** — Khi minh chứng đang chờ duyệt bị thay đồng thời, upload, duyệt hoặc từ chối có thể trả
  `409 CONFLICT`. Mobile và Web cần tải lại bản khai trước khi thao tác lại. Duyệt hàng loạt trả mã theo từng dòng.
- **[Phá vỡ] B89–B90** — Cả hai API chấm bản thu nhân điểm tổng với `coveragePercent / 100` trước khi làm tròn. Các
  điểm thành phần vẫn theo thang 0–100. Bản hát lệch tông đủ rõ có thể được chấm sau khi bù tông và trả `KeyShift`
  theo số nửa cung có dấu.
- **[Phá vỡ] B99** — Một ca viên chỉ giữ một bè hát trong cùng bài. Thêm, thay người hoặc chốt bảng có dòng vi phạm trả
  `409 ROSTER_ASSIGNMENT_DUPLICATE`. Khi chốt, `details.assignmentId` chỉ dòng cần sửa. Gợi ý bỏ bè trùng và báo thiếu nếu hết người.
- **[Phá vỡ] B98** — Tiến độ từng ca viên chỉ đếm buổi chung và buổi của ca đoàn mình. `attendanceExpected` là tổng số buổi
  kỳ vọng của từng ca viên. Số buổi cấp sự kiện vẫn đếm mọi buổi của lễ.
- **[Phá vỡ]** Bỏ mã `PRACTICE_SCORING_NOT_SUPPORTED`: bài nhạc cụ giờ được chấm hợp âm thay vì trả 422.
  **FE:** gỡ phần xử lý mã này.

### Không phá vỡ

- **B86** — `POST /api/service-rosters/suggestions` ghép người theo tầng ưu tiên, cân bằng tải và xoay vòng theo kỹ năng.
  Cách ghép này thay cách chọn lần lượt của B85. Giữ nguyên request, response và quyền.
- **B95** — Ca trưởng chấm bản hát MusicXML sẽ lưu phân tích theo lần nộp. Thêm
  `GET /api/practice-submissions/measure-statistics` theo bài tập hoặc bài hát, phiên bản và bè.
  Chỉ hiển thị ô có ít nhất 3 người hát. Cần áp dụng migration `AddPracticeSubmissionScoreAnalysis` trước khi triển khai.
- **B91** — Tạo/sửa bài tập nhận thêm `fromMeasure`, `toMeasure` và `referenceMaterialId`. Hai chỉ số ô nhịp tính từ 1.
  Sửa có thêm `clearPassage`. Đoạn tập chỉ sửa được trước khi có bản nộp. Nếu tư liệu đã đổi phiên bản, hai API chấm
  trả `409 PRACTICE_REFERENCE_CHANGED`. Lỗi đoạn tập dùng `PRACTICE_PASSAGE_INVALID`.
- **B94** — Cập nhật tư liệu MusicXML nhận `trackVoiceParts: [{ partId, skillId }]` kèm `fileRevision` và trả lại ánh xạ. Thay tệp sẽ xóa
  ánh xạ theo tệp cũ. Điểm bản hát trả thêm `isTrackVoicePartUnknown`.
- **B85** — Gợi ý phân công xét nhạc cụ, bè trầm, bè cao rồi các vai trò còn lại. Mỗi nhóm điền vị trí ít ứng viên trước.
  Admin có thể đặt `rosterPriority` (2–4) cho kỹ năng. Cần áp dụng migration `AddPracticePassagesAndRosterPriority`
  trước khi deploy các mục B85, B91 và B94.
- **B84** — Khi lưu danh sách bài, bài mới nhận các bè hát bắt buộc từ thư viện. Bài giữ lại giữ phần ca trưởng đã chỉnh.
- **B96–B97** — Khi lưu ca đoàn phục vụ, mỗi ca đoàn mới có thể trả `rehearsalConflicts[]` nếu lịch tập chung trùng lịch đã có.
  Tạo hoặc dời buổi tập bị trùng vẫn trả `409 REHEARSAL_CHOIR_TIME_CONFLICT`, kèm `details.choirName/startTime/endTime`.
- **B82** — BE gửi video sát giới hạn sang kho theo từng phần. Khi kho trả 413, API minh chứng trả
  `MEMBER_SKILL_EVIDENCE_TOO_LARGE` và giữ tệp cũ. Các luồng lưu trữ khác có thể nhận `413 EXTERNAL_STORAGE_FILE_TOO_LARGE`.
- **B92–B93** — Hai API chấm bản thu trả `aiCommentError` khi nhận xét AI thất bại, điểm vẫn trả 200. Nội dung nhận xét
  hướng tới ca viên hoặc ca trưởng tùy điểm gọi.
- **Loại bài tập `kind`** (`Any` | `Vocal` | `Instrument` | `Other`): `POST api/practice-assignments` nhận `kind?` (mặc định
  `Any`), `PUT api/practice-assignments/{id}` nhận `kind?` (bỏ trống / `null` = giữ nguyên); `PracticeAssignmentDto` và
  `PracticeAssignmentDetailDto` trả `kind`. Bài cũ là `Any`. Cần migration thêm cột `PracticeAssignments.Kind` trước khi deploy.
  **Web (ca trưởng):** form tạo / sửa bài thêm ô "Loại bài tập": Không chỉ định (`Any`) / Giọng hát (`Vocal`) / Nhạc cụ
  (`Instrument`) / Khác (`Other`).
- **Chấm điểm theo `kind`** (`POST api/practice-assignments/mine/{id}/score`, `POST api/practice-submissions/{id}/score`):
  `Vocal` → chấm giọng hát, `Instrument` → chấm hợp âm, cho mọi người nộp; `Any` → như trước (chỉ nhận bài qua kỹ năng nhạc
  cụ thì chấm hợp âm, còn lại giọng hát); `Other` → 422 `PRACTICE_SCORING_NOT_APPLICABLE` (mã mới), không chấm tự động.
  **Mobile:** bài `kind` = `Other` thì ẩn nút "Chấm thử"; nhận mã này thì hiện "Bài này không chấm tự động, ca trưởng sẽ
  nghe và nhận xét".
- **Chấm nhạc cụ:** `PracticeAudioScoreResponse` thêm `recordingKind` (`Vocal` | `Instrument`) và `chordScore` (`int?`).
  `Instrument`: `score` = 60% `chordScore` + 40% `rhythmScore`, **`pitchScore` và `trackName` là `null`**. Bản thu giọng hát
  không đổi (`recordingKind` = `Vocal`, `chordScore` = `null`). `issues` thêm `WrongChord` (`amount` = % hợp âm sai),
  `Stopped` (số giây dừng), `KeyShift` (số nửa cung lệch, dương = cao hơn).
  **FE:** hiện bộ điểm theo `recordingKind` — `Instrument` thì hiện "Hợp âm" thay "Cao độ" và ẩn tên bè; `KeyShift` hiện như
  cảnh báo ("lệch tông, hỏi lại ca trưởng"), không phải lỗi.
- **`rhythmScore` đổi cách tính:** đo độ đều ở các điểm vào nốt (hoặc chỗ đổi hợp âm) theo từng đoạn ~5 giây, **không còn
  trừ điểm khi cả bài nhanh / chậm đều so với tempo file mẫu** (trước đây chậm hơn ~65% là 0 điểm nhịp); lấy hơi chỉ trừ ở
  đoạn có nó. Trường và kiểu không đổi; điểm nhịp của cùng bản thu thường cao hơn trước.
- **`aiComment`** nay dựa thêm vào tiêu đề và hướng dẫn của bài tập, và nhận xét theo kiểu người hát / người đệm đàn.
- **Kiểm tra giữ bè** (`POST api/practice-assignments/mine/{id}/score`, `POST api/practice-submissions/{id}/score`, chỉ bản
  thu `Vocal`): chấm theo **bè của người nộp** (kỹ năng Vocal đã duyệt, thu hẹp theo bè bài tập giao) khi tên track MIDI
  khớp bè đó, thay vì luôn lấy track khớp nhất; không track nào khớp thì như cũ. `PracticeAudioScoreResponse` thêm
  `matchedTrackName` (`string?`); `issues` thêm `WrongPart` (`amount` = số điểm track khác hơn bè của mình). Người hát
  sai bè nay nhận điểm thấp hơn trước. Không đổi schema.
  **FE:** có `matchedTrackName` thì hiện cảnh báo "Có vẻ bạn đang hát theo bè {matchedTrackName}, không phải bè
  {trackName}"; `WrongPart` hiện như cảnh báo cả bài, không gắn mốc giây.

## 2026-12-12

### Không phá vỡ

- `GET api/songs`, `GET/POST/PUT api/songs/{id}`: `SongDto` thêm `liturgicalSlots: [{ id, name }]` — vị trí trong lễ ca
  trưởng gán khi phân loại bài (kể cả vị trí đã tắt), xếp theo thứ tự vị trí, `[]` khi chưa gán. Web dùng trường này để
  hiện phần phụng vụ trong kho bài hát, thay cho việc suy từ các lễ đã hát trước đây.
- `POST api/rehearsals`, `PUT api/rehearsals/{id}`: thêm 409 `REHEARSAL_CHOIR_TIME_CONFLICT` (mã mới) — ca đoàn đã có buổi
  tập khác trùng giờ, dù khác địa điểm. Buổi tập chung tính cho mọi ca đoàn phục vụ sự kiện. Khi sửa chỉ kiểm nếu đổi giờ.
  Web hiện câu "Ca đoàn đã có buổi tập khác vào giờ này".

## 2026-12-11

### Phá vỡ

- **[Phá vỡ]** `GET api/member-profiles` (ca trưởng): không còn trả ca viên toàn giáo xứ, chỉ trả ca viên **đang ở ca đoàn
  mình phụ trách** và ca viên **chưa ở ca đoàn nào** (rổ chung, để mời). Ca viên ca đoàn của ca trưởng khác không còn hiện.
  Ngoại lệ: lọc theo `eventId` vẫn trả ca viên mọi ca đoàn phục vụ sự kiện như cũ. Thêm query tuỳ chọn `choirId`: chỉ giữ ca
  viên đang ở ca đoàn đó; ca trưởng truyền ca đoàn không phụ trách → 404 `CHOIR_NOT_FOUND`. Admin, cha xứ không đổi phạm vi,
  lọc `choirId` được mọi ca đoàn. Web ca trưởng: thêm ô lọc ca đoàn (lấy từ danh sách ca đoàn của mình), không phải sửa gì khác.

- **[Phá vỡ]** Nhạc cụ chỉ khai và phân công cho **cả buổi lễ** (`PUT api/liturgical-events/{id}/personnel-requirements`):
  - `PUT api/song-list-items/{id}/personnel-requirements`: thêm mới kỹ năng nhóm Nhạc cụ → 400
    `PERSONNEL_REQUIREMENT_INSTRUMENT_WHOLE_SERVICE_ONLY` (mã mới). Dòng nhạc cụ đã có trên bài vẫn giữ / sửa số lượng được.
    Web bỏ nhạc cụ khỏi danh sách chọn kỹ năng của từng bài.
  - `POST api/service-rosters/assignments` có `songListItemId` với kỹ năng nhạc cụ → 409
    `ROSTER_ASSIGNMENT_INSTRUMENT_WHOLE_SERVICE_ONLY` (mã mới).
  - Lập danh sách bài không còn tự điền nhạc cụ từ yêu cầu mặc định của bài / vị trí phụng vụ; `suggestions` và `shortages` bỏ
    qua yêu cầu nhạc cụ theo bài cũ. Dòng phân công nhạc cụ theo bài đã có giữ nguyên.

- **[Phá vỡ]** `POST api/service-rosters/suggestions`: bỏ AI (Gemini), gợi ý chỉ chọn theo luật (ưu tiên người ít phục vụ
  gần đây, rải đều). Response `RosterSuggestionResponse` **bỏ trường `isAiGenerated`** — Web bỏ nhãn / badge "AI" nếu có.
  Bỏ luôn cấu hình `Roster.AiSuggestionEnabled`: không còn trong `SystemSettingKeys`; dòng cũ trong DB (nếu chưa xoá) vẫn
  hiện cuối danh sách `GET api/system-settings` với tên là key, sửa được nhưng không còn tác dụng. Request, mã lỗi không đổi.

- **[Phá vỡ]** `POST api/member-skills` (ca viên khai kỹ năng, Mobile): khai **nhiều kỹ năng một lần**. Request đổi
  `skillId` → `skillIds: Guid[]` (1–10, không trùng). Response đổi từ `MemberSkillDto` sang
  `{ declared: MemberSkillDto[], failed: [{ id: skillId, code }] }`. Lỗi theo từng kỹ năng (`SKILL_NOT_FOUND`, `SKILL_INACTIVE`,
  `MEMBER_SKILL_ALREADY_DECLARED`, `MEMBER_SKILL_GENDER_*`) không còn trả 404/409 mà nằm trong `failed`, vẫn 200; chỉ
  `MEMBER_NOT_FOUND` (404) và `MEMBER_NOT_ACTIVE` (409) làm lỗi cả request. Ca trưởng nhận **một** thông báo `SkillReview`
  gộp các kỹ năng. Mobile sửa màn khai kỹ năng (chọn nhiều), đọc `failed`, rồi upload minh chứng theo từng `declared[].id`.
  Ca trưởng duyệt nhiều bản một lần dùng `POST api/member-skills/bulk-approve` có sẵn — không đổi.

- **[Phá vỡ]** `PUT api/director-nominations/{id}/trainings/{trainingId}/certificate`: chuyển từ `ParishPriest` sang
  `ChoirMember` — chỉ **người được đề cử đang đi học** upload chứng chỉ khi học xong (cha xứ gọi → 403; ca viên khác → 404
  `DIRECTOR_TRAINING_NOT_FOUND`). Chỉ upload khi khoá còn `InProgress`; đã có kết quả → 409
  `DIRECTOR_TRAINING_ALREADY_RECORDED` (trước đây upload được cả sau khi có kết quả). Mobile thêm nút "Nộp chứng chỉ" ở khoá
  đang học; Web bỏ nút upload của cha xứ.
- **[Phá vỡ]** `PUT api/director-nominations/{id}/trainings/{trainingId}/result`: cha xứ duyệt chứng chỉ bằng bước này —
  `Passed` khi khoá chưa có chứng chỉ → 409 `DIRECTOR_TRAINING_CERTIFICATE_MISSING` (mã mới). `Failed` không cần chứng chỉ.
  Web nên tắt nút "Đạt" khi `certificateUrl` là `null`.

### Không phá vỡ

- Thêm `POST api/choir-join-requests/bulk-approve` (`{ ids }`) và `POST api/choir-join-requests/bulk-reject`
  (`{ items: [{ id, reason }] }`, lý do bắt buộc từng dòng) cho `Admin`, `ChoirDirector`: nhận / từ chối nhiều yêu cầu vào ca
  đoàn một lần. Trả 200 `{ succeeded: ChoirJoinRequestDto[], failed: [{ id, code }] }`; mỗi dòng xử lý như endpoint lẻ.

- `POST api/service-rosters/suggestions`: gợi ý chuyển sang **xoay vòng theo từng kỹ năng** — người lâu chưa phục vụ kỹ
  năng đó nhất được chọn trước (trước đây: người ít lần phục vụ nhất, không xét lần cuối là khi nào). Request, response,
  mã lỗi không đổi; ca trưởng vẫn sửa tay được mọi dòng sau khi gợi ý.

- Lọc luyện tập cho ca trưởng, thêm query tuỳ chọn:
  - `GET api/practice-assignments` (bài tập đã giao): `choirId`, `skillId` (bài giao theo kỹ năng), `keyword` (tiêu đề hoặc
    tên ca viên được giao đích danh).
  - `GET api/practice-submissions` (cần chấm): `choirId`, `skillId` (kỹ năng của bài được giao), `keyword` (tên ca viên nộp).
  - `GET api/practice-assignments/{id}/submissions`: `keyword` (tên ca viên nộp).
  
  Kết quả vẫn chỉ trong ca đoàn ca trưởng phụ trách (và bài chưa gắn ca đoàn). `choirId` không phải ca đoàn mình → 404
  `CHOIR_NOT_FOUND` (mã đã có). `keyword` dài quá 100 ký tự → 400 `VALIDATION_FAILED`.

- `POST api/song-lists` và `PUT api/song-lists/{id}/items`: lưu danh sách bài giờ **tự thêm yêu cầu nhân sự cả buổi lễ** cho
  nhạc cụ bắt buộc của các bài (số lớn nhất giữa các bài), chỉ nhạc cụ sự kiện chưa khai — số ca trưởng đã đặt giữ nguyên.
  Ô trống hiện sẵn trong `shortages` của `GET api/service-rosters`; ca trưởng chỉ chọn người. Request / response không đổi,
  `PUT api/liturgical-events/{id}/personnel-requirements` vẫn thêm / sửa tay được.

- `PracticeAudioScoreResponse` (`POST api/practice-assignments/mine/{id}/score`, `POST api/practice-submissions/{id}/score`)
  thêm `issues` (tối đa 5 đoạn lệch: `startSeconds`, `endSeconds`, `kind` = `Flat`/`Sharp`/`Rushing`/`Dragging`, `amount`)
  và `aiComment` (2–3 câu tiếng Việt do Gemini viết từ số liệu chấm; `null` khi AI lỗi / hết lượt — điểm vẫn trả). Chấm có
  thể chậm thêm tối đa 20 giây chờ AI.
- `AiUsageLogDto` (`GET api/reports/ai-usage-logs`) thêm `feature`: `LyricsExtraction` | `PracticeScoreComment`. Thống kê
  `GET api/reports/ai-usage` nay gồm cả lần gọi nhận xét bài tập. Cần migration thêm cột `AiUsageLogs.Feature`.
- `GET api/reports/ai-usage-logs` và `GET api/reports/ai-usage` nhận thêm query `feature` (tuỳ chọn, `LyricsExtraction` |
  `PracticeScoreComment`) để lọc. `AiUsageStatDto` thêm `byFeature` (mỗi tính năng một dòng, cùng các cột như `byModel`,
  đắt trước).
- `POST api/practice-assignments/mine/{id}/score` và `POST api/practice-submissions/{id}/score`: bài giao theo nhóm kỹ
  năng mà người nộp chỉ nhận qua kỹ năng nhạc cụ → 422 `PRACTICE_SCORING_NOT_SUPPORTED` (mã mới), không chấm tự động.
  Người có cả kỹ năng hát được giao (ví dụ bài Alto + Guitar) vẫn chấm như cũ. Nút chấm giữ nguyên, FE hiện thông báo
  theo mã; ca trưởng nghe và nhận xét như bình thường.

- Thêm `GET api/reports/ai-usage-logs` (từng lần gọi AI) và `GET api/reports/ai-usage` (thống kê theo tuần / tháng / năm,
  chia theo model), chỉ `Admin`. Chi phí là ước tính USD theo giá gói trả phí. Chi tiết ở `api.md` mục "Sử dụng AI".
- Mã mới `AI_QUOTA_EXCEEDED` (429): Gemini báo hết lượt gói miễn phí. Trả ở `POST api/music-materials/{id}/extract-lyrics`
  và ghi vào `errorCode` của job `lyrics-extractions` — trước đây hai chỗ này trả `EXTERNAL_AI_FAILED`.

- `POST api/service-rosters/assignments` và `.../replacement`: kỹ năng có giới tính (Tenor, Bass → nam; Soprano, Alto → nữ)
  thì chỉ xếp được ca viên đúng giới tính — lệch → 409 `MEMBER_SKILL_GENDER_MISMATCH`, ca viên chưa khai giới tính → 409
  `MEMBER_SKILL_GENDER_REQUIRED` (mã đã có, dùng chung với khai báo kỹ năng). Gợi ý tự động (`POST api/service-rosters/suggestions`)
  cũng bỏ ca viên lệch giới tính. Dòng phân công đã có từ trước giữ nguyên.
- Người học upload chứng chỉ xong → gửi thông báo loại `DirectorNomination` cho mọi cha xứ đang hoạt động, `referenceType`
  `DirectorNomination`, `referenceId` = id đề cử.

## 2026-12-10

### Phá vỡ

- **[Phá vỡ]** `POST api/member-registrations`: email đã có tài khoản → 409 `USER_EMAIL_ALREADY_EXISTS` (trước đây 204 và
  âm thầm bỏ đơn). Form đăng ký trang chủ hiển thị lỗi và gợi ý đăng nhập / quên mật khẩu. Email đã có đơn đang chờ vẫn 204
  (ghi đè đơn cũ).

### Không phá vỡ

- `POST api/users` và `POST api/member-registrations/{id}/accept` trả `CreatedUserDto` = `UserDto` + `isFirstPasswordEmailSent`
  (B80). `false` khi email mật khẩu đầu tiên không gửi được: tài khoản vẫn tạo, Admin báo người dùng dùng "Quên mật khẩu".
- `NotificationType` thêm `FirstPasswordEmailFailed` (số 16): gửi mọi Admin đang hoạt động khi email trên lỗi,
  `referenceType` `User`, `referenceId` = id tài khoản. Client chưa biết loại này thì hiển thị như thông báo chung.
- `LiturgicalEventDto` (mọi endpoint `api/liturgical-events` trả sự kiện, kể cả `generation`) thêm `liturgicalSeasonName`,
  `massTypeName`, `ceremonyTypeName`, `categoryName` (B81): có tên kể cả khi mục danh mục đã bị tắt. Dòng danh sách
  `GET api/liturgical-events` thêm `categoryName` (3 tên kia đã có).

## 2026-12-04

### Phá vỡ

- **[Phá vỡ]** `POST api/users`, `PUT api/users/{id}` và `PUT api/auth/me`: `fullName` bắt buộc (rỗng / chỉ khoảng trắng → 400
  `VALIDATION_FAILED`), như `PUT api/member-profiles/me`.
- **[Phá vỡ]** Buổi tập có `eventId` không được kết thúc sau giờ lễ: `POST` / `PUT api/rehearsals` → 409
  `REHEARSAL_AFTER_EVENT` (mã mới). `PUT api/liturgical-events/{id}` dời lễ sớm hơn mà còn buổi tập kết thúc sau giờ lễ mới
  → cùng mã; ca trưởng dời buổi tập trước.
- **[Phá vỡ]** `PUT api/rehearsals/{id}`: đổi `startTime` sang quá khứ → 400 `REHEARSAL_START_IN_PAST` (trước đây chỉ kiểm khi
  tạo). Giữ nguyên `startTime` thì buổi đang diễn ra vẫn sửa được. Mã đi thẳng, không bọc trong `VALIDATION_FAILED`.
- **[Phá vỡ]** `PUT api/practice-assignments/{id}`: `PRACTICE_DUE_DATE_IN_PAST` chỉ kiểm khi đổi `dueDate` — bài quá hạn sửa được
  tiêu đề / hướng dẫn. Mã nay trả thẳng ở `code` (400), không còn nằm trong `VALIDATION_FAILED`.
- **[Phá vỡ]** `POST api/songs` / `PUT api/songs/{id}`: trùng tên bài nay **không phân biệt hoa
  thường nhưng phân biệt dấu** (`Latin1_General_100_CI_AS`), cố định thay vì theo collation mặc định của server. "Xin Vâng" trùng
  "xin vâng", không trùng "Xin Vang". Tác giả so cùng cách.

### Không phá vỡ

- `POST api/service-rosters/{id}/finalization` tự gửi thông báo phân công cho ca viên còn dòng chưa được báo (quyết định owner
  2026-12-03). Web đang gọi thêm `notifications` với `memberIds: []` ngay sau đó: vẫn an toàn (không ai nhận hai lần), có thể
  bỏ lời gọi này.
- `RosterAssignmentDto` thêm `notifiedAt` (lần cuối báo ca viên dòng đó; `null` = chưa báo).
- `POST api/director-nominations/{id}/cancel` nhận thêm đề cử `InTraining` và `Trained` (kết thúc không bổ nhiệm, ca viên đề cử
  lại được).
- `GET api/director-nominations/eligibility` thêm `hasOpenNomination`.
- `SongListDto` thêm `proposedByFullName` (mọi API trả danh sách bài hát, kể cả `GET api/song-lists/pending`).
- Lỗi chốt phân công do một dòng không còn hợp lệ đã có `details.assignmentId` từ trước (`042e2ac`); FE đọc trường này thay vì
  tách id từ `message`.

## 2026-12-03

### Phá vỡ

- **[Phá vỡ]** Tài khoản bị vô hiệu hoá (`PATCH api/users/{id}/deactivate`): access token bị từ chối ngay với 401
  `AUTH_TOKEN_INVALID` (trước đây chạy tới khi hết hạn). Xử lý như khi đổi role: xoá phiên, về màn đăng nhập.
- **[Phá vỡ]** Vô hiệu hoá tài khoản ca viên: hồ sơ `Active` chuyển sang `Inactive`, ca viên bị gỡ khỏi lời mời và phân
  công sắp tới, ca trưởng phụ trách nhận thông báo. Ca đoàn giữ nguyên. Kích hoạt lại tài khoản **không** bật lại hồ sơ;
  ca trưởng bật ở `PUT api/member-profiles/{id}`.
- **[Phá vỡ]** `PUT api/liturgical-events/{id}` với sự kiện đã công bố: đã cử hành → 409 `LITURGICAL_EVENT_ALREADY_PASSED`;
  bỏ mùa phụng vụ đang có → 400 `LITURGICAL_EVENT_SEASON_REQUIRED`. Bản nháp không đổi.
- **[Phá vỡ]** `PUT api/song-list-items/{id}/personnel-requirements`: sự kiện đã huỷ / đã qua ngày → 409
  `LITURGICAL_EVENT_CANCELLED` / `LITURGICAL_EVENT_ALREADY_PASSED`. `GET` cùng đường dẫn: ca trưởng ngoài phạm vi sự kiện
  → 404 `SONG_LIST_ITEM_NOT_FOUND`.
- **[Phá vỡ]** Sửa phân công (`suggestions`, thêm / thay / xoá / ghi chú dòng, `reopen`) và `PUT .../personnel-requirements`
  (theo bài, cả buổi lễ) khoá từ **giờ lễ** với 409 `LITURGICAL_EVENT_ALREADY_PASSED` (trước đây tới hết ngày lễ). Hai API
  chốt và `notifications` vẫn dùng được tới hết ngày lễ.

### Không phá vỡ

- Bảng phân công **đã chốt** vẫn thêm / xoá / sửa ghi chú dòng và sửa yêu cầu nhân sự được tới trước giờ lễ, không còn 409
  `ROSTER_ALREADY_FINALIZED`; bảng giữ `Finalized`. Web ca trưởng bật lại các nút này khi `status = Finalized`, sửa xong gọi
  `notifications` để báo người mới. `suggestions` vẫn bị chặn khi đã chốt.
- Thay / xoá dòng đã `notifiedAt`: người mất dòng nhận thông báo `AssignmentNotice` "Thay đổi phân công phục vụ".
- `GET api/liturgical-events` thêm `canLead`: người gọi là ca trưởng (hoặc ca trưởng thay thế) phụ trách sự kiện. Role khác
  luôn `false`. Không xét trạng thái hay ngày lễ; FE tự kết hợp.
- `PATCH api/liturgical-events/{id}/cancel`: giữ lại buổi tập đã có điểm danh hoặc bản thu dù chưa bắt đầu.
- `GET api/song-lists/pending`: không còn danh sách của sự kiện đã huỷ hoặc đã bắt đầu.
- `GET api/reports/export`: `choirId` ngoài phạm vi ca trưởng trả 404 `CHOIR_NOT_FOUND` (trước đây 500).
- `PUT api/music-materials/{id}`: giữ nguyên kỹ năng đã ngừng dùng thì không còn lỗi `SKILL_INACTIVE`.
- `POST` / `PUT api/users`: email quá 256 ký tự trả 400 `VALIDATION_FAILED` (trước đây 500).
- `GET api/audit-logs` có thêm `entityType` = `MassSchedule`, `LiturgicalNameTranslation` (chỉ ghi khi sửa / xoá).

## 2026-12-02

### Phá vỡ

- **[Phá vỡ]** `POST api/director-nominations/{id}/appoint`: bỏ body `{ "choirId" }`, chỉ đổi role sang `ChoirDirector`,
  không gán ca đoàn. Admin gán sau ở `PUT api/choirs/{id}`. FE còn gửi `choirId` thì server **bỏ qua**, không báo lỗi.
  `appointedChoirId`, `appointedChoirName` là `null` ở đề cử bổ nhiệm từ nay.
- **[Phá vỡ]** Đổi role (`PUT api/users/{id}/role`, bổ nhiệm ca trưởng): access token cũ bị từ chối ngay với 401
  `AUTH_TOKEN_INVALID` (trước đây chạy tới khi hết hạn). Web và Mobile gặp mã này thì xoá phiên, về màn đăng nhập.
- **[Phá vỡ]** `PUT api/rehearsals/{id}/attendances`: qua ngày tập thì trả 409 mã mới `REHEARSAL_ATTENDANCE_LOCKED` (trước đây
  ghi / sửa được mãi). Setting công khai mới `Rehearsal.AttendanceLockDaysAfter` (Int 0–30, mặc định `0`) cho thêm N ngày.
  Web ẩn nút lưu khi quá hạn. `Rehearsal.AttendanceStartCheckEnabled` = `false` bỏ luôn khóa này.

### Không phá vỡ

- `POST api/service-rosters/assignments` và `.../replacement`: ca trưởng xếp được ca viên **chưa được duyệt** skill đó, không
  còn trả `ROSTER_ASSIGNMENT_MEMBER_SKILL_NOT_APPROVED`. Chốt phân công chỉ kiểm skill ở dòng `source = Suggested`.
  Web bỏ lọc theo kỹ năng ở ô chọn người nếu muốn hiện mọi ca viên.
- `RosterAssignmentDto` thêm `hasApprovedSkill`: `false` thì Web nên cảnh báo "chưa có kỹ năng này".

## 2026-11-29

### Không phá vỡ

- `GET api/choirs/{id}/members` (`ChoirMemberDto`) thêm `status` (`MemberStatus`). Ca viên `Inactive` vẫn trong danh
  sách; FE không chọn họ khi gửi lời mời (server trả 409 `MEMBER_NOT_ACTIVE`).
- `POST api/song-lists`, `PUT api/song-lists/{id}/items`: `note` của mỗi bài quá 500 ký tự trả 400 `VALIDATION_FAILED`
  (trước đây vỡ ở DB, trả 500 `INTERNAL_ERROR`).
- `POST api/liturgical-events`, `PATCH api/liturgical-events/{id}/publish`, `POST api/liturgical-events/generation`:
  `locationName` trả đúng tên nơi cử hành (trước đây `""`).
- `PUT api/rehearsals/{id}/songs`: buổi tập đã kết thúc trả 409 `REHEARSAL_ALREADY_PASSED`, như khi sửa buổi tập.
- `GET api/practice-submissions` và `GET api/practice-assignments/{id}/submissions`: `status=Overdue` giờ trả lần nộp mới
  nhất chưa `Passed` của bài đã quá hạn (trước đây luôn rỗng); bỏ qua `allAttempts`.
- `GET api/practice-assignments` thêm query `songId`.
- `GET api/reports/exports` (`ReportExportDto`) thêm `choirId`.
- `GET api/schedule/rehearsals/{id}` (`MemberRehearsalDetailDto`) thêm `canManage`.
- `POST` / `PUT api/practice-assignments`: bài gắn sự kiện mà hạn nộp sau giờ bắt đầu lễ trả 400 mã mới
  `PRACTICE_DUE_DATE_AFTER_EVENT` (`PUT` chỉ kiểm khi đổi `dueDate`).
- `PATCH api/liturgical-events/{id}/publish`: có ca đoàn phục vụ đã ngừng hoạt động trả 409 `CHOIR_INACTIVE`.
- `POST api/director-nominations`: `proposedChoirId` đã ngừng hoạt động trả 409 `CHOIR_INACTIVE`.
- `POST api/director-nominations/{id}/appoint`: hồ sơ hoặc tài khoản ca viên không còn hoạt động trả 409 `MEMBER_NOT_ACTIVE`
  trước khi đổi role (trước đây role đã đổi và thông báo đã gửi rồi mới hỏng ở bước gán ca đoàn).
- `GET api/liturgical-events/{id}` mở cho `ChoirDirector`: đọc sự kiện `Published` / `Cancelled` của ca đoàn mình (nháp
  hoặc ngoài phạm vi → 404).
- `PATCH api/liturgical-events/{id}/cancel` nhận body tuỳ chọn `{ "reason?" }` (tối đa 500 ký tự). `LiturgicalEventDto`
  (và `LiturgicalEventListItemDto`) thêm `cancelledAt`, `cancelReason`. Gọi không body vẫn chạy như cũ.
- Thêm `POST api/service-rosters/{id}/reopen` (ca trưởng ca đoàn phụ trách): đưa bảng đã chốt về `Draft`, báo ca viên đã được
  phân công.

## 2026-11-18

### Không phá vỡ

- `GET api/member-profiles/me` (`MemberProfileDetailDto`) thêm `choirNames: string[]` — tên ca đoàn ca viên đang hoạt
  (theo D9 có 0 hoặc 1 phần tử), `[]` khi chưa ở ca đoàn nào.

## 2026-11-17

### Phá vỡ

- **[Phá vỡ]** `LiturgicalSeasonDto.startDate` / `endDate` có thể `null` (mùa gắn `calendarKey`, dùng cho mọi năm).
  `POST` / `PUT api/lookups/liturgical-seasons` nhận `calendarKey?`; có key thì bỏ trống được cả hai ngày. Server tự thêm 5
  mùa "Mùa Vọng", "Mùa Giáng Sinh", "Mùa Chay", "Mùa Phục Sinh", "Mùa Thường Niên" có key nếu chưa có. Mùa của sự kiện
  (tạo, sinh từ giờ lễ cố định, công bố khi chưa có mùa) lấy theo lịch đã đồng bộ; lễ từ 17:00 đêm trước mùa mới lấy mùa
  mới. Mã mới `LITURGICAL_SEASON_CALENDAR_KEY_INVALID` (400), `LITURGICAL_SEASON_CALENDAR_KEY_DUPLICATE` (409). Các mùa theo
  năm cũ vẫn dùng được; Admin tắt khi không cần, phân loại bài hát theo mùa cần chọn lại sang mùa có key.
- **[Phá vỡ]** Danh sách bài hát bị khoá khi sự kiện đã huỷ hoặc đã tới giờ lễ: `POST api/song-lists`,
  `PUT api/song-lists/{id}/items`, `POST .../submit`, `POST .../review` trả 409 `LITURGICAL_EVENT_CANCELLED` hoặc
  `LITURGICAL_EVENT_ALREADY_PASSED` (mã đã có). Trước đây sửa / nộp / duyệt vẫn qua.

### Không phá vỡ

- `MemberSkillSummaryDto` (`approvedSkills` của `GET api/member-profiles`, `GET api/member-profiles/{id}`) thêm `id` — id
  của `MemberSkill`, dùng cho `PATCH api/member-skills/{id}/revoke`.
- `GET api/event-participations?eventId=` mở cho `ParishPriest` (xem mọi sự kiện).
- `Rehearsal.AttendanceOpensMinutesBefore` và `Rehearsal.AttendanceStartCheckEnabled` thành key công khai: mọi role đã
  đăng nhập đọc qua `GET api/system-settings/public`.
- `RehearsalDto` thêm `canManage`: `false` với buổi tập chung mà ca đoàn của người gọi không phụ trách sự kiện.
- Thông báo buổi tập: `POST api/rehearsals` gửi `RehearsalChanged` "Buổi tập mới" cho ca viên; `PUT api/rehearsals/{id}`
  chỉ gửi khi đổi giờ bắt đầu, giờ kết thúc hoặc nơi tập.
- `POST api/auth/login`, `google`, `forgot-password`, `reset-password` giới hạn 10 request / phút / IP, quá thì 429
  `RATE_LIMIT_EXCEEDED` (mã đã có).
- `GET api/member-profiles` thêm lọc `eventId` (ca viên thuộc mọi ca đoàn phục vụ sự kiện — dùng để mời) và `hasChoir`;
  mỗi dòng thêm `choirs: [{ id, name }]`.
- `POST api/liturgical-events/generation` nhận thêm `choirIds?`, `leadChoirId?`: gán ca đoàn cho mọi bản nháp vừa tạo.
- Endpoint mới `PUT api/practice-assignments/{id}` (sửa tiêu đề, hướng dẫn, hạn nộp) và `DELETE api/practice-assignments/{id}`
  (huỷ khi chưa ai nộp, mã mới 409 `PRACTICE_ASSIGNMENT_HAS_SUBMISSIONS`). `POST` trả thêm `recipientCount`.
- Body lỗi có thể có `details` (object chuỗi → chuỗi). Chốt phân công thất bại vì một dòng không còn hợp lệ trả
  `details.assignmentId`; FE không cần tách id từ `message` nữa.
- SignalR thêm message `ReceiveParticipationChangedAsync({ eventId, memberId, status })` tới ca trưởng phụ trách (và ca trưởng
  thay thế) mỗi khi ca viên trả lời lời mời; không lưu thông báo.

## 2026-11-16

### Không phá vỡ

- `RehearsalAttendanceDto` (`GET api/rehearsals/{id}/attendances`) thêm `isActive`: `false` với ca viên đã ngừng sinh hoạt
  sau khi được điểm danh. FE khoá dòng đó — gửi `PUT` cho họ vẫn trả 409 `MEMBER_NOT_ACTIVE`.

## 2026-11-15

### Không phá vỡ

- `POST api/practice-assignments/{id}/submissions` và `POST api/practice-assignments/mine/{id}/score` nhận thêm file
  `.mp4` (bản ghi âm AAC của mobile); trước đây trả 400 `PRACTICE_AUDIO_TYPE_NOT_ALLOWED`.
- Endpoint mới `POST api/event-participations/reminders?eventId=` · `ParishPriest`, `ChoirDirector` (ca đoàn phụ trách):
  nhắc ca viên chưa trả lời lời mời, trả `{ remindedCount, pendingCount }`. Mã mới 409 `EVENT_PARTICIPATION_REMINDER_TOO_SOON`.
  Server còn tự nhắc mỗi ngày một lần, khi có request đầu tiên của người đã đăng nhập từ 07:00, cho lễ trong
  `Participation.AutoReminderDaysBefore` ngày tới (mặc định 3, 0 = tắt);
  hai cách nhắc dùng chung khoảng cách `Participation.ReminderCooldownHours` (mặc định 12). Thông báo dùng type
  `ParticipationRequest`. **Cần migration**: thêm cột `LastReminderAt` (datetime2, null) vào `EventParticipations`.
- `RehearsalDto` thêm `memberConflicts[]` (chỉ có ở response `POST` / `PUT api/rehearsals`): ca viên của ca đoàn buổi tập
  đang được phân công ở lễ trùng giờ. Chỉ cảnh báo, không chặn lưu.
- `RosterAssignmentDto` thêm `hasRehearsalConflict`: ca đoàn của ca viên có buổi tập trùng giờ lễ. Gợi ý phân công bỏ những
  người này khỏi ứng viên; thêm tay vẫn được.
- `MemberRegistrationDto` (`GET api/member-registrations`) thêm `possibleDuplicates[]`: đơn khác hoặc tài khoản đã có trùng
  số điện thoại, hoặc trùng cả họ tên lẫn tên thánh. Chỉ là gợi ý cho Admin.

- Setting mới `Roster.DifferentLocationExtraMinutes` (Int 0–240, mặc định 0, nhóm "Phân công"), tự thêm khi khởi động:
  hai lễ ở hai nơi cử hành khác nhau phải cách nhau `Roster.EventOverlapMinutes` + N phút, áp cho phân công, gợi ý,
  `hasTimeConflict` của lời mời và kiểm trùng khi dời sự kiện.
- `PUT api/lookups/liturgical-seasons/{id}`: ngày mới bỏ ra ngoài một sự kiện sắp tới chưa huỷ thuộc mùa → 409 `LOOKUP_IN_USE`.
- Thông báo `AssignmentNotice` "Ca viên rút khỏi sự kiện" và "Phân công bị gỡ do thu hồi kỹ năng" giờ gửi cả ca trưởng thay
  thế của ca đoàn phụ trách (người thu hồi không tự nhận).
- `DELETE api/choirs/{id}/members/{memberId}` làm gỡ dòng phân công: ca trưởng (và ca trưởng thay thế) của ca đoàn phụ
  trách sự kiện nhận `AssignmentNotice` "Ca viên rời ca đoàn", trừ chính người gỡ.

## 2026-11-14

### Phá vỡ

- **[Phá vỡ]** `POST api/liturgical-days/sync` trả object `{ syncedCount, affectedEvents[] }` thay vì `int`. Web đọc
  `syncedCount` thay cho số cũ; `affectedEvents` liệt kê sự kiện sắp tới nằm ở ngày vừa đổi tên / bậc lễ.
- **[Phá vỡ]** `PUT api/event-participations/mine/{eventId}`: câu trả lời đã gửi **đổi được** đến trước giờ lễ
  `Participation.ChangeCutoffHours` giờ (setting mới, mặc định 24); quá hạn → 409 `EVENT_PARTICIPATION_CHANGE_CLOSED` (mã
  mới). `EVENT_PARTICIPATION_ALREADY_RESPONDED` không còn được trả. `MyParticipationDto.canRespond` của lời mời đã trả lời
  giờ là `true` khi còn trong hạn. Mobile bật lại nút trả lời theo `canRespond`.

### Không phá vỡ

- Endpoint mới `PATCH api/member-skills/{id}/revoke` · `ChoirDirector`, body `{ "reason" }`: thu hồi kỹ năng đã duyệt.
  `ApprovalStatus` thêm `Revoked` (số 3); `MemberSkillDto` thêm `revokedAt`, `revokeReason`. Mã mới
  `MEMBER_SKILL_REVOKE_REASON_REQUIRED`. Cần migration (3 cột mới + đổi filter unique index của `MemberSkills`).
- Admin tắt một `Skill` đang có dòng phân công ở sự kiện sắp tới → 409 `LOOKUP_IN_USE`.
- `LiturgicalEventListItemDto` thêm `isSongListOverdue`; `EventPreparationStatusDto` thêm `songListDueDate`,
  `isSongListOverdue`. Gửi duyệt danh sách sau hạn: thông báo cho cha xứ có tiêu đề "(gấp)" và số ngày còn lại.
- `EventParticipationDto` thêm `hasTimeConflict` (ở `POST api/event-participations` và `GET ?eventId=`).
- `NotificationType` thêm `LiturgicalCalendarChanged` (số 15): báo cha xứ khi đồng bộ lịch đổi tên lễ ở ngày đã có sự kiện.
- `PUT api/liturgical-events/{id}` với sự kiện `Published` đổi ngày / giờ / địa điểm: gửi thông báo `EventRescheduled`
  (`NotificationType` số 14); đổi ngày thì mọi câu trả lời về `Invited` và bảng phân công đã chốt mở lại `Draft`; ca viên
  đang được phân công bị trùng giờ ở thời điểm mới → 409 `ROSTER_MEMBER_TIME_CONFLICT`.
- Ca viên đổi sang `Declined` sau khi đã `Confirmed` / `Unsure`: dòng phân công ở sự kiện bị gỡ, bảng đã chốt mở lại,
  ca trưởng ca đoàn phụ trách nhận `AssignmentNotice`.
- `DELETE api/choirs/{id}/members/{memberId}`: xoá lời mời và dòng phân công của ca viên ở sự kiện sắp tới mà họ không
  còn phục vụ qua ca đoàn khác; bảng đã chốt mở lại `Draft`.
- `POST api/service-rosters/{id}/finalization` (và `whole-service-finalization`) trả 404 `MEMBER_NOT_FOUND` nếu một dòng thuộc ca viên đã rời mọi ca đoàn phục vụ
  sự kiện.

## 2026-11-13

### Không phá vỡ

- `POST api/event-participations` mở thêm cho `ParishPriest`. Web gọi `{ "eventId" }` (không `memberIds`) ngay sau
  `PATCH api/liturgical-events/{id}/publish` để mời mọi ca viên của các ca đoàn phục vụ; gọi lại an toàn, chỉ mời người
  chưa được mời.
- Thông báo `EventChoirChanged` cho ca trưởng: tạo sự kiện hoặc `PUT .../choirs` lúc còn `Draft` không gửi nữa; khi
  `publish`, ca trưởng mỗi ca đoàn nhận "Ca đoàn được giao phụ trách / phục vụ sự kiện". Sự kiện `Published` giữ như cũ.

## 2026-11-12

### Không phá vỡ

- Trích lời bằng AI chạy nền, sống qua reload / đóng tab / restart server (Web: "persistent AI lyrics extraction job"):
  - `POST api/music-materials/{id}/lyrics-extractions` · chỉ `ChoirDirector` — 200 `LyricsExtractionJobDto` ở
    `Queued`; material đang có job `Queued`/`Running` thì trả lại job đó, không tạo mới.
  - `GET api/music-materials/{id}/lyrics-extractions/{jobId}` và `.../latest` · chỉ `ChoirDirector` — poll tới khi
    `Succeeded` (đọc `lyricsText`) hoặc `Failed` (đọc `errorCode`). Kết quả giữ 24 giờ sau khi xong.
  - Mã mới: 404 `LYRICS_EXTRACTION_NOT_FOUND`; `LYRICS_EXTRACTION_INTERRUPTED` chỉ nằm trong `errorCode` của job.
- `POST api/music-materials/{id}/extract-lyrics` (đồng bộ) **giữ nguyên**.

## 2026-11-11

### Không phá vỡ

- `GET api/member-profiles` mở thêm cho `ParishPriest` (Web tbd-backlog B50) — cha xứ tìm ca viên toàn giáo xứ để
  tạo đề cử ca trưởng (`POST api/director-nominations`). Response không đổi.

## 2026-11-10

Karaoke và bản nhạc chạy theo nốt (yêu cầu Web). Cần migration thêm bảng `TimedLyrics` và cột `FileRevision`,
`AudioDurationSeconds`, `PlaybackNotesSha256` vào `MusicMaterials` trước khi deploy.

### Không phá vỡ

- Endpoint mới `GET | PUT | DELETE api/music-materials/{id}/timed-lyrics` → `TimedLyricsDto` (`api.md` mục 7).
  Mã mới: `TIMED_LYRICS_NOT_FOUND`, `TIMED_LYRICS_EXCEEDS_DURATION`, `TIMED_LYRICS_LINES_INVALID`, `MATERIAL_NOT_AUDIO`,
  `MATERIAL_NOT_LYRICS`.
- `SongDto` (`GET api/songs`, `GET api/songs/{id}`, POST/PUT) thêm `sheetMusicThumbnailUrl: string | null` — ảnh nhỏ
  trang 1 bản nhạc cho danh sách bài hát, URL không hết hạn. Không cần migration.
- `MusicMaterialDto` thêm `fileRevision` (1 khi upload, +1 mỗi lần thay file).
- `InteractiveScoreDto` thêm `notesUrl`, `notesSha256`, `notesSchemaVersion` — một response đủ score + WAV + notes của
  cùng revision.
- `notes.json` của score mới upload / thay file là schema v2: mỗi nốt có `id`, `partId`, `measureIndex`, `voice`,
  `staff`, `noteIndex`, thêm `measures[]` và `readingOrder`. Vẫn đủ trường v1. `PlaybackDto.schemaVersion` = 2 cho
  các score này. File MIDI vẫn v1.

### [Phá vỡ] Upload audio hỏng

- `POST api/music-materials` và `PUT {id}/file` với `.mp3` / `.m4a` / `.wav` mà server không đọc được độ dài → 422
  `MATERIAL_AUDIO_INVALID` (mã mới). Trước đây mọi file đúng đuôi đều được nhận.
- `PUT {id}/file` của audio xoá lời có mốc thời gian của audio đó.

## 2026-11-09

Đăng ký gia nhập online từ trang chủ (UC-45) và đề cử ca trưởng (UC-46). Cần migration tạo bảng `MemberRegistrations`
và `DirectorNominations` trước khi deploy.

### [Phá vỡ] Bàn giao ca trưởng (bước 11 quy trình)

- `PUT api/users/{id}/role` (đổi khỏi `ChoirDirector`) và `PATCH api/users/{id}/deactivate` trả thêm 409
  `USER_STILL_DIRECTING` (mã mới) khi người đó còn phụ trách ca đoàn hoặc là ca trưởng thay thế ở sự kiện sắp tới.
  Trước đây hai thao tác này luôn thành công. Web hiển thị câu của mã và hướng Admin gán ca trưởng khác trước.
- `NotificationType` thêm `ChoirChanged` (số 13), `referenceType = "Choir"`: báo ca trưởng khi ca viên rời ca đoàn vì
  đổi role, và báo ca trưởng cũ / mới khi `PUT api/choirs/{id}` đổi `directorId`.

### Không phá vỡ — đề cử ca trưởng (UC-46)

- Nhóm endpoint mới `api/director-nominations` (`api.md` mục 4i): `GET eligibility`, `POST`, `GET`, `GET {id}`, và
  `POST {id}/withdraw | approve | reject | cancel | waive-training | appoint`. Trả `DirectorNominationDto` /
  `DirectorNominationDetailDto` (có `stats`).
- Mã mới `DIRECTOR_NOMINATION_NOT_FOUND` (404), `DIRECTOR_NOMINATION_ALREADY_OPEN` (409),
  `DIRECTOR_NOMINATION_INVALID_STATUS` (409), `DIRECTOR_NOMINATION_NOTE_REQUIRED` (400).
- `NotificationType` thêm `DirectorNomination` (số 12), `referenceType = "DirectorNomination"`.
- `SystemSetting` thêm 4 key nhóm "Đề cử ca trưởng" (`Nomination.*`), tự thêm vào DB lúc khởi động.
- Khoá học ca trưởng (`api.md` mục 4i, cuối mục): `GET`/`POST {id}/trainings`, `PUT …/{trainingId}/result`,
  `PUT …/{trainingId}/certificate` (multipart), `DELETE …/{trainingId}`; trả `DirectorTrainingDto`. Mã mới
  `DIRECTOR_TRAINING_NOT_FOUND` (404), `DIRECTOR_TRAINING_IN_PROGRESS` (409), `DIRECTOR_TRAINING_ALREADY_RECORDED` (409),
  `DIRECTOR_TRAINING_CERTIFICATE_REQUIRED` (400), `DIRECTOR_TRAINING_CERTIFICATE_TYPE_NOT_ALLOWED` (400),
  `DIRECTOR_TRAINING_CERTIFICATE_TOO_LARGE` (413). Cần thêm migration bảng `DirectorTrainings`.

### Không phá vỡ — đăng ký gia nhập (UC-45)

- Endpoint mới `POST api/member-registrations` · **anonymous** — form trang chủ `{ fullName, email, phone?, note? }`,
  luôn 204; tối đa 5 lần / 10 phút / IP, quá thì 429 `RATE_LIMIT_EXCEEDED` (mã mới).
- Endpoint mới cho `Admin`: `GET api/member-registrations` (`PagedList<MemberRegistrationDto>`),
  `POST …/{id}/accept` (200 `UserDto`, tạo tài khoản `ChoirMember`), `DELETE …/{id}` (204). Mã mới 404
  `MEMBER_REGISTRATION_NOT_FOUND`.
- `NotificationType` thêm `MemberRegistrationSubmitted` (số 11): Admin nhận khi có đăng ký mới,
  `referenceType = "MemberRegistration"`.

## 2026-11-07

Ca trưởng thay thế cho một sự kiện, chấm điểm tự động bản thu tập hát, và bản nhạc tương tác MusicXML (Web tbd-backlog
B47). Cần migration `AddEventChoirSubstituteDirector` và `AddInteractiveScore` trước khi deploy.

### Không phá vỡ — bản nhạc tương tác (B47)

- `materialType` thêm `InteractiveScore` (số 4): nhận `.musicxml`, `.mxl` ≤ 20 MB qua `POST api/music-materials` và
  `PUT …/{id}/file` như các loại khác (`instrument?` dùng được). Server chuyển score sang MIDI rồi render WAV +
  `notes.json` ngay trong request; lỗi thì không lưu gì. Mã mới 422 `MATERIAL_SCORE_INVALID`, `MATERIAL_SCORE_UNSUPPORTED`.
- Endpoint mới `GET api/music-materials/{id}/score` · mọi role — `InteractiveScoreDto`: `revision`, `scoreFormat`,
  `scoreUrl` + `scoreSha256`, `audioUrl` + `audioSha256`, `durationSeconds`, `instrument`, `status` (luôn `Ready`). Loại
  khác → 409 `MATERIAL_NOT_INTERACTIVE_SCORE` (mã mới). Quy tắc thời gian (không mở rộng nhắc lại, 120 BPM mặc định, nốt
  hoa mỹ không chiếm thời gian) ở `api.md` mục 7.
- `GET …/{id}/playback` (v1, không đổi) cũng trả bản phát của `InteractiveScore`; bài tập gắn tư liệu này dùng được cho
  chấm điểm bản thu.
- `materialCounts` của `SongDto` có thêm khoá `InteractiveScore`; `missingMaterialType` nhận giá trị mới.

### [Phá vỡ] Đổi ca đoàn của sự kiện đã công bố

- `PUT api/liturgical-events/{id}/choirs` nhận thêm `reason?` (≤ 500 ký tự). **Bắt buộc** khi gỡ một ca đoàn khỏi sự kiện
  đã công bố — thiếu → 400 `CHOIR_CHANGE_REASON_REQUIRED` (mã mới). Client đang gỡ ca đoàn mà không gửi lý do sẽ bị chặn.
- Gỡ ca đoàn: ca viên không thuộc ca đoàn nào còn lại bị **xoá lời mời** và **dòng phân công**; phân công đã chốt mở lại
  `Draft`. Đổi ca đoàn phụ trách thì mọi phiên bản `SongList` của sự kiện chuyển sang ca đoàn mới, giữ trạng thái. Gửi
  thông báo `EventChoirChanged` kèm lý do.

### Không phá vỡ

- Endpoint mới `PUT api/liturgical-events/{id}/choirs/{choirId}/substitute-director` · `ParishPriest` — body
  `{ directorId?, reason? }`. Đặt ca trưởng thay thế cho một ca đoàn **chỉ ở sự kiện này** (`reason` bắt buộc khi đặt);
  `directorId: null` gỡ người thay. Người thay có quyền ca trưởng của ca đoàn đó ở sự kiện này và thấy sự kiện trong
  `GET api/liturgical-events`; ca trưởng chính vẫn giữ quyền. Lỗi: 400 `CHOIR_CHANGE_REASON_REQUIRED`,
  `CHOIR_DIRECTOR_INVALID` · 404 `LITURGICAL_EVENT_NOT_FOUND` · 409 `CHOIR_NOT_SERVING_EVENT`, `LITURGICAL_EVENT_CANCELLED`,
  `LITURGICAL_EVENT_ALREADY_PASSED`.
- `LiturgicalEventChoirDto` thêm `substituteDirectorId`, `substituteDirectorFullName`, `reason` (có thể `null`).
- Chấm điểm bản thu theo bản mẫu MIDI của bài tập — chỉ để tham khảo, **không lưu**, không nộp bài. Trả
  `PracticeAudioScoreResponse` `{ score, pitchScore, rhythmScore, coveragePercent, trackName }` (0–100; `score` gồm 70% cao độ
  và 30% nhịp):
  - `POST api/practice-assignments/mine/{id}/score` · `ChoirMember` — multipart `file` (`.mp3`, `.m4a`, `.wav`), chấm trước
    khi nộp.
  - `POST api/practice-submissions/{id}/score` · `ChoirDirector` — chấm bản đã nộp, hỗ trợ ca trưởng nhận xét.
  - Mã mới 422 `PRACTICE_AUDIO_UNREADABLE` (không đọc được / quá ít tiếng hát), 422 `PRACTICE_REFERENCE_MISSING` (bài tập
    chưa có bản mẫu MIDI).

## 2026-11-06

### Không phá vỡ

- Endpoint mới `POST api/event-participations/confirm-all?eventId=` · `ChoirDirector` (ca đoàn phụ trách) — xác nhận hộ mọi
  lời mời `Invited` của ca viên `Active` (giữ `Declined` / `Unsure`), phục vụ demo; không gửi thông báo. Trả
  `EventParticipationSummaryDto`. Lỗi: 403 `CHOIR_NOT_LEAD` · 404 `LITURGICAL_EVENT_NOT_FOUND` · 409
  `LITURGICAL_EVENT_CANCELLED`.

## 2026-11-05

### Không phá vỡ

- Setting mới `Rehearsal.AttendanceStartCheckEnabled` (Bool, mặc định `true` = như cũ). Tắt thì điểm danh được bất cứ lúc
  nào, không còn `REHEARSAL_NOT_STARTED` (dùng khi demo). Tự thêm khi khởi động, không cần migration.

### [Phá vỡ] Sự kiện bắt buộc có ca đoàn

Web cha xứ phải sửa theo: form tạo sự kiện, thẻ gán ca đoàn, bản dịch mã mới. Mobile không ảnh hưởng.

- `POST api/liturgical-events` thêm **bắt buộc** `choirIds` (ít nhất một) và `leadChoirId` (nằm trong `choirIds`).
  Thiếu → 400 `VALIDATION_FAILED` (`LITURGICAL_EVENT_CHOIR_REQUIRED`, `CHOIR_LEAD_INVALID`). Ca đoàn sai → 404
  `CHOIR_NOT_FOUND`, đã tắt → 409 `CHOIR_INACTIVE`.
- `PATCH api/liturgical-events/{id}/publish`: sự kiện chưa có ca đoàn phụ trách → 400 `LITURGICAL_EVENT_CHOIR_REQUIRED`.
  `POST .../generation` vẫn sinh nháp không ca đoàn; gán qua `PUT .../choirs` rồi mới công bố.
- `PUT api/liturgical-events/{id}/choirs` không nhận `choirIds: []` nữa → 400 `VALIDATION_FAILED`
  (`LITURGICAL_EVENT_CHOIR_REQUIRED`); `leadChoirId` luôn bắt buộc.
- Sự kiện cũ chưa gán ca đoàn: ca trưởng vẫn xem được, nhưng tạo / sửa / nộp danh sách bài, mời, phân công trả 403
  `CHOIR_NOT_LEAD` cho tới khi cha xứ gán ca đoàn.

## 2026-11-03

Minh chứng kỹ năng và role trên hồ sơ ca viên. Cần migration `AddMemberSkillEvidence` trước khi deploy.

### [Phá vỡ] Hồ sơ ca viên đã đổi role

- Đổi tài khoản từ `ChoirMember` sang role khác: hồ sơ được **giữ lại** nhưng chuyển `Inactive` và rời mọi ca đoàn. Đổi
  lại về `ChoirMember` thì `Inactive` về `Active`; ca trưởng phải thêm lại vào ca đoàn.
- `PUT api/member-profiles/{id}` với hồ sơ đó → 409 `MEMBER_NOT_ACTIVE` (trước đây sửa được).

### Không phá vỡ

- `MemberProfileSummaryDto` (`GET api/member-profiles`) thêm `roleName` — role **hiện tại** của tài khoản (Web tbd-backlog
  B46). `MemberProfileDetailDto` vẫn có `roleName` như cũ.
- Endpoint mới `PUT api/member-skills/{id}/evidence` · `ChoirMember` — multipart `file`, minh chứng cho kỹ năng đang
  `Pending`: ghi âm `.mp3`, `.m4a`, `.wav` ≤ 20 MB hoặc clip `.mp4`, `.mov` ≤ 100 MB; gửi lại thì thay file cũ. Trả
  `MemberSkillDto`. Mã mới 400 `MEMBER_SKILL_EVIDENCE_REQUIRED`, `MEMBER_SKILL_EVIDENCE_TYPE_NOT_ALLOWED`, 413
  `MEMBER_SKILL_EVIDENCE_TOO_LARGE`; ngoài ra 404 `MEMBER_NOT_FOUND`, `MEMBER_SKILL_NOT_FOUND` · 409 `MEMBER_NOT_ACTIVE`,
  `MEMBER_SKILL_ALREADY_REVIEWED` · 502 `EXTERNAL_STORAGE_FAILED`.
- `MemberSkillDto` thêm `evidence` (`null` khi chưa gửi): `{ type: Voice | Clip, fileName, fileSizeBytes, uploadedAt, url }`
  — `url` là link ký có hạn, hết hạn thì gọi lại API. Ca trưởng thấy ở `GET api/member-skills/pending`; duyệt không bắt
  buộc có minh chứng.

## 2026-11-01

Gỡ bớt việc FE tự tính (Web backlog B39, B41, B43, B44, B45). Cần migration `AddLiturgicalDayColor` (B45) và `AddRehearsalRecording` (B43).

### [Phá vỡ] Thiếu người

- `GET api/service-rosters/shortages` trả `[]` khi chưa có gì để phân công (chưa có danh sách bài đã duyệt, không có yêu
  cầu cả buổi lễ), thay cho 409 `ROSTER_SONG_LIST_NOT_APPROVED`. `suggestions`, `finalize`, thêm tay vẫn trả 409 như cũ.
- `EventPreparationStatusDto.rosterShortages` không còn `null`: trường hợp trên trả `[]`.

### Không phá vỡ

- `GET api/liturgical-events/{id}/preparation-status` mở thêm cho `ChoirDirector`, trong phạm vi ca đoàn mình phục vụ
  (ngoài phạm vi → 404 `LITURGICAL_EVENT_NOT_FOUND`).
- Thêm `GET api/song-lists/event/{eventId}/versions` (`ChoirDirector`, `ParishPriest`): mọi phiên bản kèm `items` và
  `reviews`, mới nhất trước; cha xứ không thấy `Draft`.
- `SongListDto.items` sắp theo `displayOrder`, `reviews` theo `reviewedAt` tăng dần.
- **B45** `LiturgicalDayDto` thêm `color` (màu phụng vụ: `white` | `red` | `green` | `purple` | `rose` | `black`). Cần
  migration `AddLiturgicalDayColor`; ngày đã cache có `color = null` tới khi cha xứ đồng bộ lại năm đó.
- Ảnh đại diện: `PUT api/auth/me/avatar` (multipart `file`, `.jpg`, `.jpeg`, `.png`, `.webp` ≤ 2 MB) và
  `DELETE api/auth/me/avatar` · mọi role, chỉ ảnh của chính mình. Ảnh cũ bị xoá khỏi kho. `UserDto`, `MemberProfileDto`
  thêm `avatarUrl` — URL **công khai**, có thể `null`.
- **B43** Bản thu buổi tập: `GET` / `POST api/rehearsals/{id}/recordings`, `DELETE …/recordings/{recordingId}`. Ca trưởng
  ghi và xoá; ca viên của ca đoàn buổi tập nghe được. Nhận `.webm`, `.ogg`, `.m4a`, `.mp3`, `.wav` ≤ 20 MB. Mã mới
  `REHEARSAL_RECORDING_NOT_FOUND`, `_REQUIRED`, `_TYPE_NOT_ALLOWED`, `_TOO_LARGE`. Cần migration `AddRehearsalRecording`.
- **B44** `LiturgicalEventListItemDto` (`GET api/liturgical-events`) thêm `songListDueDate` = ngày lễ − setting mới
  `SongList.LeadDays` (mặc định 7, Admin sửa ở trang cấu hình). Chỉ để nhắc, gửi trễ vẫn được.

## 2026-10-29 / 30

Tư liệu bài hát: lời dạng `.docx` hoặc gõ thẳng, phát MIDI, AI đọc lời từ bản nhạc, tìm bài theo lời. Cần migration
`AddMusicMaterialLyricsText`, `AddMusicMaterialPlayback` trước khi deploy, và key `Gemini__*` (đã có từ gợi ý phân công).

### [Phá vỡ] Tư liệu bài hát

- `Lyrics` chỉ nhận file `.docx` **hoặc** lời gõ thẳng `lyricsText` (≤ 20 000 ký tự), đúng một trong hai — sai →
  400 `MATERIAL_LYRICS_SOURCE_INVALID` (mã mới). **Bỏ** `.pdf`, `.png`, `.jpg` cho `Lyrics` (trước đây nhận): gửi các đuôi
  này → 400 `MATERIAL_FILE_TYPE_NOT_ALLOWED`. Lời cũ dạng `.pdf` / `.png` / `.jpg` vẫn xem được; thay file thì phải `.docx`.
- `MusicMaterialDto.fileName` và `fileUrl` **có thể `null`** (lời gõ thẳng, không có file). Client đang coi hai trường
  này luôn có giá trị phải đổi. Thêm trường `lyricsText` (null với tư liệu có file).
- `PUT api/music-materials/{id}` nhận thêm `lyricsText`: **bắt buộc** với lời gõ thẳng, **phải bỏ trống** với tư liệu có
  file (sai → 400 `MATERIAL_LYRICS_SOURCE_INVALID`). Client không gửi trường này vẫn chạy với tư liệu có file.
- `PUT api/music-materials/{id}/file` với lời gõ thẳng → 400 `MATERIAL_LYRICS_SOURCE_INVALID` (không có file để thay).

### Không phá vỡ

- `SampleAudio` và `RehearsalMaterial` nhận thêm `.mid`, `.midi`. Upload / thay file MIDI nhận `instrument?`
  (`Piano` | `Organ` | `Guitar` | `StringEnsemble`, mặc định `Piano`); server render WAV + `notes.json` ngay trong request.
  File MIDI không render được → 422 `MIDI_INVALID_FILE`, `MIDI_FORMAT_UNSUPPORTED`, `MIDI_NO_PLAYABLE_NOTES`,
  `MIDI_LIMIT_EXCEEDED` (mã mới; quá 10 phút hoặc 100 000 nốt). Trình duyệt không phát MIDI trực tiếp.
- Endpoint mới:
  - `GET api/music-materials/{id}/playback` — `PlaybackDto` (`audioUrl`, `notesUrl` có hạn, `durationSeconds`,
    `instrument`). Không phải MIDI, hoặc MIDI tải lên trước tính năng này → 409 `MATERIAL_PLAYBACK_UNAVAILABLE` (mã mới).
  - `POST api/music-materials/{id}/extract-lyrics` · chỉ `ChoirDirector` — AI đọc lời từ bản nhạc, trả `{ lyricsText }`
    bản nháp, **không lưu**; lưu bằng upload `Lyrics` với `lyricsText`. Không phải `SheetMusic` → 400
    `MATERIAL_NOT_SHEET_MUSIC` (mã mới); AI lỗi → 502 `EXTERNAL_AI_FAILED`.
- `GET api/songs?keyword=` tìm thêm trong lời gõ thẳng (`lyricsText`) của tư liệu `Lyrics` đang hoạt động, không phân
  biệt dấu.

## 2026-10-27

### Phân công phục vụ: chặn trùng giờ (Web tbd-backlog B40)

- Mã lỗi mới 409 `ROSTER_MEMBER_TIME_CONFLICT` cho `POST api/service-rosters/assignments` và
  `POST …/assignments/{id}/replacement`: ca viên đã có dòng `Active` ở một lễ khác chưa huỷ (mọi ca đoàn) cùng ngày, bắt
  đầu cách nhau ít hơn `Roster.EventOverlapMinutes` phút.
- `POST api/service-rosters/suggestions` bỏ qua những ca viên đó; chỗ thiếu hiện trong `shortages` như thường.
- Setting mới `Roster.EventOverlapMinutes` (Int 0–720, mặc định 120, nhóm "Phân công"), tự thêm khi khởi động. Không cần
  migration.

## 2026-10-26

Phân loại bài hát chi tiết hơn (theo dieuca.net) và phân công 3 tầng: đồng ca không phân công, vai **cả buổi lễ**
(organ, bắt nhịp), vai **theo bài** (xướng đáp ca, solo). Cần migration trước khi deploy.

### [Phá vỡ] Phân công phục vụ

- `RosterShortageDto.songListItemId` và `songTitle` **có thể `null`**: dòng thiếu người cho cả buổi lễ. Web đang hiển thị
  `"{songTitle}: thiếu …"` phải đổi cho dòng này (ví dụ "Cả buổi lễ: thiếu 1 Organ").
- `RosterShortageDto.requiredCount` của dòng **theo bài** giờ là **phần thêm** ngoài người cả buổi lễ: bài cần Guitar ×2, cả
  lễ có Guitar ×1 → dòng thiếu của bài có `requiredCount = 1`. Hiển thị "cần **thêm** 1 guitar". Bài cần ≤ số của cả lễ không
  còn sinh dòng thiếu nào.
- `RosterAssignmentDto.songListItemId = null` = dòng cả buổi lễ. `MyAssignmentDto` cũng vậy.
- `GET api/liturgical-events/{id}/preparation-status`: `rosterShortages` **khác `null`** khi sự kiện có yêu cầu cả buổi lễ,
  kể cả khi chưa có danh sách bài được duyệt.
- `POST api/service-rosters/suggestions`, `GET …/shortages`: không còn trả `ROSTER_SONG_LIST_NOT_APPROVED` khi sự kiện có yêu
  cầu cả buổi lễ — chạy trên phần cả buổi lễ.
- `ROSTER_ASSIGNMENT_DUPLICATE` thêm trường hợp: một người giữ kỹ năng cho cả buổi lễ không được gán thêm cùng kỹ năng ở một
  bài, và ngược lại (thêm và thay người).
- `PUT api/song-list-items/{id}/personnel-requirements`: bỏ một kỹ năng đang có người được gán → 409
  `PERSONNEL_REQUIREMENT_IN_USE` (trước đây gỡ được, để lại dòng phân công mồ côi).

### [Phá vỡ] Chủ đề bài hát

- `POST` / `PUT api/lookups/song-themes` nhận thêm `parentId?`; `GET` trả thêm `parentId`. Chủ đề thành cây nhiều cấp.
- Tắt chủ đề còn con đang hoạt động → 409 `SONG_THEME_HAS_ACTIVE_CHILDREN` (mã mới). Bật / tạo chủ đề dưới cha đã tắt → 400
  `SONG_THEME_PARENT_INVALID` (mã mới).
- `GET api/songs?songThemeId=` giờ trả cả bài của các chủ đề con cháu.

### Không phá vỡ

- Endpoint mới:
  - `GET` / `PUT api/liturgical-events/{id}/personnel-requirements` — vai cả buổi lễ.
  - `POST api/service-rosters/{id}/whole-service-finalization` — chốt sớm vai cả buổi lễ; sau đó dòng cả buổi lễ chỉ còn
    **thay người** được, `notifications` gửi được ngay cho các dòng đó. `ServiceRosterDto` thêm `wholeServiceFinalizedAt`.
  - `PUT api/service-rosters/assignments/{id}/note` — ghi chú vai. `RosterAssignmentDto`, `MyAssignmentDto` thêm `note`;
    thêm / thay người nhận `note?`.
  - `GET api/liturgical-events/{id}/song-suggestions?slotId=` — gợi ý bài cho sự kiện.
  - `GET` / `PUT api/lookups/liturgical-slots/{id}/requirements` — người vị trí luôn cần (Admin ghi).
- `POST api/service-rosters/assignments`: `songListItemId` thành tuỳ chọn (bỏ trống = dòng cả buổi lễ).
- Phân loại bài: `liturgicalSlotIds` / `liturgicalSlots` (vị trí trong lễ); `vocalRequirements` / `instrumentRequirements` thêm
  `requiredCount` (mặc định 1). `GET api/songs` thêm lọc `liturgicalSlotId`.
- `POST api/liturgical-events`: bỏ trống `liturgicalSeasonId` → server điền mùa đang hoạt động **chứa ngày lễ**. Lễ Vọng tối
  24/12 vì vậy được điền Mùa Vọng; cha xứ tự chọn Giáng Sinh nếu muốn (chủ ý, không tự đoán theo giờ).
- Yêu cầu nhân sự của bài được **điền sẵn** khi tạo / sửa danh sách: giữ yêu cầu của cùng bài cùng vị trí ở bản trước; bài mới
  lấy từ thư viện (bỏ bè S/A/T/B) + mặc định của vị trí. Sửa danh sách không còn làm mất yêu cầu đã khai.
- Dữ liệu mẫu (loại lễ, nghi thức, vị trí trong lễ, cây chủ đề, mặc định Đáp ca / Tung hô Tin Mừng) chỉ nạp vào **bảng đang
  trống**. Trên Azure các bảng đã có dữ liệu thì Admin tự cấu hình; mặc định Đáp ca chỉ nạp khi đã có kỹ năng nhóm Đáp ca.
- Mở quyền (Web tbd-backlog B37, B38): `GET api/choirs` mở thêm cho `ParishPriest` (nhận mọi ca đoàn, như Admin);
  `GET api/member-profiles` mở thêm cho `Admin`.
- `GET api/schedule/rehearsals` nhận thêm `fromDate?`, `toDate?` (ngày giáo xứ, tính cả hai đầu, ≤ 93 ngày): gửi đủ cả hai
  thì trả buổi tập bắt đầu trong khoảng, cả quá khứ lẫn tương lai; không gửi thì như cũ (sắp tới). Gửi một trong hai hoặc
  `fromDate > toDate` → 400 `REPORT_DATE_RANGE_INVALID`, quá 93 ngày → 400 `REPORT_DATE_RANGE_TOO_LARGE`.

## 2026-10-25

### [Phá vỡ] Nhiều ca đoàn — phạm vi ca trưởng (D8)

- Mỗi ca đoàn có **một** ca trưởng (`Choir.directorId`), do **Admin** gán. Chỉ Admin `POST` / `PUT api/choirs`.
- Ca trưởng chỉ thấy và quản lý ca đoàn của mình; ca đoàn của người khác trả **404** `CHOIR_NOT_FOUND`.
- Gán ca đoàn phục vụ và **ca đoàn phụ trách** (`isLead`) cho sự kiện: chỉ **ParishPriest**
  (`PUT api/liturgical-events/{id}/choirs`). Ca trưởng chỉ `GET`.
- Sự kiện nhiều ca đoàn: chỉ ca trưởng của ca đoàn phụ trách lập danh sách bài, mời tham gia, phân công. Ca đoàn phục vụ
  khác chỉ xem; sửa trả **403** `CHOIR_NOT_LEAD`. Có ca đoàn mà chưa chọn phụ trách: ca trưởng mọi ca đoàn phục vụ đều
  sửa được. Bảng đầy đủ ở `api.md` mục 4f.
- Bản ghi chưa gắn ca đoàn (sự kiện không có ca đoàn nào) thì ca trưởng nào cũng quản lý được như trước.

### Không phá vỡ

- Thông báo công bố / huỷ sự kiện: sự kiện đã gắn ca đoàn chỉ gửi cho ca viên và ca trưởng của các ca đoàn phục vụ;
  sự kiện chưa gắn ca đoàn vẫn gửi cả giáo xứ.
- `DELETE api/songs/{id}`: bài đã nằm trong danh sách bài hát, buổi tập hoặc bài luyện tập trả **409** `SONG_IN_USE`.
- `GET api/system-settings/public` gọi được **không cần đăng nhập** (chỉ trả `Parish.Name`, `Choir.Name`,
  `Contact.Email`). Thêm key `Contact.Email`. `SystemSettingDto` thêm `displayName`, `group`, `order`; danh sách sắp
  theo `order` thay vì `key`.
- `GET api/reports/columns/{type}`: cột và tiêu đề tiếng Việt của báo cáo, trùng với file xuất.
- `GET api/reports/activity-trend`: điểm danh và luyện tập theo tuần / tháng / năm cho Admin và ca trưởng.
- `GET api/songs`: tìm không phân biệt dấu (cả tìm ca viên, tìm tài liệu); thêm bộ lọc `isClassified`,
  `missingMaterialType`; `SongDto` thêm `materialCounts`, `isClassified`, `timesUsed`, `lastUsedDate`.
- `PUT api/music-materials/{id}/file`: thay file tài liệu, giữ tiến độ học (tuỳ chọn `resetProgress`).
- Bài luyện tập nhiều tài liệu: request thêm `materialIds`; `PracticeAssignmentDto` thêm `materialIds`,
  `PracticeAssignmentDetailDto` thêm `materials`. `materialId` vẫn còn (= tài liệu đầu tiên).
- `LiturgicalDayDto` thêm `celebrationNameVi`, `rankVi`, `seasonNameVi`; bản dịch do Admin quản lý ở
  `api/liturgical-name-translations`.
