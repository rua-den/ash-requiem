# Sửa góc cầm kiếm Lab trong ASH REQUIEM

Phạm vi: **Kane R4 và Kagari R34** trên nhánh `art/lab-weapon-integration`; Vesper và hai lưỡi Ember & Rime. So với `ce831c9`. Không đổi mesh, animation nguồn, hitbox, damage, thời gian đòn, input hoặc di chuyển. Các costume/rig cũ giữ nguyên.

- Giữ toàn bộ kiếm và mốc trail cùng hệ trục xương tay cuối, cả lúc lấy đà, chạm, thu đòn và trở về thế thủ. Không tách hướng lưỡi khỏi chuôi. Cặp Ember & Rime vẫn có hai mép bén mở ra ngoài ở thế sẵn sàng.
- Chỉ với nhát thứ ba của Kane R4: điều chỉnh pose bàn tay theo đường cong clip thay vì xoay vật phẩm trong lòng bàn tay. Vesper có hai mép vát, đánh giá theo trị tuyệt đối của hướng mép; Ember dùng cạnh sắc thực.
- [Smoke động](../../../tests/playtest/sword_grip_motion_smoke.gd) chạy qua đủ chuỗi J, đòn hất O và hồi về đứng, kiểm ba vũ khí vật lý trên mỗi nhân vật. Không dùng kết quả ở một pose đứng để đại diện cho cả combo.
- Media dùng hình Godot thực từ fixture người chơi, cùng camera và input ở hai phía. Đây là xem animation, không phải đo FPS hay kiểm Windows.

## Kiểm tra động (Godot 4.8)

- [Baseline](baseline.txt): **50/56**, thất bại về góc cầm trên cả 6 lưỡi. [Candidate](candidate.txt): **56/56**.
- Ở nhát thứ ba, bước đổi góc lớn nhất trong một tick so với tay giảm từ **89,378°** xuống **≤ 0,040°** trên 6 lưỡi đã thử. Dung sai kiểm tra tay cầm là 3°. Tâm chuôi lệch ≤ 0,001 mm; mốc trail mũi cách đỉnh mesh đã đối chiếu ≤ 0,153 mm.
- Ở các bước active có chuyển động đủ lớn của nhát thứ ba, mép dẫn hướng trên Kane đạt Ember 4/4, Vesper 6/6; Kagari đạt Ember 4/4, Vesper 6/6. Chỉ số này không phải chứng nhận cho mọi đòn.
- **880/880** mẫu ở bốn kịch bản có cùng action ID, phase, tick, trạng thái và vị trí motor trước/sau. Dòng SWORD_SIM ghi SHA-256 của từng luồng được quan sát.

- Trong đấu trường thật với Grunt, bốn lượt chém thử cho cùng thời điểm chạm, người nhận, số lần chạm và sát thương ([trace](actual-hit-parity.txt)). [Tám smoke liên quan](focused.txt) đều PASS. Không suy diễn từ những ca này rằng toàn bộ đối thủ và combo đã được kiểm.
- Kiếm cầm tay của hai skin Lab không nội suy độc lập thêm một nhịp render; asset trưng bày và rig khác giữ cấu hình cũ. Khi soi cận Ember của Kane vẫn thấy chỗ chuôi hở nhẹ ở một khung rất nhanh, nên chưa nhận rằng bàn tay khớp tuyệt đối mọi frame. Không đánh đổi gameplay để vá riêng khung đó.
- [Trace của video trước/sau](render-parity.json): 652/652 tick khớp ở bốn cảnh dựng từ người chơi thật, cùng script input, camera và tốc độ lấy mẫu. Video được gửi trực tiếp để duyệt; không thêm bản build/ZIP vào Git.

## Toàn bộ suite

[121/122 ở lượt chạy song song](suite-parallel.txt). Duy nhất `show_fps_smoke` trượt ngưỡng wall-clock của tiến trình con; [chạy riêng lại PASS](fps-rerun.txt). Như vậy tất cả 122 mục có kết quả PASS trên đúng mã đã push, nhưng không phải một lượt song song sạch 122/122. Không thay mã FPS hoặc nới test. GitHub Actions trên branch push và Windows thật chưa chạy.
