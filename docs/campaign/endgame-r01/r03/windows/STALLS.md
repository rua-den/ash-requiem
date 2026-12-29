# Morthis 10d–10f trên RTX A1000

Phân tích lại [dữ liệu Windows](README.md) đi kèm a2d34fb0, trước đợt chỉnh hình Cloud. Chạy `python docs/campaign/endgame-r01/r03/windows/stalls.py` tại root với Python 3.10+ để đọc trực tiếp hai archive. A là R02, C là R03, cùng seed 1, 720p High uncapped. Hai cặp dưới đây đi theo thứ tự thời gian, luôn trình bày A → C để tiện so sánh.

| Nhóm | Cặp | FPS A → C | Khoảng ≥50 ms A → C | Đỉnh physics A → C (ms) | Đỉnh process gồm draw A → C (ms) | Tải GPU trung vị A → C |
|---|---|---:|---:|---:|---:|---:|
| 10d | thuận | 111,47 → 32,39 | 0 → 25 | 18,41 → 74,28 | 15,49 → 30,52 | 100 → 29% |
| 10d | đảo | 70,31 → 36,52 | 0 → 9 | 36,88 → 41,83 | 16,18 → 284,26 | 69 → 38,5% |
| 10e | thuận | 109,67 → 103,17 | 0 → 0 | 16,26 → 23,18 | 12,57 → 11,43 | 100 → 95% |
| 10e | đảo | 92,25 → 54,53 | 5 → 7 | 21,32 → 31,50 | 561,46 → 399,41 | 91 → 49% |
| 10f | thuận | 100,91 → 102,87 | 1 → 1 | 22,76 → 27,15 | 483,56 → 438,90 | 99,5 → 99% |
| 10f | đảo | 77,15 → 9,70 | 4 → 127 | 28,47 → 58,74 | 713,49 → 1542,03 | 72 → 10% |

**10d có dấu hiệu lặp lại rõ nhất.** C có 25/195 và 9/224 khoảng ≥50 ms. Giữa các lần vẽ liên tiếp, số tick tăng ít nhất bốn ở 12 và 7 cặp, so với 0 ở cả hai lượt A. Trung vị CPU render viewport tăng từ 3,42 lên 7,81 ms và 4,88 lên 7,72 ms. GPU viewport của C vẫn quanh 7,5 ms. 10e chậm cả hai lần nhưng độ giảm rất khác nhau. Lượt thuận không có khoảng ≥50 ms.

**10f lượt đảo chậm kéo dài.** C có 38/138 khoảng ≥100 ms và 118/137 cặp vẽ cách nhau ≥4 tick. Bỏ khoảng dài nhất 1612,916 ms thì 137 khoảng còn lại vẫn chỉ đạt 10,86 FPS. Trong CSV C đảo, các hàng travel ở giây [90, 94,7) trung bình 26,31 ms (175 mẫu), [109, 114) trung bình 38,31 ms (118 mẫu). GPU giảm xung trước khi nhóm bắt đầu, từ 1665 MHz ở giây 92,385 xuống 1162 ở giây 94,407 rồi 1140 ở cả 14 mẫu trong nhóm. Trung vị GPU viewport 7,98 ms, CPU render viewport 13,47 ms, khoảng khung 80,93 ms. Chưa rõ xung giảm do GPU thiếu việc hay do điều kiện hệ thống.

**Giới hạn kết luận.** Mỗi lượt chỉ có một attempt trong từng nhóm (ID 5, 6, 7), không có retry trong các nhóm này. Hành vi chiến đấu và thời lượng khác nhau. Chỉ đếm khoảng trong cùng nhóm và attempt. Đỉnh Godot cập nhật định kỳ, có thể lặp và tràn qua ranh giới nhóm. Tick chạy bù có thể là hậu quả của khung chậm. Tải GPU lấy theo timestamp trong khoảng từ hàng đầu tới hàng cuối mỗi nhóm (6–22 mẫu). Các chỉ số này không tách được thời gian chạy script luồng chính, gọi driver, chờ đồng bộ hay bị hệ điều hành tạm dừng.

Sau khi duyệt hình, ưu tiên trace 10d và đoạn travel → 10f → travel bằng Godot Profiler và Windows Performance Recorder cùng mốc thời gian, ghi CPU scheduling, GPU queue, nguồn điện và tải nền. Lặp A/C/C/A độc quyền với profile sạch trên cùng máy, giữ camera và chất lượng. Chưa có căn cứ quy nguyên nhân cho shader hoặc thay chất lượng.
