# Part I — Plan tới close beta

**Ngày:** 2027-01-01. **Trạng thái:** ĐÃ DUYỆT 2027-01-01, đang làm.
**Đích:** close beta Part I chơi ổn. **Ưu tiên (chủ dự án):** combat và chiều sâu trước.

## Luật làm việc (chủ dự án, 2027-01-01)

- Chỉ commit vào `main`, không push.
- Thay đổi nhỏ: `validate_project.py` + smoke đúng phần. Full chỉ cho feature lớn hoặc khi đụng `player.gd`, `action_runner.gd`, input, `project.godot`, định dạng save.
- OC giao subagent (tối đa 4 Sonnet) rồi tự integrate, tối đa 2 job Godot.
- Usage 5h ≥ 98%: dừng, đợi reset, tự làm tiếp. Usage 7d ≥ 98%: dừng hết.

## Kagari playable (đề xuất ban đầu, đã được Q3/Q4 bên dưới thay thế)

- **Đề xuất lúc đầu (không còn áp dụng):** Kagari playable sau khi hoàn thành game, kể cả Training và Combat Lab.
- **Bản dev hiện tại:** mở sẵn để test.
- **KHOÁ KHI RELEASE CLOSE BETA:** build beta không có cờ `dev_roster`. Chặn bằng test trên preset beta.
- Hiện trạng **lúc đề xuất (lịch sử, đã được Q3/Q4 và triển khai sau đó thay thế)**: `character_registry.gd:52-64` mở cô khi `OS.is_debug_build()` hoặc `dev_roster`. Zip do `build_windows.py` tạo là release với `custom_features=""`, nên đang bị khoá. Preset "Windows Debug" đang mở cô. Chưa có gate theo hoàn thành game.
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
- [x] Logger hiện ghi `difficulty` ở `session_start`. **Feedback & Logs** đã có; tester tự chọn chia sẻ, game không tải log lên.

**Thay cho danh sách “Để sau” lúc duyệt:** Armory đã hiển thị Mastery và nâng cấp; Kagari có cung, interrupt và Bond sau Morthis; Difficulty đã chỉnh cả tốc độ di chuyển, wind-up và recovery; Corruption và rematch từ menu đã có. Chưa có Hub, không mở rộng vai trò Kagari sang mọi chương. Các số vẫn tạm; việc dọn `PROJECT_STATUS.json`/`STATUS.md` không thuộc RC.

## Tiến độ — 2027-01-01, xong đợt này

Phần "Đợt 1–4" và bảng "Câu hỏi" bên dưới là plan lúc duyệt; trạng thái thật ở mục này.

**Đã vào `main`:** hook usage và luật smoke; finisher, heavy nối đòn, buffer, lực đẩy, đòn yếu; hai lượt tấn công, cặp quái, kháng/nhược, mini-boss IV, Demon Energy + Ultimate, hoàn dodge; trận phụ IV–VII; chọn vũ khí story; Kagari + preset "Windows Beta" (`build_windows.py --beta`); Feedback & Logs, nhãn beta, mời tutorial, `docs/SAVE_FORMATS.md`; bug trạm gác, save Veyr, style, logger, roi Mars, boss kẹt, README-PLAY; version 0.9.0.

**Kiểm thử:** full smoke trên `ff3448cb` đạt 286/289. Ba cái đỏ chỉ cần sửa test (`183672cf`), chạy lại đúng ba cái đó đạt 3/3. Không chạy lại full. `ash-review` một lượt trên `6a1d8a48..bcf062af` (một blocker, đã sửa); phần gộp sau đó chưa review riêng. Build dev và beta: exe khởi động headless không lỗi. Chưa ai chơi thật, chưa thử tay cầm thật, GPU thật.

**Gói build lịch sử (đã biết hỏng; không phát cho tester, xem [handoff](../HANDOFF_2027-01-01.md)):** `build/AshRequiem-0.9.0-win64.zip` (dev, Kagari mở sẵn), `build/AshRequiem-0.9.0-beta-win64.zip` (Kagari khoá).

**Chủ dự án cần xem khi playtest (số tạm):**
- Ultimate: phím V / D-pad trái, 80 sát thương, bất tử trong lúc ra đòn. Một phát qua hết 64 máu pha cánh của Malachar, và cắt cả hai feeder của Gharoth.
- Zoom camera trên tay cầm chuyển sang cần phải. Binding tự đặt vào V hoặc D-pad trái bị trả về mặc định.
- Malachar: chỉ spam heavy thì pha người kết thúc trước khi vỡ posture (cần thêm một perfect guard).
- Bot thắng 4 trận phụ gần như không mất máu: có thể quá dễ.
- Kháng/nhược ×0,75/×1,25; brace 3 hit/1,4 s; thưởng trận phụ chỉ là một dòng lore.
- Chơi bằng Kagari: lời thoại vẫn của Kane; từ chương III tắt Sigil Ward; chọn fighter ở New Game+ cũng đổi fighter của Lab.

**Còn mở:** kênh nhận phản hồi; company/copyright của exe để trống; đổi revision hoặc tên file save sau khi phát build sẽ mất tiến trình không báo trước (`docs/SAVE_FORMATS.md`); whip dash hụt quái ở 1,8 m; Kagari chưa được chơi liền mạch cả campaign (45/51 smoke chương đạt khi ép dùng cô, trên bản trước khi gộp các lane khác); Active Skill và nâng cấp vũ khí khi đó được để sau, nay đã triển khai (xem [plan chiều sâu](PART_I_DEPTH_WAVES_PLAN.md)).

## Đợt "làm hết" — tối 2027-01-01 (tạm dừng 21:57 vì usage 5h 98%)

**Đã vào `main` local (chưa push sau `1bb5ada3`):** sửa companion không compile `4549dc90`; vùng ngưng đọng địch `632550cd`; bỏ nút R và giữ phím người chơi `af517a65`; khe bàn tay đá VIII `4bdcaaeb`; thưởng Style Rank `75312fb2`; quái đi vòng VI + cột đèn VII `e494a9af`; số Cinders ở Finale `046b654b`; Difficulty timing `ba3f2377`; Corruption `c8fbfcbf`; rematch boss `0a972e0d`; Kagari `3a5782bb`; mini-boss V–VIII `82dd5e78`; sửa hình và hiệu ứng `8f01519f`. Mọi con số tính năng mới là TẠM. Không còn nhánh nào của đợt này chưa gộp.

**Kiểm thử:** full trên `1bb5ada3` đạt 255/299 (do lỗi compile). Full trên `8f01519f` đang chạy lúc dừng, log ở `.agent-work/logs/full-smoke-close-beta.log`, chưa đọc kết quả.

**Việc còn lại, theo thứ tự:**
- [ ] Đọc log full smoke, sửa cái đỏ.
- [ ] Sửa blocker review: Bond của Kagari áp vào rematch (`campaign/morthis/companion/companion.gd:119-123`, thêm `not BossRematch.active()`), kèm smoke.
- [ ] Review nốt (dở dang): route có ghi file hay đổi scene khi chết/thắng trong rematch không; có gì ghi Cinders/profile giữa trận rematch không; run trong bộ nhớ có sót lại cho Continue chương I–III không; `SkillRuntime.current_profile()` có thể ghi đè `chapter_rewards` không; còn tham chiếu tới `restart` hay `TRUE_LAMP` không.
- [ ] Cập nhật handoff, `game/README.md`, dòng Difficulty cũ ở hai plan; `validate_project.py`; `build_windows.py` và `--beta`.
- [ ] Chủ dự án quyết: hook `C:\GitHooks\commit-msg` xóa dòng `Co-Authored-By: Bifrost`.

**Còn mở cho người:** chơi thật, tay cầm, GPU khác (1080p scale 1.0 chỉ ~36 FPS trên RTX A1000); mini-boss có thể quá dễ; đòn giữ của Varkhan/Bragor chỉ là đòn chậm lại.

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

## RC 2027-01-01–02

Xem [báo cáo RC](../qa/PART_I_CLOSE_BETA_RC_REPORT.md): source và canonical suite đã qua gate kỹ thuật trên Linux, hai Windows ZIP 0.9.0 mới đã export và kiểm archive; chưa có Windows boot/render, tay cầm thật, GPU hoặc human acceptance. Không dùng ZIP 0.9.0 lịch sử bị hỏng.
