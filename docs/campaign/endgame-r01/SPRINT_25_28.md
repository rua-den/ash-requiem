# Sprint 25–28 · Giữ nhịp chiến đấu khi nâng đồ họa

**Chốt ngày 29/12/2026. S25–26 đã có mã và số đo Linux.** Ưu tiên điều tra Morthis 10e trước khi tăng chi phí ánh sáng toàn game. Giữ các cải tiến [S21–24](SPRINT_21_24.md). Dùng bản Windows 0.8.9 làm mốc. Không áp gói Combat Lab thử nghiệm `ab697cb` lên bản này. Gói đó tách từ `05e8337` và chưa có trong bản người chơi thử.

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

## S25–26 · Đã tích hợp trên main local, còn mở nguyên nhân trên Windows

**Mốc mã `6877c21`.** Đã cô lập chi phí shader và kiểm chứng một tình huống Auto bỏ qua. Chưa tái hiện bước nhảy GPU 5,44 → 16,46 ms trên đúng backend. Hai kết quả này chưa giải thích được thời điểm giây 134.

- Cùng vị trí gần nhau ở 129,458 và 138,479 giây, cùng 2.238 node, GPU 5,81 → 16,10 ms. [Một log cũ ngoài Campaign](../../playtests/session_2026-12-16_17-50-00_06b00b4ebece6cf4.jsonl) cũng có bước tăng 8,23 → 15,77 ms ở giây 106,520–107,539. Chưa biết hai lần có cùng nguyên nhân. Chưa có bằng chứng quy lỗi cho boss, xung máy hay một hiệu ứng cụ thể.
- `d23f209` dùng shader opaque cho đá và nền cố định. Bỏ discard ở phần này, giữ tính mờ của cầu, ánh sáng, MSAA và bóng. Không thay combat.
- `4596342` sửa Auto. Trước đây 16 ms GPU và 54 FPS kéo dài vẫn chưa vượt 16,67 ms. Khi cap ≥60 hoặc không khóa, mức 100% có thể về 85% nếu hai cửa sổ liên tiếp đều có ít nhất 90/120 khung đạt GPU ≥15 ms và 0 < FPS <57. Đường này không hạ tiếp xuống 70%. Quy tắc cũ cho quá ngân sách vẫn hoạt động. Test 16 ms / 54 FPS thất bại trước sửa và qua sau sửa, kiểm cả pause, 60 FPS, GPU nhẹ và chọn 100% thủ công. Session mới ghi thêm `scale_auto`. Log cũ chỉ có scale thực, không thể biết người chơi có bật Auto. 52/193 mẫu có tín hiệu áp lực, chỉ 5/193 vượt 16,67 ms. Mẫu thưa không thể dùng đếm cửa sổ 120 khung.
- `4b19ccc` đến `6877c21` thêm đo cửa sổ thật, không fixed-fps. Tách thời gian giữa hai tín hiệu vẽ, CPU render viewport, GPU viewport và các giá trị đỉnh theo kỳ Godot công bố. Process có cả draw. CSV ghi camera, vị trí, nhóm, attempt, scale, draw và tổng pipeline. Bỏ pause, chuyển nhóm, warmup, loading và kết thúc. Giữ cửa sổ ở foreground, không thu nhỏ. NVIDIA telemetry tùy chọn có thời gian tương đối so với mẫu render đầu.

### Đo trước và sau trên Linux

Godot 4.8, GL Compatibility llvmpipe trên CPU, High 4× MSAA, scale cố định 100%. Không có Vulkan GPU, volumetric fog hay FSR1 thực. Không dùng để duyệt 60 FPS Windows. Bản gốc `99cd04a` chỉ thêm log trên `4e54772a`. Đo runtime sau sửa shader và Auto, không bật profiler mới khi so hai bản.

**Bot trong Campaign, cửa sổ 960×540.** Ba cặp AB, BA, AB, seed 1, đi nhánh W. Probe riêng dùng bot với đồng hồ thực, bật render từ 10d, bỏ 100 tick đầu mỗi nhóm, cắt sau khoảng 490 tick đầu boss. Gộp khoảng thời gian giữa các frame_post_draw trong từng nhóm, FPS = 1000 / thời gian trung bình tính bằng ms. Mỗi bản có 705 khoảng, tất cả vượt 50 ms trên máy này.

| Nhóm | N mỗi bản | FPS gốc → sửa | p50 ms | p95 ms | p99 ms |
|---|---:|---:|---:|---:|---:|
| 10d | 153 | 2,50 → 2,64 | 378,64 → 367,09 | 539,84 → 483,10 | 880,21 → 550,03 |
| 10e | 201 | 2,39 → 2,61 | 394,55 → 381,84 | 589,90 → 490,92 | 672,05 → 540,00 |
| 10f | 207 | 2,45 → 2,51 | 393,72 → 385,49 | 515,49 → 543,73 | 638,50 → 611,57 |
| 10z đầu | 144 | 2,59 → 2,59 | 374,49 → 378,02 | 479,71 → 503,58 | 575,24 → 561,25 |
| Tổng | 705 | 2,47 → 2,58 | 387,87 → 379,61 | 536,10 → 507,92 | 663,46 → 570,92 |

P95 10e theo từng cặp là 641 → 468, 451 → 528 và 473 → 427 ms. Cặp đầu ảnh hưởng lớn đến kết quả gộp. 10f và 10z tăng p95 gộp, cần theo dõi. Không suy ra tốc độ GPU Windows từ các tỷ lệ này.

**Cùng camera, dừng mô phỏng.** Đổi riêng shader cũ và mới trên cùng vật liệu, ba cặp đổi thứ tự. Bỏ 10 khung mỗi lượt, đo 24 khoảng ở 720p và 30 ở 1080p. Trung vị của ba p50 / p95 / p99 từng lượt, đơn vị ms. Ảnh 100% giống từng byte ở cả ba góc đo.

| Vị trí gần 10e | Gốc | Sửa |
|---|---:|---:|
| A 720p | 258,71 / 311,54 / 347,95 | 239,17 / 279,67 / 286,81 |
| B 720p | 258,27 / 317,13 / 342,54 | 224,74 / 261,13 / 277,06 |
| B 1080p | 411,78 / 483,25 / 537,57 | 352,89 / 410,17 / 459,42 |

Ở góc B 720p ép 85% trên bản sửa cho p50 217,57 ms. Đây là đo ép scale. Thử tắt riêng từng mục tại 960×540, 12 khoảng mỗi mục, p50 gốc đầu/cuối 222/229 ms, bỏ MSAA 116, bóng 169, mặt trăng 154, sương/hạt/tia sáng/đèn Fill hoặc Rim khoảng 218–226 ms. Chỉ dùng sàng lọc, giữ preset.

### Lệnh chẩn đoán cho máy có GPU

```sh
python tests/tools/morthis_bot/run_morthis_bot.py --performance --seeds 1 --perf-preset reference auto uncapped scale85 normal --gpu-telemetry
```

Từng preset chạy tuần tự trong user riêng, vào Morthis từ menu bằng save dựng sẵn. Xem `.agent-work/morthis_performance/profile-summary.json`, CSV từng khung và CSV GPU nếu có. Kiểm tra problems và cấu hình thực trước khi so kết quả. `--quick` chỉ kiểm lấy mẫu ở 10a. Lệnh chuẩn không tái tạo bài đo ngắn bật render từ 10d. Còn thiếu lượt liên tục từ Veyr, quay lại cảnh nhẹ, đối chứng chuỗi launcher, nhiệt/xung và A/B trên Windows Forward+. Chưa mở rộng nâng sáng toàn game.

## Thứ tự thực hiện

| Sprint | Việc cần làm | Bằng chứng để quyết định |
|---|---|---|
| 25 · Tái hiện | Đo Campaign thật từ M5_WELL qua 10d → 10e → 10f → M5_COURT → 10z, giữ cả nhánh W của lượt gốc khi đi từ đầu. Đối chiếu vào thẳng lúc máy nguội với chơi liên tục từ Veyr rồi quay về cảnh nhẹ. | Ghi frametime từng khung, GPU, CPU process/physics, draw, pipeline, nhóm, vị trí, camera, scale, trạng thái pause. Đối chiếu xung, nhiệt, công suất và VRAM nếu có công cụ. Tách VSync như người chơi khỏi lượt chẩn đoán bỏ giới hạn. |
| 26 · Tối ưu có đối chứng | Giữ cùng camera, đường đi và cấu hình nguồn. Thử riêng scale 100% và 85%, High và Normal, bóng, hạt, hậu kỳ, sương và từng đèn. Nếu chi phí cao đi theo thời gian chạy ngay cả khi quay về cảnh nhẹ, kiểm tra xung, nguồn và tài nguyên tồn lưu trước khi sửa cảnh. | Chỉ giữ thay đổi tái hiện được qua ba cặp chạy đảo thứ tự. So p50/p95/p99, tỷ lệ khung trên 16,67 và 33,33 ms cùng ảnh đối chiếu. Nếu chưa cô lập được nguyên nhân, ghi chưa xác định và giữ preset. |
| 27 · Dễ đọc khi đánh | Kiểm Finger Lines và Toll ở High/Low, gần/xa, cùng HUD và trạng thái né. Xem lại dấu ! và !! ở Elite bằng ảnh chiến đấu. Đánh giá riêng ý tưởng thanh tiến trình từ nhánh Lab. | Ảnh trước, sát lúc trúng, sau đòn ở 720p/1080p. Kiểm chồng thanh máu, đổi zoom, focus và input sau pause. Giữ nguyên hitbox, thời gian đòn, sát thương. |
| 28 · Nâng hình ảnh | Thử vật liệu đá ướt, tương phản nhân vật và ánh sáng cục bộ một cảnh Morthis. Dùng Garden làm cảnh đối chứng. Để AO, bóng toàn cảnh, VFX dày và thay đổi đồng loạt sang sau khi xác nhận ngân sách. | Cùng góc máy và thời điểm, ảnh A/B, đo lại đường S25, kiểm resize, chuột, phím và pad mô phỏng. Validator, smoke, bot hành trình và QA độc lập trên bản tích hợp. |

**Mục tiêu đề xuất** là 1080p High 60 FPS. Đo riêng từng đoạn giao chiến, ưu tiên p95 thời gian khung ≤16,67 ms trong lượt chẩn đoán không khóa FPS và xác nhận nhịp 60 khi bật lại VSync. Theo dõi cả p99 và khung trên 50 ms, không gộp tải cảnh, menu hay màn chết vào kết quả trận. Nếu chưa đạt, giữ kết quả mở và báo riêng chi phí phần hình ảnh mới.

[Bot Morthis](../../../tests/tools/morthis_bot/run_morthis_bot.py) chạy headless fixed-fps 60 và có thể kiểm đường đi. Dùng `--performance` để đo cửa sổ thực. Không dùng FPS của bot fixed-fps, số đo llvmpipe hoặc gallery tạm dừng để duyệt bản Windows.

### Kiểm tra bản tích hợp

QA độc lập đã duyệt mã `6877c21`. Passed on Linux, Godot 4.8. Validator OK, 253/253 smokes (2 jobs, 1.475 giây). Bot headless seed 1 thắng, 176,6 giây mô phỏng, 0 chết, nhận Seal III. Quick GL 640×360 có 14 khung giao chiến 10a và không lỗi. Menu resize/focus 9/9 với chuột, phím và tay cầm mô phỏng. Đã xem ảnh giao chiến và ảnh cố định đến 1080p. Chưa thử tay cầm vật lý. Import có cảnh báo lỗi texture Quaternius đã tồn tại. Không xuất được Windows EXE do thiếu template 4.8.stable.
