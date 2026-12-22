# Veyr R03 · Nghiệm thu Linux

Mã gốc `6c35c852750801cb7bd9d85a433c58ed4bd5f079` trên main. Nhánh duy nhất được đẩy là `work/veyr-r03-integration`. Godot 4.8 stable `6b1d9928d`, Blender 4.3.2 trên Linux.

## Cách chơi

Chọn Campaign. Dùng G hoặc D-pad xuống theo gợi ý trên màn hình. Nếu phím đã được gán cho tác vụ khác, xem phím trống mà game hiển thị. Đi qua một trong hai ngưỡng sau CPR. Một vạch xanh dẫn đến cống nước A, hai vạch vàng dẫn đến cầu B. Tời cầu nằm bên phải. Ở sân chung, dùng tời phía đông trước khi hạ lính búa. Chốt phía sân mở lối tắt về ngã rẽ. Vòm phía bắc cho đi lại giữa hai bản đồ.

Trong lò chuông, xem nhịp búa trước khi vào, tắt máy, rồi chọn ghé kho hoặc đi tiếp. Chủ động mở cửa đỏ để gặp Varkhan. Sau khi thắng, game lưu Ấn I rồi mới phát cảnh hạ cờ. Replay bắt đầu lượt mới. Retry giữ phần đã hoàn thành.

## Những gì đã kiểm tra

| Tuyến | Bỏ kho | Vào kho K |
| --- | ---: | ---: |
| A | 34 | 37 |
| B | 34 | 37 |
| A rồi ngược B | 42 | 45 |
| B rồi ngược A | 42 | 45 |

Số liệu tính cả Varkhan. Hai bài `veyr_orders` đi qua trigger thật, dùng đòn kết liễu qua HitReceiver để kiểm tra ID, kết chương, mở lại save và chống nhân thưởng. Các bài này đặt nhân vật gần ngưỡng nên không đo thời gian hoàn thành của người chơi.

- Hai lượt chạy liên tục từ CP0 qua sân rồi mở chốt về CPR dùng motor thực, không dịch chuyển. A mất 65,40 giây di chuyển và 0,35 giây xử lý giao tranh mô phỏng. B mất 66,75 giây và 1,52 giây tương ứng. Mỗi lượt có 21 đối thủ, không rơi, không mất Kane khỏi khung hình. Bài địa hình kiểm tra cả hai chiều, nhảy và né tám hướng.
- Một lượt kiểm tra riêng dùng W+D và J từ CP0, seed 27, sát thương mặc định. Đến nhóm 01a sau 83 tick, hạ lính trong 105 tick tiếp theo, tương đương 1,75 giây giao tranh ở 60 Hz. Đây là một trận mẫu.
- Retry ở CP0, CPR, CP1, CPX, CP2, giữa A2, trước và sau T01, tại Boss và sau khi quay từ CP2 về Map I. Kiểm tra lỗi ghi save, file tạm bị ngắt, tải lại giữa hai bản đồ và cờ thưởng. Trước CPX, Results gọi điểm vào Map II là CP1. Nhân vật xuất hiện ở cửa vào đúng bản đồ.
- QA độc lập kiểm tra `8537484` với hai smoke di chuyển và hồi sinh, cùng 27 kiểm tra riêng. Đi ngược A4 có hướng dẫn và phát đạn đầu bị trụ chặn, B4 dạy né khiên, A2 không quá hai nguy cơ. Đổi phím không gây trùng thao tác. QA duyệt tiếp chênh lệch đến `44261ab`, chỉ thay công cụ chụp và bản ghi tiến độ.
- Bản chạy đầu của bộ hồi quy gặp lỗi biên dịch khi Lab nạp arena trước AudioDirector. Hai chỗ phát âm thanh đã chuyển sang lấy autoload lúc chạy. Trên `656cb0d5c45f7d1362f2c5f1ed04bfca1ba0521b`, cả `aerial_framing` và `aerial_route_20` đều đạt. QA độc lập duyệt phần sửa và xác minh lại `aerial_framing`.
- Trên cùng bản sửa, hai bài tuyến đạt 345 và 373 kiểm tra. Bài hồi sinh đạt 107 kiểm tra. Chín mẫu từ lúc gọi Retry đến khi nhận scene mới và đợi thêm năm tick có trung vị 312 ms, khoảng 291–338 ms ở chế độ headless. Thời gian thực tế còn tùy máy và tải nền.

## Chạy lại

Đặt GODOT_BIN trỏ tới Godot 4.8. Chạy từ thư mục gốc. Lệnh chụp ảnh cần màn hình Linux và OpenGL.

```sh
python docs/campaign/veyr-r03/check_r03.py
python scripts/validate_project.py
godot --headless --import
python scripts/run_smokes.py --no-import --jobs 3
godot --headless --fixed-fps 60 --script tests/tools/veyr_walk.gd -- A
godot --headless --fixed-fps 60 --script tests/tools/veyr_walk.gd -- B
godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --disable-vsync --script tests/tools/capture/veyr_r03_capture.gd
```

## Phạm vi còn lại

- B01C dùng hoạt cảnh tạm trong engine. Varkhan quỳ, hạ cờ và hiện ấn đồng. Chưa có cảnh phim hoàn chỉnh trao tận tay và tro ngừng cạnh hoa đỏ. Trạm và Vườn chỉ có quyền mở dựa trên Ấn I. Chương kết thúc ở Results.
- T01 và T03 lưu quyền nhận theo ID. Chưa có hệ tiêu thưởng Campaign. T02 có âm báo đỡ chuẩn. T04 khóa trong bản chơi, thử mở bằng trạng thái R05 riêng trong test. Không dùng ví Lab.
- Lúc import, hai model Quaternius Superhero cũ báo thiếu sáu texture normal hoặc roughness. Giữ nguyên tài sản gốc. Không chạy bản Windows hoặc export.

## Bằng chứng

Đang chạy bộ hồi quy và kiểm tra ảnh cuối.

```text
VEYR_ORDER A vault=false actors=34 groups=17
VEYR_ORDER B vault=false actors=34 groups=17
VEYR_ORDER AB vault=false actors=42 groups=21
VEYR_ORDER BA vault=false actors=42 groups=21
VEYR_ORDERS vault=false checks=345 failures=0 []
VEYR_ORDER A vault=true actors=37 groups=18
VEYR_ORDER B vault=true actors=37 groups=18
VEYR_ORDER AB vault=true actors=45 groups=22
VEYR_ORDER BA vault=true actors=45 groups=22
VEYR_ORDERS vault=true checks=373 failures=0 []
RETRY CP0 map=1 ms=312.094
RETRY CPR map=1 ms=313.947
RETRY CPR map=1 ms=337.883
RETRY CPR map=1 ms=296.258
RETRY CP1 map=1 ms=305.82
RETRY CPX map=2 ms=297.225
RETRY CP2 map=2 ms=319.479
RETRY CP1 map=1 ms=314.216
RETRY CP2 map=2 ms=291.298
VEYR_RETRY_SMOKE checks=107 failures=0 []
WALK_METRICS branch=A travel_s=65.4 fixture_combat_s=0.35 max_headless_frame_ms=212.633 offscreen_frames=0
VEYR_WALK checks=3 failures=0 []
WALK_METRICS branch=B travel_s=66.75 fixture_combat_s=1.51666666666667 max_headless_frame_ms=206.412 offscreen_frames=0
VEYR_WALK checks=3 failures=0 []
DUEL travel_ticks=83 fight_ticks=105 win_hp=120.0
DUEL checks=1 failures=0 []
```
