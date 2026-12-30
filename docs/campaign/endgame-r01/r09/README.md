# R07–R09 · Hình khối, ánh sáng và chất liệu

Mốc so sánh R06 là `73d7dc6d`. Ba phần được thực hiện cùng nhau theo từng khu để kiểm tra ánh sáng trên đúng hình khối và chất liệu mới. Xem [tranh R02](../r02/concept/), [vị trí chụp](../r03/probes/shots.json) và [cách chụp trên Linux](../r04/README.md).

## Thay đổi theo khu

- Veyr V3 có những tấm ván tách đầu, hệ giằng dưới cầu, nẹp sắt, guồng cuốn và bóng dưới thác. V2 có miệng xả bằng đồng nhô khỏi bờ. V4 có bánh răng vùi một phần trong đất và gỗ gãy bọc đai ở rìa sân. Ánh hắt ấm ở V1 và V5 nhẹ hơn thay đổi tại cầu.
- Garden có bậc đá vôi nối xuống các vũng nước, nhiều dải nước đóng băng ở vách và bóng tán cây. G4 có các vệt băng mảnh, ngắt quãng. Bài kiểm tra đo cả độ trải của các dải nước dọc bờ để phát hiện khi chúng chỉ xuất hiện ở một chỗ.
- Morthis M1 có tượng lớn, mắt và môi được tạo độ sâu và tô đậm trong hốc. Ba vòm gãy, vách đá, bóng sát mép, sương dưới vực và các vệt sáng tạo thêm chiều sâu. Kiểm tra sự hiện diện của tượng sau khi gộp hình học, đường nhìn tại khúc quanh và vùng làm mờ cầu.

## Đối chiếu 15 góc

Đo theo [vùng màu R04](../r04/README.md). Sai lệch trung bình so với tranh ở vùng quanh nhân vật tăng nhẹ ở cả ba khu. Số liệu phản ánh màu của mọi vật trong vùng lấy mẫu, bao gồm mặt cầu và bóng đổ. Không dùng để tính phần trăm giống tranh.

| Vùng | R06 | R09 | Khác biệt còn thấy |
| --- | ---: | ---: | --- |
| Veyr | 6,3 | 7,1 | V3 tối hơn do gỗ và nẹp sắt. Máy móc ở V4 vẫn nhỏ hơn tranh. |
| Garden | 1,9 | 2,4 | G2 tối hơn. Các đường vân của G4 rõ hơn R06, bờ hồ vẫn đều và ít chi tiết hơn tranh. |
| Morthis | 1,0 | 1,4 | Tượng M1 rõ nét hơn nhưng bị cắt một phần ở trên. Đá và sương xa còn ít lớp. |

## Kiểm tra Linux trên `1633fe6a`

- Godot 4.8 Compatibility, llvmpipe, High, 1280 × 720, seed 27. Vị trí nhân vật và camera trùng R06 ở 15/15 góc, yaw 45°, pitch 52°, zoom 16,5. Dùng bước thời gian cố định. Chưa đo FPS GPU, chưa chạy Windows. Vẫn có cảnh báo VSync và sương thể tích khi dùng Compatibility.
- Veyr A/B và đường tắt dùng motor thật và giao tranh bằng fixture. Không có khung hình nào nhân vật ra ngoài camera. Bot Garden seed 1 thắng U/D trong 262,9 và 258,1 giây mô phỏng. Bot Morthis qua giếng và nhận Seal III, cả 10 mốc vị trí và thời gian đánh boss trùng R06. Ba lượt bot không chết, không rơi.
- Sáu góc gameplay đổi giữa 720p và 1080p. Riêng M1 thử thêm 960 × 540 rồi khôi phục 720p. Kiểm tra menu, cài đặt, Credits, chọn nhân vật và focus đạt 9/9 bằng chuột, bàn phím và tay cầm mô phỏng. Chưa thử tay cầm thật.
- QA độc lập duyệt mã và ảnh. Bản so sánh có ba cột Goal R02, R06, R09. Trên máy dựng, mở `.agent-work/previews/r09/AshRequiem.html` để kéo thanh so sánh, đổi ảnh gốc và nhấp đúp phóng to. Các ảnh chụp nằm ngoài Git.
- Validator đạt. `python scripts/run_smokes.py --jobs 2` đạt 253/253 trong 1.035 giây trên một lượt chạy.
