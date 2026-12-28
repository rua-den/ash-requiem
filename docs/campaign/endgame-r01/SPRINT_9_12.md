# Sprint 9–12 · Giáp Kane, địa hình và hiệu năng

OC và Advisor tiếp tục từ `583cdd64`. Mục tiêu là giúp người chơi nhận ra vai, thân và hướng của Kane khi giáp đen nằm trên nền tối. Giữ chất kim loại và màu riêng từng vùng. Không đổi mô hình, hoạt ảnh, va chạm, camera, tiến độ hay thời gian chiến đấu.

| Sprint | Phạm vi | Bằng chứng |
| --- | --- | --- |
| 9 | Độ rõ của Kane JawPinned ở Garden và Nerissa | So cùng camera, cùng tư thế trên nền cũ và mới. Kiểm tra phần giáp, tránh đo lẫn kiếm và vòng báo đòn. |
| 10 | Mặt đá đường Garden, bờ đá phiến và phân cách nước ở Nerissa | Kiểm tra đường đi, vòng đỏ và vàng, nhịp lát đá và bờ nước. |
| 11 | Đo chi phí hiển thị trên GPU của máy | Chạy cửa sổ thật, tách thời gian khung khỏi thời gian GPU. So bản cũ và mới, ghi thông số đồ họa. |
| 12 | Chốt revision | QA độc lập, bot Campaign và Lab, bộ smoke, gói Windows và gói chuyển cho Dot. |

Ảnh đối chiếu ban đầu ở `.agent-work/previews/s5-8/chapters-after/`. Thử nghiệm mới lưu trong `.agent-work/previews/s9-12/`. Các lượt đo có dựng cảnh và các lượt bot từ hồ sơ trắng là hai phép kiểm riêng.

Theo yêu cầu bổ sung của Huy, từ Sprint 12 sẽ kiểm tra giao diện mỗi sprint. Lượt đầu bao gồm ảnh menu ở 720p và 1080p, đổi cỡ cửa sổ, chuột, bàn phím và tay cầm mô phỏng. Kiểm tra focus, chồng lớp, chữ bị cắt, điều hướng quay lại và input lọt vào trận.

## Bản tích hợp 0e4383b0

- Sprint 9 và 10 ở `35cbdae6`. Chỉ Garden và Nerissa dùng bản sao cục bộ của ba bề mặt giáp tối với độ kim loại tối đa 0,42. Mũ, màu, bản đồ bề mặt và độ nhám giữ nguyên. Garden giảm tương phản mạch đá, Nerissa thêm lớp đá phiến và mép ẩm. Smoke giáp và vật liệu đều đạt.
- Công cụ chụp menu cũ dùng cấu hình mặc định 1600×900 bất kể độ phân giải yêu cầu. Bản mới áp dụng kích thước sau khi cô lập cài đặt, chờ màn tải đóng và kiểm kích thước ảnh. Bài test mới thử chuột, Esc và nút B mô phỏng theo luồng Settings → Credits → đổi kích thước → quay lại → chọn nhân vật → đổi lại kích thước. Chín kiểm tra cửa sổ thật đạt.
- Armory Characters từng gợi ý V hoặc X để đổi chế độ xem dù chỉ tab Weapons hỗ trợ. Đã tái hiện trước khi sửa và đạt hai smoke sau khi sửa ở `2fe6fa95`. Tệp red.log và green.log trong `.agent-work/previews/s12-hints/`. Ảnh mới ở `.agent-work/previews/s9-12/menus-720` và `menus-1080`. Kiểm UI/UX là yêu cầu trong AGENTS.md cho các sprint sau.
- Gallery đã kiểm riêng ba ca từ chối khi thiếu tệp đánh dấu, sai thư mục hoặc đo với FPS cố định. Dùng `--profile` khi đo, không dùng `--fixed-fps`. Đặt APPDATA, XDG_DATA_HOME và ASH_GALLERY_PROFILE cùng trỏ đến một thư mục thử mới có `.ash-gallery-test`.

## Kết quả trên 0e4383b0

Đã loại lượt đầu có lỗi nạp ảnh arrival của Nerissa và đo lại sau import. Không còn lỗi trong log đo mới. RTX A1000 Laptop GPU, Godot 4.8 Compatibility, Normal, 2× MSAA, scale 100%, tắt VSync và giới hạn FPS. Mỗi cảnh giữ nguyên camera và tạm dừng mô phỏng. Mỗi ô là trung vị của ba lượt, mỗi lượt 600 khung sau làm nóng. Đơn vị ms, so với mã game Sprint 8. Đây là chi phí hiển thị cảnh dựng, chưa đo FPS của trận thật.

| Cảnh | p95 thời gian khung 720p cũ → mới | p95 1080p cũ → mới | GPU trung vị 1080p cũ → mới |
| --- | --- | --- | --- |
| Garden Road | 1,684 → 1,698 | 2,552 → 2,527 | 2,124 → 2,108 |
| Garden Terraces | 1,712 → 1,711 | 2,548 → 2,517 | 2,360 → 2,285 |
| Nerissa | 1,899 → 1,902 | 2,179 → 2,139 | 1,853 → 1,738 |

Bản mới không có khung vượt 16,67 ms trong 10.800 mẫu. Bản cũ có ba khung vượt ngưỡng ở Road 720p, cao nhất 513,99 ms, chưa xác định nguyên nhân. Không suy ra tăng FPS từ chênh lệch nhỏ này. Dữ liệu trong `.agent-work/previews/s9-12/verified/`. Gói `.agent-work/Sprint9-12-Previews.zip` gồm 24 ảnh menu sau sửa, 9 ảnh Campaign và 12 báo cáo JSON.

QA độc lập duyệt mã. Validator và 252/252 smoke đạt trong 931 giây. Bot đi qua 15 bước Part I, đủ tám ấn, mở lại không đổi chín save. Lab katana seed 1 thắng sau 152 giây mô phỏng. Chạy tài nguyên đóng gói Lab và Endless đều đạt, EXE headless khởi động 20/20. ZIP Windows 0.8.6 có 217/217 hồ sơ, SHA-256 `876aa903561ff6ae9bb4b806e04116a5cd05ebbb3c66e37bd3bdeb8ab353f557`. Chưa kiểm tay cầm vật lý, máy sạch hoặc xác nhận của chủ dự án. Không phát hành.
