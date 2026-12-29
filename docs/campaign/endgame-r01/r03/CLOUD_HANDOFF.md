# R03 · Bàn giao Windows → Cloud · 29/12/2026

Tiếp tục trên `handoff/r03-playable-terrain`. Đọc AGENTS.md, [handoff nền](CODEX_HANDOFF.md) và [báo cáo A1000](windows/README.md). Commit a3e4b5d4 đã có CSV, dữ liệu thô và patch timing của bot. Không phụ thuộc thư mục .agent-work trên laptop.

## Đã xong

- Bản nền d1ce242e. Kiểm tra `git rev-parse HEAD:game HEAD:tests` cho kết quả e7b4e6ccae6aeaef5c8ecc66c962e5b53f4ccc92 và ea9f482441732297792d6b16b65798e8adf9556f. Hai commit bàn giao chỉ sửa tài liệu và bằng chứng.
- Windows RTX A1000, Godot 4.8 Compatibility. 40 điểm tĩnh và 6 lượt bot seed 1 qua giếng, nhận Seal III. QA độc lập tính lại 40 dòng tĩnh và 30 dòng combat, khớp. M5 nhanh hơn, M4 gần ngang. FPS toàn tuyến +6,58% rồi −15,57%. 10d và 10e chậm cả hai lần. 10f lần đảo 9,70 FPS. Boss Auto 38,68 FPS. Chưa xác nhận tăng tốc toàn tuyến.
- Validator OK. Lúc 18:20 giờ Việt Nam đã thấy 145/253 smoke Windows pass, 0 fail. Dừng theo lịch tắt máy, chưa có kết quả cuối. Không cộng dồn với lần Linux 253/253 của Dot. PCK xuất được, build EXE bị chặn quyền đọc template, EXE cũ không hỗ trợ --main-pack. Chưa kiểm chứng EXE R03 hoặc pad thật.

## Cloud làm tiếp

1. Dùng team đúng host theo AGENTS.md, chỉ một OC. Giữ nguyên nhánh, không merge main, không push. Visual HOLD chờ Huy duyệt [15 cặp](gallery/index.html). Khóa yaw 45°, pitch 52°, zoom 16,5, tracking và FOV. Không đưa E vào sản phẩm.
2. Godot 4.8 stable 6b1d9928d. Import sạch, chạy `python scripts/validate_project.py`, `python scripts/run_smokes.py --jobs 2` từ đầu và `python scripts/build_windows.py` nếu có template. Ghi số pass, lỗi, exit code và SHA. Không chạy smoke cùng benchmark. Cross-export Linux không chứng minh EXE chạy trên Windows.
3. Phân tích windows/measurements.tar.gz và windows/reverse.tar.gz trước khi đo thêm. Ưu tiên 10d–10f, đối chiếu tải GPU, frame time, physics peak, main thread, stall và retry. Nếu đo lại dùng A=2e91e88f và C cùng môi trường, A/C/C/A, một benchmark độc quyền, profile riêng, không fixed-fps. Xem hướng dẫn và patch ending-clock.patch.gz trong windows/README.md. Không dùng llvmpipe thay kết quả A1000. Chưa có căn cứ hạ chất lượng hoặc đổi camera.
4. Báo Huy kết quả, giữ nguyên visual HOLD. Rà khả năng đọc Kane và phần phụ đề/nhắc hút hồn đè báo đòn ở sân chuông trước khi đề xuất chỉnh hình.
