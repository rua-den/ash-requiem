# Sprint 5–8 · Đồ họa toàn game

OC và Advisor chốt phạm vi từ `32e0a730`. Ưu tiên đọc được nhân vật, đòn sắp tới và đường đi trên camera thật. Giữ khả năng đổi cấu hình, không thay đổi chiến đấu, thời gian mô phỏng, dữ liệu lưu, vị trí camera hay cổng va chạm. Mục tiêu của vòng này là nâng chất lượng cảnh đang chơi trên toàn game, chưa thay mới mọi mô hình và phim.

| Sprint | Phạm vi | Cách kiểm |
| --- | --- | --- |
| 5 | Khử răng cưa theo renderer và mức cấu hình cho Lab và toàn bộ Campaign. Hoàn thiện bờ xa Aqueduct. | Kiểm tra cả đường vào chương muộn, ngân sách Low và High, xem A1 mặc định và A4 zoom 24. Cột đỡ đạn cùng tick. |
| 6 | Ánh sáng và vật liệu theo địa điểm từ I đến VIII và Throne. | So ảnh cùng camera trước và sau. Giữ màu nhận diện từng vùng, tương phản giữa nền và nhân vật, đòn báo nguy và vật thể tương tác. |
| 7 | Tập trung Combat Lab và các màn xem trước nhân vật, vũ khí. | Bớt họa tiết cạnh tranh với đòn đánh. Kiểm tra bóng, đường viền, độ rõ của vũ khí và chữ ở màn hình thực. |
| 8 | Chốt bản tích hợp và kiểm thử hồi quy. | QA độc lập, validator, toàn bộ smoke, bot Part I và Lab, ảnh so sánh, chạy gói Windows và kiểm tra nguồn tài sản. |

Ảnh kiểm chứng lưu trong `.agent-work/previews/s5-8/`. Các lượt chụp dựng cảnh để so sánh mỹ thuật được tách riêng khỏi lượt bot tự đi qua Campaign. Đo thời gian mô phỏng riêng với tốc độ hiển thị thật.

## Sprint 5 · Bờ đá và khử răng cưa

Đã tích hợp bờ đá Veyr ở `5f4ae174` và cấu hình AA ở `750a6518`, bổ sung kiểm tra cờ hiệu ứng ở `5e6d173b`. Với Compatibility, Low tắt AA, Normal dùng MSAA 2×, High 4×. Forward+ giữ cấu hình cũ. Tất cả chương áp dụng cấu hình khi mở bản đồ, kể cả vào thẳng từ chương muộn. Smoke kiểm cả ba mức và thay đổi trực tiếp.

Đối chiếu bốn lượt bot tại `.agent-work/previews/s5-8/veyr/` trên `5e6d173b` với mốc Sprint 2. Lệnh bắt buộc để tái lập có `--fixed-fps 60 --single-threaded-scene`, seed 1, Compatibility. Ở 720p và 1080p, hai chiều, toàn bộ 89 dòng log ảnh, bắn, va chạm và kết quả đều khớp. Lượt riêng của Designer từng lệch mốc va chạm A4. Khi chạy lại trên main với cùng tham số, cột chắn ở tick 2145 và 7141, ra khỏi chỗ nấp vẫn trúng ở 7397. Mép tím sau guồng nước đã được che bằng bờ đá, không thêm vật cản.

## Sprint 6 · Ánh sáng từng vùng

Tích hợp `206bdc31` và công cụ ảnh `8576ab7a`, main `c5f2fc81`. Điều chỉnh màu nguồn sáng riêng cho I–VIII và Throne. Đèn bổ sung quanh nhân vật không đổ bóng và tắt ở Low. Giữ bộ đèn sẵn có của Garden, Morthis và Nerissa. Ba smoke ánh sáng, chuyển cấu hình và bờ kênh đều đạt.

Hai thư mục `.agent-work/previews/s5-8/chapters-before/` và `chapters-after/` dùng `tests/tools/capture/campaign_gallery.gd` để dựng cùng 11 cảnh với camera game, 1280×720, Normal, Compatibility. Các dòng ghi vị trí nhân vật trên màn hình, số địch trong danh sách theo dõi và AA đều khớp. Cả 11 ảnh thay đổi màu. Đây là các tình huống dựng sẵn, tách riêng khỏi lượt đi thật của bot. Nền tối ở Nerissa và Garden vẫn cần chú ý đến độ rõ của giáp đen.

## Đang tích hợp

Sprint 7 tại `../ash-s7-lab` và `../ash-s7-preview`. Ảnh trước nằm ở `.agent-work/previews/s5-8/`. Sprint 8 kiểm tra như bảng trên, ghi SHA và gói Dot từ nền `4f77993c`. Heartbeat 30 phút trong thread đang bật.
