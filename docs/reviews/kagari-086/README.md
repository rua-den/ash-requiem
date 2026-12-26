# Kagari · Morthis 10e · 0.8.6

[PR #102](https://github.com/rua-den/ash-requiem/pull/102) · [Chụp trong game](https://github.com/rua-den/ash-requiem/actions/runs/51891078703) · [CI](https://github.com/rua-den/ash-requiem/actions/runs/51893566225)

Kane có thể ra lệnh lần hai trong 3 giây khi vòng thời gian hoạt động. Chọn mục tiêu trong tầm 9 m tính từ Kagari. Chỉ kéo được một lần mỗi vòng. Nếu mục tiêu không hợp lệ, HUD báo lý do và người chơi có thể chọn lại trong thời gian còn lại.

| Mở vùng | Chờ vòng hình thành |
|---|---|
| ![Sẵn sàng](01_ready.png) | ![Đang tạo vòng](02_forming.png) |

| Kéo mục tiêu | Đã dùng lượt kéo |
|---|---|
| ![Còn 2,8 giây](03_pull.png) | ![Vùng vẫn hoạt động](04_spent.png) |

| Hồi chiêu | Sau khi dâng một đơn vị hồn |
|---|---|
| ![24,8 giây](05_recharge.png) | ![19,8 giây](06_offer.png) |

Ảnh PNG gốc từ Godot 4.8 trên Linux, camera chiến dịch, 1280 × 720, dựng bằng phần mềm. Công cụ chụp đặt sẵn mục tiêu và gọi lệnh trực tiếp để so từng trạng thái. Thời gian trong ảnh là thời gian mô phỏng. Đây là cảnh kiểm thử, không dùng để đo FPS hay đánh giá người chơi.

## Kiểm chứng sau tích hợp

[0.8.6 trên main](https://github.com/rua-den/ash-requiem/commit/486cc3d3004e2c3cf380a8ef5c2995e8b00ef0e3) trùng cây mã đã qua 203/203 bài trên Linux. Bot Morthis seed 1 đi từ menu tới Seal III. Cả hai kịch bản trùng bản 0.8.5 ở 55 trường kết quả, chỉ khác thông tin thư mục chạy riêng.

| Cách chơi của bot | Thời gian mô phỏng | Số lần chết | Sát thương nhận |
|---|---:|---:|---:|
| Có ra lệnh | 176,6 giây | 0 | 180 |
| Không ra lệnh Still hoặc Pull | 302,2 giây | 2 | 518 |

Đây là kết quả của một seed. Chưa có kết luận về độ khó đối với người chơi.
