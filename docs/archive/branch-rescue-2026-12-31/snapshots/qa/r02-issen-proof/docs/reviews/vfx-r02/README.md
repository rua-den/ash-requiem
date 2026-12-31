# Ash Requiem · Duyệt hiệu ứng R02

[PR #100](https://github.com/rua-den/ash-requiem/pull/100) · Godot 4.8 · Linux · 1280 × 720 · OpenGL Compatibility · render bằng phần mềm

Nhấn từng ảnh để xem ở kích thước gốc. Hai cột dùng cùng camera và cùng tình huống. Cần duyệt hướng hình ảnh trước khi áp dụng cho Heavy, Slam và các boss khác.

## 1. True Issen

Nét chém chéo màu ngà có viền tối. Số sát thương nhỏ hơn. Phần thân quái vẫn sáng trắng khi chết, dễ che điểm tiếp xúc ở kích thước nhỏ.

| Trước | R02 |
| --- | --- |
| ![True cũ](true-base.png) | ![True mới](true-final.png) |

Lab · seed 5 · tick 257 · HP mục tiêu 0 · frame 01 sau chạm

## 2. Deflect Issen

Nét phản đòn ngắn hơn True. Hiệu ứng Perfect Guard vẫn giữ màu vàng. Kiểm tra độ rõ của con số 40 và hướng phản đòn.

| Trước | R02 |
| --- | --- |
| ![Deflect cũ](deflect-base.png) | ![Deflect mới](deflect-final.png) |

Lab · seed 5 · tick 266 · HP mục tiêu 20 · frame 01 sau chạm

## 3. Kagari · Morthis

Vòng phụ và lớp màu phủ sàn giảm đi. Kiểm tra khả năng nhìn thấy ranh giới vòng và tư thế của quái bị giữ.

| Trước | R02 |
| --- | --- |
| ![Kagari cũ](zone-base.png) | ![Kagari mới](zone-final.png) |

Chương III · seed 1 · cảnh dàn dựng bằng công cụ của game. Hai ảnh này minh họa vùng của đồng đội Kagari ở Morthis. Cần kiểm tra riêng vùng boss tại Garden.

## Bằng chứng

[Run trước](https://github.com/rua-den/ash-requiem/actions/runs/51788729554) · [Run R02](https://github.com/rua-den/ash-requiem/actions/runs/51790876024) · [CI 201/201](https://github.com/rua-den/ash-requiem/actions/runs/51790907776)

8 lượt Lab với bốn vũ khí và hai cách đánh khớp về kết quả, thời gian mô phỏng và điểm mỗi phút. Ảnh tĩnh dùng để duyệt hình. Chưa đo GPU thật, chưa duyệt chuyển động liên hoàn ở các mức zoom khác nhau.
