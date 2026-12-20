# Dot • Bắt đầu sản xuất ASH REQUIEM I

**Dot, thực thi ngay toàn bộ lệnh trong file này.** Làm liên tục tới khi đủ 61 ảnh đạt và đã giao bản xem intro có lồng tiếng. Báo cho chủ dự án trong chính cuộc trò chuyện nhận lệnh mỗi 30 phút. Không chờ duyệt từng ảnh. Không thay gameplay, gắn phim vào game, merge main hoặc làm phần II.

## 1 · Phân công và mức suy luận

| Người làm | Model và effort đề xuất | Trách nhiệm |
|---|---|---|
| Dot chính | Giữ model phiên hiện tại, Medium nếu chọn được | Điều phối, kiểm ảnh, ghi sổ, Git, báo cáo. Tự làm âm thanh và dựng phim, chuyển High khi dựng và kiểm clip nếu có. |
| Một agent ảnh duy nhất | Astra 6.2 · Max | Đọc khóa, gọi công cụ tạo ảnh thật, so với mẫu, sửa từng ảnh. Một ID đang gen tại một thời điểm. Giữ cùng phiên qua nhiều cảnh khi có thể. |

Astra là agent điều khiển. Ghi riêng tên công cụ/model thực sự sinh ảnh. Dùng mức cao nhất khả dụng nếu giao diện không có đúng Max, nêu cấu hình thực ở báo cáo đầu. Nếu thiếu Astra, dùng đúng một agent có khả năng tạo ảnh gần nhất. Nếu không spawn được, Dot tự làm tuần tự. Không mở thêm agent kiểm ảnh hoặc làm clip. Nếu phải đổi phiên, dừng phiên cũ và truyền ID, ảnh khóa, ảnh liền trước, lỗi và commit gần nhất. Chỉ Dot chính ghi manifest và push.

## 2 · Khởi động

1. Vào repo **rua-den/ash-requiem**, lấy bản mới nhất của **docs/ash-story-dot-v1**. Đọc [đối chiếu truyện](../docs/story/README.md), [quy tắc hình](README.md), [prompt từng ID](SHOTS.md), [sổ ảnh](manifest.json) và [dựng phim](INTRO.md). Dùng đường dẫn tính từ gốc repo. File này điều phối thứ tự, nhân lực và nhịp báo cáo.
2. Fetch **art/ash-story-p1**. Nếu chưa có, tạo từ commit nguồn chứa file này và push nhánh. Nếu có, tiếp tục từ đó, giữ lịch sử và mọi ảnh đã làm. Không đặt lại manifest từ nhánh tài liệu. Nếu thiếu công cụ đếm, lấy riêng image/progress.py từ nhánh nguồn. Kiểm tra khả năng gen, TTS, dựng phim và gửi báo cáo định kỳ trước khi chạy. Thiếu một công cụ vẫn làm các phần độc lập.
3. Ghi giờ bắt đầu T0 theo giờ Việt Nam (UTC+7), gửi báo cáo mở việc ngay, sau đó tại T0 + 30, 60, 90 phút… Kích hoạt nhắc định kỳ trong phiên nếu có hỗ trợ. Dùng một lịch duy nhất cho cả ảnh và clip. Không đặt lại T0 sau mỗi push hoặc đổi phiên. Nếu không có khả năng chạy nền hoặc nhắn định kỳ, báo rõ giới hạn ngay, kiểm mốc khi còn hoạt động và gửi bù ở cơ hội đầu tiên. Không tuyên bố đã lên lịch nếu chưa xác minh được.
4. Dùng [sổ ảnh](manifest.json) làm hàng đợi. Đầu kỳ khi soạn lệnh là **0/61**. Luôn đo lại, không dùng số khởi điểm cho lần chạy tiếp.

## 3 · Khối lượng và thứ tự

| Đợt | ID | Số ảnh mới | Lũy kế |
|---|---|---:|---:|
| Khóa Kane, Tur, Requiem, Veyr | L01–L04 | 4 | 4 |
| Intro Veyr | I01–I12 | 12 | 16 |
| Khóa hai dạng Kagari | L05–L06 | 2 | 18 |
| Xuống vực và hai Boss đầu | P01–02, B01A–C, B02A–D | 9 | 27 |
| Tái sinh và đồng hành | R01–05 | 5 | 32 |
| Sáu lãnh địa sau | B03–B08, mỗi tầng A–C | 18 | 50 |
| Malachar và kết thúc | F01–06, E01–05 | 11 | 61 |

**61 ảnh đầu ra = 6 mẫu + 12 ảnh intro + 43 khung sau intro.** 55 khung kể chuyện bao gồm intro. Một MP4 intro 72 giây, bản có phụ đề và bản sạch của cùng phim. Không tự phát sinh thêm phim Boss trong đợt này. Số lượt gọi gen có thể cao hơn do sửa ảnh hoặc thấp hơn nếu trích được mẫu. Không tính biến thể, ảnh thử, contact sheet, frame nội suy hoặc lần gen lại thành ID mới.

**Lệnh cho agent ảnh** — Tạo lần lượt đúng các ID Dot giao theo image/SHOTS.md. Mỗi lần ghép khối chung trong image/README.md với mẫu gốc, ảnh khóa, cảnh trước đã đạt và chỉ dẫn nhóm. Dùng Kane Blackened Plate, Kagari R34. Tur cứu Kane tại Veyr. Kagari chỉ xuất hiện trong truyện từ B02, còn sừng tới lúc chết, không sừng từ R04. Trả từng file thật, thông tin tạo ảnh và nhận xét sai khác cho Dot. Khi lỗi, sửa riêng ID đó. Không tự đổi thiết kế, bỏ ID, ghi đè ảnh hoặc push.

**Lệnh cho Dot khi có ảnh** — So ở kích thước thật và 320×180 theo README. Ghi hồ sơ, hash và revision. Dùng revision dạng r01. history chứa bản ghi {revision, path, sha256, record}, active là bản sao đầy đủ của bản được chọn, record là đường dẫn JSON từ gốc. Chỉ ready sau QA. Commit và push tối đa ba ảnh mỗi cụm, đẩy ngay cụm lẻ ở mốc giao intro và cuối lượt. Ảnh chưa push báo riêng. Nếu ảnh lỗi chặn chuỗi phụ thuộc, thử sửa rồi xử lý việc độc lập, không lặp vô hạn cùng prompt.

## 4 · Giao intro ngay tại 16/61

Dot chuẩn bị giọng và âm thanh trong lúc agent làm ảnh. Thực thi [INTRO.md](INTRO.md) ngay khi đủ I01–12 đạt. Giao bản xem ngay khi xong, không đợi đủ 61. Agent ảnh tiếp tục L05 trở đi trong lúc Dot dựng nếu phiên hỗ trợ.

- Tự khóa KANE, TUR, COMMAND, KAGARI_D, KAGARI_H trong image/voices/lock.json. Hai dạng Kagari chung speaker, khác diễn xuất và xử lý. Có bản nghe so sánh riêng. Không đưa Kagari vào intro.
- Báo rõ số giọng locked thực, số câu đã thu, cảnh lên timeline, độ dài xuất, phụ đề, kết quả nghe và giải mã. Bản thiếu thoại là bản nháp. Giao MP4 có phụ đề xem ngay, bản sạch, SRT và mẫu giọng theo INTRO.md.
- Nếu sau khi giao có ảnh intro đổi revision, kiểm lại sources.json và dựng lại phần bị ảnh hưởng.

## 5 · Báo cáo 30 phút và cách tính ETA

Mỗi kỳ fetch lại production. Chạy từ gốc repo với Python 3.

```sh
git fetch origin refs/heads/art/ash-story-p1
python image/progress.py FETCH_HEAD
```

Chỉ dùng FETCH_HEAD khi fetch thành công. Nếu lỗi báo mốc xác minh cuối, không suy đoán. Script đếm ID ready có bản active trong lịch sử, tệp WebP đúng đường dẫn, hash khớp và hồ sơ đọc được. Dot vẫn phải kiểm hình thực tế. Nếu chỉ có GitHub connector, đọc cùng dữ liệu tại một SHA và kiểm tương đương. Không cộng lại ID khi đổi revision.

Ghi thời gian, số ID đạt và SHA mỗi kỳ vào image/reports/progress.md trên nhánh sản xuất để nối phiên. Dùng dữ liệu đó tính tốc độ thực tế gồm cả thời gian sửa, chờ và dựng phim. Sau ít nhất 30 phút và có ảnh đạt, tính tốc độ bằng số ảnh tăng ròng chia số giờ của tối đa 2 kỳ gần nhất. Giờ còn lại dự kiến bằng số ảnh còn lại chia tốc độ. Nếu không tăng hoặc đang bị chặn, ghi chưa đủ dữ liệu hoặc ETA tạm dừng. ETA clip ghi riêng. Không suy từ phần trăm ảnh ra phần trăm dựng phim.

Gửi mẫu sau cho chủ dự án bằng tiếng Việt, thay mọi dấu ngoặc bằng số thực. Gửi cả khi không tăng ảnh. Không chỉ ghi log trong repo.

```text
ASH REQUIEM I | [dd/mm HH:mm VN] | [đã chạy …] | kỳ [n]
Dot [model/effort] · Ảnh [model/effort] × 1 · Công cụ ảnh [tên]
Ảnh đạt và đã push [N]/61 ([%]) · còn [61−N] · kỳ này [+Δ]
Mẫu [x]/6 · Intro [y]/12 · Cảnh sau [z]/43
Đang làm [ID] · bản nháp [số] · chờ push [số] · cần sửa/bị chặn [ID và lý do]
Clip [giai đoạn] · giọng khóa [x]/5 · thoại [đã thu/tổng] · timeline [x]/12
Xuất [giây]/72 · SRT [trạng thái] · nghe/giải mã [trạng thái] · link xem [nếu có]
Tốc độ [ảnh/giờ] · ETA ảnh [giờ VN] · ETA clip [ước tính hoặc lý do chưa có]
Commit [SHA/link] · Việc 30 phút tới [ID và hành động] · Lần báo tiếp [giờ VN]
```

Báo ngay khi giao intro, khi có chặn cần chủ xử lý và khi đủ 61/61. Nếu clip còn dở sau 61 ảnh, tiếp tục báo tiến độ clip đến khi giao. Khi xong kiểm lại đủ 61 ID, tổng hợp revision, SHA, link xem và vấn đề còn lại, gửi báo cáo cuối rồi hủy lịch của tác vụ này. Nếu buộc dừng vì hết công cụ hay quyền, ghi rõ phần chưa hoàn tất, mốc tiếp tục và dừng lịch không còn công việc chạy. Không báo hoàn tất giả.
