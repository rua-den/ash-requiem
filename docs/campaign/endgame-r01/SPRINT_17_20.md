# Sprint 17–20 · Đường đưa người về

OC và Advisor duyệt sau khi đối chiếu ảnh 11 khu của bản 0.8.7. Ba màn trước Throne còn nhiều nền trống, trong khi hành động giải cứu ở đó là lý do để Kane ra lệnh rút quân. So sánh cùng camera với `.agent-work/previews/s13-16/final720/` và `final1080/`. Đọc `STORY_AND_ENCOUNTERS.md` trước khi viết thoại.

| Sprint | Thành quả trong lượt chơi | Cách kiểm tra |
| --- | --- | --- |
| 17 · Gharoth | Bờ đường sạt, rễ cây đè bánh và rãnh xe thay dải đất trống. Khi người chơi sửa xong, cho thấy đoàn người có thể đưa thương binh qua đường. Dùng lại trạng thái đường đã có. | So ảnh 08 ở hai nhánh sửa và đi vòng, mở lại VI, đối chiếu lời sĩ quan ở Throne. Giữ tín hiệu loam và va chạm. |
| 18 · Nocthar | Hốc đèn, cột và dấu gót làm rõ bản thể. Dấu sáp nguyên trên thư cho người chơi thấy đã có người xin đình chiến. | So ảnh 09, nhận biết bằng hình và độ sáng. Xem và bỏ qua sổ đều đi tiếp được. Thư chưa chứng minh ai đã chặn nó. |
| 19 · Azrakar | Tạo chiều sâu bên ngoài vực, tách bóng từng cặp tay và chỗ trú. Tấm khiên của đơn vị Veyr nối lời Tur nhận trách nhiệm với việc cứu người đầu hàng. | So ảnh 10, đọc đòn và cứu bằng thao tác thật. Chưa cứu thì chưa có ấn VIII. |
| 20 · Tích hợp | Đóng gói Windows nhận diện được, giữ gói 0.8.7 để so. | Hồ sơ trắng tới hai quả táo, mở lại trước và sau lệnh rút, kiểm Replay, validator, toàn bộ smoke, QA độc lập, metadata EXE và ZIP, kiểm nguồn tài sản. |

Mỗi sprint chạy bot trong mode thật, ghi tick và retry. Kiểm tra UI/UX cả 720p lẫn 1080p, resize, chuột, phím, tay cầm mô phỏng, focus, Back, modal, input lọt qua và phụ đề che diễn biến. Sửa lỗi tái hiện được trước khi kết thúc. Merge từng phần đã kiểm tra vào main local. Không push. Chưa mở Phần II.

## Bản chơi 0.8.8

OC tích hợp trên `main` từ `f88ceb1a` tới `11711a146794c9ddfdcfaf59c5041737f4fda6ba`. QA độc lập đã đọc diff và xem ảnh sau khi ghép. Phiên bản này giữ định dạng save và không mở Phần II. Chọn Campaign để chơi các chương VI–VIII đã mở khóa.

| Mốc | Điều thấy trong game | Kiểm chứng |
| --- | --- | --- |
| Gharoth · `35e09d8a` | Đá xói lở và cây hóa đá dọc đường. Vệt bánh xe dẫn về xe bị giữ. Khi sửa vai đường phía tây, hai người lập tức đưa một người bị thương qua ván. | Phím G ở mốc thử, mở lại đặt cáng ở bờ bên kia. Đi vòng để lối đóng. Đã sửa hình học bờ lấn qua mốc 8 m rồi kiểm lại 14/14. |
| Nocthar · `fc1034e4` | Vòm kho thư, bục đọc và bóng cột dài. Khi trận đấu bắt đầu, dấu chân minh họa biến mất. Lời xin đưa người thân về nhà nằm trên nếp gấp ngoài thư. Cả ba dấu sáp còn nguyên. | 9/9 bài kiểm tra. Trên Low, dấu gót thật làm sáng thêm 49 hoặc 130 điểm ảnh tại hai vị trí thử. Bốn vị trí giả không có điểm sáng thêm. Sổ lộ trình không ghi save. Bot có và không đọc ghi chú đều vào VIII. |
| Azrakar · `1565c244` | Phù điêu Tur còn nguyên sừng và bốn khiên nứt. Lệnh ở Veyr vang lại trước lời nhận trách nhiệm. Viền báo đòn ôm vùng nguy hiểm. Vị trí chống tay có dấu riêng. | 11/11 bài kiểm tra. Thử né một mình không trao ấn. Trong lượt dựng từ mốc đầu hàng, sau một lần thử lại, người lính đi 90 tick mới nhận VIII. Phụ đề tránh người lính ở cả 1080p và 720p sau resize. |

### Bằng chứng cục bộ

- Ảnh và clip trong `.agent-work/previews/s17-20/`. `changes-1080.png` và `changes-720.png` đặt bản 0.8.7 bên trái, 0.8.8 bên phải. Mỗi ảnh dùng cùng vị trí camera chơi. Thư mục `road-final/`, `wax-final/`, `mercy-final/` dùng mốc dàn sẵn trong hồ sơ thử, có điều khiển qua input. Hai bộ `menus-720/`, `menus-1080/` gồm 12 màn hình mỗi bộ.
- `Gharoth-Nocthar.mp4` và `Azrakar.mp4` trích từ các lượt chơi bằng bot, không âm thanh. Khi thoát công cụ quay AVI, Godot báo còn tham chiếu tài nguyên. Các lượt kiểm tra độc lập bên dưới không dùng AVI để xác nhận kết quả.
- `.agent-work/s20-chain/` là lượt 15 mốc liên tục từ hồ sơ trắng. Đối chiếu driver gốc, tệp lưu và kết quả từng mốc. Gharoth 2364 tick, Nocthar 1684 tick, Azrakar 1276 tick tới đầu hàng rồi tiếp tục 1160 tick với 3 lần hụt. Sau tám ấn, đòn cuối chỉ trao vương miện. Khi tải lại, giữ phím hoặc quay sai phía không ra lệnh. Thao tác mới ở tick 274 phát một lệnh. Đủ năm cảnh kết, 4,5 giây im lặng bên hai quả táo, tải lại giữ nguyên chín tệp. Đây là kiểm thử tự động.
- Gói `build/AshRequiem-0.8.8-win64.zip` có SHA-256 `40E20D093268844119D97E71BD0C34FCB6B94CE5C4B92348E21B9F0919F2BE69`. EXE trong gói khớp EXE xuất trực tiếp. FileVersion và ProductVersion đều là 0.8.8. Kiểm ZIP đạt, 217/217 tài sản có hồ sơ, hai tệp thông báo khớp. Giữ ZIP 0.8.7.
- Lab và Endless chạy từ gói xuất 120 giây mỗi chế độ. EXE mở 20 lần, không có lỗi khởi động. Bộ nhớ khi chờ 388,4 MB từ giây 30 đến 121. Bot Lab thắng sau 152 giây mô phỏng. Chưa thử tay cầm vật lý, máy sạch hay người chơi chấm điểm. Không push hoặc phát hành.
- Validator đạt, 252/252 smoke trên bản tích hợp (2 job, 949 giây). Kiểm tra riêng menu_description đạt trên Linux. Kiểm tra dùng chuột, phím, tay cầm mô phỏng, quay lại và giữ focus qua resize. Xem log tại `.agent-work/s20-{smokes,bot,build,pack,exe}.log`. Các ảnh 12 màn hình tại `ui-720.png` và `ui-complete-1080.png` cùng thư mục với clip.
