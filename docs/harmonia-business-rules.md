# Harmonia – Danh sách Business Rule

Tổng hợp ngày 2026-12-03, rút từ code (service, validator, repository, EF configuration, controller).
Chỗ nào tài liệu khác và code lệch nhau thì file này theo code; các chỗ lệch nằm ở mục 21.

- Cột **Mã lỗi** là mã API trả khi vi phạm; `—` là luật hệ thống tự áp dụng hoặc chỉ lọc dữ liệu. Bản dịch và HTTP status: `error-codes.md`.
- Giá trị ghi "(cấu hình)" là giá trị mặc định, Admin sửa được, xem mục 18.
- Mọi phép so "đã qua", "hôm nay" tính theo giờ Việt Nam (UTC+7).
- Viết tắt: CM = ca viên, CD = ca trưởng, PP = cha xứ, AD = Admin.

## 1. Phân quyền và phạm vi (AUT)

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-AUT-01 | Có đúng 4 role: `Admin`, `ParishPriest`, `ChoirDirector`, `ChoirMember`. Nhạc công là ca viên có kỹ năng nhóm nhạc cụ, không có role riêng | `VALIDATION_FAILED` |
| BR-AUT-02 | Mọi API cần đăng nhập, trừ: login, google, refresh, forgot-password, reset-password, cấu hình công khai, danh sách ca đoàn công khai, nộp đơn gia nhập | `UNAUTHORIZED` |
| BR-AUT-03 | Kiểm quyền hai tầng: theo role, rồi theo quyền sở hữu hoặc ca đoàn của bản ghi | `FORBIDDEN` / `*_NOT_FOUND` |
| BR-AUT-04 | Bản ghi ngoài phạm vi trả 404 như không tồn tại, không trả 403 | `*_NOT_FOUND` |
| BR-AUT-05 | Ca viên chỉ đọc, sửa hồ sơ, kỹ năng, lời mời, bản thu, tiến độ học của chính mình | `*_NOT_FOUND` |
| BR-AUT-06 | Ca trưởng chỉ quản lý ca đoàn có `DirectorId` là mình. Một ca trưởng phụ trách được nhiều ca đoàn | `CHOIR_NOT_FOUND` |
| BR-AUT-07 | Ca trưởng quản lý (xem, sửa hồ sơ, duyệt kỹ năng) ca viên thuộc ca đoàn mình và ca viên chưa ở ca đoàn nào ("rổ chung") | `MEMBER_NOT_FOUND`, `MEMBER_SKILL_NOT_FOUND` |
| BR-AUT-08 | Tìm kiếm ca viên trả toàn giáo xứ (CD, PP, AD) | — |
| BR-AUT-09 | Sự kiện: ca trưởng xem được sự kiện mà ca đoàn mình phục vụ, sự kiện mình là ca trưởng thay thế, và sự kiện chưa gắn ca đoàn | `LITURGICAL_EVENT_NOT_FOUND` |
| BR-AUT-10 | Chỉ ca trưởng của ca đoàn phụ trách (hoặc người thay thế của ca đoàn đó) được lập danh sách bài, mời, phân công. Ca đoàn phục vụ khác chỉ xem | `CHOIR_NOT_LEAD` |
| BR-AUT-11 | Sự kiện chưa gắn ca đoàn: ca trưởng chỉ xem | `CHOIR_NOT_LEAD` |
| BR-AUT-12 | Buổi tập, bài tập chưa gắn ca đoàn (dữ liệu cũ): ca trưởng nào cũng quản lý được | — |

Ai được làm gì:

| Việc | Role |
|---|---|
| Tài khoản, role, cấu hình, giờ lễ cố định, bảng dịch tên lễ, nhật ký, xử lý đơn gia nhập, tạo / sửa ca đoàn, bổ nhiệm ca trưởng | AD |
| Danh mục | AD; riêng vị trí phụng vụ CD cũng thêm / sửa được |
| Tạo / sửa / công bố / huỷ sự kiện, gán ca đoàn và ca trưởng thay thế, sinh sự kiện, đồng bộ lịch, duyệt danh sách bài | PP |
| Duyệt / từ chối / huỷ đề cử, đào tạo, miễn đào tạo | PP |
| Thư viện bài hát, tài liệu, danh sách bài, phân công, buổi tập, điểm danh, bài tập, duyệt kỹ năng | CD |
| Gửi lời mời và nhắc xác nhận tham gia, tạo đề cử | CD, PP |
| Khai kỹ năng, trả lời lời mời, nộp bản thu, xin vào / rời ca đoàn | CM |

## 2. Đăng nhập, phiên, mật khẩu (AUTH)

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-AUTH-01 | Sai email hay sai mật khẩu đều trả cùng một lỗi | `AUTH_INVALID_CREDENTIALS` |
| BR-AUTH-02 | Tài khoản bị vô hiệu hoá không đăng nhập và không refresh được | `AUTH_ACCOUNT_INACTIVE` |
| BR-AUTH-03 | Đăng nhập Google chỉ khớp tài khoản có sẵn theo email đã xác minh, không tự tạo tài khoản | `AUTH_GOOGLE_TOKEN_INVALID`, `AUTH_INVALID_CREDENTIALS` |
| BR-AUTH-04 | Mật khẩu tối thiểu 8 ký tự, có ít nhất một chữ cái và một chữ số | `AUTH_PASSWORD_TOO_WEAK` |
| BR-AUTH-05 | Mật khẩu đầu tiên do server sinh (12 ký tự, có hoa, thường, số, không có ký tự dễ nhầm), gửi qua email. Admin không thấy | — |
| BR-AUTH-06 | Chưa đổi mật khẩu đầu tiên thì chỉ dùng được: đổi mật khẩu, đăng xuất, đăng xuất mọi thiết bị, xem / sửa thông tin của mình | `AUTH_PASSWORD_CHANGE_REQUIRED` |
| BR-AUTH-07 | Đổi mật khẩu phải nhập đúng mật khẩu hiện tại | `AUTH_CURRENT_PASSWORD_INVALID` |
| BR-AUTH-08 | Đổi hoặc đặt lại mật khẩu thì mọi phiên bị thu hồi | — |
| BR-AUTH-09 | Quên mật khẩu luôn trả 204, không lộ email nào có tài khoản | — |
| BR-AUTH-10 | Link đặt lại mật khẩu sống 1 giờ, dùng một lần. Xin link mới thì link cũ chưa dùng mất hiệu lực | `AUTH_RESET_TOKEN_EXPIRED`, `_USED`, `_INVALID` |
| BR-AUTH-11 | Refresh token xoay vòng: mỗi lần refresh thu hồi token cũ và phát token mới. DB chỉ lưu hash | `AUTH_REFRESH_TOKEN_REVOKED`, `_EXPIRED`, `_NOT_FOUND` |
| BR-AUTH-12 | Đổi role hoặc vô hiệu hoá tài khoản thì access token cũ bị từ chối ngay ở request kế tiếp | `AUTH_TOKEN_INVALID` |
| BR-AUTH-13 | Giới hạn theo IP: login / google / quên / đặt lại mật khẩu 10 lần mỗi phút; đơn gia nhập 5 lần mỗi 10 phút; danh sách ca đoàn công khai 30 lần mỗi phút | `RATE_LIMIT_EXCEEDED` |

## 3. Tài khoản (USR)

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-USR-01 | Chỉ Admin tạo tài khoản. Email là duy nhất. Giới tính bắt buộc khi tạo | `USER_EMAIL_ALREADY_EXISTS` |
| BR-USR-02 | Tạo tài khoản ca viên thì tự tạo hồ sơ `Active`, ngày gia nhập là hôm nay | — |
| BR-USR-03 | Chỉ chọn "ca đoàn muốn vào" cho role ca viên. Lựa chọn này thành yêu cầu chờ ca trưởng duyệt, Admin không xếp thẳng ở bước này | `CHOIR_NOT_FOUND`, `CHOIR_INACTIVE` |
| BR-USR-04 | Admin không tự đổi role hoặc tự vô hiệu hoá mình | `USER_CANNOT_MODIFY_SELF` |
| BR-USR-05 | Không vô hiệu hoá, không đổi role Admin đang hoạt động cuối cùng | `USER_LAST_ADMIN` |
| BR-USR-06 | Ca trưởng còn phụ trách ca đoàn, hoặc là ca trưởng thay thế ở sự kiện sắp tới, thì không đổi role và không vô hiệu hoá được | `USER_STILL_DIRECTING` |
| BR-USR-07 | Không vô hiệu hoá tài khoản đã vô hiệu, không kích hoạt tài khoản đang hoạt động | `USER_ALREADY_INACTIVE`, `USER_ALREADY_ACTIVE` |
| BR-USR-08 | Vô hiệu hoá ca viên: hồ sơ chuyển `Inactive`, vẫn giữ ca đoàn, bị gỡ lời mời và phân công sắp tới. Kích hoạt lại thì hồ sơ vẫn `Inactive`, ca trưởng tự bật | — |
| BR-USR-09 | Đổi role khỏi ca viên: hồ sơ giữ làm lịch sử nhưng `Inactive`, rời mọi ca đoàn, huỷ yêu cầu đang chờ, gỡ lời mời và phân công sắp tới, báo ca trưởng | — |
| BR-USR-10 | Đổi role sang ca viên: chưa có hồ sơ thì tạo; hồ sơ `Inactive` thì bật lại | — |
| BR-USR-11 | Mọi người tự sửa họ tên, số điện thoại, tên thánh, giới tính, ảnh đại diện. Email chỉ Admin sửa | — |
| BR-USR-12 | Ảnh đại diện: JPG, JPEG, PNG, WEBP, tối đa 2 MB | `AVATAR_FILE_*` |

## 4. Đơn gia nhập (REG)

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-REG-01 | Nộp đơn không cần đăng nhập và không tạo tài khoản. Bắt buộc họ tên, email, giới tính | `VALIDATION_FAILED` |
| BR-REG-02 | Email đã có tài khoản thì báo lỗi, không lưu đơn | `USER_EMAIL_ALREADY_EXISTS` |
| BR-REG-03 | Nộp lại cùng email thì cập nhật đơn cũ, không tạo đơn mới và không báo Admin lần nữa | — |
| BR-REG-04 | Ca đoàn muốn vào là tuỳ chọn; nếu chọn thì phải đang hoạt động | `CHOIR_NOT_FOUND` |
| BR-REG-05 | Đơn được gắn cờ "có thể trùng" khi trùng số điện thoại, hoặc trùng cả họ tên lẫn tên thánh (không phân biệt dấu) với đơn khác hay tài khoản. Chỉ cảnh báo | — |
| BR-REG-06 | Admin chấp nhận đơn: tạo tài khoản ca viên và xoá đơn trong cùng một lần lưu. Ca đoàn đã đóng thì bỏ lựa chọn ca đoàn | `USER_EMAIL_ALREADY_EXISTS` |
| BR-REG-07 | Admin xoá đơn phải nhập lý do; người nộp nhận email kết quả | `VALIDATION_FAILED` |

## 5. Hồ sơ ca viên (MEM)

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-MEM-01 | Ca trưởng sửa trạng thái (`Active`, `Inactive`, `Left`), ngày gia nhập, ngày sinh, số điện thoại, tên thánh, giới tính của ca viên mình quản lý | `MEMBER_NOT_FOUND` |
| BR-MEM-02 | Ngày gia nhập và ngày sinh không ở tương lai | `MEMBER_JOINED_DATE_IN_FUTURE` |
| BR-MEM-03 | Hồ sơ của người đã đổi sang role khác chỉ để xem lịch sử | `MEMBER_NOT_ACTIVE` |
| BR-MEM-04 | Chuyển từ `Active` sang trạng thái khác: gỡ lời mời và phân công ở sự kiện sắp tới, báo ca trưởng phụ trách | — |
| BR-MEM-05 | Lịch sử phục vụ chỉ tính sự kiện đã công bố và đã qua ngày; phân công phải đã chốt | — |

## 6. Kỹ năng ca viên (SKL)

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-SKL-01 | Chỉ ca viên `Active` được khai báo. Kỹ năng và nhóm kỹ năng phải đang bật | `MEMBER_NOT_ACTIVE`, `SKILL_INACTIVE` |
| BR-SKL-02 | Không khai trùng kỹ năng đang `Pending` hoặc `Approved`. Kỹ năng bị từ chối hoặc thu hồi thì khai lại được | `MEMBER_SKILL_ALREADY_DECLARED` |
| BR-SKL-03 | Kỹ năng giới hạn giới tính: hồ sơ phải có giới tính và phải khớp | `MEMBER_SKILL_GENDER_REQUIRED`, `_MISMATCH` |
| BR-SKL-04 | Chỉ nộp / thay minh chứng khi kỹ năng còn `Pending`. Ghi âm MP3, M4A, WAV tối đa 20 MB; clip MP4, MOV tối đa 100 MB | `MEMBER_SKILL_ALREADY_REVIEWED`, `MEMBER_SKILL_EVIDENCE_*` |
| BR-SKL-05 | Chỉ duyệt / từ chối khi `Pending`. Từ chối phải có lý do. Hai ca trưởng cùng xử lý thì người lưu trước thắng | `MEMBER_SKILL_ALREADY_REVIEWED`, `MEMBER_SKILL_REJECT_REASON_REQUIRED` |
| BR-SKL-06 | Duyệt hàng loạt tối đa 50; dòng lỗi không chặn dòng khác | `VALIDATION_FAILED` |
| BR-SKL-07 | Ca trưởng ghi nhận thẳng kỹ năng cho ca viên mình quản lý thì thành `Approved` ngay | `MEMBER_NOT_FOUND` |
| BR-SKL-08 | Chỉ thu hồi kỹ năng đã duyệt, phải có lý do. Phân công sắp tới dùng kỹ năng đó bị gỡ, bảng đã chốt mở lại, báo ca trưởng phụ trách | `MEMBER_SKILL_NOT_APPROVED`, `MEMBER_SKILL_REVOKE_REASON_REQUIRED` |
| BR-SKL-09 | Khai mới thì báo ca trưởng ca đoàn của ca viên; chưa có ca đoàn thì báo ca trưởng ca đoàn đang xin vào; không có nữa thì báo mọi ca trưởng | — |

## 7. Ca đoàn và thành viên (CHR)

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-CHR-01 | Tên ca đoàn là duy nhất | `CHOIR_NAME_ALREADY_EXISTS` |
| BR-CHR-02 | Mỗi ca đoàn có tối đa một ca trưởng, do Admin gán, phải là ca trưởng đang hoạt động | `CHOIR_DIRECTOR_INVALID` |
| BR-CHR-03 | Mỗi ca viên ở tối đa một ca đoàn đang hoạt động (D9; DB chặn bằng unique index) | `MEMBER_ALREADY_IN_CHOIR` |
| BR-CHR-04 | Ca đoàn ngừng hoạt động không nhận ca viên, sự kiện, buổi tập, bài tập mới. Sự kiện đã có ca đoàn đó thì giữ được khi sửa, nhưng không công bố được | `CHOIR_INACTIVE` |
| BR-CHR-05 | Ca trưởng thêm người chỉ sinh lời mời. Chỉ Admin thêm thẳng, và chỉ thêm được người `Active` chưa ở ca đoàn khác | `CHOIR_MEMBER_INVALID`, `MEMBER_ALREADY_IN_CHOIR` |
| BR-CHR-06 | Ca trưởng không mời người đã tự xin vào chính ca đoàn đó; phải trả lời yêu cầu. Người đã mời hoặc đã là thành viên thì bỏ qua | `CHOIR_JOIN_REQUEST_ALREADY_PENDING` |
| BR-CHR-07 | Ca viên có tối đa một yêu cầu tự gửi đang chờ; không xin ca đoàn đang mời mình | `CHOIR_JOIN_REQUEST_ALREADY_PENDING` |
| BR-CHR-08 | Không xin vào ca đoàn mình đang ở | `CHOIR_JOIN_REQUEST_ALREADY_MEMBER` |
| BR-CHR-09 | Yêu cầu do ca trưởng ca đoàn đó hoặc Admin trả lời; lời mời do ca viên trả lời. Bên tạo được huỷ (lời mời: ca trưởng hoặc Admin) | `CHOIR_JOIN_REQUEST_NOT_FOUND` |
| BR-CHR-10 | Chỉ xử lý khi còn `Pending`. Từ chối yêu cầu của ca viên phải có lý do; ca viên từ chối lời mời thì không cần | `CHOIR_JOIN_REQUEST_NOT_PENDING`, `_REJECT_REASON_REQUIRED` |
| BR-CHR-11 | Xin chuyển: vẫn ở ca đoàn cũ cho tới khi được duyệt, lúc đó rời cũ và vào mới trong một lần lưu. Ca trưởng cũ chỉ được báo, không duyệt | — |
| BR-CHR-12 | Vào ca đoàn rồi thì mọi yêu cầu, lời mời đang chờ khác của ca viên bị huỷ | — |
| BR-CHR-13 | Ca viên tự rời không cần duyệt. Ca trưởng (ca đoàn mình) và Admin gỡ được ca viên | `CHOIR_MEMBERSHIP_NOT_FOUND` |
| BR-CHR-14 | Rời, bị gỡ hoặc chuyển: lời mời và phân công sắp tới qua ca đoàn cũ bị gỡ, bảng đã chốt mở lại, báo ca trưởng phụ trách. Vẫn phục vụ sự kiện đó qua ca đoàn mới thì giữ | — |
| BR-CHR-15 | Yêu cầu gửi tới ca đoàn chưa có ca trưởng thì báo Admin | — |
| BR-CHR-16 | Gán ca trưởng mới: người đó mất vai trò thay thế ở sự kiện sắp tới của chính ca đoàn này. Ca trưởng cũ và mới đều được báo | — |

## 8. Danh mục (LKP)

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-LKP-01 | Danh mục không xoá, chỉ bật / tắt. Chỉ Admin thấy mục đã tắt | — |
| BR-LKP-02 | Tên duy nhất trong từng danh mục; tên kỹ năng duy nhất trong nhóm. Mùa phụng vụ được trùng tên | `LOOKUP_NAME_DUPLICATE`, `SKILL_NAME_DUPLICATE` |
| BR-LKP-03 | Không chọn mới mục đã tắt; bản ghi đang dùng mục đó thì giữ được khi sửa | `LOOKUP_INACTIVE`, `SKILL_INACTIVE` |
| BR-LKP-04 | 5 nhóm kỹ năng gốc (Vocal, Instrument, Solo, Psalm, Conducting support) đổi tên được, không tắt được | `LOOKUP_IN_USE` |
| BR-LKP-05 | Không tắt kỹ năng còn phân công sắp tới | `LOOKUP_IN_USE` |
| BR-LKP-06 | Không chuyển kỹ năng qua lại giữa nhóm nhạc cụ và nhóm khác khi có bài hát đang yêu cầu nó | `SKILL_IN_USE` |
| BR-LKP-07 | Chủ đề bài hát là cây: cha không là chính nó hoặc con cháu nó; chủ đề đang bật không nằm dưới chủ đề đã tắt | `SONG_THEME_PARENT_INVALID` |
| BR-LKP-08 | Không tắt chủ đề còn chủ đề con đang bật | `SONG_THEME_HAS_ACTIVE_CHILDREN` |
| BR-LKP-09 | Mùa gắn lịch (Advent, Christmas, Lent, Easter, OrdinaryTime): mỗi loại chỉ một mùa đang bật | `LITURGICAL_SEASON_CALENDAR_KEY_INVALID`, `_DUPLICATE` |
| BR-LKP-10 | Mùa không gắn lịch phải có ngày bắt đầu và kết thúc, kết thúc sau bắt đầu, không chồng mùa khác cùng loại đang bật | `LITURGICAL_SEASON_DATE_INVALID`, `_OVERLAP` |
| BR-LKP-11 | Không sửa ngày của mùa làm sự kiện sắp tới rơi ra ngoài | `LOOKUP_IN_USE` |
| BR-LKP-12 | Nhân sự mặc định của vị trí phụng vụ: mỗi kỹ năng một dòng, số người 1–50 | `PERSONNEL_REQUIREMENT_DUPLICATE`, `PERSONNEL_REQUIRED_COUNT_INVALID` |

## 9. Lịch phụng vụ và giờ lễ cố định (CAL)

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-CAL-01 | Cha xứ đồng bộ lịch theo năm (từ 1970). Đồng bộ lại thì ghi đè dữ liệu cũ | `EXTERNAL_CALENDAR_FAILED` |
| BR-CAL-02 | Đồng bộ làm đổi tên hoặc bậc lễ của ngày từ hôm nay trở đi đã có sự kiện chưa huỷ thì báo cha xứ | — |
| BR-CAL-03 | Xem lịch tối đa 366 ngày mỗi lần | `REPORT_DATE_RANGE_TOO_LARGE` |
| BR-CAL-04 | Mỗi tên tiếng Anh trong cùng loại chỉ có một bản dịch | `LITURGICAL_NAME_TRANSLATION_DUPLICATE` |
| BR-CAL-05 | Giờ lễ cố định: duy nhất theo thứ, giờ, nơi cử hành | `MASS_SCHEDULE_SLOT_TAKEN` |
| BR-CAL-06 | Sinh sự kiện từ giờ lễ: không bắt đầu ở quá khứ, tối đa 62 ngày, sinh ra `Draft` | `LITURGICAL_EVENT_GENERATION_RANGE_INVALID` |
| BR-CAL-07 | Khi sinh: bỏ qua giờ đã qua, chỗ đã có sự kiện chưa huỷ, và giờ lễ có loại lễ hoặc nơi cử hành đã tắt. Gán ca đoàn là tuỳ chọn | — |

## 10. Sự kiện / thánh lễ (EVT)

Trạng thái: `Draft` → `Published` → `Cancelled`; `Draft` cũng huỷ được. Đã huỷ thì không mở lại.

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-EVT-01 | Phải có loại lễ hoặc loại nghi thức | `LITURGICAL_EVENT_TYPE_REQUIRED` |
| BR-EVT-02 | Tạo tay phải có ít nhất một ca đoàn đang hoạt động và một ca đoàn phụ trách nằm trong số đó | `LITURGICAL_EVENT_CHOIR_REQUIRED`, `CHOIR_LEAD_INVALID`, `CHOIR_INACTIVE` |
| BR-EVT-03 | Không tạo hoặc dời sự kiện về thời điểm đã qua | `LITURGICAL_EVENT_ALREADY_PASSED` |
| BR-EVT-04 | Không có hai sự kiện chưa huỷ cùng ngày, giờ, nơi cử hành | `LITURGICAL_EVENT_SLOT_TAKEN` |
| BR-EVT-05 | Không chọn mùa thì hệ thống lấy mùa của ngày đó trong lịch đã đồng bộ, không có thì lấy mùa theo khoảng ngày | — |
| BR-EVT-06 | Lễ từ 17:00 tính theo mùa của ngày hôm sau nếu hôm sau đổi mùa (lễ vọng) | — |
| BR-EVT-07 | Ngày sự kiện phải thuộc mùa đã chọn. Mùa theo khoảng ngày cho sớm hơn 1 ngày (lễ vọng) | `LITURGICAL_EVENT_DATE_OUTSIDE_LITURGICAL_SEASON` |
| BR-EVT-08 | Công bố cần: chưa qua giờ, có loại lễ / nghi thức, có mùa, có ca đoàn phụ trách, mọi ca đoàn phục vụ và danh mục đang hoạt động, chỗ còn trống | `LITURGICAL_EVENT_SEASON_REQUIRED`, `_CHOIR_REQUIRED`, `LOOKUP_INACTIVE`, … |
| BR-EVT-09 | Không công bố lại sự kiện đã công bố hoặc đã huỷ | `LITURGICAL_EVENT_ALREADY_PUBLISHED`, `_CANCELLED` |
| BR-EVT-10 | Sự kiện đã công bố vẫn sửa được khi chưa diễn ra; không được bỏ mùa đã chọn. `Draft` đã trôi qua ngày thì dời tới được | `LITURGICAL_EVENT_ALREADY_PASSED`, `_SEASON_REQUIRED` |
| BR-EVT-11 | Đổi giờ, ngày hoặc nơi của sự kiện đã công bố: bị chặn nếu người đã phân công trùng giờ lễ khác; nếu được thì báo mọi người | `ROSTER_MEMBER_TIME_CONFLICT` |
| BR-EVT-12 | Đổi **ngày** của sự kiện đã công bố: mọi câu trả lời về `Invited`, bảng phân công đã chốt mở lại, các dòng phân công giữ nguyên | — |
| BR-EVT-13 | Chỉ huỷ sự kiện chưa diễn ra; lý do tuỳ chọn. Sự kiện từng công bố thì báo mọi người | `LITURGICAL_EVENT_ALREADY_PASSED` |
| BR-EVT-14 | Huỷ sự kiện thì xoá buổi tập chưa bắt đầu (không có điểm danh, bản thu) và bài tập chưa ai nộp; phần còn lại giữ làm lịch sử | — |
| BR-EVT-15 | Chỉ cha xứ thấy `Draft`. Ca trưởng không thấy `Draft` và sự kiện bị huỷ khi chưa công bố. Ca viên và Admin chỉ thấy sự kiện đã công bố | `LITURGICAL_EVENT_NOT_FOUND` |
| BR-EVT-16 | Thông báo sự kiện chỉ gửi các ca đoàn phục vụ; sự kiện chưa gắn ca đoàn thì gửi mọi ca trưởng và ca viên | — |

### Ca đoàn phục vụ và ca trưởng thay thế

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-EVT-17 | Đổi ca đoàn hoặc người thay thế chỉ khi sự kiện chưa huỷ và chưa qua ngày | `LITURGICAL_EVENT_CANCELLED`, `_ALREADY_PASSED` |
| BR-EVT-18 | Danh sách ca đoàn không được rỗng, có đúng một ca đoàn phụ trách | `LITURGICAL_EVENT_CHOIR_REQUIRED`, `CHOIR_LEAD_INVALID` |
| BR-EVT-19 | Gỡ ca đoàn khỏi sự kiện đã công bố phải có lý do | `CHOIR_CHANGE_REASON_REQUIRED` |
| BR-EVT-20 | Gỡ ca đoàn: ca viên không còn phục vụ qua ca đoàn nào bị gỡ lời mời và phân công; bảng đã chốt mở lại | — |
| BR-EVT-21 | Đổi ca đoàn phụ trách thì danh sách bài chuyển sang ca đoàn mới | — |
| BR-EVT-22 | Ca trưởng thay thế: phải là ca trưởng đang hoạt động, khác ca trưởng chính của ca đoàn, bắt buộc có lý do, chỉ có hiệu lực ở sự kiện đó | `CHOIR_DIRECTOR_INVALID`, `CHOIR_CHANGE_REASON_REQUIRED`, `CHOIR_NOT_SERVING_EVENT` |

## 11. Thư viện thánh ca và tài liệu (SNG)

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-SNG-01 | Không có hai bài đang hoạt động trùng cả tên và nhạc sĩ | `SONG_TITLE_DUPLICATE` |
| BR-SNG-02 | Xoá bài là ẩn bài. Không xoá bài đã dùng ở danh sách bài, buổi tập hoặc bài tập | `SONG_IN_USE` |
| BR-SNG-03 | Phân loại theo mùa, loại lễ, nghi thức, chủ đề, vị trí; không trùng; mục thêm mới phải đang bật | `SONG_CLASSIFICATION_DUPLICATE`, `_TARGET_INVALID` |
| BR-SNG-04 | Yêu cầu nhạc cụ chỉ nhận kỹ năng nhóm nhạc cụ, yêu cầu giọng nhận các nhóm còn lại; số người 1–50 | `SONG_SKILL_REQUIREMENT_CATEGORY_INVALID`, `_DUPLICATE` |
| BR-SNG-05 | Gợi ý bài: loại bài đã phân loại sang mùa hoặc vị trí khác. Điểm: đúng vị trí 3, đúng loại lễ / nghi thức 2, đúng mùa 2. Bằng điểm thì ưu tiên bài phân loại đủ hơn, rồi bài lâu chưa hát | — |
| BR-SNG-06 | File tài liệu tối đa 20 MB. SheetMusic: PDF, PNG, JPG. SampleAudio: MP3, M4A, WAV, MID, MIDI. Lyrics: DOCX. InteractiveScore: MUSICXML, MXL. RehearsalMaterial: nhóm SheetMusic và SampleAudio | `MATERIAL_FILE_*` |
| BR-SNG-07 | Lời bài hát là một trong hai: file Word hoặc lời gõ (tối đa 20.000 ký tự) | `MATERIAL_LYRICS_SOURCE_INVALID` |
| BR-SNG-08 | Audio phải đọc được độ dài. MIDI / MusicXML phải hợp lệ, có nốt phát được, tối đa 10 phút và 100.000 nốt; MXL giải nén tối đa 50 MB và 100 mục | `MATERIAL_AUDIO_INVALID`, `MIDI_*`, `MATERIAL_SCORE_*` |
| BR-SNG-09 | Ca viên thấy tài liệu chung và tài liệu dành cho kỹ năng đã được duyệt của mình | `MATERIAL_NOT_FOUND` |
| BR-SNG-10 | Ca viên chỉ đánh dấu `Learned` hoặc `NeedsPractice`; chưa đánh dấu là `NotStarted` | `MATERIAL_LEARNING_STATUS_INVALID` |
| BR-SNG-11 | Thay file: xoá lời Karaoke của file cũ; ca trưởng chọn có xoá tiến độ học hay không | — |
| BR-SNG-12 | Lời Karaoke chỉ gắn vào audio mẫu hoặc bản nhạc tương tác, dùng tài liệu lời của cùng bài | `MATERIAL_NOT_AUDIO`, `MATERIAL_NOT_LYRICS` |
| BR-SNG-13 | Dòng Karaoke theo thứ tự, không chồng nhau, kết thúc sau khi bắt đầu, không vượt độ dài audio; tối đa 500 dòng, mỗi dòng 500 ký tự | `TIMED_LYRICS_LINES_INVALID`, `_EXCEEDS_DURATION` |
| BR-SNG-14 | Trích lời bằng AI chỉ từ bản nhạc; kết quả giữ 24 giờ; server khởi động lại giữa chừng thì lượt đang chạy thất bại | `MATERIAL_NOT_SHEET_MUSIC`, `LYRICS_EXTRACTION_*` |

## 12. Danh sách bài hát (SLT)

Trạng thái: `Draft` → `Submitted` → `Approved` / `Rejected` / `NeedsRevision`. Hai trạng thái cuối mở đường cho phiên bản mới.

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-SLT-01 | Chỉ lập cho sự kiện đã công bố; mọi thao tác (lập, sửa, gửi, duyệt) dừng khi sự kiện bị huỷ hoặc tới giờ lễ | `LITURGICAL_EVENT_NOT_PUBLISHED`, `_CANCELLED`, `_ALREADY_PASSED` |
| BR-SLT-02 | Danh sách có ít nhất một bài; bài và vị trí phải đang hoạt động | `SONG_LIST_EMPTY`, `SONG_INACTIVE`, `LOOKUP_INACTIVE` |
| BR-SLT-03 | Một vị trí có được nhiều bài; cùng một bài không lặp trong cùng vị trí | `SONG_LIST_SLOT_DUPLICATE` |
| BR-SLT-04 | Chỉ tạo phiên bản mới khi bản mới nhất bị từ chối hoặc cần sửa. Đã có bản được duyệt thì không tạo nữa | `SONG_LIST_CANNOT_BE_REVISED`, `SONG_LIST_EVENT_HAS_APPROVED_VERSION` |
| BR-SLT-05 | Chỉ sửa và gửi duyệt bản mới nhất đang `Draft` | `SONG_LIST_NOT_LATEST_VERSION`, `_NOT_EDITABLE`, `_ALREADY_SUBMITTED` |
| BR-SLT-06 | Cha xứ chỉ duyệt bản `Submitted`, mỗi bản một quyết định. Từ chối hoặc yêu cầu sửa phải có ghi chú | `SONG_LIST_NOT_SUBMITTED`, `REVIEW_NOTES_REQUIRED` |
| BR-SLT-07 | Hạn nộp là 7 ngày trước lễ (cấu hình). Quá hạn chỉ cảnh báo và gắn "gấp", không chặn | — |
| BR-SLT-08 | Cha xứ không thấy bản `Draft`. Ca viên chỉ thấy bản đã duyệt của sự kiện đang công bố | `SONG_LIST_NOT_FOUND` |
| BR-SLT-09 | Nhân sự mỗi bài điền sẵn: giữ nguyên nếu bài cùng vị trí đã có ở bản trước; nếu không thì lấy yêu cầu bắt buộc của bài (trừ nhóm Vocal) và mặc định của vị trí, số lớn hơn thắng | — |

## 13. Xác nhận tham gia (PAR)

Trạng thái: `Invited` → `Confirmed` / `Declined` / `Unsure`.

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-PAR-01 | Chỉ mời cho sự kiện đã công bố, chưa huỷ, chưa tới giờ | `LITURGICAL_EVENT_*` |
| BR-PAR-02 | Chỉ mời ca viên `Active` thuộc ca đoàn phục vụ. Không chọn ai thì mời tất cả người chưa được mời | `MEMBER_NOT_FOUND`, `MEMBER_NOT_ACTIVE` |
| BR-PAR-03 | Mỗi ca viên một lời mời cho mỗi sự kiện | `EVENT_PARTICIPATION_ALREADY_REQUESTED` |
| BR-PAR-04 | Chỉ người được mời và còn `Active` trả lời được, tới trước giờ lễ | `EVENT_PARTICIPATION_NOT_INVITED`, `MEMBER_NOT_ACTIVE`, `EVENT_PARTICIPATION_CLOSED` |
| BR-PAR-05 | Đổi câu trả lời chậm nhất 24 giờ trước lễ (cấu hình) | `EVENT_PARTICIPATION_CHANGE_CLOSED` |
| BR-PAR-06 | Đổi từ `Confirmed` hoặc `Unsure` sang `Declined`: gỡ phân công, mở lại bảng đã chốt, báo ca trưởng phụ trách | — |
| BR-PAR-07 | Một người không bị nhắc lại trong 12 giờ (cấu hình), dù nhắc tay hay tự động | `EVENT_PARTICIPATION_REMINDER_TOO_SOON` |
| BR-PAR-08 | Nhắc tự động mỗi ngày một lần, khi có request đầu tiên từ 7 giờ sáng, cho lễ trong 3 ngày tới (cấu hình; 0 là tắt) | — |
| BR-PAR-09 | Danh sách mời gắn cờ người đang phục vụ lễ khác gần giờ; chỉ cảnh báo | — |
| BR-PAR-10 | "Xác nhận tất cả" chuyển mọi lời mời chưa trả lời thành `Confirmed`, dùng khi demo, không chặn sự kiện đã qua | `LITURGICAL_EVENT_CANCELLED` |

## 14. Phân công phục vụ (RST)

Trạng thái bảng: `Draft` / `Suggested` → `Finalized`, mở lại thì về `Draft`. Mỗi sự kiện một bảng. Sửa phân công khoá khi sự kiện bị huỷ hoặc tới **giờ** lễ; chốt và gửi thông báo được tới hết **ngày** lễ.

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-RST-01 | Nhân sự khai ở hai mức: cho từng bài và cho cả buổi lễ; mỗi kỹ năng một dòng, 1–50 người | `PERSONNEL_REQUIREMENT_DUPLICATE`, `PERSONNEL_REQUIRED_COUNT_INVALID` |
| BR-RST-02 | Nhân sự của bài chỉ sửa ở phiên bản mới nhất. Nhân sự theo bài và cả buổi lễ đều sửa được tới trước giờ lễ, kể cả khi đã chốt | `SONG_LIST_NOT_LATEST_VERSION`, `LITURGICAL_EVENT_ALREADY_PASSED` |
| BR-RST-03 | Không bỏ yêu cầu đang có người được phân công | `PERSONNEL_REQUIREMENT_IN_USE` |
| BR-RST-04 | Bè hát và nhạc cụ đều khai được theo bài hoặc cả lễ. Bài mới giữ nhu cầu của thư viện theo bài. Mỗi bài chỉ cần bổ sung phần vượt số người thực tế được xếp cả lễ cho cùng kỹ năng | — |
| BR-RST-05 | Phân công theo bài cần danh sách bài đã duyệt; phân công cả buổi lễ thì không. Vị trí phải có yêu cầu nhân sự | `ROSTER_SONG_LIST_NOT_APPROVED`, `PERSONNEL_REQUIREMENT_NOT_FOUND`, `ROSTER_NO_PERSONNEL_REQUIREMENT` |
| BR-RST-06 | Gợi ý chỉ chọn ca viên `Active` thuộc ca đoàn phục vụ, có kỹ năng đã duyệt, đã `Confirmed`, không trùng lễ khác và không trùng buổi tập | — |
| BR-RST-07 | Gợi ý xếp cả lễ trước rồi đến từng bài, cân bằng theo số bài (cả lễ tính ít nhất 1) và ưu tiên người lâu chưa phục vụ cùng kỹ năng trong 60 ngày (cấu hình) | — |
| BR-RST-08 | Gợi ý lại chỉ thay dòng do gợi ý sinh ra; giữ dòng chọn tay, dòng đã bị thay, và phần cả buổi lễ đã chốt. Người ca trưởng đã thay ra không được gợi ý lại vào vị trí đó | — |
| BR-RST-09 | Chọn tay: ca viên `Active`, thuộc ca đoàn phục vụ, đã `Confirmed` hoặc `Unsure`. Không bắt buộc kỹ năng đã duyệt | `MEMBER_NOT_FOUND`, `MEMBER_NOT_ACTIVE`, `ROSTER_ASSIGNMENT_MEMBER_NOT_CONFIRMED` |
| BR-RST-10 | Một người không giữ trùng kỹ năng trong cùng bài, hoặc vừa cả buổi lễ vừa ở một bài | `ROSTER_ASSIGNMENT_DUPLICATE` |
| BR-RST-10a | Một người không hát hai bè hoặc chơi hai nhạc cụ cùng bài. Vai trò cả lễ chồng lấn với mọi bài, kể cả khi phân công theo bài trước | `ROSTER_ASSIGNMENT_VOCAL_CONFLICT`, `ROSTER_ASSIGNMENT_INSTRUMENT_CONFLICT` |
| BR-RST-10b | Gợi ý tránh xếp cùng người vừa đàn vừa hát cùng lúc. Xếp tay được phép và cả hai dòng có cảnh báo | `hasRoleConflict` |
| BR-RST-11 | Không phân công người đang phục vụ lễ khác cùng ngày bắt đầu cách dưới 120 phút (cấu hình), cộng thêm thời gian di chuyển nếu khác nơi (cấu hình, mặc định 0) | `ROSTER_MEMBER_TIME_CONFLICT` |
| BR-RST-12 | Chọn tay người trùng buổi tập thì chỉ gắn cờ. Buổi tập của chính sự kiện đó không tính là trùng | — |
| BR-RST-13 | Chốt cần danh sách bài đã duyệt và mọi dòng còn hợp lệ: thuộc ca đoàn phục vụ, `Active`, `Confirmed` hoặc `Unsure`, còn kỹ năng đã duyệt (chỉ với dòng gợi ý). Lỗi chỉ ra dòng sai | `ROSTER_SONG_LIST_NOT_APPROVED`, `ROSTER_ASSIGNMENT_MEMBER_SKILL_NOT_APPROVED`, … |
| BR-RST-14 | Thiếu người chỉ cảnh báo, không chặn chốt | — |
| BR-RST-15 | Phần cả buổi lễ (organ, bắt nhịp) chốt sớm được trước khi danh sách bài được duyệt | `ROSTER_NO_PERSONNEL_REQUIREMENT`, `ROSTER_ALREADY_FINALIZED` |
| BR-RST-16 | Đã chốt vẫn thêm, xoá, thay người, sửa ghi chú được tới trước giờ lễ, bảng giữ `Finalized`; chỉ không gợi ý lại. Dòng bị thay giữ lại với trạng thái `Replaced`. Người bị xoá hoặc bị thay mà đã được thông báo dòng đó thì nhận thông báo | `ROSTER_ALREADY_FINALIZED`, `LITURGICAL_EVENT_ALREADY_PASSED` |
| BR-RST-17 | Mở lại bảng đã chốt: báo những người đã được thông báo phân công | `ROSTER_NOT_FINALIZED` |
| BR-RST-18 | Chỉ gửi thông báo sau khi chốt; mới chốt phần cả buổi lễ thì chỉ gửi phần đó | `ROSTER_NOT_FINALIZED`, `ROSTER_ASSIGNMENT_NOT_FOUND` |
| BR-RST-19 | Ca viên chỉ thấy phân công của mình sau khi được gửi thông báo; màn "phân công của tôi" còn đòi bảng đã chốt | — |

## 15. Buổi tập và điểm danh (RHS)

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-RHS-01 | Bắt đầu ở tương lai khi tạo; kết thúc sau bắt đầu | `REHEARSAL_START_IN_PAST`, `REHEARSAL_TIME_INVALID` |
| BR-RHS-02 | Buổi tập thường phải có ca đoàn của mình, đang hoạt động; gắn sự kiện thì ca đoàn phải phục vụ sự kiện đó | `CHOIR_NOT_FOUND`, `CHOIR_INACTIVE`, `CHOIR_NOT_SERVING_EVENT` |
| BR-RHS-03 | Buổi tập chung phải gắn sự kiện, không gắn ca đoàn, chỉ ca trưởng ca đoàn phụ trách tạo và quản lý; không chuyển sang sự kiện khác | `CHOIR_NOT_LEAD`, `REHEARSAL_JOINT_EVENT_LOCKED` |
| BR-RHS-04 | Không gắn sự kiện đã huỷ | `LITURGICAL_EVENT_CANCELLED` |
| BR-RHS-05 | Một địa điểm không có hai buổi tập chồng giờ | `REHEARSAL_TIME_CONFLICT` |
| BR-RHS-05a | Một ca đoàn không có hai buổi tập chồng giờ, dù khác địa điểm; buổi tập chung tính cho mọi ca đoàn phục vụ sự kiện; khi sửa chỉ kiểm nếu đổi giờ | `REHEARSAL_CHOIR_TIME_CONFLICT` |
| BR-RHS-06 | Ca viên trùng lễ khác thì chỉ cảnh báo khi tạo / sửa buổi tập | — |
| BR-RHS-07 | Không sửa buổi tập hay danh sách bài của nó sau khi đã kết thúc | `REHEARSAL_ALREADY_PASSED` |
| BR-RHS-08 | Không xoá buổi tập đã có điểm danh | `REHEARSAL_HAS_ATTENDANCE` |
| BR-RHS-09 | Mỗi bài một lần trong buổi tập; bài thêm mới phải đang hoạt động. Buổi tập gắn sự kiện thì gợi ý từ danh sách đã duyệt | `REHEARSAL_SONG_DUPLICATE`, `SONG_INACTIVE` |
| BR-RHS-10 | Chỉ báo ca viên khi tạo, xoá buổi chưa kết thúc, hoặc đổi giờ / địa điểm | — |
| BR-RHS-11 | Điểm danh mở từ giờ tập (sớm hơn 0 phút, cấu hình) đến hết ngày tập (thêm 0 ngày, cấu hình). Giới hạn này tắt được khi demo | `REHEARSAL_NOT_STARTED`, `REHEARSAL_ATTENDANCE_LOCKED` |
| BR-RHS-12 | Chỉ điểm danh ca viên `Active` thuộc buổi tập; người đã có điểm danh mà rời ca đoàn sau đó vẫn sửa được. Mỗi người một dòng | `MEMBER_NOT_FOUND`, `MEMBER_NOT_ACTIVE`, `REHEARSAL_ATTENDANCE_MEMBER_DUPLICATE` |
| BR-RHS-13 | 4 trạng thái: có mặt, vắng, trễ, vắng có phép. Trễ vẫn tính là có đi tập | — |
| BR-RHS-14 | Bản thu buổi tập: WEBM, OGG, M4A, MP3, WAV, tối đa 20 MB và 4 giờ | `REHEARSAL_RECORDING_*` |
| BR-RHS-15 | Ca viên thấy buổi tập của ca đoàn mình và buổi chưa gắn ca đoàn; buổi gắn sự kiện thì sự kiện phải đang công bố | `REHEARSAL_NOT_FOUND` |

## 16. Bài tập và bản thu (PRA)

Trạng thái bản thu: `Submitted` → `Passed` / `NeedsRevision`. Quá hạn tính lúc đọc, không lưu.

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-PRA-01 | Bài tập thuộc một ca đoàn của ca trưởng; giao cho cả ca đoàn, nhóm kỹ năng hoặc cá nhân, đều trong ca đoàn đó | `CHOIR_NOT_FOUND`, `PRACTICE_TARGET_REQUIRED`, `MEMBER_NOT_FOUND` |
| BR-PRA-02 | Phải có ít nhất một người nhận | `PRACTICE_ASSIGNMENT_NO_RECIPIENTS` |
| BR-PRA-03 | Hạn nộp ở tương lai và không sau giờ lễ của sự kiện gắn kèm | `PRACTICE_DUE_DATE_IN_PAST`, `_AFTER_EVENT` |
| BR-PRA-04 | Tài liệu phải đang hoạt động và thuộc bài hát đã chọn | `MATERIAL_NOT_FOUND` |
| BR-PRA-05 | Sau khi giao chỉ sửa tiêu đề, hướng dẫn, hạn nộp | — |
| BR-PRA-06 | Không huỷ bài tập đã có người nộp | `PRACTICE_ASSIGNMENT_HAS_SUBMISSIONS` |
| BR-PRA-07 | Ca viên chỉ thấy bài giao cho mình. Bài theo nhóm kỹ năng xét theo kỹ năng đã duyệt hiện tại | `PRACTICE_ASSIGNMENT_NOT_FOUND` |
| BR-PRA-08 | Bản nộp: MP3, M4A, MP4, WAV, tối đa 20 MB và 1 giờ | `PRACTICE_AUDIO_*` |
| BR-PRA-09 | Không nộp trễ, trừ khi Admin bật cho phép. Nộp trễ chưa đạt vẫn tính là quá hạn | `PRACTICE_SUBMISSION_PAST_DUE` |
| BR-PRA-10 | Đã đạt thì không nộp lại; sự kiện bị huỷ thì không nộp. Chưa đạt thì nộp nhiều lần, mỗi lần một số thứ tự | `PRACTICE_SUBMISSION_ALREADY_PASSED`, `LITURGICAL_EVENT_CANCELLED` |
| BR-PRA-11 | Chỉ chấm bản mới nhất, đang `Submitted`. "Cần sửa" phải có nhận xét | `PRACTICE_SUBMISSION_SUPERSEDED`, `_ALREADY_REVIEWED` |
| BR-PRA-12 | Nhận xét thêm chỉ sau khi đã chấm; đổi kết quả chỉ ở bản mới nhất | `PRACTICE_SUBMISSION_NOT_REVIEWED`, `_SUPERSEDED` |
| BR-PRA-13 | Chấm điểm tự động cần tài liệu có bản phát nhạc mẫu (MIDI / MusicXML). Ca viên tự chấm thử thì không lưu | `PRACTICE_REFERENCE_MISSING`, `PRACTICE_AUDIO_UNREADABLE` |

## 17. Đề cử và đào tạo ca trưởng (NOM)

Trạng thái: `Pending` → `Approved` → `InTraining` → `Trained` → `Appointed`; nhánh `Rejected`, `Cancelled`.

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-NOM-01 | Ca trưởng đề cử ca viên ca đoàn mình; cha xứ đề cử ca viên bất kỳ. Ca viên phải `Active` và tài khoản hoạt động | `MEMBER_NOT_FOUND`, `MEMBER_NOT_ACTIVE` |
| BR-NOM-02 | Mỗi ca viên một đề cử đang mở; phải có lý do | `DIRECTOR_NOMINATION_ALREADY_OPEN` |
| BR-NOM-03 | Ngưỡng thành tích (cấu hình): thâm niên 24 tháng, đi tập 80% trong 12 tháng, phục vụ 20 lễ, có kỹ năng hỗ trợ điều khiển. Chỉ cảnh báo | — |
| BR-NOM-04 | Chỉ người tạo rút được, khi còn `Pending` | `FORBIDDEN`, `DIRECTOR_NOMINATION_INVALID_STATUS` |
| BR-NOM-05 | Cha xứ duyệt / từ chối khi `Pending`; huỷ / miễn đào tạo khi `Approved`. Từ chối, huỷ, miễn phải có lý do | `DIRECTOR_NOMINATION_NOTE_REQUIRED`, `_INVALID_STATUS` |
| BR-NOM-06 | Cử đi học khi `Approved` hoặc `Trained`; mỗi lúc một khoá đang diễn ra | `DIRECTOR_TRAINING_IN_PROGRESS` |
| BR-NOM-07 | Đạt thì `Trained`; không đạt thì về `Approved`, trừ khi trước đó đã đạt khoá khác hoặc được miễn | — |
| BR-NOM-08 | Khoá đã có kết quả thì không sửa, không xoá | `DIRECTOR_TRAINING_ALREADY_RECORDED` |
| BR-NOM-09 | Chứng chỉ: PDF, JPG, PNG, tối đa 20 MB | `DIRECTOR_TRAINING_CERTIFICATE_*` |
| BR-NOM-10 | Admin bổ nhiệm khi `Trained` và ca viên còn hoạt động: đổi role sang ca trưởng, áp dụng BR-USR-09, đăng xuất mọi thiết bị. Không gán ca đoàn; Admin gán sau | `DIRECTOR_NOMINATION_INVALID_STATUS` |
| BR-NOM-11 | Ca trưởng chỉ thấy đề cử mình tạo. Ca viên chỉ thấy đề cử của mình đã được duyệt | `DIRECTOR_NOMINATION_NOT_FOUND` |

## 18. Cấu hình hệ thống (SET)

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-SET-01 | Admin chỉ sửa giá trị, không thêm hay xoá key | `SETTING_NOT_FOUND` |
| BR-SET-02 | Giá trị đúng kiểu và trong khoảng cho phép | `SETTING_VALUE_TYPE_MISMATCH`, `SETTING_VALUE_OUT_OF_RANGE` |
| BR-SET-03 | Khách xem được tên giáo xứ, tên ca đoàn, email liên hệ. Người đã đăng nhập xem thêm thông báo hệ thống và cấu hình điểm danh | — |

| Key | Mặc định | Khoảng |
|---|---|---|
| `Roster.RecentServiceDays` | 60 ngày | 1–365 |
| `Roster.EventOverlapMinutes` | 120 phút | 0–720 |
| `Roster.DifferentLocationExtraMinutes` | 0 phút | 0–240 |
| `Participation.ChangeCutoffHours` | 24 giờ | 0–168 |
| `Participation.ReminderCooldownHours` | 12 giờ | 1–168 |
| `Participation.AutoReminderDaysBefore` | 3 ngày | 0–14 |
| `Practice.AllowLateSubmission` | tắt | |
| `Rehearsal.AttendanceOpensMinutesBefore` | 0 phút | 0–120 |
| `Rehearsal.AttendanceLockDaysAfter` | 0 ngày | 0–30 |
| `Rehearsal.AttendanceStartCheckEnabled` | bật | |
| `SongList.LeadDays` | 7 ngày | 0–60 |
| `Nomination.MinTenureMonths` | 24 tháng | 0–240 |
| `Nomination.MinAttendancePercent` | 80% | 0–100 |
| `Nomination.MinServedEvents` | 20 lễ | 0–500 |
| `Nomination.RequireConductingSkill` | bật | |

## 19. Thông báo, ghi chú, báo cáo, nhật ký (COM)

| Mã | Luật | Mã lỗi |
|---|---|---|
| BR-COM-01 | Thông báo lưu DB rồi mới đẩy realtime; chỉ người nhận đọc và đánh dấu được | `NOTIFICATION_NOT_FOUND` |
| BR-COM-02 | Ghi chú của cha xứ chỉ gửi ca trưởng đang hoạt động, phải gắn ngày hoặc sự kiện | `DIRECTOR_NOTE_RECIPIENT_INVALID`, `DIRECTOR_NOTE_TARGET_REQUIRED` |
| BR-COM-03 | Chat chỉ giữa cha xứ và ca trưởng; chỉ người gửi và người nhận xem được | `DIRECTOR_NOTE_RECIPIENT_INVALID`, `DIRECTOR_NOTE_NOT_FOUND` |
| BR-COM-04 | Báo cáo lịch sử phục vụ và tần suất bài: PP, AD. Hoạt động người dùng: AD. Điểm danh, tham gia, hoàn thành bài tập, xu hướng: AD, CD | `FORBIDDEN` |
| BR-COM-05 | Báo cáo của ca trưởng chỉ gồm ca viên mình quản lý | `CHOIR_NOT_FOUND` |
| BR-COM-06 | Ca trưởng chỉ xuất 3 báo cáo theo ca viên. Định dạng: CSV, XLSX, PDF, XML, JSON. Không có dữ liệu thì không xuất | `REPORT_TYPE_NOT_SUPPORTED`, `REPORT_NO_DATA` |
| BR-COM-07 | Mỗi file xuất được lưu lại; chỉ Admin xem lịch sử xuất | — |
| BR-COM-08 | Khoảng ngày: từ ≤ đến. Xu hướng tối đa 3 năm (1.098 ngày), lịch tập tối đa 93 ngày | `REPORT_DATE_RANGE_INVALID`, `REPORT_DATE_RANGE_TOO_LARGE` |
| BR-COM-09 | Nhật ký tự ghi thay đổi tài khoản, cấu hình, danh sách bài, phân công, kỹ năng, đề cử, sự kiện, tài liệu, danh mục; điểm danh chỉ ghi khi sửa. Không ghi mật khẩu, token. Chỉ Admin xem | `FORBIDDEN` |
| BR-COM-10 | Báo cáo sử dụng AI có thể tải lâu hơn khi khoảng ngày được chọn có nhiều bản ghi sử dụng AI. | — |

## 20. Ràng buộc chung và ràng buộc DB (SYS)

| Mã | Luật |
|---|---|
| BR-SYS-01 | Danh sách phân trang: mặc định 20, tối đa 100 dòng mỗi trang |
| BR-SYS-02 | File kiểm phần mở rộng và dung lượng ở server, lưu tên mới. Tài liệu và bản thu lưu private, trả link ký có hạn; chỉ ảnh đại diện là public |
| BR-SYS-03 | Hai thao tác cùng ghi một bản ghi: người sau nhận `CONFLICT` hoặc mã lỗi riêng của nghiệp vụ |
| BR-SYS-04 | Lỗi hệ thống không trả chi tiết kỹ thuật ở Production |
| BR-SYS-05 | Độ dài: họ tên 100, email 256, điện thoại 20, tên thánh 50, tên bài / tiêu đề 200, lý do 500, ghi chú duyệt 1000, ghi chú phân công 200, ghi chú lời mời 300, nội dung chat 2000 |

Unique index ở DB:

| Bảng | Duy nhất theo |
|---|---|
| `User` | email |
| `MemberProfile` | tài khoản |
| `Role`, `Choir`, `SkillCategory`, `MassType`, `CeremonyType`, `EventCategory`, `WorshipLocation`, `SongTheme`, `LiturgicalSlot` | tên |
| `Skill` | nhóm + tên |
| `SystemSetting` | key |
| `RefreshToken`, `PasswordResetToken` | hash của token |
| `ChoirMembership` | ca viên + ca đoàn; ca viên (khi đang hoạt động) |
| `ChoirJoinRequest` | ca viên (yêu cầu tự gửi đang chờ); ca viên + ca đoàn (đang chờ) |
| `MemberSkill` | ca viên + kỹ năng (`Pending` hoặc `Approved`) |
| `LiturgicalDay` | ngày |
| `LiturgicalNameTranslation` | loại + tên tiếng Anh |
| `LiturgicalSeason` | loại mùa của lịch (khi đang bật) |
| `MassSchedule` | thứ + giờ + nơi |
| `LiturgicalEvent` | ngày + giờ + nơi (khi chưa huỷ) |
| `LiturgicalEventChoir` | sự kiện + ca đoàn |
| `SongList` | sự kiện + phiên bản |
| `SongClassification` | bài + loại phân loại + mục |
| `SongVocalRequirement`, `SongInstrumentRequirement` | bài + kỹ năng |
| `SongPersonnelRequirement`, `EventPersonnelRequirement`, `LiturgicalSlotRequirement` | bài trong danh sách / sự kiện / vị trí + kỹ năng |
| `EventParticipation` | sự kiện + ca viên |
| `ServiceRoster` | sự kiện |
| `RehearsalAttendance`, `RehearsalSong` | buổi tập + ca viên / bài |
| `PracticeSubmission` | bài tập + ca viên + lần nộp |
| `PracticeAssignmentMaterial` | bài tập + tài liệu |
| `MaterialLearningProgress` | ca viên + tài liệu |
| `TimedLyrics` | tài liệu audio |
| `NotificationRecipient` | thông báo + người nhận |

## 21. Chỗ lệch cần xem lại

| # | Nội dung |
|---|---|
| 1 | `harmonia-quy-trinh-nghiep-vu.md` bước 6 ghi ca trưởng "thêm thẳng" người chưa có ca đoàn. Code chỉ tạo lời mời (BR-CHR-05) |
| 2 | Cùng file, bước 12 ghi bổ nhiệm kèm chọn ca đoàn. Code chỉ đổi role (BR-NOM-10) |
| 3 | `error-codes.md` dịch `LITURGICAL_EVENT_ALREADY_PUBLISHED` là "đã công bố, không thể sửa". Code chỉ trả mã này khi công bố lần hai; sự kiện đã công bố vẫn sửa được (BR-EVT-10) |
| 4 | Sau khi đổi ngày lễ (BR-EVT-12), ca viên trả lời `Declined` từ `Invited` thì dòng phân công không bị gỡ và ca trưởng không nhận thông báo lưu lại; chỉ phát hiện khi chốt lại. Khác BR-PAR-06 |
| 5 | `refresh` và `system-settings/public` là API ẩn danh chưa có giới hạn số lần gọi |
| 6 | Có mã lỗi đã khai nhưng không nơi nào trả: `MEMBER_PROFILE_ALREADY_EXISTS`, `SONG_LIST_ALREADY_APPROVED`, `EVENT_PARTICIPATION_NOT_FOUND`, `EVENT_PARTICIPATION_ALREADY_RESPONDED`, `ROSTER_ALREADY_EXISTS`, `ROSTER_INSUFFICIENT_MEMBERS`, `REHEARSAL_ATTENDANCE_NOT_FOUND`, `PRACTICE_NOT_ASSIGNED_TO_MEMBER` |
| 7 | So trùng giờ giữa hai lễ chỉ xét cùng ngày: lễ 23:30 và lễ 00:30 hôm sau không bị coi là trùng |
