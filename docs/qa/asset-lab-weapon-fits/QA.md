# Kiểm tra tích hợp vũ khí

**Nhánh game:** `art/lab-weapon-integration`, từ `main@3be381be`. Cây mã được chạy: [e1c2d39](https://github.com/rua-den/ash-requiem/commit/e1c2d3923c3dc5f470ec52e9da18a62686258150), Git tree `064c84a`. Những commit ghi nhận ảnh/báo cáo sau đó chỉ bổ sung bằng chứng.

| Kiểm tra | Kết quả |
|---|---|
| Kiểm tra project | `python scripts/validate_project.py` → `OK` |
| Toàn bộ suite cục bộ | **120/120 PASS**, gồm bộ unit/integration và 119 smoke; Godot 4.8 trên Linux. [Kết quả từng test](smokes.txt). Đây không phải tuyên bố về GitHub Actions. |
| Vesper + Ember & Rime | `HELD_SWORD_READY_SMOKE checks=48 failures=0`. Cả hai skin: tâm bàn tay, vị trí mũi lưỡi thật, hướng cạnh ngoài của song kiếm; đòn vẫn vào animation qua input. |
| Jupiter + Mars | `LAB_RANGED_FIT checks=22 failures=0`. Palm Mars <16 mm; grip Jupiter <15 mm; độ thẳng hàng của đốt ngón trỏ → ngón út với trục cán khi kéo là 0,977 (Kane), 0,972 (Kagari); Mars có đủ 18 mắt được điều khiển khi đánh. |
| Mặc / đổi trang bị trên Kane mặc định | `KANE_CHARACTER_SMOKE checks=83 failures=0`. Smoke trước đây giả định roi vẫn nằm ở offset cổ tay cũ. Đã thay mốc tham chiếu Vesper và Mars bằng tâm bàn tay thật, vẫn giữ nguyên dung sai 20 mm. |
| Khởi chạy giao diện thật | Cả hai luồng Menu → Combat Lab → chọn nhân vật → chọn vũ khí → Enter Battle đều vào `playtest_arena.tscn` với đúng skin và đúng vũ khí. [Ảnh chọn đồ và ảnh đấu trường](README.md#trong-game-thật). |
| Thiết bị Windows / Android, FPS trên GPU thật | **NOT_RUN**. Máy QA dùng Linux, X11 và Mesa llvmpipe; không suy ra FPS máy người chơi. Không tạo bản ZIP. Build Windows không thực hiện được do thiếu export template 4.8. |

**Ghi chú kiểm tra.** Lần chạy song song ban đầu có một lỗi test offset của roi đã sửa ở trên; một probe FPS wall-clock cũng trượt nhịp trong lần đó. Probe FPS chạy độc lập đạt 27/27, rồi qua trong lần chạy đầy đủ trên cây mã chốt. Không sửa chức năng FPS. Khi thoát process chụp arena, renderer báo chưa giải phóng 172 ObjectDB và 72 MultiMesh; chạy đúng probe này trên bản `main@3be381be` nguyên gốc tái hiện cùng hai con số. Đây là giới hạn đã thấy khi đóng harness, không phải bằng chứng game đạt chuẩn không rò bộ nhớ.

Ảnh studio so phom và tay nắm ở tư thế được ghi rõ; không khẳng định đã kiểm mọi khung hình mọi combo. Xem [28 ảnh studio và 4 ảnh giao diện/đấu trường](README.md).
