# Part I — Plan đợt 1 (chiều sâu combat) và đợt 2 (độ dài chương IV–VIII)

**Ngày:** 2027-01-01, viết trên `main` `8e201c2e`. **Lệnh:** chủ dự án bảo viết plan rồi làm luôn đợt 1 và 2, playtest sau rồi chỉnh. Khác "đợt 1/2" trong [plan close beta](PART_I_CLOSE_BETA_PLAN.md) (đã xong).
**Quy ước:** chỉ quyết định trong [Design Lock](../ASH_REQUIEM_DESIGN_LOCK.md) là đã chốt. Mọi thứ ghi **tạm** là tôi chọn mặc định, nằm trong Resource/data để đổi sau. Chưa chạy Godot, chưa đo thời gian: mọi con số thời lượng và cân bằng đều là ước.

## Trạng thái 2027-01-01 (chiều)

Đợt 1 và 2 đã vào `main`; kết quả, số đo và việc còn mở ở [handoff](../HANDOFF_2027-01-01.md). Các mục dưới là plan lúc viết. Hai điều plan nói chưa đúng: trần 120 XP mỗi run (§2.3) không chặn được farm bằng cách nạp lại màn (tạm chấp nhận); Jupiter skill B mở ở Ấn VIII nên trong story gần như chỉ dùng được ở Finale.

## 1. Hiện trạng đã kiểm trong code (đường dẫn dưới `game/`)

- Kane không có active: `characters/data/ronin.tres:14-16` (`ability_name = ""`). Kagari có Sigil Ward, cooldown 9 s (`characters/data/kagari.tres:14-16`), action `character_ability` = U / pad Y (`characters/character_kit.gd:27-47`, `:63`). Trong campaign companion giành nút này (`campaign/morthis/companion/companion.gd:92`).
- Ultimate: `player/player_ultimate.gd`, nối vào từng slot ở `player/player_weapons.gd:80-84`, vào combat ở `player/player.gd:878`, `:903`, `:916`.
- Boss ấn I, III, V, VII cho vũ khí; II, IV, VI, VIII để trống (`progression/arsenal/arsenal_rules.tres:8-13`).
- Mastery chỉ cộng XP (`progression/arsenal/mastery_observer.gd:40-52`), mốc 100/300/750 (`arsenal_rules.tres:15`), không có UI, không có trần XP.
- Cinders chỉ mua passive. Refund một node và respec đều hoàn 100% (`progression/skill_tree/skill_profile.gd:104-118`); nạp preset gọi `respec` (`:132`).
- Chương IV–VIII: bot đi qua mỗi chương 28–48 s (Design Lock §10.2). Mỗi chương đã có một trận phụ tuỳ chọn, không lưu, không trả Cinders (`campaign/optional/optional_post.gd`, `posts.gd`).

## 2. Đợt 1 — Chiều sâu combat

### 2.1 Active Skill theo vũ khí (R02-06, R03-06, R02-04)

Mỗi vũ khí 2 skill, cooldown thường, đổi vũ khí là đổi bộ; cooldown vẫn chạy khi vũ khí đang cất. Dùng được cho cả Kane và Kagari. Ultimate giữ nguyên thanh Demon Energy. Skill là `CombatAction` chạy trên `ActionRunner` của slot (như Ultimate), chỉ trên mặt đất, dùng clip có sẵn, đánh qua `HitReceiver` nên giáp/ward/khiên vẫn phản ứng như đòn thường.

| Vũ khí | Skill A (có cùng vũ khí) | CD | Skill B | CD | Mở B (tạm) |
| --- | --- | --- | --- | --- | --- |
| Vesper (precision/counter) | **Phản Kiếm**: thủ 0,5 s, trúng đòn chặn được từ phía trước thì bỏ sát thương và chém trả 45 dmg, 50 posture | 8 s | **Nhất Điểm**: đâm lao 3 m, cung hẹp 12°, 50 dmg | 10 s | Ấn II |
| Moon (phá giáp/stagger) | **Phá Giáp**: đấm chậm, 30 dmg, 70 posture, tính là `heavy` | 9 s | **Chấn Địa**: sóng 3 m, 25 dmg, choáng 0,9 s | 14 s | Ấn IV |
| Twin Blades | **Lướt Đôi**: lướt 3 m, hai nhát lửa + băng (kích shatter) | 8 s | **Vòng Tro Băng**: chém tròn 2,2 m, 35 dmg | 12 s | Mastery 1 |
| Mars | **Móc Kéo**: grapple tới 6 m, 30 posture | 7 s | **Lốc Xích**: quét 360° tầm 4 m, 30 dmg, đẩy lùi | 14 s | Ấn VI |
| Jupiter | **Tán Tiễn**: 5 tên xoè 12° | 9 s | **Xuyên Tiễn**: xuyên 4 địch, 55 dmg | 12 s | Ấn VIII |

- **Technique (R03-05, tạm):** Mastery 1 → A+, Mastery 2 → B+, Mastery 3 → cả hai skill −20% cooldown. Riêng Twin Blades: 1 → mở B, 2 → A+, 3 → B+. Bản "+" = +25% dmg và posture, thêm tầm hoặc thêm 1 tên (số nằm trong `.tres` của skill).
- **Boss thưởng technique (R03-01, tạm):** II → Nhất Điểm, IV → Chấn Địa, VI → Lốc Xích, VIII → Xuyên Tiễn. Suy ra từ ấn trong save chương như vũ khí, không thêm save.
- **Ngoài story** (Lab, Training, Endless): mở cả A và B; bản "+" vẫn theo Mastery.
- Data: `weapons/<id>/skills/skill_set.tres`, tìm theo thư mục của `WeaponDef` (không sửa các `.tres` do generator sinh; `weapon_containment_smoke` cấm nêu id vũ khí trong `.gd` ngoài `weapons/`).

### 2.2 Phím

| | Bàn phím | Tay cầm | Đã kiểm là trống |
| --- | --- | --- | --- |
| `skill_1` | `;` | cần phải gạt trái (`a2-`) | không action nào trong `[input]` của `project.godot` hay `input_settings.gd` dùng phím `;` hoặc trục 2; `P` chỉ là phím dự phòng cho Interact (`settings/input_settings.gd:45`) |
| `skill_2` | `P` | cần phải gạt phải (`a2+`) | như trên |

- Không dùng nút Y (`character_ability`, companion đang dùng). Ngưỡng gạt tạm 0,6 và chỉ nhận khi trục ngang lớn hơn trục dọc (trục dọc là zoom).
- `player/player_input.gd:228-232` hiện bỏ qua trục 2, phải thêm. Nút trên trục không rebind được trong Controls.
- Phương án khác nếu gạt cần thấy khó: giữ LT + X / A. Chốt sau khi thử tay cầm thật.

### 2.3 Weapon Upgrade, Mastery, respec (R03-04, R03-05, R03-08, R03-09)

- **Upgrade (tạm):** 2 cấp mỗi vũ khí: I = +10% dmg (120 Cinders), II = skill −15% cooldown (240). Không hoàn lại, respec không đụng. Không tăng income. Tổng nơi tiêu: cây passive 1290 + upgrade 1800 = 3090; một run bank tối đa 200.
- **Respec 70%:** áp cho cả respec toàn cây lẫn hoàn từng node (nếu không thì hoàn lẻ né được phí), làm tròn xuống theo từng node. Nạp preset chỉ tính phí 70% trên node bị gỡ; node giữ lại và đổi fork miễn phí. Mastery và boss unlock giữ nguyên.
- **Chống farm:** XP chỉ tính khi máu địch giảm thật (`health_before`/`health_after`, `combat/hit_receiver.gd:77-78`), trần 120 XP mỗi vũ khí mỗi run. Trạm gác VIII đã không hồi quái khi ra vào, nhưng nạp lại map thì đánh lại được: trần này chặn. Mốc tạm **60/180/450** (100/300/750 quá xa so với lượng địch hiện có, chưa đo).
- **UI:** trong Armory: hạng và thanh XP, 2 skill (khoá thì ghi mở bằng gì), nút mua upgrade. HUD: 2 ô cooldown. Results: báo khi lên hạng.
- **Save:** `skills.cfg` thêm khoá `weapon_levels`, đọc có mặc định `{}`, **không** tăng `SkillProfile.VERSION` (tăng là mất tiến trình, `docs/SAVE_FORMATS.md:61`). `weapon_mastery.cfg` giữ nguyên format.

## 3. Đợt 2 — Đoạn đường bắt buộc cho chương IV–VIII

### 3.1 Cách làm

Thêm **đoạn mở đầu 3 bước (~60 m) phía trước điểm vào hiện tại** (z từ +5 đến +65). Toạ độ, trigger, boss, ấn phía sau giữ nguyên; tường lưng ở z≈5 được thay bằng cổng. Không bắt quay ngược. Nói thật: cả 5 chương cùng kiểu "đoạn mở đầu" vì đây là cách ít rủi ro nhất; nhịp bên trong mỗi chương khác nhau. Chen phòng vào giữa chương để sau playtest.

| Chương | Bước 1 | Bước 2 | Bước 3 | Học/kiểm | Trận phụ sẵn có (giữ nguyên, vẫn tuỳ chọn) |
| --- | --- | --- | --- | --- | --- |
| IV Sân đúc thỏi | vượt 2 rãnh búa (`veyr/logic/hammer_hazard.gd`) | khiên Veyr + 2 grunt + burster | gạt 2 cần xả, mỗi cần gọi 1 đợt grunt/caster | đọc búa, phá thủ trước khi gặp búa của thợ | Sân thử giáp (mini-boss + burster), trước boss |
| V Bến thuyền đắm | cầu tàu hẹp: lancer + 2 grunt | 2 tời neo, mỗi tời 1 đợt caster + grunt | elite + 2 grunt giữ cửa đê | chọn vị trí, ưu tiên mục tiêu | Thềm bờ (lancer + caster), khi không bận archer/boss |
| VI Đường tiếp lương | cắt 2 rễ khoá cổng (`root_socket.gd`) giữa chainbearer + grunt | xe lương bỏ lại: 2 ration guard + burster | elite + assassin quanh thân cây đổ | cắt rễ khi bị ép, trước khi có xe chạy | Đường vòng (chain + burster), giữa hai xe |
| VII Phố đèn tắt | 3 cột đèn, chỉ 1 có dấu gót thật; đọc sai gọi 2 grunt | ngõ cột: lancer + caster | thắp 3 đèn giữa 2 đợt burster + grunt | đọc dấu gót trước trận thật | Hốc canh (assassin + caster), sau gallery |
| VIII Dốc cổ | băng bãi bàn tay đá (`azrakar/boss/pairs.gd`, Kind.PILLARS) | elite + caster giữ đường | 2 mảnh phù điêu, rồi khiên + chain + grunt | ôn posture/brace/né trước bài hàng-che | Trạm gác (chain + lancer), giữa bia và trận hàng |

- Không thêm thoại mới (câu chữ mới chưa được duyệt): chỉ dòng hướng dẫn HUD, tạm. Câu mở chương hiện có dời tới lúc qua cổng cuối đoạn.
- Không tăng HP, không ải chờ. Không đụng I–III, Finale, luật Morthis (ADR-0029), bài hàng–che của Azrakar, và không có Ấn IX.
- **Souls/Cinders:** địch đoạn mới vẫn rơi soul (hồi máu, Demon Energy) nhưng gắn cờ `no_cinder`, nên income Cinders không đổi.

### 3.2 Save: mỗi chương đang ghim gì

| Chương | Trạng thái được kiểm (`_valid`) | Checkpoint hiện có |
| --- | --- | --- |
| IV `bragor/logic/run.gd:33-52` | `rooms` 0–2, `credited` đúng 4 id (`sentry, smith, shield, winder`), `mark_seen`, `seal`, ending | `M6_ENTRY/PRESS/ANVIL` |
| V `nerissa/logic/run.gd:35-41` | `rooms` 0–2, cờ seal/ending | `M7_SHORE/TOWER/MIRROR` |
| VI `gharoth/logic/run.gd:39-47` | `rooms` 0–3, `guard_bits` 0–3, `road` | `M8_BRANCH/CART/GROVE/SHELL` (+`M8_STATION`) |
| VII `nocthar/logic/run.gd:36-42` | `rooms` 0–4, `balcony` | `M9_LAMP…CASE_OPEN` |
| VIII `azrakar/logic/run.gd:38-45` | `rooms` 0–4, `surrender_side`, `ladder` | `M10_PILLARS…COVER` |

File nào cũng ghim `schema = 1` và `revision` (`garden/logic/run_store.gd`); khoá lạ không bị từ chối.

**Thay đổi:** mỗi `run.gd` thêm `leg` (0–3), **không đổi `revision`/`schema`**. Đọc: `s.get("leg", 3 if s.rooms > 0 or s.chapter_complete else 0)`. Hợp lệ: int 0–3, và nếu có khoá `leg` mà `rooms > 0` thì phải bằng 3. `start_new()` đặt 0. Checkpoint mới `Mx_LEG1..3`. **Save dev cũ:** đang giữa chương thì coi như đã qua đoạn mới; mới vào (`rooms == 0`) thì bắt đầu ở đoạn mới. Không hiện "Save error". Chưa có bản nào tới tester; sau khi phát bản đầu thì không được đổi kiểu này nữa mà không báo.

### 3.3 Thời lượng (ước, chưa đo người thật)

| Chương | IV | V | VI | VII | VIII | Tổng thêm |
| --- | --- | --- | --- | --- | --- | --- |
| Thêm, người chơi lần đầu | +4–7 ph | +4–7 ph | +4–7 ph | +4–7 ph | +4–7 ph | +20–35 ph |

Part I từ ước 20–40 phút lên khoảng **40–75 phút**. Mốc 3–5 giờ (R01-07) vẫn **thiếu khoảng 1 giờ 45 đến 4 giờ 20**. Đợt này không đóng được khoảng cách đó; muốn đạt cần thiết kế lại topology từng chương (gồm cả I–III) theo [content-depth plan](PART_I_CONTENT_DEPTH_PLAN.md) §5–6, quyết sau khi có số đo playtest.

## 4. Lane

Mỗi lane một worktree, chạy `git merge main` trước, theo `ash-dev`, một commit, chỉ sửa file của mình. Máy chỉ chạy **tối đa 2 job Godot**: lane đợi nếu đã đủ, luôn `--jobs 1`.

**Thứ tự:** Bước 0 → đợt A: L1, L2, L3 song song → merge + full → đợt B: L4, L5, L6, L7 song song (cần L3 trong main) → merge + full.

**Bước 0 (orchestrator tự làm, commit trước khi giao):** giao diện chung để L1 và L2 không chờ nhau.
- `weapons/framework/skill_def.gd` (`class_name AshSkillDef`: id, tên, action, cooldown_ticks, radius, các số bản "+"), `skill_set.gd` (`AshSkillSet`: a, b; `static for_weapon(def)` trả null nếu chưa có `.tres`).
- `progression/arsenal/weapon_power.gd` (`AshWeaponPower.state(weapon_id) -> {skill_b, a_plus, b_plus, cooldown_mult, damage_mult}`), stub: `skill_b = true`, còn lại tắt, hệ số 1.0.

**L1 — Skill lõi (lane duy nhất được đụng `player.gd`, input, `project.godot`).**
- File: `player/{player,player_weapons,player_ultimate,player_input}.gd`, `player/player_skills.gd` (mới), `project.godot`, `settings/input_settings.gd`, `ui/{controls_menu,playtest_hud}.gd`, `weapons/framework/weapon_registry.gd` (status của skill), `weapons/*/skills/**`, `weapons/bow/bow_tuning.tres`.
- Việc: mục 2.1–2.2; áp `cooldown_mult`, `damage_mult`, `a_plus`, `b_plus` từ `AshWeaponPower`. Skill vùng theo đúng luật hình chiếu (`ash_projection`) như Ultimate. Không cần sửa `action_runner.gd`.
- Smoke `weapon_skills_smoke`: 10 skill chạy bằng phím thật và trục tay cầm; đổi vũ khí đổi bộ, cooldown độc lập; skill đang hồi thì bị từ chối; chết/reset xoá cooldown; Phản Kiếm đúng/sai nhịp; Moon A làm vỡ thủ; cùng seed cho cùng kết quả; `ultimate` không đổi. Chạy thêm `weapon_containment input_conflict demon_energy`. **Cần full** (hub).

**L2 — Tiến trình vũ khí (lane duy nhất đụng format `skills.cfg`).**
- File: `progression/arsenal/**`, `progression/skill_tree/skill_profile.gd`, `ui/skill_tree/skill_tree_screen.gd`, `ui/armory/**`, `ui/results_screen.gd`, các smoke `skill_tree*`, `arsenal_*`, `armory`.
- Việc: mục 2.3; `seal_techniques` trong `arsenal_rules.tres`; hiện thực `AshWeaponPower` (story theo ấn + Mastery; ngoài story `skill_b = true`). Kiểm đòn lên hình chiếu VII và khiên không sinh XP.
- Smoke `weapon_progression_smoke`: mỗi ấn II/IV/VI/VIII mở đúng skill; 3 hạng; trần mỗi run; mua upgrade thiếu/đủ tiền; respec 70% và preset; profile cũ không có `weapon_levels` giữ nguyên Cinders và node. Sửa kỳ vọng "hoàn 100%" trong `skill_tree_smoke.gd:285` và `skill_tree_ui_smoke.gd:229,353`. **Cần full** (save).

**L3 — Khung đoạn bắt buộc + chương IV.**
- File: `campaign/legs/**` (mới), `campaign/bragor/**`, `souls/{soul_director,soul_rules}.gd`, `progression/skill_tree/mastery_tracker.gd` (bỏ qua soul `no_cinder` khi tính `absorbed_base_value`), smoke `bragor_*`.
- Khung `required_leg.gd`: danh sách bước (vùng sàn, cổng, đợt địch `[scene, vị trí]`, điểm tương tác, hazard), checkpoint mỗi bước, `advance()/owns()/note_death()/recover()`, và `complete()` để smoke cũ nhảy qua đoạn. Địch chết trong bước dở thì sống lại khi retry.
- Smoke `required_leg_smoke`: đi hết 3 bước IV bằng input thật chỉ với Vesper; chết rồi retry đúng bước; load lạnh đúng checkpoint; save dev cũ (không có `leg`) vẫn nạp; Cinders không đổi khi hút soul đoạn mới; ảnh ở camera thật. **Cần full** (save).

**L4 V · L5 VI · L6 VII · L7 VIII — mỗi lane một chương.**
- File: chỉ `campaign/<chương>/**` và `tests/playtest/<chương>_*.gd` (`nerissa`, `gharoth`, `nocthar`, `azrakar`). Không sửa `campaign/legs/**`, `posts.gd`; thiếu API thì báo orchestrator.
- Việc: dòng tương ứng ở 3.1, `leg` theo 3.2, nối `owns/note_death/recover_fall` với khung, gọi `complete()` trong smoke cũ của chương.
- Smoke `<chương>_leg_smoke`: như `required_leg_smoke`, thêm luật riêng (VI: trẻ em không có hurtbox, hai thứ tự feeder còn đúng; VII: đọc sai chỉ gọi quái, hình chiếu không cho soul; VIII: hàng–che–ấn không đổi). **Cần full** (save).

**Orchestrator:** full gộp một lần sau mỗi đợt; sửa smoke nhiều chương (`optional_post`, `late_campaign_book`, `throne_*`, `campaign_*`, `chapter_style`); cập nhật `docs/SAVE_FORMATS.md`, `GAMEPLAY_CONTRACT`/help nếu cần; `ash-review` một lượt mỗi đợt; `python scripts/build_windows.py`. Bộ `tests/tools/part1_journey` ghim revision cũ, không cập nhật trong đợt này.

## 5. Bảng số và lựa chọn TẠM (chủ dự án xem sau khi chơi)

| # | Đang chọn | Đổi ở đâu |
| --- | --- | --- |
| T1 | 10 skill, tên, sát thương, cooldown (bảng 2.1) | `weapons/*/skills/skill_set.tres` |
| T2 | Boss II/IV/VI/VIII → Nhất Điểm / Chấn Địa / Lốc Xích / Xuyên Tiễn | `arsenal_rules.tres` |
| T3 | Mastery 60/180/450, trần 120 XP/run; thưởng hạng như 2.1 | `arsenal_rules.tres` |
| T4 | Upgrade 120/240 Cinders, +10% dmg, −15% cooldown, không hoàn | `progression/arsenal/` upgrade rules |
| T5 | Respec 70% cho cả hoàn lẻ; preset chỉ tính node bị gỡ | data cạnh upgrade rules |
| T6 | Phím `;` `P`, gạt cần phải trái/phải | Controls / `project.godot` |
| T7 | Ngoài story mở sẵn skill A, B | `weapon_power.gd` |
| T8 | Nội dung 15 bước mới, đội hình địch | Spec của từng chương |
| T9 | Địch đoạn mới rơi soul nhưng không ra Cinders | cờ trong Spec |

## 6. Cập nhật sau đợt triển khai: phần đã có và phần còn chờ

| Mục | Đã có trong code | Còn chờ |
| --- | --- | --- |
| R04 Kagari | Sau Morthis, Kagari tự chọn mục tiêu thường, bắn cung không kết liễu, bị ngắt và nhận Bond; trong Morthis vẫn không gây sát thương | Chơi thử và chốt số tạm, không mở thêm chương trong RC |
| R05-07 Difficulty chỉnh tốc độ, telegraph, recovery | Story/Normal/Hard chỉnh cả HP, damage, tốc độ di chuyển, wind-up và recovery | Số cho Story/Hard; telegraph ngắn nhất cho phép |
| R05-05 Mini-boss | Có ở sân phụ IV–VIII, không bắt buộc, thưởng lore | Chơi thử và chốt độ khó, phần thưởng |
| R05-08 Rematch boss | Có mục Boss Rematch ở menu cho boss đã hạ, không trả ấn/thưởng | Chưa có Hub; không thêm Hub vào RC |
| R02-05 Thưởng Style Rank theo chương | thưởng Cinders TẠM TÍNH một lần mỗi chương theo hạng tốt nhất (A 20, S 40, SS 80, cộng dồn) | Chốt phần thưởng và số |
| R01-04 Corruption | Chết trong campaign tăng mức, giảm sinh lực và tăng Demon Energy; Story không giảm sinh lực. Thắng chương hoặc chơi lại chương I thì xoá mức | Chơi thử và chốt số tạm |

## 7. Chưa kiểm được và rủi ro

- Chưa chạy Godot. Đọc API thì shield Veyr, hammer hazard (`configure/start_live`), bàn tay đá (`pairs.gd` `build/zone`), root socket dùng lại được ngoài chương gốc, nhưng chưa chạy thử; lane phải báo nếu phải viết lại.
- Chưa biết tổng Cinders và số đòn đánh của một lượt Part I, nên giá upgrade và mốc Mastery là đoán.
- Skill + upgrade có thể làm boss quá dễ (ngưỡng pha cánh Malachar đã bị Ultimate nhảy qua); cần bot đo và người chơi thử.
- Đoạn mới dùng hình khối đơn giản, có thể nhìn thô hơn phần cũ và bị cảm giác "nhét thêm quái"; xem ảnh camera thật trước khi nhận.
- Tay cầm thật, GPU thật, độ dễ đọc của skill: chưa ai thử.
