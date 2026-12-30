# ASH REQUIEM — Paper pilot IV · Bragor / Cold Foundry

**Execution update, 30/12/2026 18:44 ICT:** exact bounded IV product `cb789b08f7fa69d34921c545eeef84629ebc7389` — technical canonical 256/256 on equivalent hosted merge tree, independent native controls and save/UX PASS; owner visual/taste GO 18:14:11 ICT. See [execution and exact evidence](evidence/bragor-iv/IV_PILOT_EXECUTION.md). Human timing/comprehension, physical devices/performance/export NOT_RUN. Scope approval text below is preserved as the historical design lock; no new dialogue implemented.

**Status (2026-12-30): OWNER APPROVED — BOUNDED IV PILOT, lựa chọn khóa tại 17:14 ICT.** Chủ dự án chọn IV→VII (17:03), song song paper design (17:09), và trả lời `1A / 2B / 3B+C / 4B / 5B / 6A` (17:14). Chỉ scope IV đã xác minh dưới đây được phép Dev sau khi OC/Advisor review; [VII packet](NOCTHAR_VII_PILOT_PACKET.md) sau đó đã có lựa chọn/plan tại 17:41 nhưng vẫn rollout HOLD tới IV release/visual và review scope; không triển khai. [Implementation plan](../../superpowers/plans/2026-12-30-bragor-iv-pilot.md). Đây là duyệt scope, không phải runtime/visual PASS.  
**Source:** audit ban đầu `99f1426b09bfafa7ba72912d3157d60e25f58d97`; trước khi ghi đáp án kiểm main/design `9ccb46b48646e0e007daab5f3df659ab7c595056`, docs-only on runtime R09C `f80a9a86`. Chưa claim test candidate hoặc human time PASS.  
**Inputs:** [Stage A + delivery gates](../PART_I_CONTENT_DEPTH_AUDIT_AND_DELIVERY.md), [Content Depth Plan](../PART_I_CONTENT_DEPTH_PLAN.md), [Design Lock](../../ASH_REQUIEM_DESIGN_LOCK.md), [Story & Encounters IV](../endgame-r01/STORY_AND_ENCOUNTERS.md#iv--lò-rèn-địa-ngục-ai-mở-được-cái-kẹp), [Forge Witness R01](../endgame-r01/FORGE_WITNESS_R01.md), [Gameplay Contract](../../GAMEPLAY_CONTRACT.md) §9.

## 1. Vai trò của chapter

**Identity:** người chơi đi vào dây chuyền rèn phục vụ chiến tranh, học cách làm lộ mối giáp bằng chính búa của thợ, học cách ngăn người tán đinh đóng lại mối hở, tự thấy bằng chứng trên đe rồi áp dụng kỹ năng đã học để buộc Bragor buông búa.

Độ sâu ở *quyết định vị trí, đọc chuyển động và chọn mục tiêu* thay vì nhân bản nhiều phòng hoặc tăng HP. Pilot chỉ kiểm một thay đổi có ý nghĩa trong hai phòng hiện tại. Nếu lựa chọn tuyến không thay đổi hành động/counterplay của người chơi, không tính nó là chiều sâu thành công, dù nhìn đẹp. Mở rộng Chapter IV đầy đủ sau này cần packet riêng theo kết quả pilot.

## 2. Hiện có (không thiết kế lại từ số 0)

| Nguồn ở revision trên | Điều đã có thật |
|---|---|
| [foundry_floor.gd](../../../game/campaign/bragor/route/foundry_floor.gd) | Sàn x ±8 m, z +5 tới −54; CP `(0,0),(-2,-16),(0,-31)` xét XZ; trigger −5, −19, −39 chỉ xét z; grate ngang tại −15.5, −29.8, −38; press bank phía +X, quench bank phía −X; ba đe búa (0,−10), (0,−24), (3.6,−44.5). |
| [foundry_route.gd](../../../game/campaign/bragor/route/foundry_route.gd) | Room 0 Grunt (credit sentry) + Hammer Hand (smith); room 1 Hammer Hand (shield) + Riveter (winder). Mỗi phòng phải xử lý đủ hai actor; cap 1 attacker ở 0, 2 ở 1. Cùng route, không phải lựa chọn hai encounter. Chỉ sau hai phòng mới có tương tác đe và gate boss. |
| [run.gd](../../../game/campaign/bragor/logic/run.gd) | Counter phòng nguyên 0–2, đúng 4 credited IDs, CP `M6_ENTRY` (Cold foundry), `M6_PRESS` (Stamping press), `M6_ANVIL` (Scarred anvil). Partial credit còn khi chết nhưng cả hai actor của phòng chưa clear xuất hiện lại; không trả soul hai lần. Đe ghi `mark_seen`; chỉ subdue thật nhận IV, pending ending rồi ack. |
| [bragor.gd](../../../game/campaign/bragor/boss/bragor.gd), [rules](../../../game/campaign/bragor/boss/forge_rules.gd), [riveter.gd](../../../game/campaign/bragor/boss/riveter.gd) | Apprentice 1 plate, boss 3. Búa sweep trúng strike anvil thì pin kéo dài recovery 2.65 s; recovery thường 1.65/1.25 s. Heavy/slam/Issen hợp lệ hoặc ba light làm mất một plate/opening; Vesper thường đủ, không bắt Issen. Chạm giáp đóng không giảm HP. Riveter đến gần thợ, động tác dập 0.65 s, hit dương vào **thân Riveter** ngắt sửa; nó không hồi HP, không dựng lại tấm đã rơi trong cùng attempt. Chain command chỉ bắt xích ở windup phù hợp, 8 m từ player, không làm HP/plate damage hay kéo thân boss. |
| [forge_witness.gd](../../../game/campaign/bragor/art/forge_witness.gd) | Tray cũ ở sau QuenchBank, đặt tại x−5.95,z−29.45; người chơi đứng khoảng −5.95,−31.25 mới đọc, quiet/grounded, đủ 4 credit, trước mark, fresh interact. Một lượt đọc scene-local, không ghi save/thưởng/gate; bỏ qua vẫn đi thẳng. |
| [frozen IV log](../../../tests/tools/part1_journey/evidence/bragor-carried.txt) + [OC review](../endgame-r01/OC_CRITICAL_PLAYTEST.md) | Frozen IV→V t2846 (~47.4 simulated s); OC run riêng t2904 (~48.4s) với hai attempts. [Witness independent receipt](../endgame-r01/evidence/bragor-witness-r04-independent/README.md) có 3 native Linux routes/89 assertions và các cặp ảnh 720/1080, không phải gallery candidate. Các hình lịch sử trước sửa §9 không cho phép mang warning fan trở lại. Không phải thời gian người thật, không chứng minh visual/current build pass. |

## 3. Sơ đồ từ trên xuống (XZ, **không phải camera game**, không theo tỷ lệ)

```text
             −X / Tây                0                    +X / Đông
z+5       ┌───────────────────────────────────────────────────────┐
z 0       │                      CP0  M6_ENTRY                    │
z−5       ├────── trigger 0: Grunt + Hammer Hand ──────────────────┤
z−9       │         Grunt                                         │
z−10      │                      [brass 1]                        │
z−11      │                                   Hammer Hand         │
z−13.8    │                                  [StampBank cũ]       │
z−15.5    ├────── grate 1, clear 2 IDs ────────────────────────────┤
z−16      │       CP1 M6_PRESS                                     │
z−17.6    │     W route ↓     [ PILOT lựa chọn ]  ↓ E route        │
z−19      ├──── cả hai tuyến vẫn đi qua trigger 1 ─────────────────┤
z−21.8    │                   nối thông quanh cuối bed             │
z−24      │   Hammer Hand         [brass 2]                       │
z−26      │                                   Riveter             │
z−28.5    │     [QuenchBank cũ]                                    │
z−29.8    ├────── grate 2, clear 4 IDs ────────────────────────────┤
z−31      │     ← tray (phụ)          CP2 M6_ANVIL                │
z−32      │        [fresh inspect mandatory anvil]                │
z−38      ├────── grate 3, mark_seen thật ─────────────────────────┤
z−39      ├────── trigger 2: Bragor ───────────────────────────────┤
z−44.5    │                                [brass 3]              │
z−46      │                      BRAGOR                           │
z−54      └────── yield → Seal IV → ending / Results → V ────────┘
```

**Phần đã có:** CP, grate, spawn, trigger, bank, strike anvil, tray, boss, ending. **Phần đề xuất duy nhất về route:** sự chọn vị trí W/E trong apron ngay sau CP1, trước trigger 1; nối lại trong *cùng phòng* trước press/quench exit. Owner chọn A (solid bed) tại §4; B chỉ là phương án đã cân nhắc. Không chuyển CP, trigger, spawn, grate, bề mặt sàn boss hay phạm vi save. Tọa độ pilot là giả thuyết để kiểm graybox, chưa phải thông số khóa.

## 4. Hai biến thể đã xem xét — owner chọn A

### A · Bed vật lý tách đường (có collider) — LOCKED

Tái sử dụng silhouette vật liệu sẵn có, một giá phôi lạnh thấp, visible hull khớp collider. Bounds thử x[−0.9,+0.9], z[−21.8,−17.6], cao thấp khoảng eo. OC chốt initial implementation hypothesis cao 0.90m, tâm y0.45/z−19.7, kích thước 1.8×0.9×4.2m, vì ground chest probe hiện tại 0.82m và step-up 0.46m: top .75m có rủi ro lọt ray. Đây là thông số kỹ thuật provisional cần test, không phải số owner khóa. Tại CP1 có thể chọn vai Tây x≈−2.8 hoặc vòng Đông x≈+2.8 trước khi vượt z−19. Cả hai kích hoạt cùng hai actor; nối vòng đầu/cuối bed bằng đường rộng, không nút khóa, không cổng mới, không đứng chờ máy. Bed dừng trước brass 2 ở z−24 và không chạm bank cũ. Tạo quyết định có chi phí vị trí qua vòng, đổi bên vẫn dễ hồi phục.

**Rủi ro cần chứng minh:** current simple direct steering/companion `safe_leg()` chỉ biết bank hiện tại; vật mới có thể gây mắc kẹt giữa actor, block camera hay cảm giác cover giả. Không tuyên bố bed chắn đòn/sweep/đạn, vì hit rule không mặc nhiên kiểm occlusion. Nếu chọn A: validate radii/agent clearance, di chuyển và tiếp cận thật mọi actor/companion, chân camera và min/max zoom; nếu không đạt trong bound, HOLD và báo owner nếu cần thay scope/biến thể; không fallback B ngầm. Không tự refactor AI, navmesh, hit rules hoặc bật thay đổi ngoài chapter.

### B · Hai đường đọc vị trí không collider — không được chọn

Cùng hai vai W/E bằng đường phôi chìm/rail cues màu trung tính, nhỏ và phẳng, không hình dạng giống đồ báo đòn. Người chơi vẫn được tự cắt qua giữa. Nhẹ hơn về rủi ro collision, nhưng lựa chọn có thể ít khác biệt về vị trí/thời điểm, dễ trở thành trang trí. Kiểm được không qua câu hỏi dẫn đường: người chơi mới nhìn thấy hai approach, thật sự dùng và có hành động khác nhau. Nếu không tạo quyết định có giá trị thì pilot không đạt, không nhân bản đường vạch ra các chương khác.

## 5. Beat/encounter packet đề xuất

| Beat | Người chơi làm gì / phương án thật | Hệ quả đọc được / tiêu chí thiết kế |
|---|---|---|
| 0 · Arrival cold stock | Từ CP0 nhìn hướng luồng phôi từ lò, bước vào room 0. Các mô-đun hiện có (furnace stack, trip hammer, billet, mold) tạo dấu vết sản xuất, không lời chỉ liên tục. | Người chơi hiểu đi xuyên xưởng, nhận biết đe búa và hướng đi, không phải chờ. Cố ý không tiết lộ dấu hai răng ngắn/dài trước mandatory anvil. |
| 1 · Teach: cold press | Đánh sentry để có khoảng trống, đọc vai/búa của Hammer Hand lao vào sweep, dụ búa qua brass 1 rồi bước ra chỗ an toàn; quay lại heavy hoặc ba light hợp lệ trong opening. Có thể đánh bình thường/posture hay dùng lệnh Kagari theo quy tắc hiện hành. | Pin/recovery cho thấy mối giáp mở hữu hạn; apprentice duy nhất một plate, sau đó HP bình thường. Hụt thì chờ đòn kế theo combat thật, không khóa. Hai actor rõ, không thêm wave. |
| 2 · Apply: chọn W/E ở CP1 | **W:** bước sang vai Tây, tiếp cận Hammer Hand, tìm khoảng trống nhìn swing, dẫn sweep qua brass 2 (0,−24), thoát vùng thật và tận dụng pin. Coi chừng Riveter đến dập lại; có thể lập tức đổi mục tiêu. **E:** sang vai Đông, tiến tới thân Riveter từ vị trí hợp lệ; nhìn đầu đinh/động tác dập (đầu đinh chỉ là mesh, không phải hurtbox), dùng hit Vesper gây damage để ngắt hoặc ưu tiên giết thợ tán trước quay lại Hammer Hand. | Hai phương án dựa trên counterplay hiện có: tạo opening rộng bằng vị trí vs bảo vệ opening bằng target choice. Chúng không phải hard-coded behavior, không được “đi E tự động sửa/đi W tự pin”. AI sống, cùng spawn, người chơi có thể đổi đường giữa trận. Phải demo bằng input thực, nếu không chứng minh được hệ quả khác nhau thì không claim fork thành công. Gate/CP2 chỉ khi cả 4 credit được ghi. |
| 3 · Breathe: quench & bằng chứng | Trực tiếp CP2 → inspect mark thật, hoặc rẽ Tây xem tray cũ, sau đó trở về đe. Không thêm tray/collectible/mục tiêu bắt buộc. Đề xuất củng cố tín hiệu batch phôi tốt/hỏng ở vật thể hiện có; nếu có câu bổ sung, chỉ một chi tiết lựa chọn/quan sát không biến thành exposition hoặc flag. | Đọc optional nhận thêm bối cảnh về việc thợ giữ những chi tiết lỗi để mẻ sau khớp, không lịch sử mới về ai tạo Kane. Mandatory anvil mới làm lộ răng ngắn/dài và xác lập bằng chứng; người chơi tự bấm Interact đúng chỗ. Read không thay save/reward. |
| 4 · Test: Bragor | Bước qua grate sau mark. Nhìn búa/stance, chủ động dẫn qua brass 3 lệch Đông rồi di chuyển ra khỏi chính vùng va chạm. Punish mối hở trong từng lần recovery, một plate mỗi opening. Có thể lựa chain command, nhưng normal Vesper, move/dodge và heavy/light đủ để thắng không Perfect Guard/companion. Khi hết ba plate, combat HP thật, hit cuối mới yield. | Bài kiểm tra học/ứng dụng từ room 0 và 1, không thêm mechanic mới; plate đã rơi không mọc lại trong *cùng attempt*. Miss hoặc chết retry tại CP2 với mark_seen; boss attempt mới reset plates bình thường. Không lệnh ép buộc. |
| 5 · Aftermath | Bragor buông búa, nhân vật nhận Seal IV theo transaction cũ, xem/skip ending rồi Results sang V. | Đóng vòng câu hỏi “ai làm cái khóa”: Bragor tạo kẹp, không tạo Kane/Nôi/kiếm Tur trao. Không cấp gear, Cinders mới, minboss loot, XP hay thêm ấn. |

**Scope visual đã chọn 4B:** phân vùng lạnh/dập/tôi bằng existing foundry props/material/light response, làm rõ tương phản phôi tốt/hỏng trong chính tray (3B), không thêm collider vào art, Light3D/cue/label trên tray hoặc asset mới. **Không chọn 4A**, không làm apprentice seam animation, costume, audio hoặc đổi `bragor.gd`/`bragor_look.gd`. Không phát sáng báo đòn giả, giữ luật §9 và mandatory anvil là nơi đầu tiên quan sát dấu hai răng. 3C chỉ cho phép nghiên cứu tối đa một câu ngữ cảnh, **exact wording OPEN / không implement**. Giữ hai câu hiện tại trong `bragor_story.gd` và không đổi test line count. Option proposal riêng (chưa duyệt): KANE: “The blanks were cut to the same size.” Không cần chờ quyết định câu này để build IV.

## 6. Ràng buộc kỹ thuật & chi phí

- Không đổi `bragor/logic/run.gd`, save keys, actor IDs, credit rules, CP, actual sealed gate, mandatory mark, trigger z, seal order, ending, Results. Không thêm coin/chest/skill requirement hoặc share unlock qua Lab. Vesper-only clear is mandatory qualification; no weapon unlocks, R06, new Kagari combat or NG+ assumptions. No Part II.
- Camera hiện tại yaw 45°, pitch magnitude 52°, ortho 16.5/tracking; giữ hình ảnh ở đúng camera, không cinematic zoom để giấu kẹt người. Cấm warning symbols/flashes/area graphics đối với enemy/boss theo §9. Giữ pose/vũ khí/audio, đạn/hit feedback/environmental hazard.
- Approved product leases are disjoint: geometry `game/campaign/bragor/route/foundry_floor.gd`, `forge_companion.gd`, optionally `foundry_route.gd` room1 local objective only if verified stale; art `game/campaign/bragor/art/foundry_look.gd`, `forge_witness.gd`; new uniquely named `tests/playtest/bragor_pilot_*_smoke.gd`. No boss/joint/story/shared AI or run/ledger changes. Detailed test-first plan [here](../../superpowers/plans/2026-12-30-bragor-iv-pilot.md). No generator or third-party assets.
- Rough **agent-work effort**, not delivery SLA/player time: one bounded graybox/visual lease ~1–2 Dev-days + focused test, ~0.5–1 QA-day independent native captures/retry/route comparison. A may cost more due actor follow/collision; if direct steering cannot pass within lease, stop/report instead of silently expanding scope. OC/Advisor Astra6.2 Ultra, geometry Dev Astra6.2 High, local visual Designer Astra6.2 Max independently, QA Astra6.2 Ultra. Parallel disjoint prep/build, max two Godot-heavy jobs; one reviewed integration branch, exact QA SHA and owner visual approval separate.
- R01-07 stays 3–5h full main story. This pilot **does not commit** Chapter IV to 20–30 min or any arbitrary gameplay duration; after test measure meaningful decisions/route distance/retries, not add HP/autowaves/waits. Estimated effort above is production, not playtime. Owner convention 5B: natural first clear with reasonable voluntary optional exploration, log main-only separately; include story/learning/retry as elapsed eligible categories, exclude pause/menu/idle; difficulty and exact reasonable amount remain requestable measurement details. Record bot simulation separately; exploratory 3–5 humans + ≥1 replay when feasible. Use measured results as signal for the scope of the full IV expansion and VII draft. No claim 3–5h until actual whole story study and owner-defined convention.

## 7. Gate sau khi duyệt (NOT_RUN)

1. **Baseline**: pin latest main and approved packet. Existing validator + smokes, record baseline actual earned I–III predecessor route or existing authentic checkpoint in isolated test profile. Pin recorded SHA, fixture vs real route separate.
2. **Focused regression**: existing `bragor_rules_smoke.gd`, `bragor_story_smoke.gd`, `bragor_art_smoke.gd`, `bragor_install_smoke.gd`, `bragor_forge_witness_smoke.gd`, `bragor_witness_route_smoke.gd`; focused fork test red→green for approved layout, both lanes traverse same z triggers and shared gate, actor/companion paths under pressure, no unreachable enemy, no phantom attack cover, no new collision falls, no camera-hidden contact. Capture both approaches plus return around ends; test wrong lane/turn/back, boss floor unchanged. Any new focused smoke registered in canonical suite.
3. **Actual room play**: native input starts from genuine III→IV, run W-first/bait/punish, E-first/interrupt/retarget, swap between lanes under pressure. Same starting kit Vesper, no damage or teleport setter/fixture bypass. Log attack kinds, positions, pin/recovery, interrupted attempt and repair result, plate counts; verify only one plate per opening, fail/closed contact cannot brute-force HP, three plates and legitimate yield. Run one no-command/no-Issen/no-perfect-guard route. Also a third negative-control direct play, ignore both fork cues, no anvil pin and no successful Riveter interruption: normal recovery/stagger Vesper still clears the two real encounters then the boss; same legitimate CP2/IV→V. Deliberately permit one actual repair in control (when eligible) and test missed/late strike retries. If player actions end up equivalent, depth HOLD even if tech PASS.
4. **Save & rewards**: room partial credit → death/retry/cold, both actors respawn, only unique credit/reward; Room0/1 full clear→correct CP; both branches reach tray/direct identical four credits. Actual fresh G at mandatory anvil only; held G, jump, outside reach, early combat, after mark do not read optional; tray-read/decline saves byte-identical at equal checkpoint and after ending, prior I–III saves unchanged. Verify local boss attempt retry, correct mark retained; skip/watch ending both acknowledge IV and genuine Results→V. Save failure does not open gates early. No new fields or repeat Seal IV.
5. **Presentation**: actual Godot gameplay frames at 720p/1080p and after resize/min/max zoom, same camera and character placement baseline/candidate. Inspect actual storyboard pairs baseline/candidate: (1) R1 windup→pin, (2) CP1→both lanes, (3) W pin vs E interrupted body hit plus completed re-seat control, (4) CP2 direct mark vs tray detour, (5) boss open→shed→ordinary HP finish + Results. Check mute/Low FX and grayscale clarity, no substitute or generated image. Mouse/keyboard/simulated pad/focus/back/modal/input leaks. Owner visual acceptance separate; no concept art replacing footage. Linux result only. Performance optimization parked, no FPS/hardware claim.
6. **Independent QA at exact SHA:** validate `python scripts/validate_project.py`, `python scripts/run_smokes.py`, focused native mode + complete IV→V handoff, record PASS/FAIL/HOLD/NOT_RUN. If any shared core changed beyond scope, stop for approval and compare deterministic Lab traces. Report current real-human timing separately from ticks; if no meaningful route decision or clarity not better, do not scale this approach. Only reviewed owner-approved scope can be merged/pushed; VII paper can proceed concurrently; review IV findings and separately approved VII packet before VII rollout.

## 8. Owner decision record — LOCKED, 30/12 17:14 ICT

Đáp án owner trực tiếp: 1A, 2B, 3B+C, 4B, 5B, 6A. Giữ cả hai counterplay cũ dù ưu tiên Riveter; 3C câu chữ còn OPEN; các mục không chọn không tự được triển khai.

**1. Bố cục thử tại CP1**
- [x] A. Giá phôi lạnh phân hai vai, collider thấp (kiểm actor + Kagari thật).
- [ ] B. Hai dải phôi chìm, không collider (tự đổi hướng dễ hơn, cần chứng minh khác biệt hành động).
- [ ] E. Khác.

Ghi chú 1: A, thấp và solid; kích thước provisional, phải chứng minh không mắc actor.

**2. Trọng tâm bài học ở phòng II** (có thể chọn nhiều)
- [ ] A. Dẫn đòn búa vào đe bằng vị trí, rồi trừng phạt.
- [x] B. Đọc động tác dập, ưu tiên/ngắt Riveter rồi chuyển mục tiêu.
- [ ] E. Khác.

Ghi chú 2: B, nhấn rõ ưu tiên/ngắt Riveter; không xóa đường dụ búa.

**3. Nhánh phụ khay tôi thép** (có thể kết hợp)
- [ ] A. Giữ nguyên tray và hai câu hiện có, chỉ làm đường tiếp cận rõ.
- [x] B. Làm rõ tương phản phôi tốt/phôi hỏng bằng bố trí/ánh sáng của chính tray, không thêm thùng hay thưởng.
- [x] C. Nghiên cứu ≤1 câu ngữ cảnh bổ sung từ Kane/Kagari, không flag, không khẳng định lore mới; duyệt câu chữ trước khi dùng.
- [ ] E. Khác.

Ghi chú 3: B+C, chỉ visual tray thực hiện ngay; exact câu chữ chưa duyệt.

**4. Mối giáp của thợ và định hướng visual** (có thể chọn nhiều)
- [ ] A. Mối giáp vật lý nhỏ dùng chung hai Hammer Hand, chỉ theo seam mở/đóng có thật.
- [x] B. Cải thiện sự phân vùng lạnh/dập/tôi và sightline bằng props/màu hiện có, không asset mới.
- [ ] C. Giữ visual hiện tại ở mức ngoài bố cục cần cho pilot.
- [ ] E. Khác.

Ghi chú 4: B, existing props/material only, không làm apprentice joint.

**5. Cách đánh giá 3–5 giờ về lâu dài** (không đặt phút quota cho pilot; chọn một hoặc ghi khác)
- [ ] A. First-clear đường chính, gồm xem nội dung chính và lần học/retry tự nhiên; tách menu/idle/nhánh phụ.
- [x] B. First-clear tự nhiên gồm một lượng khám phá tự chọn vừa phải; đo đường chính thuần riêng.
- [ ] C. Chưa chốt convention; đo pilot theo cả hai cột rồi mới quyết định.
- [ ] E. Khác.

Ghi chú 5: B, first-clear tự nhiên, optional hợp lý; phân tích main-only riêng, không tính menu/idle.

**6. Duyệt bước kế tiếp**
- [x] A. Chốt các phương án đã tick; OC cập nhật packet, xác minh không xung đột. Chỉ sau khi kiểm và xác nhận scope chi tiết mới triển khai pilot IV.
- [ ] B. Xem lại packet giấy/route sau khi chỉnh; chưa triển khai.
- [ ] C. Tạm giữ, sửa theo ghi chú.

Ghi chú 6: A, owner duyệt build phần IV đã xác minh scope, không VII code.

**Disposition:** bounded IV product met technical and owner visual release gates; [exact execution receipt](evidence/bragor-iv/IV_PILOT_EXECUTION.md). 3C exact new dialogue wording and wider chapter expansion remain OPEN; B geometry was not approved/implemented. Human first-clear timing/comprehension NOT_RUN. VII paper prepared concurrently, IV→VII release order remains; review IV learning and refresh main before VII runtime dispatch.
