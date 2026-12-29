# ASH REQUIEM • Dot tiếp quản R03 • 29/12/2026

Chủ dự án đã giao Dot triển khai cả ba vùng theo concept R02. Đổi đường đi, cao độ và hình dạng mặt đất thực sự. Giữ nguyên camera. Tối ưu Morthis, đo trước và sau, gửi ảnh thực tế để chủ dự án chấm. Codex dừng ở bàn giao. R03 chưa được code. Không tự push.

## 1. Tiếp quản trực tiếp trên main

Repo rua-den/ash-requiem. Mốc đo đối chứng trên GitHub là `2e91e88`. Cây Git trùng khớp bản R02 local e90fdb6. Mã 73cd40f trong gallery là bản local trước chỉnh màu tời. Toàn bộ tư liệu nằm trong [r02](r02/). Đọc AGENTS.md, game/README.md, .agents/skills/ash-dev/SKILL.md, docs/NEXT_SESSION.md và [SPRINT_25_28.md](SPRINT_25_28.md). Không chuyển về nhánh Part I cũ.

Kiểm tra tình trạng repo, worktree và người đang giữ việc. Từ bản clone có lịch sử đầy đủ, chạy tại thư mục gốc.

```bash
git status -sb
git worktree list
git fetch origin main
git merge-base --is-ancestor 2e91e88 origin/main
git diff --stat 2e91e88 origin/main -- game tests
```

Khi cây làm việc sạch và main có thể cập nhật thẳng, chạy `git switch main` rồi `git merge --ff-only origin/main`. Nếu phân kỳ hoặc có việc dở, giữ nguyên thay đổi, kiểm tra lịch sử và tích hợp trên worktree riêng. Không reset hay force. Tạo đối chứng bằng `git worktree add --detach ../ash-r02-baseline 2e91e88`. Lấy các công cụ đo từ main hiện tại cho cả hai cây. Nếu game hoặc tests trên main có thay đổi sau R02, đo thêm bản main trước R03 để tách ảnh hưởng.

## 2. Hình tham chiếu và phạm vi

Dùng 15 góc [concept R02](r02/concept/) làm chuẩn. [R01](r02/archive-r01/) chỉ để tham khảo lịch sử. Mở [gallery](r02/AshRequiem-R02.html) bằng trình duyệt từ bản clone để chuyển ảnh trước/sau hoặc xem [PNG gameplay](r02/gameplay/) trực tiếp trên GitHub.

| Vùng | Concept | Gameplay R02 |
| --- | --- | --- |
| Veyr | [01–04](r02/concept/Veyr-R02-01-04.png) · [05](r02/concept/Veyr-R02-05.png) | [V1](r02/gameplay/V1.png) · [V2](r02/gameplay/V2.png) · [V3](r02/gameplay/V3.png) · [V4](r02/gameplay/V4.png) · [V5](r02/gameplay/V5.png) |
| Garden | [01–04](r02/concept/Garden-R02-01-04.png) · [05](r02/concept/Garden-R02-05.png) | [G1](r02/gameplay/G1.png) · [G2](r02/gameplay/G2.png) · [G3](r02/gameplay/G3.png) · [G4](r02/gameplay/G4.png) · [G5](r02/gameplay/G5.png) |
| Morthis | [01–04](r02/concept/Morthis-R02-01-04.png) · [05](r02/concept/Morthis-R02-05.png) | [M1](r02/gameplay/M1.png) · [M2](r02/gameplay/M2.png) · [M3](r02/gameplay/M3.png) · [M4](r02/gameplay/M4.png) · [M5](r02/gameplay/M5.png) |

R02 mới đổi vật liệu, kiến trúc và trang trí quanh biên, vẫn giữ sàn và collider cũ. R03 phải nhìn thấy tuyến cong, chênh cao và khoảng trống ngay cả khi tắt trang trí. Các phương án dưới đây là gợi ý thi công theo ảnh, có thể điều chỉnh theo tầm đánh.

| Vùng | Thay đổi hình học chơi được | Kiểm tra riêng |
| --- | --- | --- |
| Veyr | Cho bãi tro men theo vách sạt, cầu gãy đổi hướng trên thác. Nhánh A ôm mép kênh khoét lõm, B leo qua đập bằng dốc gấp khúc. Lò đúc mở thành sân lệch trục, viền đá nóng chảy. | Giữ A/B, đường tắt, cửa, tời và không gian né Varkhan. Đọc terrain/README.md, kiểm tra nguồn module trước khi sửa dữ liệu sinh tự động. |
| Garden | Rễ lớn tạo cầu cong có phần phình và thắt. U đi cao trên tán, D men theo các bậc nước thấp, nhập lại ở hồ sen 08c. Sân 09 có mép cánh hoa và bậc nông. | Test cả U/D, tời, chân bể khớp vật cản, độ tương phản tời, cánh hoa không che cảnh báo đòn. |
| Morthis | Phố võng theo vách vực, vòng qua đầu và tay tượng vỡ, giếng nằm ở hốc thấp. Đường dốc men tháp đổ dẫn tới sân chuông nhô trên vực, xích và kiến trúc lớn ở rìa. | Giữ nhánh giếng, seal, khả năng đọc đòn và khoảng né. Đo riêng cảnh 10d/e/f/z, sân chuông M4 và phố M5. |

Bắt đầu ở game/campaign/{veyr,garden,morthis}/terrain/layout.gd, rà route, art, encounter và tests liên quan. Đồng bộ mesh mặt đi, collision, rail, giới hạn AI, điểm kích hoạt, vị trí sinh, checkpoint, hồi sinh và bot theo cùng dữ liệu. Giữ ID và tiến trình save. Chuyển tiếp dốc trơn, không khe kẹt khi dash, không lọt mép hoặc đánh xuyên tầng. Không thêm cơ chế nhảy bắt buộc. Bảo toàn các bài kiểm tra hành vi, cập nhật tọa độ fixture có giải thích khi hình học chủ ý thay đổi.

Khóa camera gameplay hiện tại, yaw 45°, pitch 52°, zoom mặc định 16,5 và dải 5–24. Không chỉnh góc, tracking, FOV hay thu nhỏ nhân vật để lấy thêm cảnh. Kiểm tra khi lên xuống dốc, ở góc cua, lúc boss ra đòn và khi vật lớn ở tiền cảnh.

## 3. Phân công Dot

OC hiện tại là OC duy nhất. Theo cột Dot trong AGENTS.md, gpt-6.2-astra, OC và Advisor ultra, Designer max, Developer high, QA độc lập ultra. Kiểm tra cấu hình thực tế theo repo. Advisor chỉ đọc, duyệt rủi ro trước khi chia. Designer chốt sơ đồ tuyến và cao độ, vị trí 5 ảnh mỗi vùng. Chia ba worktree theo vùng cho Developer, mỗi người giữ terrain, art, route và test riêng. Morthis đo bản cũ trước, tách commit tối ưu và commit địa hình. OC giữ harness chung, tích hợp và giải quyết xung đột. Tối đa 4 agent con, 2 tác vụ Godot nặng, khi đo chỉ chạy 1. QA mới đọc đúng SHA cuối theo ash-review.

## 4. Đo và xử lý Morthis

Các số dưới đây so **a70d61b → R02** trên Linux Godot 4.8 Compatibility llvmpipe CPU. Đây là dữ liệu lịch sử, không thay cho phép đo R02 → R03. Đơn vị ms/khung trung vị, cột hai vẫn ghi cũ → mới dù chạy đảo thứ tự.

| Cảnh | Lượt 1 | Lượt 2 | Draw calls lượt 1 |
| --- | ---: | ---: | ---: |
| M1 | 1080 → 1130 | 586 → 669 | 716 → 717 |
| M3 | 934 → 1063 | 624 → 627 | 713 → 717 |
| M4 | 991 → 1194 | 567 → 706 | 712 → 714 |
| M5 | 988 → 1079 | 553 → 824 | 716 → 715 |

M4 tăng 20,4% và 24,7%. M5 dao động lớn. Chưa xác định nguyên nhân. Draw calls gần như ngang nhau. Xem [số đo gốc](r02/raw/) trong comp-{old,new} và repeat-{old,new}. Lượt đầu dùng 73cd40f, lượt đảo có sửa màu tời Garden trước khi lấy mẫu Garden. Không suy ra FPS RTX A1000 từ llvmpipe.

1. A là R02. B là R02 sau tối ưu Morthis. C là R03 tích hợp. Giữ SHA, phiên bản Godot, máy, renderer, seed, camera, mức chất lượng và cấu hình giống nhau. Chạy A/B/B/A rồi A/C/C/A. Ghi riêng tác động tối ưu và chi phí địa hình. Làm nóng shader, tắt VSync, giới hạn FPS và Auto khi so. Kiểm tra lại Auto riêng.
2. Tái hiện 720p High, MSAA 4×, scale 100%, seed 27, tối thiểu 10 khung làm nóng và 30 khung đo tĩnh. Chạy thêm 1080p khi có thể. Dùng V2 V5 G2 G5 M1 M3 M4 M5. Nếu tuyến đổi, ghép theo cùng tình huống, kiểm tra cả hai ảnh và ghi tọa độ tương ứng. M1–M5 là nhãn ảnh, không phải mã encounter.
3. Đo combat thật bằng bot seed 1 qua giếng, cùng hành động và nhóm 10d/e/f/z. Kiểm tra đúng kích thước viewport. Báo số mẫu, FPS trung bình theo tổng thời gian, 1% low khi đủ mẫu, p50/p95/p99 ms, draw calls, CPU/GPU nếu có và chênh lệch phần trăm. Tách cold start, cảnh tĩnh và combat. Ghi rõ nếu không có GPU thật.
4. Thử tắt từng nhóm riêng để tìm nguyên nhân trước khi tối ưu. Kiểm tra morthis_floor.gdshader, masonry, bóng, hình học tượng/chuông/xích, overdraw và culling. Giữ bản tách opaque/fade S26. Chỉ giữ thay đổi có số đo hỗ trợ. So ảnh trước sau để bảo toàn nhận diện, cảnh báo đòn và độ rõ nhân vật. Nếu M4/M5 còn chậm hoặc kết quả nhiễu, ghi rõ chưa đạt, không tuyên bố đã fix.

Xem [công cụ đo R02](r02/probes/) tại docs/campaign/endgame-r01/r02/probes/ trên main. Sao chép fast.gd, stats.gd và live.gd vào .agent-work của từng worktree. Dùng màn hình đồ họa Linux đang hoạt động. fast.gd cần thư mục user riêng có file .ash-gallery-test, HOME, XDG_DATA_HOME và ASH_GALLERY_PROFILE cùng trỏ vào đó. Ví dụ tại root repo sau khi import Godot, dùng thư mục mới cho mỗi lần chạy.

```bash
out=$(mktemp -d)
mkdir "$out/user"
touch "$out/user/.ash-gallery-test"
HOME="$out/user" XDG_DATA_HOME="$out/user" ASH_GALLERY_PROFILE="$out/user" VIEWS=V2,V5,G2,G5,M1,M3,M4,M5 godot --disable-render-loop --audio-driver Dummy --rendering-method gl_compatibility --disable-vsync --script res://.agent-work/fast.gd -- "$out" --profile
```

Không dùng --fixed-fps khi đo. Harness live.gd là thử nghiệm 960×540, cần kiểm tra kích thước và đường chạy trước khi dùng. Không trộn số này vào bảng 720p. Không commit script thử nghiệm phụ thuộc máy.

## 5. Bằng chứng bàn giao

- R02 trên Linux đạt 252/253 lần chạy toàn bộ. Sau sửa tời tại bản local e90fdb6, 10/10 bài liên quan đạt. Menu 9/9, Veyr A/B đi tuyến bằng fixture, Garden U/D và Morthis thắng bằng bot. Không gọi đó là người chơi thật.
- Với R03 chạy smoke riêng mỗi vùng, tests/tools/veyr_walk.gd A/B, tests/tools/garden_bot/run_garden_bot.py --branches U D --seeds 1 --jobs 1 và tests/tools/morthis_bot/run_morthis_bot.py --seeds 1 --jobs 1. Bổ sung seed nếu kết quả dao động. Kiểm tra save/retry, shortcut, kẹt AI và camera. Kiểm tra menu resize, focus, chuột, bàn phím và pad giả lập.
- Chạy python scripts/validate_project.py, python scripts/run_smokes.py --jobs 2 và python scripts/build_windows.py. Máy Codex thiếu template Windows 4.8. Thử lại trên Dot, ghi đúng nền tảng thực sự chạy.
- Gửi gallery ảnh thật R02/R03, 5 vị trí mỗi vùng ở zoom mặc định, thêm ảnh cận/xa và clip đi qua chênh cao nếu có. Kèm bảng A/B/C, log gốc, lỗi còn lại, SHA, kết luận QA và handoff ngắn trong docs/NEXT_SESSION.md. Chờ chủ dự án chấm hình.
