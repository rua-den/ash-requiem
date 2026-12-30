# R09B · Chất liệu sàn, vật thể và nhãn tương tác

So với R09 (`65321eb0`), dùng [tranh R02](../r02/concept/), [15 điểm chụp](../r03/probes/shots.json) và [cách chụp trên Linux](../r04/README.md). Bộ ảnh đặt ba cột theo thứ tự tranh gốc, R09 và R09B. Trên máy dựng, mở `.agent-work/previews/art2/AshRequiem.html`, kéo thanh phân cách và nhấp đúp để soi vân đá. Ảnh chụp và ZIP nằm ngoài Git.

## Nhãn trong cảnh

Nhãn mặc định ẩn. Mốc hiện chữ là 4 m tính bằng khoảng cách 3D từ motor đến điểm trên map. Vật tương tác được ưu tiên trước bia chỉ đường và cổng. Chỉ một nhãn hiện mỗi lúc. Chữ màu kem có viền sẫm và vẫn được che theo chiều sâu của cảnh. Giữ tầm tương tác 2,45 m và mốc 1,18 m cho lời vọng ở ngã rẽ. Gợi ý nhiệm vụ trên HUD độc lập với chữ trong cảnh.

Để kiểm tra, đi từ ngoài 5 m đến khoảng 3 m, tới sát, rồi quay ra. Đối chiếu hai bia Aqueduct và North Weir, tời Garden và phiến đá Morthis. Khi lời nhắc tương tác xuất hiện, tên ở vật thể rút gọn. Kiểm tra cả hướng bắc lẫn hướng tây ở tời để tránh chữ đè lên đầu Kane.

## Chất liệu và vật thể

- Veyr có đá bazan vỡ ở chỗ nấp, bề mặt ướt gần miệng xả, ván cầu bạc màu và rãnh mòn trên nền xưởng đúc. Các vật trang trí dùng lại vị trí che chắn cũ.
- Garden có thớ gỗ dọc cầu rễ, mạch đá vôi và vân khoáng ở bậc thềm. Bệ chạm vỏ sò bao quanh đài phun, mặt nước khớp lòng bể. Mặt hồ có bóng tán cây và vết rạn.
- Morthis có tro mịn, mép đá phiến vỡ và mảng đá ẩm. Giếng có hai lớp đá viền, xích và than hồng. Chuông có gờ đồng nổi.

## Đối chiếu màu

Ở mỗi góc, chuẩn hóa khung hình về 800 × 450. Lấy trung vị từng kênh RGB trong elip bán trục 134 × 68 px ở tâm, bỏ dải giữa cách trục dọc tối đa 38 px để bớt ảnh hưởng nhân vật. Tính trung bình độ lệch tuyệt đối so với R02 qua ba kênh và năm góc của mỗi khu. Số nhỏ hơn là màu cục bộ gần hơn. Phép đo vẫn lẫn vật thể và bóng đổ, không đo độ giống của hình khối hay chất liệu.

| Khu | R09 | R09B | Khác biệt còn thấy |
| --- | ---: | ---: | --- |
| Veyr | 7,1 | 4,2 | Cầu V3 còn tối, các dải đất V1 đậm hơn tranh. |
| Garden | 2,4 | 1,2 | G1 và G3 nhiều hạt hơn tranh. Hồ G4 thiếu lớp phản chiếu và bờ uốn lượn. |
| Morthis | 1,4 | 0,5 | M1 và M5 còn vệt tro lớn, phần trên tượng M1 vẫn bị cắt. |

## Kiểm tra Linux trên `cd65a904`

- Godot 4.8 Compatibility, llvmpipe, High, 1280 × 720, seed 27. Cả 15 góc trùng tọa độ nhân vật, vị trí và góc camera R09, zoom 16,5. Sáu lần chụp sau đổi kích thước giữa 720p và 1080p. Có cảnh báo VSync và sương thể tích trên Compatibility. Chưa đo hay tối ưu FPS, bỏ qua Windows theo yêu cầu.
- 25 ảnh kiểm tra nhãn ở hai độ phân giải, gồm hướng bắc tại tời Garden. Ở 720p, nhãn ẩn ngoài 5 m, hiện khi cách khoảng 3,1 m, vẫn hiện khi đứng sát và ẩn khi quay ra. Menu và focus đạt 9/9 với chuột, bàn phím và tay cầm mô phỏng. Chưa dùng tay cầm thật.
- Bot Veyr dùng motor thật và giao tranh dựng sẵn, qua cả A/B và đường tắt, không có khung hình ra ngoài camera. Bot Garden thắng U/D sau 262,9 và 258,1 giây mô phỏng. Bot Morthis qua giếng, nhận Seal III, kết thúc sau 176,4 giây mô phỏng. Mười mốc vị trí và thời gian đánh boss khớp R09. Garden và Morthis không chết, không rơi.
- QA độc lập duyệt mã và ảnh. Validator đạt, 253/253 smoke đạt trên Linux.
