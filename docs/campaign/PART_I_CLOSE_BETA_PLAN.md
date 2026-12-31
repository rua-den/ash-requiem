# Part I — Plan tới close beta

**Ngày:** 2027-01-01. **Trạng thái:** ĐÃ DUYỆT 2027-01-01, đang làm.
**Đích:** close beta Part I chơi ổn. **Ưu tiên (chủ dự án):** combat và chiều sâu trước.

## Luật làm việc (chủ dự án, 2027-01-01)

- Chỉ commit vào `main`, không push.
- Thay đổi nhỏ: `validate_project.py` + smoke đúng phần. Full chỉ cho feature lớn hoặc khi đụng `player.gd`, `action_runner.gd`, input, `project.godot`, định dạng save.
- OC giao subagent (tối đa 4 Sonnet) rồi tự integrate, tối đa 2 job Godot.
- Usage 5h ≥ 98%: dừng, đợi reset, tự làm tiếp. Usage 7d ≥ 98%: dừng hết.

## Kagari playable (quyết định mới, phải khoá trước close beta)

- **Luật cuối:** Kagari playable sau khi hoàn thành game, kể cả Training và Combat Lab.
- **Bản dev hiện tại:** mở sẵn để test.
- **KHOÁ KHI RELEASE CLOSE BETA:** build beta không có cờ `dev_roster`. Chặn bằng test trên preset beta.
- Hiện trạng: `character_registry.gd:52-64` mở cô khi `OS.is_debug_build()` hoặc `dev_roster`. Zip do `build_windows.py` tạo là release với `custom_features=""`, nên đang bị khoá. Preset "Windows Debug" đang mở cô. Chưa có gate theo hoàn thành game.
- Việc: gate = `dev_roster` hoặc `CampaignBook.new_game_plus_available()`; thêm `dev_roster` vào preset dev; thêm preset close beta không có cờ; sửa `character_smoke.gd`.

## Bước 0 — Chuẩn bị

- [ ] `.agent-work/usage_guard.py`: 5h 97% → 98%; bỏ đoạn bắt push; khi chạm 5h thì đặt CronCreate một lần sau giờ reset 3 phút để làm tiếp; chạm 7d thì không đặt lịch và xoá lịch đang chờ. Lịch chỉ sống khi phiên CLI còn mở và máy không ngủ.
- [ ] Ghi luật smoke mới vào `AGENTS.md` và `ash-dev`.

## Đợt 1 — Cảm giác combat (chủ yếu là data)

| # | Việc | File | Smoke |
|---|---|---|---|
| 1A | Đòn kết combo có feedback riêng: presenter đang tìm `"finisher"` trong khi style là `*_finish_hit` | `enemy_body_presenter.gd:151`, `rumble_presenter.gd:77` | đúng phần |
| 1B | Đòn light đẩy được địch (0.6 → khoảng 2 m/s); hitstop finisher 3 → 5–6 tick, heavy 6 → 8; shake mạnh hơn một chút | `.tres` vũ khí, camera | đúng phần |
| 1C | Heavy hết cụt: heavy → launcher/light 1, dash → light 2, finisher → light 1 (cần chốt Q1) | `.tres`, generator của gauntlets/twin/whip | weapons |
| 1D | Đòn bị lấn át (`katana_heavy_focus`, whip `heavy_spin`); `heavy_neutral` startup 19 → khoảng 14 | `.tres` | weapons |
| 1E | Giữ input đã buffer tới cửa sổ hợp lệ kế tiếp | `action_runner.gd` | **full** |

Sau đợt 1: bot chơi, ảnh ở camera thật, `ash-review`, build zip để chủ dự án playtest. **Cổng dừng.**

Song song được (không đụng file nhau): Kagari gate; sửa `README-PLAY.txt` in sai toàn bộ phím (`build_windows.py:61`).

## Đợt 2 — Chiều sâu combat (cần chốt trước)

- 2A. Lý do để đánh hung và đổi đòn: style/soul nạp thanh Demon Energy, tiêu bằng một Ultimate (R02-06). `player.gd`, có thể input và save: **full**.
- 2B. Địch ép người chơi hơn: token tấn công thứ hai, lệch nhịp (data). Nới dodge charge (`player.gd:34-36`: **full**).
- 2C. Cặp quái phối hợp (R05-03) trong Lab; ma trận kháng/nhược (R05-04, chưa có trong code); mini-boss.
- 2D. Active Skill theo vũ khí, nâng cấp vũ khí (R03). Đề xuất: không nằm trong close beta.

## Đợt 3 — Chiều sâu nội dung

- Tổng quát `held_post.gd` thành trận phụ tuỳ chọn: VII assassin + caster; V caster + lancer; VI burster + chainbearer trên đường vòng đông; IV shield + burster ở khoang bên. Không đổi save.
- Finale: thêm nhịp kể chuyện trước, chưa thêm trận.
- Sửa farm ở trạm gác VIII: giết một con rồi ra vào lại là cả cặp sống lại.
- Giới hạn: nội dung tuỳ chọn không kéo dài đường chính. Muốn gần 3–5 giờ phải có phòng bắt buộc, kéo theo đổi save và full smoke (Q5).

## Đợt 4 — Chuẩn bị close beta

**Chặn beta**
- [ ] `README-PLAY.txt` in đúng phím; chỉ chỗ lấy log và cách gửi phản hồi. Log có thể chứa tên tài khoản Windows trong đường dẫn: phải báo tester, chủ dự án chịu trách nhiệm dữ liệu này.
- [ ] Khoá Kagari (mục trên).
- [ ] Bản ứng viên mới (0.9.0, **full**), kiểm trên Windows, tay cầm thật, GPU thật (cần người).

**Nên sửa**
- [ ] Save Veyr hỏng là kẹt campaign, chương khác có nút bỏ save sang bên.
- [ ] Chốt định dạng save trước khi phát cho tester.
- [ ] Story: màn chọn vũ khí (hiện chỉ Vesper + ấn mới nhất, sau ấn III mất Moon); thử boss bằng vũ khí khác.
- [ ] README, version, nhãn "DEVELOPMENT BUILD"/"combat lab"; xoay vòng log; mời vào tutorial khi mở Campaign.
- [ ] Logger ghi thêm Difficulty (`PILOT_PLAYTEST.md` đang yêu cầu).

**Để sau:** Mastery có UI/tác dụng, Kagari đồng hành toàn game, Difficulty cho tốc độ/telegraph/recovery, rematch ở Hub, Corruption (R06), dọn `PROJECT_STATUS.json`/`STATUS.md`.

## Tiến độ (cập nhật trong lúc làm)

Đã gộp vào `main` (tới `bcf062af`): hook usage và luật smoke; đợt 1 (finisher, heavy nối đòn, buffer, lực đẩy, đòn yếu); đợt 2 (token tấn công thứ hai, cặp quái, kháng/nhược, mini-boss IV, Demon Energy + Ultimate, dodge); đợt 3 (trận phụ IV–VII, bug trạm gác, save Veyr, style, logger); Kagari; chọn vũ khí story; trang Feedback & Logs, nhãn beta, mời tutorial, README, `docs/SAVE_FORMATS.md`; bug roi Mars và hai trận boss kẹt.

Còn lại, theo thứ tự:
- [ ] Lane sửa cuối: dáng katana lúc hitstop, J sớm trong orbit, gauntlets lao hai lần, Ultimate trên từng boss, bảng phím.
- [ ] Review `ash-review` trên `6a1d8a48..bcf062af`.
- [ ] **Full smoke** trên `main` cuối.
- [ ] Version 0.9.0, build zip dev và thử `--beta`.
- [ ] Dọn worktree đã gộp.

## Quyết định đã chốt (2027-01-01)

- Q1 duyệt đồ thị cancel. Q2 True Issen giữ dodge, sửa contract. Q5 chấp nhận thời lượng hiện tại, ưu tiên chất lượng. Q6 Kagari mở bằng cờ dev không ghi Cinders/record.
- Q3: chơi xong map VIII thì hiện thông báo mở Kagari (Lab, Training dùng được ngay); chơi lại campaign bằng Kagari giống hệt Kane. Thay mặc định Q4. Chơi lại đi qua New Game+ (cần xong Finale) để không đè save đang dở.
- Q7: làm đợt 2 ngay, không chờ playtest đợt 1. **Bỏ cổng dừng.**
- Sửa hết bug audit tìm ra.

## Câu hỏi (lưu lại)

| # | Câu hỏi | Mặc định nếu trả lời "ok" |
|---|---|---|
| Q1 | Duyệt đồ thị cancel ở 1C? | Duyệt |
| Q2 | True Issen: contract ghi attack, code dùng dodge. Giữ bên nào? | Giữ dodge, sửa contract |
| Q3 | Close beta: Kagari mở sau khi phá đảo, hay ẩn hẳn? | Mở sau khi phá đảo |
| Q4 | Kagari chỉ ở Lab/Training/3-Wave/Endless, hay cả story/NG+ (solo, swap, tag)? | Chỉ ngoài story |
| Q5 | Close beta chấp nhận thời lượng hiện tại (ước 20–40 phút, chưa đo người thật) hay phải tiến tới 3–5 giờ? | Chấp nhận, ưu tiên chất lượng |
| Q6 | Kagari mở bằng cờ dev có ghi Cinders/record không? | Không ghi |
| Q7 | Đợt 2: Demon Energy như 2A? Có nới dodge? | Chốt sau playtest đợt 1 |

Các số tạm trong handoff giữ nguyên tới khi chủ dự án đổi: boss nào cho vũ khí nào, mốc Mastery, số Difficulty, record/Cinders không tách theo Difficulty, công thức Style chương.

## Bằng chứng và giới hạn

- Audit 2027-01-01 trên `main` `6a1d8a48`: chủ yếu đọc code. Chỉ đo được lunge/dash (`dodge_distance_smoke` 182/182) và chạy `validate_project.py`.
- Số liệu input lấy từ `docs/playtests/*.jsonl` (16–29/12, bản Editor, nhiều log trước lần tuning hiện tại): heavy bị rớt 73/289 (25%), attack khoảng 3,5%; 187 lần dodge bị từ chối vì hết charge so với 188 lượt bị tấn công; 79/136 đòn trúng người chơi xảy ra lúc đang đánh.
- Chưa ai xem: animation trúng đòn, mix SFX, boss fight, độ đọc được của telegraph.
