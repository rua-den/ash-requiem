# Sprint 25–28 · Giữ nhịp chiến đấu khi nâng đồ họa

**Đề xuất ngày 29/12/2026, chưa triển khai.** Ưu tiên điều tra Morthis 10e trước khi tăng chi phí ánh sáng toàn game. Giữ các cải tiến [S21–24](SPRINT_21_24.md). Dùng bản Windows 0.8.9 làm mốc. Không áp gói Combat Lab thử nghiệm `ab697cb` lên bản này. Gói đó tách từ `05e8337` và chưa có trong bản người chơi thử.

## Bốn lượt do người chơi điều khiển

Commit log `99cd04a` thêm 8.044 dòng JSONL. Cả bốn header ghi `source_head=4e54772a3d77525eff66abf7a90eee28192c255e`, Godot 4.8, Kane R4 Graphite. Cùng Forward+ Vulkan, High, render_px 1920×1080, scale 1, VSync 1, giới hạn 120 FPS. Không có thay đổi perf_config được ghi trong phiên. Không suy GPU cụ thể từ log. Trường viewport_texture_px 2880×1620 là kích thước quy đổi của canvas, xem [logger](../../../game/playtest/playtest_logger.gd).

| Log gốc | Kết quả | Mẫu | FPS TB / thấp nhất | GPU p95 mẫu (ms) |
|---|---|---:|---:|---:|
| [09:18 · Veyr 2](../../playtests/session_2026-12-29_09-18-13_f5745e9f9c0b3502.jsonl) | Thắng | 42 | 59,5 / 37 | 5,98 |
| [09:19 · Garden 3](../../playtests/session_2026-12-29_09-19-00_f9f1816a54351729.jsonl) | Qua map | 93 | 59,8 / 40 | 5,96 |
| [09:20 · Garden 4](../../playtests/session_2026-12-29_09-20-36_ae8e556e7ab99dc0.jsonl) | Thắng | 177 | 59,8 / 30 | 6,03 |
| [09:23 · Morthis 5](../../playtests/session_2026-12-29_09-23-35_66f9e84070c15b71.jsonl) | Thua 10z | 193 | 58,3 / 40 | 16,51 |

505 bản ghi sample, cách nhau khoảng một giây. FPS lấy từ session_end. GPU p95 lấy giá trị thứ ceil(0,95 × N) sau sắp tăng, tính từ 1. Đây là phân vị của các mẫu GPU thưa. Cần dữ liệu từng khung để kết luận về độ giật và 1% low. FPS thấp nhất mỗi phiên đều ở mẫu đầu wave 0. Garden 4 có một khung 133,3 ms ngay sau pause (167,115 → 167,126 giây), lúc không còn quái. Tách chi phí mở menu và vào màn khỏi giao chiến.

## Morthis · Bắt đầu từ nhóm 10e

| Đoạn theo thời gian log (giây) | Mẫu | FPS TB | GPU trung vị (ms) | Draw calls trung vị |
|---|---:|---:|---:|---:|
| Wave 1–5, 5,907–120,890 | 116 | 60,00 | 5,94 | 648,5 |
| Đầu 10e, 121,891–133,440 | 12 | 59,75 | 5,89 | 652 |
| 134,481–192,605, trước khi chết | 58 | 55,19 | 15,98 | 649 |

- Lúc 129,256 s ghi một khung 66,7 ms. Mẫu kế tiếp còn 5,81 ms GPU. Tách sự kiện này khỏi đoạn tụt kéo dài.
- Hai mẫu 133,440 → 134,481 s cho thấy GPU 5,44 → 16,46 ms, draws 657 → 651, không có pipeline mới. Cả hai cùng wave 6. Sau đó 55/58 mẫu trước khi chết dưới 60 FPS, thấp nhất 52. Chi phí cao kéo qua 10f, 10z và cả bốn mẫu sau khi chết. Số draw gần nhau chưa loại trừ chênh lệch lượng pixel, bóng, shader hay xung máy.
- Mốc để tái hiện giữa hai mẫu là launcher katana 134,147 s, follow_jump 134,277 s và soul 14 hết hạn 134,296 s. Lặp lại cùng đường đi với và không có chuỗi này để phân biệt sự trùng thời điểm với nguyên nhân.
- Boss 10z bắt đầu 178,784 s, sau điểm đổi khoảng 44 s. Kane còn 37 HP. Finger Lines, Toll, Finger Lines đưa HP về 23, 5, 0. Kiểm tra độ rõ và cửa sổ né của cú đầu ở 187,914 s. Trạng thái trước đòn là dodge chưa chứng minh bất tử còn hiệu lực. Một trận thua chưa đủ để chỉnh sát thương hoặc kết luận do FPS.

## Thứ tự thực hiện

| Sprint | Việc cần làm | Bằng chứng để quyết định |
|---|---|---|
| 25 · Tái hiện | Đo Campaign thật từ M5_WELL qua 10d → 10e → 10f → M5_COURT → 10z, giữ cả nhánh W của lượt gốc khi đi từ đầu. Đối chiếu vào thẳng lúc máy nguội với chơi liên tục từ Veyr rồi quay về cảnh nhẹ. | Ghi frametime từng khung, GPU, CPU process/physics, draw, pipeline, nhóm, vị trí, camera, scale, trạng thái pause. Đối chiếu xung, nhiệt, công suất và VRAM nếu có công cụ. Tách VSync như người chơi khỏi lượt chẩn đoán bỏ giới hạn. |
| 26 · Tối ưu có đối chứng | Giữ cùng camera, đường đi và cấu hình nguồn. Thử riêng scale 100% và 85%, High và Normal, bóng, hạt, hậu kỳ, sương và từng đèn. Nếu chi phí cao đi theo thời gian chạy ngay cả khi quay về cảnh nhẹ, kiểm tra xung, nguồn và tài nguyên tồn lưu trước khi sửa cảnh. | Chỉ giữ thay đổi tái hiện được qua ba cặp chạy đảo thứ tự. So p50/p95/p99, tỷ lệ khung trên 16,67 và 33,33 ms cùng ảnh đối chiếu. Nếu chưa cô lập được nguyên nhân, ghi chưa xác định và giữ preset. |
| 27 · Dễ đọc khi đánh | Kiểm Finger Lines và Toll ở High/Low, gần/xa, cùng HUD và trạng thái né. Xem lại dấu ! và !! ở Elite bằng ảnh chiến đấu. Đánh giá riêng ý tưởng thanh tiến trình từ nhánh Lab. | Ảnh trước, sát lúc trúng, sau đòn ở 720p/1080p. Kiểm chồng thanh máu, đổi zoom, focus và input sau pause. Giữ nguyên hitbox, thời gian đòn, sát thương. |
| 28 · Nâng hình ảnh | Thử vật liệu đá ướt, tương phản nhân vật và ánh sáng cục bộ một cảnh Morthis. Dùng Garden làm cảnh đối chứng. Để AO, bóng toàn cảnh, VFX dày và thay đổi đồng loạt sang sau khi xác nhận ngân sách. | Cùng góc máy và thời điểm, ảnh A/B, đo lại đường S25, kiểm resize, chuột, phím và pad mô phỏng. Validator, smoke, bot hành trình và QA độc lập trên bản tích hợp. |

**Mục tiêu đề xuất** là 1080p High 60 FPS. Đo riêng từng đoạn giao chiến, ưu tiên p95 thời gian khung ≤16,67 ms trong lượt chẩn đoán không khóa FPS và xác nhận nhịp 60 khi bật lại VSync. Theo dõi cả p99 và khung trên 50 ms, không gộp tải cảnh, menu hay màn chết vào kết quả trận. Nếu chưa đạt, giữ kết quả mở và báo riêng chi phí phần hình ảnh mới.

[Bot Morthis](../../../tests/tools/morthis_bot/run_morthis_bot.py) chạy headless fixed-fps 60 và có thể kiểm đường đi. Cần thêm chế độ cửa sổ thực cho S25. Không dùng FPS của bot fixed-fps, số đo llvmpipe hoặc gallery tạm dừng để duyệt bản Windows.
