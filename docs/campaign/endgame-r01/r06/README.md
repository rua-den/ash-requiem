# R06 · Địa hình và cảnh quan ba khu

Bản trước là `8c4fda67`. Dùng [quy trình chụp R04](../r04/README.md) với [15 vị trí](../r03/probes/shots.json) và [tranh R02](../r02/concept/). Bốn góc đầu của mỗi khu nằm trong một ảnh 2 × 2. Góc thứ năm nằm ở tệp riêng. Cột giữa và cột phải là ảnh trong game ở cùng vị trí, có HUD.

## Đối chiếu

- Veyr có vệt bánh xe đứt đoạn, lửa ven đường, xe gãy và đá vỡ ở lề. Kênh có bờ bazan, thác, bọt nước và bụi nước. Ba trụ vẫn dùng va chạm cũ. Đá ở A4 vẫn mờ đi khi che tầm nhìn.
- Garden có rễ đan vào bờ, cánh hoa dọc mép, thác phía tây cầu và bậc đá khoáng bên dưới bờ kênh. Bóng cành trên hồ là hình mô phỏng trong shader.
- Morthis có vách đá phân lớp, tượng, tháp chuông, sương dưới vực và vệt sáng xiên. Đường đồng trên sân chuông cố định theo vị trí sân, không phụ thuộc vào đòn đánh hay trạng thái của quái.

[Đo màu sàn như R04](../r04/README.md) bằng sai lệch tuyệt đối trung bình của các trung vị RGB quanh nhân vật, thang 0–255. Số nhỏ hơn là màu ở vùng đo gần tranh hơn. Kết quả không thể hiện mức độ giống toàn cảnh.

| Khu | R05 | R06 | Khác biệt còn thấy ở camera thật |
| --- | ---: | ---: | --- |
| Veyr | 8,4 | 6,3 | V3 vẫn có nhiều đá sáng và ít gỗ, sắt hơn cầu trong tranh. V4 còn thiếu chi tiết cơ khí lớn ở rìa sân. |
| Garden | 0,5 | 1,9 | Màu G3 và G5 lệch hơn trước. G4 có bóng cành rõ hơn nhưng giữa hồ còn ít chi tiết. Gợn nước cố định theo thiết kế cảnh đóng băng. |
| Morthis | 3,9 | 1,0 | Tượng M1 và các vòm đá còn nhỏ so với hình mẫu, đường bao sân còn đều. |

## Kiểm tra Linux trên `7c493eae`

- Godot 4.8 Compatibility, Xvfb, llvmpipe, High, seed 27, 1280 × 720. Cả 15 góc đều trùng vị trí nhân vật, vị trí và góc camera, zoom 16,5 với bản trước. Lượt chụp dùng bước thời gian cố định, không dùng để đo FPS. Không chạy Windows.
- Veyr A/B và đường tắt dùng motor thật với giao tranh mô phỏng bằng fixture. Không có khung hình nhân vật ra ngoài camera. Bot seed 1 thắng Garden U/D trong 262,9 và 258,1 giây mô phỏng. Bot Morthis qua giếng, thắng và nhận Seal III trong 176,4 giây. Cả ba lượt bot không chết và không rơi. Mười điểm kiểm tra vị trí cùng thời gian các pha boss Morthis trùng lượt R05.
- Kiểm tra sáu góc sau khi đổi qua lại giữa 720p và 1080p. Menu, cài đặt, Credits và chọn nhân vật đạt 9/9 kiểm tra bằng chuột, bàn phím và tay cầm mô phỏng. Chưa thử tay cầm vật lý.
- QA độc lập duyệt bản tích hợp. Cảnh báo VSync và sương thể tích của Compatibility vẫn xuất hiện. Khi nhập dự án ban đầu, Godot báo thiếu sáu texture Quaternius ở hai bộ nhân vật cũ. Lượt chụp và chơi Morthis không báo lỗi.
- `python scripts/validate_project.py` đạt. `python scripts/run_smokes.py --jobs 2` đạt 253/253 trong một lượt 859 giây.
