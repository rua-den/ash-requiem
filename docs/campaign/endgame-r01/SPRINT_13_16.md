# Sprint 13–16 · Đường về

Bắt đầu ở `05e83376`. Huy muốn thấy thay đổi ngay trong màn chơi và hiểu vì sao đấu tới ngai. Chiến dịch đã có kết thúc Phần I. Tám ấn mở điện, Malachar giữ khiên trên thành, Kane phải tự ra lệnh rút quân. Hai quả táo ở cuối giữ nguyên khoảng lặng.

| Sprint | Phần người chơi trải nghiệm | Cách đối chiếu |
| --- | --- | --- |
| 13 | Veyr, cái giá của lệnh giữ vị trí. Thấy chiến tuyến bị bỏ lại ngay từ trận đầu, nhận ra khiên móp và cáng vỡ. | So camera gốc, ảnh trận đầu, đường bot và va chạm. |
| 14 | Kane mang ký ức về tấm khiên tới Azrakar. Khi giành vương miện, đường đã sửa hay bỏ qua ở Gharoth có ý nghĩa đối với người khiêng cáng. | Kiểm tra hai nhánh và tải lại. Chưa ra lệnh thì chưa ai rút. Không tự trao ấn hoặc mở kết. |
| 15 | Phía sau Malachar là một thành phố đang sống. Khi người chơi ra lệnh, hai hàng quân mở đường cho thương binh. | Ảnh cùng camera trước và sau ở Throne, lúc chờ lệnh và sau tương tác. |
| 16 | Xác minh người chơi nhìn thấy cảnh mới, đọc được lời thoại và đi hết Phần I. | Bot từ hồ sơ trắng, kiểm UI, QA độc lập, smoke và gói Windows có mã bản dựng nhận diện được. |

Dùng ảnh ở `.agent-work/previews/s5-8/chapters-after` làm tham chiếu cho cảnh 01 và 11. Mốc gốc Sprint 12 không sửa các cảnh này. Không đưa ảnh, hồ sơ thử hoặc log vào git.

## Kết quả trên main local

Mã game sau lần sửa cuối là `13829d9e`. Bản Windows dùng `222ee80e`, chỉ đổi bốn trường phiên bản của hai preset xuất so với bản game đó. Menu, ZIP, FileVersion và ProductVersion đều là 0.8.7. Không thay định dạng save. Chưa push hay phát hành.

- `70b12e08` dựng lại mặt đường, vòm cháy, cờ rách, hàng khiên và cáng bỏ lại ở Ash Field tới Gate Approach. Va chạm của cảnh có và không có trang trí giống nhau. Bot vượt 01a, 01b, 02a trong 940 tick, đi 39,5 m và ghi 19 lần trúng đòn.
- `d8a94afb` nối mệnh lệnh của Command ở Veyr với ký ức về khiên nứt ở Azrakar và quyết định của Kane. Sĩ quan nhắc con đường đã sửa hoặc đoạn bị cuốn trôi dựa trên hồ sơ VI. Khi dữ liệu chưa đủ, người chơi nghe lời báo trung tính. Đây là thay đổi lời thoại theo hành động, cả hai đường cùng dẫn đến một kết thúc Phần I.
- `a5bf8fbf` thay nền trống sau Malachar bằng thành phố nhiều tầng, cầu vòm và tháp. Mười cửa sổ vẫn là điểm sáng mà Malachar bảo vệ. `bf082634` cho phép xem lại cảnh cáng đi qua sau lệnh mới trong Replay dù lần giải phóng đầu đã được lưu. `13829d9e` tách đoàn cáng khỏi Kagari và áo choàng của Malachar khi Continue từ vương miện.
- Chọn CAMPAIGN để chơi. Đánh bại Malachar chỉ trao vương miện. Đến gần sĩ quan, quay về hàng quân, thả rồi bấm G khi hiện Order the withdrawal. Trên hồ sơ đã hoàn tất, dùng REPLAY THE DUEL để chơi lại trận cuối. Không cần xóa save.

### Bằng chứng cục bộ

- Thư mục `.agent-work/previews/s13-16/`. Clip không tiếng `Veyr.mp4` từ bot hồ sơ trắng và `Home.mp4` từ bản sao mốc vương miện đã kiếm bằng bot. Ảnh `release-film/` chụp khi sĩ quan báo cáo và sau lệnh 0,917 giây, 1,667 giây. Driver quay dừng ở khung 110 sau lệnh nên Godot báo tài nguyên còn giữ khi thoát. Kiểm tra hoàn thành dùng lượt độc lập.
- Hai bộ ảnh `final720/`, `final1080/` dùng cảnh dựng sẵn ở camera chơi thật để so bố cục 11 khu. Ảnh menu và giao diện ở `menus-720/` và `menus-1080/`, 12 màn hình mỗi cỡ. Profile 600 khung tại từng điểm dựng sẵn, GL 720p trên RTX A1000 Laptop, p95 Veyr 1,929 ms, Throne 4,339 ms. Số này không đại diện toàn bộ lượt chơi.
- `.agent-work/s16-final-chain/` dùng hồ sơ riêng từ đầu tới cuối, 15 mốc, kiểm tra hash driver và save. Đủ 8 ấn, vương miện tách khỏi lệnh, 5 cảnh kết, hai quả táo im lặng 4,5 giây. Tải lại Part I complete giữ nguyên cả 9 tệp. Bot Combat Lab katana_varied_1 thắng sau 152 giây mô phỏng. Đây là kết quả bot, chưa kiểm tay cầm vật lý, máy sạch hay người chơi chấm điểm.
- `build/AshRequiem-0.8.7-win64.zip` có SHA-256 `3C945D7187F2705AFCC00C55D73582744EA26D36CA42C4B28A46DF1F18ADA74A`. Kiểm tra ZIP đạt, 217/217 tài sản có hồ sơ, hai tệp thông báo khớp kho nguồn.
- Validator đạt. Bản tích hợp qua 252/252 smoke (2 job, 1231 giây), gồm menu_resize_focus, pad_pause, pause_input_regression, campaign_help_layout và throne_course. Lab và Endless chạy 120 giây mỗi chế độ từ gói xuất. EXE khởi động 20 lần không lỗi, bộ nhớ khi chờ ổn định ở 387,3 MB từ giây 30 tới 123. QA độc lập kiểm lại ảnh đã sửa và EXE trong ZIP trùng EXE rời. Log ở `.agent-work/s16-{smokes,pack,exe,rebuild}.log`.
