# R03 · đối chứng Morthis

**Kết quả đã chốt:** hai thử nghiệm đều bị loại; QA kỹ thuật Linux 253/253. Đọc [bàn giao Codex](CODEX_HANDOFF.md) và [bảng số đo](raw/codex/R03_MEASURED.md) để phân biệt A/B, A/E, A/C và phần combat còn chờ. Đây là phép đo Linux Godot 4.8.stable.official.6b1d9928d, Compatibility/OpenGL, Mesa llvmpipe/LLVM 19.1.7. Không có GPU phần cứng. Không quy đổi sang FPS Windows, RTX A1000 hoặc iGPU.

## Hai ý tưởng tối ưu độc lập

1. **Thử nghiệm B (đã bỏ):** giữ nguyên đường R02, thay một số phép lấy nhiễu của vật liệu sàn bằng một texture tra cứu tĩnh. A = R02 `2e91e88`; B = `2e0f315`. Mỗi ô dưới là trung vị 30 khoảng thời gian giữa hai khung render thật. Cùng seed 27, 1280×720, High, MSAA 4×, scale 100%, tắt Auto, VSync và giới hạn FPS. Làm nóng tối thiểu 10 khung và một giây mỗi điểm. Lượt sau chạy đảo thứ tự; cột luôn ghi A → B.

| Cảnh | A → B thuận (ms) | A → B đảo (ms) |
|---|---:|---:|
| M1 đầu tượng | 412.44 → 411.07 (−0.33%) | 434.31 → 432.94 (−0.32%) |
| M3 dốc tháp | 340.16 → 411.82 (+21.06%) | 392.44 → 401.49 (+2.31%) |
| M4 sân chuông | 373.27 → 439.84 (+17.83%) | 405.30 → 427.45 (+5.46%) |
| M5 phố bàn tay | 377.75 → 417.28 (+10.46%) | 391.40 → 431.89 (+10.34%) |

Ở bốn ảnh Veyr/Garden không đổi, trung vị chênh lệch là +0.75% lượt thuận và +25.11% lượt đảo. Vì máy dao động, không kết luận texture *gây ra* toàn bộ mức tăng. Dù vậy B **không đem lại mức giảm thời gian khung lặp lại** tại M4/M5, nên đã loại texture ~2.6 MB khỏi sản phẩm (`597c9db`). Các hash/ảnh và số thô của B vẫn giữ để kiểm toán.

2. **Thử nghiệm E:** chỉ tối ưu lưới của lượt đổ bóng ở những khối tĩnh, đục của Morthis. A cũ và E `a556322` vẫn có 37/37 lưới nhìn thấy giống nhau. 10 batch có lưới bóng phụ dùng 86.984 thay cho 322.067 đỉnh vị trí; 121.329 tam giác vẫn cùng vị trí, thứ tự và chiều quay. Không tắt bóng, đổi camera, hạ render scale hay giảm cảnh. Đây mới là bằng chứng tương đương hình học, **không phải tuyên bố nhanh hơn**. Không đưa E vào bản tích hợp: M4 +6,52% lượt thuận nhưng −5,55% lượt đảo; M5 −4,19% rồi +5,11%. Cả hai đổi dấu. So với kết quả này, phần tiết kiệm số đỉnh là thật nhưng tiết kiệm thời gian khung **không lặp lại**. Giữ nguyên bóng, chất lượng, các mốc địa hình và ngoại hình nhân vật. E vẫn là bản đối chứng riêng cho combat/live.

## Cảnh tĩnh khác combat

Trên R02, đường seed 1 đi qua giếng, 10d/e/f/z, nhận Seal III và tới màn hoàn tất: 1.667 khoảng khung render thật, 1 lần retry, không lỗi. Sân boss 10z: 916 mẫu, FPS tính theo tổng thời gian = 2.067, 1% low = 1.371, p50/p95/p99 = 475.327/582.661/669.770 ms. Không tính 1% low ở cửa sổ ít hơn 100 mẫu. Bot là người chơi tự động, không phải thử nghiệm con người. Profile này cũng không phải benchmark GPU vật lý.

Các phép tắt/bật chẩn đoán chạy trên **bản sao R02**. Thay sàn hay vật liệu tường bằng vật liệu đơn giản không làm M4/M5 nhanh lên trong lượt đã đo. Chỉ tắt bóng đèn định hướng đưa M4 384.679 → 324.128 ms (714 → 595 draw calls), M5 384.920 → 321.019 ms (715 → 598). Kết quả trên cho biết **đường render bóng có chi phí**. Không đồng nhất toàn bộ chi phí này với nguyên nhân R02 chậm hơn phiên bản trước, và **không** tắt bóng trong game.
