# Sprint 1 · Veyr và Gharoth

Mốc nền `4f77993c`. Bản tích hợp `a838eaa132b57d155bd7b976046930b3a51a81eb`. Đối chiếu lịch sử bằng `git log --first-parent 4f77993c..a838eaa1`. Các lượt dưới đây dùng Godot 4.8 và bot trên hồ sơ thử riêng. Chưa có đánh giá của người chơi hoặc tay cầm vật lý cho bản này.

## Veyr

- Trong A3, nhãn phụ Memory nhường chỗ cho mục tiêu chiến đấu. Khi hết trận, điều kiện Kagari, bánh xe và quyền nhận thưởng vẫn áp dụng. So 30 ảnh cùng góc máy trước và sau bằng `veyr_r03_capture.gd`, chỉ hai ảnh A3 thay đổi ở 720p và 1080p.
- Bot đi từ menu qua hai phim mở đầu. Tuyến thuận 720p A+K ghi nhận cả bảy caster phóng đạn, 158 lần ghi nhận đòn trúng, 0 lần chết. 05a trúng cột, 05c trúng Kane, K và 05e có đòn bị đỡ hoàn hảo. Đạn A2 hết vòng đời mà không ghi nhận va chạm. Lượt này dừng sau 05e, không nhận thưởng T03.
- Chiều thuận 1080p ghi nhận sát thủ A3 gây 16 sát thương. Chiều ngược qua Weir và sân trong ở 720p và 1080p, đạn A4 chạm cột ở tick 7141. Đến tick 7397, Kane đứng ở chỗ trống và mất 14 HP. Tại A3, bot né ở tick 8632, HP vẫn là 77. Hai mức zoom 5 và 24 được thử bằng con lăn. Ở mức 5, tâm caster và dấu cảnh báo có thể ra ngoài mép trái. Ở 16,5 thấy cả địch, cột và Kane.
- Chạy theo phần đầu [script Veyr](../../../tests/tools/capture/veyr_sprint1_capture.gd). Mỗi lượt dùng thư mục profile mới. Các tham số bổ sung lần lượt là `height=720`, `control=1 height=1080`, `reverse=1 height=720`, `reverse=1 height=1080`, `reverse=1 height=720 zoom=5`, `reverse=1 height=1080 zoom=24`.

## Gharoth

Bot đi từ hồ sơ trắng qua I–V để lấy năm save đã kiếm thật. Đầu vào này được tạo trong lúc tích hợp, sau đó sao chép riêng cho mỗi lượt VI. Bài đo cuối chạy VI trên `a838eaa1`, bỏ qua sửa đường, xác nhận hai lính, ba rễ, một mũi tên rời cung ở tick 1043 và chạm đích ở 1067. Xe thoát, sáu cảnh kết thúc phát đủ, màn Results chuyển sang VII ở tick 1429. Cả năm tệp đầu vào giữ nguyên SHA-256. Đây là bằng chứng cho VI, không chứng nhận lại toàn hành trình từ I đến Throne trên cùng một SHA.

HUD bỏ thao tác đã hoàn tất, hiển thị phím gọi Kagari khi đủ điều kiện và chuyển sang trạng thái tên đang bay. Mục tiêu thoát xe đầu chuyển thẳng sang hướng đi mới ở tick 394. Ngoài lượt mặc định, đặt cả `GHAROTH_FLANK_FIRST=1` và `GHAROTH_CART_RETRY=1` rồi chạy `python scripts/run_smokes.py gharoth_course` để kiểm tra thứ tự khác sau khi hết giờ.

So shader R05 ở `97299b34` với bản đang chạy trên cùng thế giới đã tạm dừng, chỉ thay shader giữa hai ảnh. Lấy cảnh cạnh xe ở tick 323 và cảnh rễ đang hoạt động ở tick 832. Đây là mốc của tuyến trực tiếp, khác 488 và 1116 của lần đo lịch sử. Tổng cộng 24 ảnh ở hai độ phân giải, ba mức zoom, hai cảnh, hai shader.

| Chỉ số ở zoom 16,5 | Kết quả |
| --- | --- |
| Mức giảm khoảng sáng P90–P10 ở các vùng đất so với R05 | R06 giảm 16,0–33,8%. Sprint 1 giảm 52,7–64,1% |
| Chênh lệch trung vị độ sáng giữa Kane và nền tại vùng đo, thang 255 | R05 từ 1,04 đến 4,35. Sprint 1 từ 33,84 đến 38,80 |
| Tương phản xung sáng trên rễ bánh xe và rễ bên | Giữ 100% tại các điểm lấy mẫu |
| Vùng bờ đối chứng | 0 pixel thay đổi |

Để tái hiện, dùng [công cụ chụp](../../../tests/tools/capture/capture_gharoth_loam.py) với đúng năm save thử của I–V, CSV chỉ mục SHA-256 gồm cột `Path` và `Hash` của các save, và một thư mục kết quả mới. Cần lịch sử Git chứa R05. Đọc ảnh bằng Pillow có hỗ trợ `get_flattened_data`. Khi thay tuyến đi, kiểm tra lại vị trí các vùng đo trước khi so sánh.

```text
python tests/tools/capture/capture_gharoth_loam.py --godot <godot> --candidate HEAD --saves <test-saves> --receipt <csv> --output <frames>
python tests/tools/capture/measure_gharoth_loam.py <frames> tests/tools/capture/gharoth_loam_regions.json
```

Ảnh đối chứng tại máy chạy nằm trong `.agent-work/previews/s1-oc/` với các thư mục `before`, `after`, `reverse-1080`, `vi-final`. Các ảnh A+K và zoom nằm trong `.agent-work/previews/s1-veyr/`, mở `README.md` để chọn đúng lượt. Dữ liệu thử, ảnh và save không nằm trong Git.

## Việc tiếp theo

Huy duyệt hình Veyr và Gharoth trước khi nhân rộng phong cách. Giữ OC06 chờ duyệt và OC15 ở mức hoàn thành một phần. Khi làm nhịp VI, kiểm tra trường hợp quay lại điểm sửa đường phía tây lúc xe đã chạy. Mục tiêu cứu xe có thể che lời nhắc sửa đường, hành vi này đã có từ bản nền. Không thay luật cứu dân hoặc lưu thưởng để giải quyết một vấn đề hiển thị.
