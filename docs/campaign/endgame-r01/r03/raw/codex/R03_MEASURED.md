# R03 · số đo thực tế trên Linux

**Môi trường:** Godot 4.8.stable.official.6b1d9928d, Compatibility/OpenGL, bốn luồng llvmpipe/LLVM 19.1.7, không có GPU phần cứng. Không có số Windows/A1000/iGPU. Giữ nguyên camera. Số thấp hơn là tốt hơn đối với ms; FPS cao hơn là tốt hơn.

## Morthis: A/B, A/E và A/C ở 720p

A = R02 2e91e88; B = R02 với thử nghiệm texture 2e0f315 (không giữ); E = R02 với thử nghiệm lưới bóng a556322 (không giữ); C = R03 0955890. High/4×MSAA/100%, seed 27. Mỗi ô là trung vị 30 khoảng render thực (10+ khung làm nóng mỗi vị trí), ghi **A → bản so (Δ%)** ở cả hai lượt; thứ tự thực A,B,B,A. Số FPS/p95/p99/calls/CPU và dữ liệu thô ở các CSV/JSON kèm theo. Không tính 1% low từ 30 mẫu.

| Cảnh | B thuận | B đảo | E thuận | E đảo | C thuận | C đảo |
|---|---:|---:|---:|---:|---:|---:|
| M1 | 412.4 → 411.1 (-0.3%) | 434.3 → 432.9 (-0.3%) | 399.1 → 458.7 (+14.9%) | 395.5 → 413.6 (+4.6%) | 399.6 → 364.9 (-8.7%) | 469.7 → 360.5 (-23.2%) |
| M3 | 340.2 → 411.8 (+21.1%) | 392.4 → 401.5 (+2.3%) | 348.2 → 379.9 (+9.1%) | 356.3 → 367.8 (+3.2%) | 367.7 → 353.0 (-4.0%) | 407.8 → 365.5 (-10.4%) |
| M4 | 373.3 → 439.8 (+17.8%) | 405.3 → 427.4 (+5.5%) | 357.4 → 380.7 (+6.5%) | 400.3 → 378.1 (-5.5%) | 402.7 → 395.3 (-1.8%) | 379.3 → 361.4 (-4.7%) |
| M5 | 377.7 → 417.3 (+10.5%) | 391.4 → 431.9 (+10.3%) | 399.0 → 382.3 (-4.2%) | 412.1 → 433.2 (+5.1%) | 396.9 → 406.5 (+2.4%) | 399.9 → 396.7 (-0.8%) |
| V2 | 291.6 → 305.9 (+4.9%) | 292.1 → 326.1 (+11.6%) | 311.4 → 308.5 (-0.9%) | 353.3 → 335.5 (-5.0%) | 290.0 → 290.3 (+0.1%) | 390.3 → 306.8 (-21.4%) |
| V5 | 444.5 → 420.7 (-5.3%) | 371.0 → 458.9 (+23.7%) | 408.5 → 424.0 (+3.8%) | 445.0 → 384.7 (-13.6%) | 464.1 → 415.1 (-10.6%) | 435.6 → 382.5 (-12.2%) |
| G2 | 376.4 → 377.8 (+0.4%) | 356.9 → 451.6 (+26.5%) | 450.6 → 347.9 (-22.8%) | 456.3 → 327.2 (-28.3%) | 352.2 → 350.5 (-0.5%) | 370.4 → 325.8 (-12.0%) |
| G5 | 410.4 → 415.0 (+1.1%) | 384.8 → 487.9 (+26.8%) | 419.6 → 394.0 (-6.1%) | 403.8 → 378.9 (-6.2%) | 436.0 → 541.0 (+24.1%) | 482.0 → 514.9 (+6.8%) |

V2/V5/G2/G5 là đối chứng không đổi chỉ trong A/B và A/E. Trong A/C, cả ba map đều đổi hình học: không lấy chênh lệch của Veyr/Garden trừ cho Morthis. Các số C−B và C−E ở cross-series.json / alternate-cross-series.json có giá trị mô tả, không phải hai bản chạy cặp.

## Combat Morthis thật, 1280×720

Seed 1, cùng hành động đã cấu hình, đi qua giếng và đánh ở 10d/e/f/z. Bảng dùng toàn bộ khoảng khung ở từng encounter, gồm cả lần cần retry. Thời lượng, số lần đánh và tình huống camera có thể khác vì thay đường/thay vị trí nhân vật; không gọi đó là phép tách chi phí shader. **B-live tại đây là thử nghiệm E lưới bóng**, không phải thử nghiệm B texture trong bảng cảnh tĩnh. Auto chạy riêng, không dùng để khẳng định High nhanh hơn. “GPU” là timer trình render phần mềm, không phải card rời.

| Bản | Encounter | n | FPS | 1% low* | p50 / p95 / p99 ms | Draws | CPU / GPU mềm (ms) | Scale |
|---|---|---:|---:|---:|---|---:|---|---|
| A · R02 | 10d | 65 | 2.26 | — | 434.80 / 539.76 / 577.64 | 760.00 | 405.20 / 394.66 | 1.000 |
| A · R02 | 10e | 98 | 1.89 | — | 509.12 / 630.11 / 1694.94 | 770.00 | 474.68 / 461.24 | 1.000 |
| A · R02 | 10f | 73 | 2.13 | — | 451.67 / 596.22 / 1291.63 | 779.00 | 414.30 / 402.11 | 1.000 |
| A · R02 | 10z | 916 | 2.07 | 1.37 | 475.33 / 582.66 / 669.77 | 873.50 | 444.62 / 432.20 | 1.000 |
| E · R02/bóng | Chưa có run hợp lệ | | | | | | | |
| C · R03 | Chưa có run hợp lệ | | | | | | | |
| C · Auto | Chưa có run hợp lệ | | | | | | | |

*1% low = 1000 / trung bình 1% khoảng khung chậm nhất; bỏ trống khi n < 100. FPS = n / tổng thời gian, không phải trung bình nghịch đảo từng frame. Nếu Auto có ít frame hoặc hạ scale, đó là hành vi thích nghi, không phải so sánh High ngang chất lượng.

| Live C so với A | ΔFPS | Δp50 ms | Δp95 ms |
|---|---:|---:|---:|

## Phép phụ: 1080p High, một lượt

| Cảnh | A | B texture | C |
|---|---:|---:|---:|
| M4 | NOT_RUN | NOT_RUN | NOT_RUN |
| M5 | NOT_RUN | NOT_RUN | NOT_RUN |

## Khởi động, tách riêng

Dùng tiến trình mới, hồ sơ cài đặt thử mới, nhưng dữ liệu Godot đã import, cache hệ điều hành/Mesa có thể còn ấm. Tính từ khi script bắt đầu đến cửa sổ mẫu đầu tiên, gồm tải, đặt vị trí và làm nóng. Không phải thời gian người dùng từ nhấp EXE tới màn chơi, cũng không phải thời gian cold filesystem.

| Loạt | Điểm đầu | Giây tới cửa sổ đo |
|---|---|---:|
| A1 | V2 | 3.934 |
| B1 | V2 | 4.331 |
| B2 | V2 | 4.652 |
| A2 | V2 | 4.631 |
| D1 | V2 | 3.730 |
| E1 | V2 | 3.955 |
| E2 | V2 | 3.637 |
| D2 | V2 | 4.398 |
| A3 | V2 | 4.199 |
| C1 | V2 | 3.627 |
| C2 | V2 | 3.804 |
| A4 | V2 | 4.518 |
