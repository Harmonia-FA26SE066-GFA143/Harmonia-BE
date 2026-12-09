# Hướng dẫn vẽ Activity Diagram cho Harmonia

Activity diagram trả lời "ai làm bước gì, theo thứ tự nào" (state diagram trả lời "bản ghi đi qua những trạng thái nào").
Sơ đồ nộp báo cáo thì **vẽ tay** (draw.io, Astah...). Khối Mermaid ở mục 4 chỉ là hình mẫu — xem bằng Markdown Preview
hoặc <https://mermaid.live>.

## 1. Use case cần vẽ

Chỉ vẽ use case có rẽ nhánh hoặc nhiều actor chuyền việc. Use case chỉ xem dữ liệu thì bỏ.

| Sơ đồ | Use case |
|---|---|
| Chuẩn bị một sự kiện (tổng) | UC-12 → UC-22 → UC-13 → UC-24…UC-27 |
| Đề xuất và duyệt danh sách bài hát | UC-22, UC-13 |
| Gợi ý và chốt phân công | UC-25, UC-25a, UC-25b, UC-26, UC-27 |
| Nộp và chấm bài tập | UC-09, UC-10, UC-29 |
| Quên mật khẩu | S-03 |
| Lễ Giáng Sinh nhiều ca đoàn | UC-37, UC-32, UC-12, UC-12E, UC-39, UC-22, UC-23, UC-20 |

## 2. Cách vẽ

1. Mỗi actor một swimlane (tên role: `ParishPriest`, `ChoirDirector`, `ChoirMember`, `Admin`), thêm lane `Hệ thống`.
2. Viết luồng ra giấy trước: `ai – làm gì`, mỗi dòng một hành động.
3. Vẽ luồng chính từ trên xuống, rồi thêm nhánh rẽ. Nhánh lỗi chỉ ghi "Báo lỗi", không cần mã lỗi.
4. Tối đa ~15 hành động một sơ đồ, vừa một trang A4. Tiêu đề: `Activity Diagram – <mã UC> <tên use case>`.

| Phần tử | Hình vẽ |
|---|---|
| Bắt đầu | Chấm tròn đen — đúng một |
| Kết thúc | Chấm đen trong vòng tròn — có thể nhiều |
| Hành động | Chữ nhật bo góc, động từ + bổ ngữ |
| Quyết định / gộp nhánh | Hình thoi; nhánh ra ghi `[Có]` / `[Không]` |
| Fork / Join | Thanh đen đậm |

## 3. Checklist

- [ ] Một nút bắt đầu, mọi đường đều tới nút kết thúc.
- [ ] Mỗi hành động đúng lane, mỗi hình thoi có nhãn cho mọi nhánh.
- [ ] Fork bao nhiêu nhánh thì join bấy nhiêu.
- [ ] Trạng thái nhắc tới khớp state diagram.

## 4. Sơ đồ mẫu

### 4.1 Chuẩn bị một sự kiện — sơ đồ tổng

```mermaid
flowchart TD
    S(( )) --> A1

    subgraph PP[ParishPriest]
        A1[Tạo sự kiện, gán ca đoàn phục vụ và ca đoàn phụ trách]
        A2[Publish sự kiện]
        C1[Duyệt SongList]
    end

    subgraph CD[ChoirDirector ca đoàn phụ trách]
        B1[Soạn và gửi duyệt SongList]
        B2[Mời ca viên xác nhận tham gia]
        B3[Phân công và chốt ServiceRoster]
    end

    subgraph CM[ChoirMember]
        M1[Xác nhận tham gia]
        M2[Xem phân công, tập hát]
    end

    A1 --> A2 --> F1[/ song song /]
    F1 --> B1 --> C1 --> D1{Duyệt?}
    D1 -- Không --> B1
    F1 --> B2 --> M1
    D1 -- Có --> J1[/ chờ cả hai /]
    M1 --> J1
    J1 --> B3 --> M2 --> E(((" ")))
```

### 4.2 Đề xuất và duyệt danh sách bài hát — UC-22, UC-13

```mermaid
flowchart TD
    S(( )) --> A1

    subgraph CD[ChoirDirector]
        A1[Xếp bài vào các vị trí trong lễ]
        A2[Gửi duyệt]
    end

    subgraph SYS[Hệ thống]
        D1{Sự kiện đã publish và chưa có bản duyệt?}
        B1[Tạo phiên bản Draft mới]
        B2[Chuyển Submitted, báo cha xứ]
        B3[Lưu quyết định, báo ca trưởng]
        X1[Báo lỗi]
    end

    subgraph PP[ParishPriest]
        C1[Approve / Reject / RequestRevision]
    end

    A1 --> D1
    D1 -- Không --> X1 --> E1(((" ")))
    D1 -- Có --> B1 --> A2 --> B2 --> C1 --> B3 --> D2{Approve?}
    D2 -- Có --> E2(((" ")))
    D2 -- Không --> A1
```

### 4.3 Gợi ý và chốt phân công — UC-25…UC-27

```mermaid
flowchart TD
    S(( )) --> A1

    subgraph CD[ChoirDirector]
        A1[Xin gợi ý phân công]
        A2[Xem gợi ý, chỉnh tay nếu cần]
        A3[Chốt roster]
    end

    subgraph SYS[Hệ thống]
        D1{Có SongList đã duyệt và yêu cầu nhân sự?}
        B1[AI chọn người, luật lấp chỗ trống]
        B2[Báo thiếu người nếu có]
        B3[Roster = Finalized, gửi thông báo]
        X1[Báo lỗi]
    end

    subgraph CM[ChoirMember]
        M1[Nhận thông báo phân công]
    end

    A1 --> D1
    D1 -- Không --> X1 --> E1(((" ")))
    D1 -- Có --> B1 --> B2 --> A2 --> A3 --> B3 --> M1 --> E2(((" ")))
```

Ứng viên hợp lệ: ca viên đang hoạt động, có kỹ năng đã duyệt, đã xác nhận tham gia.

### 4.4 Nộp và chấm bài tập — UC-09, UC-10, UC-29

```mermaid
flowchart TD
    S(( )) --> A1

    subgraph CD[ChoirDirector]
        A1[Giao bài tập, hạn nộp]
        A2[Nghe và chấm, viết nhận xét]
    end

    subgraph SYS[Hệ thống]
        D1{Còn hạn và chưa đạt?}
        B1[Lưu bản thu]
        X1[Báo lỗi]
    end

    subgraph CM[ChoirMember]
        M1[Thu âm và nộp]
        M2[Xem kết quả]
    end

    A1 --> M1 --> D1
    D1 -- Không --> X1 --> E1(((" ")))
    D1 -- Có --> B1 --> A2 --> M2 --> D2{Passed?}
    D2 -- Có --> E2(((" ")))
    D2 -- Không --> M1
```

### 4.5 Quên mật khẩu — S-03

```mermaid
flowchart TD
    S(( )) --> A1

    subgraph U[Người dùng]
        A1[Nhập email]
        A2[Mở link, nhập mật khẩu mới]
    end

    subgraph SYS[Hệ thống]
        D1{Email có tài khoản?}
        B1[Tạo token hạn 1 giờ, gửi email]
        B2[Trả thành công]
        D2{Token hợp lệ?}
        B3[Đổi mật khẩu, đăng xuất mọi thiết bị]
        X1[Báo lỗi]
    end

    A1 --> D1
    D1 -- Có --> B1 --> B2
    D1 -- Không --> B2
    B2 --> A2 --> D2
    D2 -- Không --> X1 --> E1(((" ")))
    D2 -- Có --> B3 --> E2(((" ")))
```

Cả hai nhánh D1 trả cùng một phản hồi — không lộ email nào đã đăng ký.

### 4.6 Lễ Giáng Sinh nhiều ca đoàn — UC-37, UC-32, UC-12, UC-12E, UC-39, UC-22, UC-23, UC-20

```mermaid
flowchart TD
    S(( )) --> AD1

    subgraph AD[Admin]
        AD1[Tạo ca đoàn, gán ca trưởng, tạo mùa phụng vụ]
    end

    subgraph PP[ParishPriest]
        P1[Sinh sự kiện từ giờ lễ, thêm lễ vọng 24/12]
        P2[Gán ca đoàn phục vụ, chọn ca đoàn phụ trách, publish]
        P3[Duyệt SongList]
    end

    subgraph LD[ChoirDirector ca đoàn phụ trách]
        L1[Soạn SongList, mời ca viên, phân công]
    end

    subgraph OD[ChoirDirector ca đoàn khác]
        O1[Chỉ xem; tạo buổi tập cho ca đoàn mình]
    end

    subgraph CM[ChoirMember]
        M1[Xác nhận tham gia, tập hát]
    end

    AD1 --> P1 --> P2 --> F1[/ song song /]
    F1 --> L1 --> P3
    F1 --> O1 --> M1
    P3 --> J1[/ chờ /]
    M1 --> J1 --> E(((" ")))
```

Lễ vọng 24/12 tối thuộc mùa Giáng Sinh dù mùa bắt đầu 25/12. Ca đoàn không phụ trách không sửa được danh sách bài,
lời mời, phân công.
