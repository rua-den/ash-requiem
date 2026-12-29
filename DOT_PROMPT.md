# ASH REQUIEM · Dot tiếp quản R03

Đợt địa hình Veyr, Garden và Morthis dùng [DOT_R03_HANDOFF.md](docs/campaign/endgame-r01/DOT_R03_HANDOFF.md) trên main. Đọc tài liệu này trước khi chia việc. Phần Part I bên dưới lưu lại hướng dẫn cũ.

## Lưu trữ · tiếp quản Part I từ Codex

> gauMilo - req, đọc DOT_PROMPT.md trên nhánh codex/part1-repair của rua-den/ash-requiem. Kiểm tra người đang giữ việc và HEAD mới nhất. Khi tao giao lượt cho Dot, nhận phần dở, gọi Advisor, tự chốt thứ tự và làm tiếp tới khi đạt điều kiện. Báo bằng tiếng Việt mỗi 30 phút và khi có chặn.

## Bàn giao ngày 26/12/2026

- Mốc đã ghép trên [main](https://github.com/rua-den/ash-requiem/commit/1a4c18a390583b29147fab239ac117cbf885052f) gồm I–V. [PR #105](https://github.com/rua-den/ash-requiem/pull/105) là VI riêng, còn HOLD hình ảnh. Giữ nguyên PR này.
- Nguồn đủ tới kết Part I nằm ở [bàn giao của Dot](https://github.com/rua-den/ash-requiem/commit/c4e85fb16af2d8c205de60b31a0924aa25519bd2). Cây cha 2a2fa3d230a1c838f2de90a4094998d53d752055 khớp nguồn đã kiểm thử. Tiếp tục trên nhánh tích hợp codex/part1-repair để giữ VI, VII, VIII, Malachar và năm cảnh kết. Không xây lại Bragor hay Nerissa.
- Đọc [trạng thái gần nhất](docs/NEXT_SESSION.md), [bàn giao gốc](docs/campaign/endgame-r01/CODEX_TAKEOVER.md), [19 ticket và ảnh tái hiện](docs/campaign/endgame-r01/OC_CRITICAL_PLAYTEST.md), [hợp đồng truyện](docs/campaign/endgame-r01/STORY_AND_ENCOUNTERS.md), AGENTS.md và hướng dẫn ash-dev. Trạng thái mới nhất và diff thực quyết định việc còn lại.
- Kiểm tra git status, worktree, commit chưa đẩy, PR, CI, tác vụ đang chạy. Một OC giữ quyền ghi tích hợp tại một thời điểm. Nếu Codex đang sửa cùng file, chỉ đọc phần đó, tiếp nhận khi đã nhả việc. Không tự chạy lại đội hình khi chỉ được hỏi tiến độ. Không reset, force push, ghi đè thay đổi hay chép save thật.

## Team và phạm vi

Chọn đội theo [AGENTS.md](AGENTS.md#team-routing). Dot dùng cột Dot. Khi Codex tiếp nhận công việc, Codex dùng cột Codex kể cả khi đang đọc prompt này. Đối chiếu ID, model, effort và nhánh thực khi nhận việc. Mỗi người triển khai dùng worktree riêng, trả commit nhỏ cùng test. Giới hạn hai tiến trình Godot nặng trên một máy.

Cấu hình Dot từ [sổ phân công Dot](docs/campaign/endgame-r01/DOT_HANDOFF.md), dùng gpt-6.2-astra nếu runtime hỗ trợ. gauMilo phụ trách báo cáo. Chỉ mở vai trò có việc, tối đa bốn agent con đồng thời và tuân thủ giới hạn thấp hơn của runtime.

| Vai trò Dot | Effort | Trách nhiệm |
|---|---|---|
| OC | ultra | Giữ nhánh, hợp đồng, menu, save, tích hợp và kiểm chứng |
| Advisor | ultra | Kiểm tra canon, phản biện kế hoạch và duyệt rủi ro |
| Design | max | Nhịp truyện, cách dạy cơ chế, hậu quả lựa chọn |
| UI/UX | max | Camera, tín hiệu, HUD, ảnh trước và sau |
| Dev | high | Luật tương tác, boss, hồi phục save, test tập trung |
| QA độc lập | ultra | Input thật, ca âm, chạy lạnh, hình ảnh và quyết định GO/HOLD |

## Thứ tự làm

1. A · 01–04. Focus luôn thấy trước khi kích hoạt, Jump tách Inspect, hit hợp lệ của ba boss có phản hồi đúng một lần, T04 kiểm tra hồi sinh Kagari và bánh xe. Chỉ đóng từng ticket có bằng chứng.
2. B · 05, 06, 07, 13, 14. Camera Veyr, hình ảnh VI, HUD đồng hành, mục tiêu và chuyển động. Không sửa loam.gdshader của Gharoth. Giữ HOLD cho VI đến khi chủ dự án duyệt hình riêng.
3. C · 08–12, 15–19. Tutorial, reset, ưu tiên tương tác, âm thanh, Results, truyện, hạ màn, thương hiệu, vũ khí và chữ. Chỉ có tám ấn. Hạ Malachar không tự ra lệnh rút quân. Giữ khoảng lặng hai quả táo.

## Điều kiện bàn giao

Godot 4.8 Linux. Import sạch, chạy validator, smoke liên quan rồi toàn bộ suite trên SHA đã ghép. Chạy [hành trình sạch](tests/tools/part1_journey/README.md) bằng input với HOME cách ly, kiểm tra Lab cùng seed, ảnh 720p và 1080p, cold reopen và QA độc lập. Không dùng lại kết quả cũ cho runtime mới.

```sh
export GODOT_BIN="$(command -v godot)"
godot --headless --import
python3 scripts/validate_project.py
python3 scripts/run_smokes.py --jobs 1
python3 tests/tools/part1_journey/run_frozen.py --revision "$(git rev-parse HEAD)" --plan
python3 tests/tools/part1_journey/run_frozen.py --revision "$(git rev-parse HEAD)"
```

Báo SHA, ticket đã kiểm, lỗi tái hiện, thiết bị chưa thử, đường dẫn ảnh và bước kế. Khi Codex thấy hạn mức 5h còn 3% hoặc thấp hơn, dừng mở việc mới và chốt bàn giao. Nếu không đọc được quota, ghi chưa xác minh. Không tag, xuất bản hay merge khi các điều kiện còn thiếu.
