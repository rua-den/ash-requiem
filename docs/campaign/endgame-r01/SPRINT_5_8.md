# Sprint 5–8 · Đồ họa toàn game

OC và Advisor chốt phạm vi từ `32e0a730`. Ưu tiên đọc được nhân vật, đòn sắp tới và đường đi trên camera thật. Giữ khả năng đổi cấu hình, không thay đổi chiến đấu, thời gian mô phỏng, dữ liệu lưu, vị trí camera hay cổng va chạm. Mục tiêu của vòng này là nâng chất lượng cảnh đang chơi trên toàn game, chưa thay mới mọi mô hình và phim.

| Sprint | Phạm vi | Cách kiểm |
| --- | --- | --- |
| 5 | Khử răng cưa theo renderer và mức cấu hình cho Lab và toàn bộ Campaign. Hoàn thiện bờ xa Aqueduct. | Kiểm tra cả đường vào chương muộn, ngân sách Low và High, xem A1 mặc định và A4 zoom 24. Cột đỡ đạn cùng tick. |
| 6 | Ánh sáng và vật liệu theo địa điểm từ I đến VIII và Throne. | So ảnh cùng camera trước và sau. Giữ màu nhận diện từng vùng, tương phản giữa nền và nhân vật, đòn báo nguy và vật thể tương tác. |
| 7 | Tập trung Combat Lab và các màn xem trước nhân vật, vũ khí. | Bớt họa tiết cạnh tranh với đòn đánh. Kiểm tra bóng, đường viền, độ rõ của vũ khí và chữ ở màn hình thực. |
| 8 | Chốt bản tích hợp và kiểm thử hồi quy. | QA độc lập, validator, toàn bộ smoke, bot Part I và Lab, ảnh so sánh, chạy gói Windows và kiểm tra nguồn tài sản. |

Ảnh kiểm chứng lưu trong `.agent-work/previews/s5-8/`. Các lượt chụp dựng cảnh để so sánh mỹ thuật được tách riêng khỏi lượt bot tự đi qua Campaign. Đo thời gian mô phỏng riêng với tốc độ hiển thị thật.

## Mốc 750a6518

- Đã merge bờ đá Veyr `5f4ae174` và cấu hình AA `750a6518`. Compatibility Low tắt, Normal MSAA 2x, High 4x. Giữ cấu hình Forward+. Đã xem ảnh A4 ở `.agent-work/previews/s5-bank/polished/reverse-max-1080/`. Ảnh lane có va chạm ở tick 7170 so với 7141 ở Sprint 2. Phải chạy lại trên main với đúng `--single-threaded-scene --fixed-fps 60` và so với `.agent-work/previews/s2-aqueduct/after/` trước khi kết luận. Kiểm tra `.agent-work/s5-focus.log`.
- Sprint 6 đang làm. Designer tại `../ash-s6-light` có `f5e874aa`, chờ kiểm tra và tối ưu truy cập settings. Developer tại `../ash-s5-display` đã giao AA, còn bổ sung lại kiểm tra các cờ hiệu ứng Veyr cũ và tạo công cụ ảnh 9 chương trên nhánh này. Giữ bản trước khi merge ánh sáng để so sánh. Xem log và git status từng nhánh trước khi tiếp tục.
- Sprint 7 đã tạo worktree trống `../ash-s7-lab` để chỉnh độ tương phản nền đá Combat Lab ở `game/env/arena_environment.gd` và `game/vfx/shaders/stone_floor.gdshader`. Lane thứ hai phụ trách màn Results, chọn nhân vật và Armory, cần worktree riêng. Ảnh trước ở `.agent-work/previews/s5-8/`. Sprint 8 kiểm tra như bảng trên, ghi SHA và gói Dot từ nền `4f77993c`. Heartbeat 30 phút trong thread đang bật.
