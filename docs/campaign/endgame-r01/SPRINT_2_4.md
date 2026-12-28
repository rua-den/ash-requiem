# Sprint 2–4 · Kiểm tra nội bộ trên Windows

Bắt đầu sau [Sprint 1](SPRINT_1.md). Bản tích hợp `23bf4384fc88c30f38964d8b1e716db687f6b741`. OC và Advisor duyệt hai mẫu trong phạm vi được giao. QA độc lập đọc mã và đối chiếu bằng chứng trên `3001c84d` và `23bf4384`, không thấy lỗi chặn.

## Sprint 2 · Veyr

Ở Aqueduct A1–A4, ba cụm kiến trúc dẫn nước thay đá hồng bờ ngoài. Mặt nước có dòng chảy, nền lát có mạch đá và màu riêng. Giữ nguyên vị trí cột, camera và va chạm. Mép xa của mặt nước còn lộ nền tím sau lan can, rõ nhất ở zoom 24. Khi nối cảnh quan, làm tiếp bờ ngoài và kiểm tra lại góc nhìn này. OC06 vẫn mở cho mỹ thuật toàn game.

Bot xuất phát từ menu trên hồ sơ mới, seed 1, Godot 4.8 Compatibility, 60 tick/giây. Dùng `tests/tools/capture/veyr_sprint1_capture.gd`, `mode=fresh` và từng cấu hình dưới đây. Ảnh gốc tại `.agent-work/previews/s2-aqueduct/after/`. Lượt trước và sau đều có cảnh báo screen-space AA của Compatibility.

| Cấu hình | Kết quả |
| --- | --- |
| `control=1`, 720p và 1080p | A1 xuất hiện ở tick 2003, báo đòn 2117, bắn 2129, trúng cột 2145. Đến A4 trong 4.529 tick, 59 đòn, không chết. Mỗi độ phân giải có 25 dòng log ảnh, đạn và kết quả trùng với mốc trước. |
| `reverse=1`, 720p và 1080p zoom 24 | Cột A4 đỡ đạn ở 7141. Ra ngoài thì trúng đòn ở 7397, HP từ 99 xuống 85. Né ở A3 tại 8632. Kết thúc sau 8.797 tick, 108 đòn, không chết. Bản 720p có thêm một ảnh sau trúng đòn ở 7399. |

## Sprint 3 · Gharoth VI

Người chơi thấy lựa chọn trước ngã rẽ. Sửa đường mở checkpoint Rescue Station. Nếu quay lại khi xe đã chạy, lời nhắc dùng phím tương tác hiện tại và nằm dưới hướng dẫn cứu xe. Đồng hồ vẫn chạy. Rào gãy chuyển thành ván khi lưu thành công. Dấu bánh chỉ hiện khi đã sửa và cứu xe. Không đổi cấu trúc save hay thêm mục tiêu bắt buộc.

Bài đo `gharoth_ration_route_smoke` dùng cùng vị trí đã ổn định ở Supply Road đến lúc xe bắt đầu chạy. Có tính thời gian tương tác sửa đường, không tính đọc kệ lương.

| Lối đi | Tick | Giây | Mét | Checkpoint |
| --- | ---: | ---: | ---: | --- |
| Đông, đi vòng | 103 | 1,72 | 7,08 | M8_GROVE |
| Tây, sửa đường | 141 | 2,35 | 9,31 | M8_STATION |

Lợi ích của lối tây là vị trí tiếp tục gần xe. Với bot này, người chơi trả thêm 38 tick. Chưa suy rộng kết quả sang toàn bộ nhịp khám phá Part I (OC15).

Trên `d6108eba`, `tests/tools/capture/capture_gharoth_fork.py` dùng năm save I–V có đối chiếu SHA-256. Ba lượt 1080p đi thẳng, sửa và đọc kệ, mở lại checkpoint đã sửa đều qua sáu cảnh kết và vào VII ở tick 1429, 2214 và 1450. Năm save trước không đổi. Hai lượt sau có một lần trượt xe chủ động và cùng kết quả lưu VI. Ảnh ở `.agent-work/previews/s3-grove/dev-native-1080/`. Khung ngã rẽ vẫn thấy hiệu ứng trận vừa kết thúc.

Ảnh ba trạng thái rào, ván và vệt bánh ở `.agent-work/previews/s3-gharoth/road-three-states/` trên `8e84fa0d`. Bot đi bộ trở lại sau khi cứu. Hai bản chụp đều có cùng mã game với bản tích hợp. Hai UID do Godot sinh được lưu trên main.

## Sprint 4 · Hành trình Part I và Combat Lab

Trên Windows, chạy lần lượt 15 bước từ `tests/tools/part1_journey/frozen_chain.json` bằng Godot 4.8 headless, 60 tick/giây, một hồ sơ thử trắng. Dùng các driver có kiểm hash của `run_frozen.py` và kiểm từng log, JSON, cờ lưu, hash tiền nhiệm và các bước chỉ đọc. Đây là lượt chạy từ checkout trên Windows. Trình đóng băng và giải nén riêng trong `run_frozen.py` chỉ hỗ trợ Linux. Log và bản sao sau từng bước ở `.agent-work/s4-chain/`.

Bot đi qua I–VIII, mang đủ tám ấn vào Throne. Đòn cuối chỉ cấp vương miện. Giữ phím hoặc quay sai hướng không phát lệnh. Một lần tương tác mới tạo lệnh rút, tiếp đó phát đủ năm cảnh kết. Mở lại từ đầu thấy Part I complete và REPLAY THE DUEL. Không có ấn thứ chín. Cả chín tệp giữ nguyên sau tải lại. SHA-256 của save Throne là `f08f24b5364038b73971bfd98010b21ed7a00644cbe2574b2dd70077d2d6529b`. Bước cuối xác minh lựa chọn chơi lại, chưa đánh lại cả trận bằng hồ sơ này.

Combat Lab, `scripts/run_lab_bot.py --smoke --jobs 1`, katana varied seed 1, thắng ba đợt, 152 giây mô phỏng, chịu bốn đòn, kết thúc hạng S. Kết quả trùng thời gian và hạng của Sprint 1. Không dùng số liệu bot thay cho lượt chấm điểm của người chơi.

## Gói Windows

Giữ phiên bản 0.8.6. Xuất bằng `python scripts/build_windows.py`. SHA-256 của `build/AshRequiem-0.8.6-win64.zip` là `9bc78a5350a00f169f42b9d6c61ae52a093305d6098416af2418b2e74d4c12da`. Kiểm ZIP đạt. Sau khi bổ sung 22 dòng đối chiếu với bản gốc ở `0134bc5e`, `scripts/scan_provenance.py` đếm 217/217 tài sản có hồ sơ. Hai tệp thông báo bên thứ ba và Godot khớp checkout.

| Bài chạy headless bằng `scripts/run_soak.py` | Kết quả |
| --- | --- |
| `--pack build/windows/AshRequiem.exe --seconds 120 --jobs lab:0` | 832 giây mô phỏng, 3 lượt, 9 lần khởi động lại, 1 lần qua menu. Bộ nhớ báo trong game từ 304,6 đến 479,2 MB, hai mẫu giữa và cuối cùng 474,7 MB. |
| `--pack build/windows/AshRequiem.exe --seconds 90 --jobs endless:2` | 569 giây mô phỏng, mẫu cuối đợt 58, 307,5–308,5 MB. Cả hai bài trên dùng trình điều khiển của Godot với tài nguyên đóng gói, không có dòng lỗi. Log có các node hiệu ứng chờ tái sử dụng, chưa kết luận về bộ nhớ dài hạn. |
| `--exe build/windows/AshRequiem.exe --seconds 120` | Chạy trực tiếp EXE, 20/20 lần khởi động thành công. Phiên đứng yên vẫn chạy sau 122 giây. Bộ nhớ thường trú 386,7 MB từ giây 30 đến giây 122. |

Chưa kiểm máy sạch, FPS thực khi chơi, tay cầm vật lý, âm thanh theo cảm nhận hoặc lượt người chơi chấm điểm. P7-F04 và xác nhận của chủ dự án P7-F06 vẫn mở. Chưa phát hành.

## Hồi quy

Validator đạt. Lượt Sprint 2 kéo dài qua thời gian máy ngủ có ba bài hết thời gian và một sai lệch số đếm FPS. Cả bốn đạt khi chạy lại tuần tự. Lượt cuối trên cùng mã game `23bf4384` đạt 250/250 bằng `python scripts/run_smokes.py --jobs 2` trong 1.143 giây. Tất cả exit 0, không lỗi script. Log ở `.agent-work/s4-smokes.log`. Gói 23 ảnh so sánh ở `.agent-work/Sprint2-4-Previews.zip`.
