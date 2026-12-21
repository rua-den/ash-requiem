# ASH REQUIEM · Asset Lab Motion vào nhánh game

**Phạm vi:** `art/lab-weapon-integration`. Giữ bảng damage, hitbox, startup/active/recovery, điều kiện mở khóa, di chuyển và save nguyên trạng. Không merge game `main`.

| Phần | Thay đổi trong game |
|---|---|
| **Kagari R34 / Vesper** | Chém chéo trái → phải, phải → trái và chém hất dùng đúng 3 clip R34 Motion v1.0 (`KGR_Slash_Diag_LR_V1`, `KGR_Slash_Diag_RL_V1`, `KGR_Slash_Rising_V1`). Đòn cuối giữ phiên bản dành cho game; bài múa Lab dùng **một kiếm hai tay**, không gắn nhầm sang Ember & Rime. |
| **Kagari R34 / MOON** | Hai cú đấm lần lượt tay trái và tay phải; đá trước và đá hất bằng chân phải dùng clip Lab. Các tay/chân thật của rig điều khiển cùng động tác, không lấy keyframe tay chân từ mannequin khác. |
| **Kane R4 / Vesper + Ember & Rime** | Source bên game vốn trùng với Lab JawPinned (45 clip). Chốt animation theo tick của game và hòa tư thế tay cầm trong khoảng 83 ms. Không gọi đây là một bộ animation Kane mới. |
| **Jupiter, Mars, chạy và nhảy** | Giữ IK kéo/buông dây, chuyển động mắt roi trực tiếp và các clip locomotion hiện có. Lab xem cung bằng một demo cố định, không đem demo đó đè lên thời gian người chơi thả/giữ. Không đổi vận tốc hoặc thời gian trên không. |

**Nguồn:** [Lab R34 Motion v1.0](https://github.com/rua-den/ash-asset-lab/blob/b0c1383cfba357326387a35b7c2e729ccc8824b5/docs/KAGARI_R34_MOTION.md). Thư viện game đã chứa nguyên bản 55 clip. [Đối chiếu dữ liệu](../../../tests/tools/diagnostics/lab_motion_byte_audit.py) dựng lại đúng SHA-256 GLB gốc `0c07428c82648e6fa5b2177da16c06bed9ad05f1e9f8db625602e55422ba4aa9`; thay ánh xạ và nhịp phát trong game, không nhân đôi asset.

**Đo riêng trên Kane:** từ sẵn sàng sang đòn J đầu tiên, bước nhảy đầu mũi Vesper giảm từ 1,76 m xuống 0,19 m giữa hai tick kề nhau ở fixture; Ember tay phải từ 0,80 m xuống 0,12 m. Đây là số đo cú chuyển tư thế, không phải toàn bộ đòn. Mid-windup của đòn O thủ tục trên Kane và song kiếm vẫn còn đoạn gắt; không ghi là đã vẽ lại/đẹp như Lab.

## Xem trước / sau

![Khung hình đối chiếu](motion-review.jpg)

- [Kagari / Vesper: chém liên hoàn, hất, nhảy](kagari-vesper.mp4)
- [Kagari / MOON: đấm trái, đấm phải, đá trước, đá hất](kagari-moon.mp4)
- [Kane / Vesper: chém liên hoàn, hất, nhảy](kane-vesper.mp4)
- [Kagari / Jupiter: giữ rồi thả dây (mốc kiểm tra không đổi)](kagari-jupiter.mp4)

## Kiểm tra

- **121/121 bộ kiểm thử PASS** + validator OK trên [cây mã được chạy](https://github.com/rua-den/ash-requiem/commit/be67f4bd790acf769a43bfc4abd85a6659d67edb); [log tổng hợp](regression.txt).
- R34 MOON: 33/33 kiểm tra thực tế, xác nhận tay trái/phải, chân đá/chân trụ và tâm bao tay theo lòng bàn tay; cung giữ IK hiện hành, roi đủ 18 mắt chuyển động qua smoke của game.
- Kiểm tra Focus giữ nguyên đòn, startup/active/recovery và pose cuối. Khi chuyển từ chém chéo thứ hai, bước đổi vị trí lòng bàn tay từ 0,720 m xuống 0,411 m; bước đổi đầu lưỡi từ 1,157 m xuống 0,704 m, grip không rời tâm bàn tay. Test gốc 54/54, không nới ngưỡng.
- Thật sự vào đúng scene Combat Lab qua giao diện với Kane / Ember & Rime, Kagari / Vesper và Kagari / MOON. Kịch bản so video đối chiếu **760/760 tick không khác** ở vị trí motor, action ID, phase, tick hành động và trạng thái ([bảng trace](motion-trace-summary.json)). Đây là so sánh luồng input/sim đã quay, không phải benchmark mọi combo.

**Ốp chân MOON:** phát hiện tấm mũi chân phải nhìn lơ lửng ở cú đá hất. Ảnh dừng riêng mô hình để kiểm tra đã xác nhận hai bộ phận cứng bị cập nhật lệch nhịp so với boot skinned. Nhánh dùng mẫu xương cuối cùng cho ốp R34, chuyển tấm mũi sang khớp đầu bàn chân rồi cân lại kích cỡ; [cận cảnh live trước/sau](moon-boots.jpg). Các skin khác vẫn dùng cách cập nhật cũ. Đá hất cải thiện rõ; ở góc cận đá trước vẫn có thể thấy mép tấm ốp lệch nhẹ. Không chốt toàn bộ outfit từ vài khung hình.


### Khớp khung chạm

Đo clip đang phát ngay ở tick active đầu của động tác. Các mốc nguồn là frame ở 30 fps; mesh và đòn vẫn do game trang bị:

| Động tác R34 gốc | Tick active đầu (từ lúc vào đòn) | Thời gian clip Lab được lấy |
|---|---:|---:|
| Vesper: chém trái → phải | 9 | 0,467 s |
| Vesper: chém phải → trái | 8 | 0,433 s |
| Vesper: chém hất | 8 | 0,500 s |
| MOON: đấm trái / phải | 4 / 4 | 0,267 / 0,367 s |
| MOON: đá trước / đá hất | 6 / 8 | 0,533 / 0,500 s |


## Phương pháp và cách chụp lại

- Bản trước là đúng nhánh bàn giao vũ khí tại commit `f99078a`; không so với `main` chưa có vũ khí mới. Hai bản dùng cùng skin, sân tập, hướng camera, hiệu ứng và chuỗi phím. Ghi **trực tiếp framebuffer Godot** sau `frame_post_draw`, không dùng ảnh Blender dựng lại.
- Studio không có kẻ địch để nhìn rõ động tác. Input đi qua collector của `player_combat.tscn`; ActionRunner, rig vũ khí và bộ motor của game vẫn chạy. Ghi 190 bước mô phỏng × 4 kịch bản, camera chỉ theo phương ngang; video 30 fps lấy đúng mỗi bước thứ hai của 60 Hz, không nội suy hay đổi tốc độ.
- [Script chụp](../../../tests/tools/capture/lab_motion_capture.gd); sau khi import project, chạy với màn hình/driver hỗ trợ:

```sh
godot --path . --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --resolution 640x480 --script res://tests/tools/capture/lab_motion_capture.gd -- /absolute/output
```

- Mỗi cảnh lưu PNG và `trace.jsonl` chứa action, phase, tick, state, vị trí motor và clip. So sánh từng hàng để kiểm tra khác biệt thuộc phần trình bày. Bảng tổng hợp trong nhánh là ảnh chọn lọc từ các frame đó; video so cạnh nhau giữ nguyên khung 640×360 mỗi bên.
- Linux/X11, Godot 4.8, GL Compatibility, llvmpipe; không suy ra FPS hoặc độ mượt GPU thật. Windows / Android thật: **NOT_RUN**.
