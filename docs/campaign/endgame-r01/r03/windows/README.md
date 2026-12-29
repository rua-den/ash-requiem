# Morthis R03 trên RTX A1000 · 29/12/2026

**Chưa xác nhận tăng tốc toàn tuyến. Visual HOLD.** [15 cặp ảnh để duyệt](../gallery/index.html) · [Bot vào sân chuông](../gallery/morthis-input-bot.jpg). Giữ nguyên camera và main. Các ảnh trong gallery do đợt Linux bàn giao. Dữ liệu dưới đây đo mới trên Windows.

- Sân chuông M4 gần như ngang nhau ở cả hai độ phân giải. Phố bàn tay M5 giảm 3,08–3,75% thời gian khung trung vị ở 720p và 9,00–10,98% ở 1080p.
- Combat toàn tuyến tăng 6,58% FPS ở lượt đầu, giảm 15,57% khi đảo thứ tự. Boss 10z tăng FPS trung bình cả hai lượt, nhưng 1% low ở lượt đảo giảm. 10d và 10e đều chậm hơn cả hai lần. E vẫn bị loại. Một lượt E không đủ để giữ thay đổi lưới bóng.
- C ở 10d có trung vị khung 28,84 và 23,37 ms, GPU viewport 7,54 và 7,47 ms, tải GPU lấy mẫu mỗi giây khoảng 29% và 38,5%. 10f lần đảo có khung trung vị 80,93 ms, GPU viewport 7,98 ms, tải GPU khoảng 10%. Chưa quy được lỗi cho shader, địa hình hay CPU. Cần ghi profiler luồng chính, vật lý, chờ trình điều khiển và tải hệ thống cùng thời điểm 10d–10f. Lặp lại trên cùng nguồn điện và tải nền được kiểm soát.
- Auto giữ scale 100% ở cả 8.701 khoảng khung. Boss chỉ đạt 38,68 FPS, p95 64,76 ms. VSync bật, trần 120 FPS. Không dùng số Auto để suy ra lợi ích riêng của scale.

## Điều kiện

Godot 4.8.stable.official.6b1d9928d, Windows, NVIDIA RTX A1000 Laptop GPU 4 GB, driver 596.72, OpenGL Compatibility, High, MSAA 4×, audio Dummy. Mỗi lần một tiến trình đo, profile mới. Ngoài Auto, tắt VSync và giới hạn FPS, scale 100%. Camera mặc định 45°/52°/16,5, không đổi FOV hay tracking. Đã kiểm 40 phép đo tĩnh bằng transform, kích thước cửa sổ và ảnh. Không gộp với llvmpipe. Không đo iGPU, Forward+ hoặc tay cầm vật lý.

A là R02 2e91e88f. E chỉ áp dụng [patch bóng a556322](../raw/codex/shadow-alternate.patch.gz) lên A, blob sau vá 2497fc9e. B là thử nghiệm texture cũ, không nằm trong đợt này. C là d1ce242e, cây game e7b4e6cc và tests ea9f4824 khớp 473bc726. Godot tự cập nhật metadata import trong các bản làm việc. Không commit lại các file đó.

## Cảnh tĩnh

Seed 27. Camera giữ yên, ít nhất 10 khung và 1 giây làm nóng, 30 khoảng khung đo mỗi điểm. Không tính 1% low trên 30 mẫu. Chạy A1, C1, C2, A2 ở 720p rồi lặp lại ở 1080p cho M4/M5. Bảng luôn ghi A → C, trung vị ms/khung, âm là nhanh hơn. [CSV đầy đủ](static.csv) có tọa độ và thời gian từ khởi động tới từng điểm, không cộng thời gian khởi động vào FPS.

| Cảnh | Lượt thuận | Lượt đảo |
|---|---:|---:|
| V2 720p | 4.305 → 4.323 (+0.42%) | 4.305 → 4.334 (+0.67%) |
| V5 720p | 4.849 → 4.466 (-7.90%) | 4.814 → 4.501 (-6.50%) |
| G2 720p | 4.391 → 4.400 (+0.20%) | 4.360 → 4.369 (+0.21%) |
| G5 720p | 4.350 → 4.628 (+6.39%) | 4.347 → 4.512 (+3.80%) |
| M1 720p | 5.197 → 4.783 (-7.97%) | 5.115 → 4.962 (-2.99%) |
| M3 720p | 5.302 → 5.113 (-3.56%) | 5.230 → 5.067 (-3.12%) |
| M4 720p | 5.114 → 5.120 (+0.12%) | 5.078 → 4.991 (-1.71%) |
| M5 720p | 5.060 → 4.870 (-3.75%) | 5.065 → 4.909 (-3.08%) |
| M4 1080p | 7.983 → 7.961 (-0.28%) | 7.994 → 8.035 (+0.51%) |
| M5 1080p | 8.209 → 7.470 (-9.00%) | 8.209 → 7.308 (-10.98%) |

## Bot thực chiến 720p

Seed 1, base standard, đi qua giếng. Thứ tự A, E, C, C Auto rồi C, A. Cả sáu lượt hợp lệ thắng, nhận Seal III, qua Results và kiểm tra trạng thái chương. Đây là bot. Cùng chính sách điều khiển, thời lượng và đòn đánh có thể khác. Cột wall tính cả khởi động, chuyển cảnh và đoạn kết. All gồm cả di chuyển và các nhóm trước 10d. FPS bằng số khoảng khung chia tổng thời gian lấy mẫu trong từng lần đánh, loại khoảng trống giữa các lần thử. 1% low bằng 1000 chia trung bình ceil(1% N) khoảng chậm nhất tính bằng ms. CPU/GPU là trung vị thời gian render viewport, không cộng hai cột.

| Lượt | Giây mô phỏng | Giây wall | Chết | Nhịp kết | Scale=số mẫu |
|---|---:|---:|---:|---:|---:|
| A-live | 176.6 | 272.7 | 0 | 14 | 1.000=16103 |
| E-live | 171.4 | 298.9 | 0 | 14 | 1.000=16693 |
| C-live | 176.4 | 300.6 | 0 | 14 | 1.000=17119 |
| C-auto | 176.4 | 313.5 | 0 | 14 | 1.000=8701 |

| Nhóm | Lượt | N | FPS | So A | 1% low | p50 / p95 / p99 ms | Draws | CPU / GPU ms |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| all | A-live | 16103 | 93.010 | — | 16.848 | 9.928 / 19.387 / 33.632 | 789.0 | 3.950 / 8.379 |
| all | E-live | 16693 | 99.434 | +6.91% | 15.484 | 9.206 / 16.197 / 32.074 | 781.0 | 3.801 / 8.282 |
| all | C-live | 17119 | 99.132 | +6.58% | 18.709 | 9.602 / 16.363 / 30.599 | 799.0 | 3.889 / 8.137 |
| all | C-auto | 8701 | 50.412 | — | 8.616 | 16.778 / 40.477 / 74.306 | 791.0 | 2.941 / 7.139 |
| 10d | A-live | 959 | 111.469 | — | 51.440 | 9.013 / 13.015 / 15.007 | 761.0 | 3.422 / 8.627 |
| 10d | E-live | 977 | 111.601 | +0.12% | 38.316 | 8.786 / 12.603 / 14.311 | 761.0 | 3.458 / 8.542 |
| 10d | C-live | 195 | 32.392 | -70.94% | 7.753 | 28.844 / 60.507 / 104.063 | 783.0 | 7.808 / 7.544 |
| 10d | C-auto | 360 | 60.243 | — | 43.020 | 16.634 / 18.554 / 21.125 | 785.0 | 3.032 / 7.154 |
| 10e | A-live | 1270 | 109.669 | — | 63.636 | 9.187 / 12.902 / 14.025 | 791.0 | 3.380 / 8.712 |
| 10e | E-live | 1166 | 101.611 | -7.35% | 29.473 | 9.625 / 14.562 / 18.140 | 790.0 | 3.835 / 8.581 |
| 10e | C-live | 937 | 103.167 | -5.93% | 49.695 | 10.276 / 14.437 / 16.252 | 782.0 | 3.901 / 8.225 |
| 10e | C-auto | 537 | 60.229 | — | 44.867 | 16.669 / 18.090 / 19.887 | 782.0 | 2.721 / 7.146 |
| 10f | A-live | 1630 | 100.907 | — | 20.623 | 9.960 / 13.957 / 16.172 | 811.0 | 3.716 / 8.697 |
| 10f | E-live | 1747 | 106.503 | +5.55% | 23.936 | 9.139 / 12.850 / 14.654 | 795.0 | 3.445 / 8.605 |
| 10f | C-live | 976 | 102.868 | +1.94% | 14.714 | 9.738 / 13.503 / 20.499 | 798.0 | 3.737 / 8.238 |
| 10f | C-auto | 541 | 56.865 | — | 8.720 | 16.575 / 20.162 / 24.051 | 798.0 | 3.578 / 7.206 |
| 10z | A-live | 4952 | 74.989 | — | 16.597 | 11.541 / 29.040 / 40.734 | 891.0 | 4.344 / 8.037 |
| 10z | E-live | 4817 | 80.314 | +7.10% | 13.717 | 10.749 / 26.083 / 44.755 | 856.0 | 4.216 / 8.095 |
| 10z | C-live | 6890 | 95.637 | +27.53% | 26.995 | 10.329 / 17.370 / 29.867 | 873.0 | 3.861 / 8.186 |
| 10z | C-auto | 2791 | 38.676 | — | 8.198 | 17.843 / 64.757 / 97.185 | 876.0 | 5.450 / 7.448 |

### Đảo thứ tự C rồi A

C chết một lần, 240,5 giây mô phỏng trên 394,1 giây wall. A chết một lần, 241,1 trên 419,9 giây. Đều retry tại M5_COURT và hoàn tất 14 nhịp kết. Bảng gộp cả hai lần đánh boss. Chênh lệch giữa lượt thuận và đảo lớn, không lấy lượt tốt nhất làm cam kết.

| Nhóm | FPS A → C | Δ FPS | 1% low A → C | p95 ms A → C |
|---|---:|---:|---:|---:|
| all | 63.224 → 53.382 | -15.57% | 8.893 → 5.426 | 34.083 → 53.968 |
| 10d | 70.307 → 36.523 | -48.05% | 28.919 → 5.843 | 21.046 → 46.548 |
| 10e | 92.254 → 54.532 | -40.89% | 20.020 → 11.909 | 18.979 → 33.547 |
| 10f | 77.150 → 9.702 | -87.42% | 12.591 → 1.000 | 19.996 → 176.878 |
| 10z | 51.840 → 61.723 | +19.06% | 10.255 → 7.587 | 41.250 → 48.976 |

## Tái lập và dữ liệu

- [Lượt chính](live.csv) · [Đảo thứ tự](reverse.csv) · [Mẫu tĩnh và combat](measurements.tar.gz) · [Mẫu đảo](reverse.tar.gz). Các gói chứa JSON và CSV từng khung, telemetry NVIDIA 1 Hz. Đã ẩn đường dẫn profile trong trường isolation.
- Lượt A ban đầu có 13.859 mẫu, thắng và nhận Seal III nhưng bot mới xem 9/14 nhịp khi kiểm Results. Loại toàn bộ lượt đó. Bộ đếm 5.400 khung không tương đương 90 giây khi bỏ giới hạn FPS. [Patch chỉ dùng cho phép đo](ending-clock.patch.gz) đổi hai vòng chờ sau combat sang thời gian process 90/20 giây, giữ mọi assertion và điểm lấy mẫu. Áp dụng trong bản sao đo riêng cho cả A/E/C. Không sửa game hoặc tests trên nhánh.
- Dùng [hướng dẫn tĩnh](../CODEX_HANDOFF.md) với APPDATA riêng và marker, chỉ C dùng ASH_R03_SHOTS. Chạy bot sau import với GODOT_BIN trỏ Godot console 4.8. Đổi uncapped thành auto cho lượt Auto và dùng thư mục riêng cho mỗi lần.

~~~text
python tests/tools/morthis_bot/run_morthis_bot.py --performance --perf-preset uncapped --rendering-method gl_compatibility --resolution 1280x720 --seeds 1 --configs base --jobs 1 --audio-driver Dummy --gpu-telemetry --out <output>
~~~
