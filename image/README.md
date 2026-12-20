# Dot • Phòng tranh ASH REQUIEM I

**Lệnh chạy cho Dot** — Mở repo rua-den/ash-requiem, dùng nhánh docs/ash-story-dot-v1 làm nguồn nếu main chưa có thư mục này. Đọc hết file này, [danh sách cảnh](SHOTS.md), [sổ ảnh](manifest.json) và [lệnh dựng phim](INTRO.md). Thực hiện liên tục theo thứ tự bên dưới. Khi thiếu ngữ cảnh, đọc lại bốn file từ commit mới nhất của nhánh đang làm. Không cần hỏi lại giữa các cảnh. Mỗi lần chỉ tạo một khung hình hoàn chỉnh.

## 1 · Việc cần giao trước

1. Kiểm tra quyền đọc và ghi. Từ commit chứa trọn bộ tài liệu tạo nhánh art/ash-story-p1 hoặc tiếp tục đúng nhánh sản xuất đã có. Đọc manifest ở nhánh đích trước khi làm. Nếu chưa có quyền ghi thì giữ nguyên cấu trúc đường dẫn trong bản giao và ghi rõ chưa push. Không đè việc người khác, không merge main.
2. Tạo hoặc trích xuất L01–L04. Dùng ảnh khóa đã đạt ở các bước tiếp. Tạo I01–I12, kiểm từng bộ ba, cập nhật manifest ngay khi có ảnh đạt. **Khi đủ intro, chạy ngay INTRO.md và trả MP4 lồng tiếng có phụ đề cho chủ dự án**, không đợi làm hết game. Tự khóa cả hai giọng Kagari ngay trong lần thử này.
3. Tiếp tục L05–06, P01–02, B01, B02, R, B03–08, F, E theo sổ ảnh. Mỗi cụm Boss dùng ba hoặc bốn ảnh riêng, dành cho vào trận, đổi phase, rời trận. Dừng đúng cảnh hai quả táo. Nhân vật mới chỉ chốt tạo hình khi đã kiểm tỷ lệ, màu, khả năng nhận ra ở ảnh nhỏ. Không tự tạo phần II.
4. Mỗi ảnh cần dụng cụ tạo ảnh thực. Nếu vướng hạn mức, ghi trạng thái và tiếp tục việc độc lập. Không dùng ô trống, bản chép của cảnh khác hoặc ảnh có chữ mô tả làm kết quả. Cuối lượt báo ID hoàn tất, ID bị chặn, commit và ID cần tiếp theo.

## 2 · Lấy mẫu trực tiếp từ game

- Mở [ảnh menu gốc](../game/ui/art/ash_menu_background.webp) ở kích thước thật. Thành nhọn và nhật thực nằm góc phải phía trên. Vòm đá vỡ dẫn mắt, khoảng tối bên trái, phản quang mảnh trên phiến đá ẩm. Đối chiếu [môi trường arena](../game/env/arena_environment.gd) và [màu giao diện](../game/ui/ash_ui_theme.gd). Lấy vật liệu và hướng sáng từ cảnh, chỉ dùng UI để chọn màu nhấn.
- Khi có Godot 4.8 và màn hình đồ họa, tạo thư mục .agent-work/previews/ash-story/ref, chạy từ gốc repo lệnh dưới. Trong Armory/Select, lấy thêm ảnh trước, nghiêng, sau ¾ của [Kane Blackened Plate](../game/characters/skins/data/ashcroft_plate.tres) và [Kagari Crimson Shroud R34](../game/characters/skins/data/kagari_r34.tres) bằng cách chọn đúng skin và xoay mẫu nếu có. Có thể render scene đã áp skin bằng công cụ riêng. Tránh lấy warden_rigged trần, Silver Hood mặc định hay chibi làm chuẩn. Không tự sửa game để lấy ảnh.

```sh
mkdir -p .agent-work/previews/ash-story/ref
godot --path . --resolution 1600x900 --script res://tests/tools/capture/arena_look_capture.gd -- .agent-work/previews/ash-story/ref veyr
```

- Nếu không render được, dùng ảnh đã được chủ dự án chốt cùng phiên bản trong kho dự án. Nếu chỉ có mô tả chữ, làm cảnh môi trường trước và đánh dấu bản nhân vật là draft tới khi có ảnh đối chiếu. Lưu tên file và SHA-256 của từng mẫu đã dùng. Tạo hình Tur, Requiem, Kagari quỷ và các Boss mới là đề xuất điện ảnh. Không nhận đó là model game hiện có.

## 3 · Khối prompt chung bắt buộc

Với mỗi ID, nối nguyên khối dưới với chỉ dẫn nhóm ở SHOTS.md, dòng cảnh đang làm, tên và ảnh của những khóa liên quan cùng khung liền trước đã đạt. Mô tả cảnh quyết định thời điểm, khóa nhân vật quyết định ngoại hình, menu quyết định chất liệu. Dùng ảnh thật làm điều kiện tham chiếu nếu công cụ hỗ trợ. Giữ cùng model và phiên bản. Seed chỉ để tái lập, không thay thế ảnh tham chiếu.

> One original finished 16:9 cinematic keyframe for ASH REQUIEM. Painterly dark-fantasy game art with tangible 3D forms and the supplied game's readable silhouettes. Ruined pointed arches, chipped cold stone, fine falling ash, soot on dull metal, restrained leather sheen, long soft smoke layers. Deep plum charcoal shadows, desaturated ash-grey midtones, a narrow ember rim from upper right, warm bone highlights. One clear action, foreground framing, legible midground subject, receding landmark. Preserve the exact outfit seams, armor mass, hand dominance, face proportions, weapon length, damage, eyelines and light direction across cuts. Keep essential action inside central 80 percent and lower 16 percent quiet for subtitles. Deliver a clean plate, no writing, numbers, signature, border, HUD, logo, captions, collage, split panels, plastic gloss, neon cyberpunk, modern guns, modern city, gratuitous gore or unrelated characters. Avoid opaque smoke on hands, faces and weapon edges. Respect the specified shot size, physical contact and direction of travel.

| Vai trò màu | Mẫu | Cách dùng |
|---|---|---|
| Nền và sương | #1C191F #51434A #B3A7A1 | Hai màu đầu ước từ menu. Khoảng 70% khung tối, vẫn tách được tay khỏi ngực. |
| Tro sáng và lửa | #E8DFD4 #E08B68 #D9B36A | Lửa hắt, mép kim loại và chỉ một điểm nhìn sáng nhất. |
| Kane | #545357 #470F0D #FAB347 | Thép than nặng, vải đỏ sẫm, đường viền đồng cháy. |
| Kagari R34 | #630A0F #1F1412 #CC8F3B | Mũ, tà đỏ, da nâu tối, nẹp đồng. Dấu thời gian đỏ #B3262B với hạt tro đứng yên. |
| Ngoại lệ | Trắng ngà ở I05–06, thép nguội ở B05, vàng dịu E05 | Giữ đen có sắc tím, chỉ đổi sắc nguồn sáng cục bộ. Đừng phủ cam đồng nhất mọi vùng. |

**Liên tục hình ảnh.** Kane đi trái sang phải khi xuống sâu. Đối thủ bên phải nhìn về trái. Sau R04 Kagari đứng lệch sau vai trái Kane, có khoảng hở giữa hai bóng. Roi ở đai phải khi bắn, cung đeo sau khi dùng roi. Khóa tay phải cầm kiếm, tay trái giữ cung, tay phải kéo dây. Không để cùng vũ khí vừa trên lưng vừa trong tay. Tur chỉ có thân thể ở I08–11, ngoài ra chỉ là ký ức, bóng năng lượng hoặc linh hồn từ biệt. Không đưa người thứ ba đi cạnh Kane. Giữ màu thời gian cục bộ, phân biệt Ma Nhãn bằng đường biên vàng nhạt và Thịnh Nộ bằng bóng sừng lớn đồng bộ nhát kiếm.

## 4 · Đường dẫn, lịch sử và cách dùng

- Mọi đường dẫn tính từ gốc repo. [manifest.json](manifest.json) là nguồn tra ID. Cột target là đích r01 dự kiến. Ví dụ image/frames/intro/AR1_I01_r01.webp. Ảnh mới tăng r02, r03, không ghi đè. Dùng WebP sRGB chất lượng cao 1920×1080, 16:9, không bóp méo. Giữ PNG gốc ở kho riêng của dự án theo cùng cây và tên. Nếu chưa có kho, giữ trong .agent-work/previews/ash-story/masters và báo đây là bản tạm, không đưa đường dẫn tạm vào URI lâu dài.
- Lưu hồ sơ từng lần tạo ở image/records/ID/rNN.json gồm prompt hoàn chỉnh, negative, model/version, seed nếu có, tham chiếu và hash, quyền sử dụng, kích thước, SHA-256 file, nhận xét QA. Không ghi bí mật, URL có token hay thông tin tài khoản. Trạng thái planned → draft → ready. Khi lỗi dùng blocked và reason. ready chỉ có nghĩa Dot đã tự kiểm, không thay chủ dự án phê duyệt.
- Khi đạt, thêm vào history của ID một bản có revision, path, sha256, record. Đặt active bằng bản đó, status bằng ready. Khi sửa vẫn giữ active cũ tới khi bản mới đạt. Tải về lại và kiểm hash. Nếu ảnh phụ thuộc đổi phiên bản, so lại những cảnh dùng nó trước khi thay active. Đọc sổ theo thứ tự, bỏ qua ready có tệp và hash đúng. Không chọn theo ngày hoặc tên lớn nhất.
- Sau mỗi nhóm tối đa ba ảnh, commit đúng ảnh đạt, hồ sơ và sổ cùng nhau, push nhánh sản xuất và kiểm SHA từ xa. Ví dụ git commit -m "art(veyr): add I01-I03 with source records". Không commit lần thử hỏng, PNG lớn, video, âm thanh thô hay thư mục .godot. Khóa âm thanh lưu image/voices/lock.json theo INTRO.md, mẫu khô lưu riêng có quyền truy cập ổn định.
- Khi dựng, lấy active.path theo ID, kiểm sha256, giữ danh sách nguồn cùng bản dựng. BxxA là mở trận, các chữ giữa là đổi phase, chữ cuối để qua màn. R và E phát theo thứ tự. Ảnh chuyển màn giữ 2–4 giây nếu không thoại. Khi boss sắp đánh, trả quyền điều khiển trước telegraph. image/.gdignore ngăn Godot import nguồn. Sau khi duyệt mới sao chép riêng bản tối ưu sang game/cinematics/p1/ theo ID và tạo mapping runtime ở đợt tích hợp khác. Hiện giờ không tạo mapping hay nhúng phim.

## 5 · Kiểm tra trước mỗi lần push

Xem cạnh nhau ảnh gốc game, cảnh trước và cảnh mới ở 100% rồi ở 320×180. Kiểm tách bóng, trục nhìn, tay chân, dây cung, chiều dài kiếm, đường viền mũ, vết nứt, trạng thái thời gian, số ấn và khoảng phụ đề. Sửa riêng cảnh sai bằng cùng khóa. Tạo contact sheet có ID bên ngoài ảnh trong .agent-work/previews/ash-story/ để người duyệt so nhanh. Nếu dùng ảnh có nguồn ngoài repo, kiểm quyền trước khi đưa vào Git. Không lấy tác phẩm của game khác làm mẫu.
