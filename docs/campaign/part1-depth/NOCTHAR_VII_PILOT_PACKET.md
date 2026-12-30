# ASH REQUIEM — Paper pilot VII · Nocthar / Vĩnh Dạ

**Delegated GO · 2026-12-30 21:14 ICT** — OC and Advisor accepted the bounded VII pilot with Designer GO and independent QA SHIP on `2eb57180`. The owner delegated this decision and has no recorded personal image review. Earlier pending notices below describe the handoff snapshot. [Release receipt](evidence/nocthar-vii/VII_PILOT_EXECUTION.md).

**Status 2026-12-30 ICT: OWNER CHOICES LOCKED / BOUNDED VII DISPATCH READY AFTER IV RELEASE.** Owner chọn IV→VII 17:03, yêu cầu song song 17:09, trả lời VII `1A/2B/3B+C/4A/5A/6A` 17:41. IV release/visual xác minh main `d1fe12c89091fe64c0073d658bf593a8076bda28`; [post-IV review và scope dispatch](../../superpowers/plans/2026-12-30-nocthar-vii-pilot.md) giữ nguyên lựa chọn, code chỉ trong lease đã duyệt. Không claim VII runtime PASS. [Implementation plan](../../superpowers/plans/2026-12-30-nocthar-vii-pilot.md). Không đổi thứ tự, không code/gen asset trong docs này.  
**Source:** original paper main `441f37e6ffe4b99370f31cce9e35295d33b3a992`; upon owner answers main/design `9e6d59a94c1c394833fce3884d054130369cd3f8` still docs-only R09C, IV work branch `6b6eec717e2d28fa91aa6f84d7ab622fcf9b153a` in QA (not merged). No VII runtime/user tests performed. Re-pin after IV acceptance.  
**Sources:** [Stage A](../PART_I_CONTENT_DEPTH_AUDIT_AND_DELIVERY.md), [Content Depth](../PART_I_CONTENT_DEPTH_PLAN.md), [IV packet](BRAGOR_IV_PILOT_PACKET.md), [Design Lock](../../ASH_REQUIEM_DESIGN_LOCK.md), [Nocthar design/canon](../endgame-r01/NOCTHAR.md), [Story & Encounters](../endgame-r01/STORY_AND_ENCOUNTERS.md), [Gameplay Contract](../../GAMEPLAY_CONTRACT.md) §9, [UX pacing optional docket](../endgame-r01/UX_PACING_R02.md).

## 1. Identity / lý do pilot

Ở IV, người chơi đọc động tác của thợ, chọn vị trí/chọn mục tiêu để phá giáp. Ở VII, điều thú vị phải là **quan sát → đối chiếu chứng cứ → tự quyết định → hành động**: cả ba thân người đều có thể đánh vào, nhưng chỉ thân thật để lại dấu gót trên bụi. Sau đó, hồ sơ sứ giả buộc Kane đặt câu hỏi về cuộc chiến, không phải thu thập đủ vật phẩm.

Pilot chỉ làm một bước điều tra có lựa chọn thật trong bài học hai hình ở Gallery; đem điều đã học sang bài kiểm tra ba hình hiện có. Không thêm hai đường đánh quái như IV, checkpoint, boss, wave, loot hay cuộc rượt đuổi. Không ép đọc đủ ba lá thư. Nếu người chơi chỉ ghi nhớ vị trí, hoặc dựa vào HUD bật chỉ số đúng như radar, pilot không đạt. Không kỳ vọng pilot nhỏ tự đạt thời lượng 20–30 phút.

## 2. Baseline có thật (không làm lại)

| Source exact | Quy luật hiện hành |
|---|---|
| [vault_plan.gd](../../../game/campaign/nocthar/logic/vault_plan.gd), [vault_floor.gd](../../../game/campaign/nocthar/route/vault_floor.gd) | Stage 9, sàn x∈[−8,8], z≈+5→−54; HallGrate z−12.1, LiftGrate −28. Các cột solid ở x±5.8, z−11.8/−18/−25.5/−34/−46.8; Lamp (0,−6), Columns (0,−19), Last Lift (0,−31), Station center (0,−41), Case (−1.5,−49), Balcony (+5.2,−22). |
| [vault_route.gd](../../../game/campaign/nocthar/route/vault_route.gd), [run.gd](../../../game/campaign/nocthar/logic/run.gd) | Counter rooms 0…4: Lamp→Columns→Lift→Case→CaseOpen; CP `M9_LAMP/M9_COLUMNS/M9_LIFT/M9_CASE/M9_CASE_OPEN`. Grounded fresh Inspect tại Lamp reach≤2.5 m XZ mở 1; gallery bắt đầu khi room1 z<−15, đúng contact mới clear 2; boss room2 z<−35 bắt đầu 3-form, actual subdue chỉ mở 3; fresh Inspect tại pinned case≤2.5m sau subdue mới cấp VII + ending pending, ack khi xem/skip. NoctharChapter yêu cầu VI seal + ending ack thật. |
| [watch.gd](../../../game/campaign/nocthar/boss/watch.gd), [shade_form.gd](../../../game/campaign/nocthar/boss/shade_form.gd) | Gallery không có attack gây HP, 2 hình ở (−2,−20.6),(2,−20.6). Boss 3 hình heel slots (−3.4,−42),(0,−43.2),(3.4,−42). Một bóng thật **giữ nguyên trong cycle**, chỉ đổi ở relight theo seed. Dấu gót vật lý chỉ visible ở true body; tất cả silhouettes/pose/swing giống nhau. Dark 40 ticks tắt cả sockets/marks; Light 272 ticks (gallery cycle đầu +108), boss windup 46 ticks, thật có strike 14 HP / range4.9 / half width0.66; không chỉnh tuning. |
| `watch.observe()`, `_contact()`, companion trong `vault_route` | G/Ma Nhãn hiện quan sát thật khi active, lit, không finished, eye→sole ≤8.8 m và ray layer1 không vướng; nhấn hợp lệ tăng độ rõ của dấu, ghi `read_cycle`. Không tạo radar/target/chọn slot. G không phải điều kiện damage: hit đúng physically thật hợp lệ kể cả không G. Bóng giả trả receipt rỗng, không HP/kill/XP/soul/style credit; gallery true hit chỉ clear bài học, không kill/XP. Boss true hit dùng shared pool145HP/receiver92900, mỗi attack serial một lần; relight không reset HP. Kagari U chỉ chỉ dấu đã đọc current cycle (planar<9m, một lần/room/cycle); không damage/tự chọn target. |
| [petition_counter.gd](../../../game/campaign/nocthar/art/petition_counter.gd), [nocthar_story.gd](../../../game/campaign/nocthar/story/nocthar_story.gd) | Hai optional khác nhau: Balcony note tại +5.2,−22 đọc G grounded trong 2m khi rooms1/2/3, ưu tiên tiêu thụ use → **ghi cờ balcony=true hiện có**, có biến thể lời case. Docket ở −7.84,−23.6 reach2.15m XZ chỉ quiet room2 trước boss, local `_docket_read` không ghi save, có thể nghe lại cold/replay. Docket có hai đường mực tới cùng một nơi; cuff note cho biết ngày truce; chỉ pinned case xác lập các lời cầu hòa và sáp nguyên. |
| [raw VII receipt](../../../tests/tools/part1_journey/evidence/nocthar-carried.txt), [docket receipts](../endgame-r01/evidence/nocthar/docket-r02/README.md) | Carried native seed2 t1685 ~28.1 simulated s, 2 wrong contact, true slots 2→1→2→0, VII sau case. Docket historical exact820aab2: cuff+chart t1816/91.42m; chart-only t1838/81.63m; decline t1640/79.97m. Chart-only và decline same balcony=false final bytes giống nhau; cuff branch hợp lệ khác cờ balcony và thoại. Cả ba handoff VIII, six predecessor byte identical. Không phải human duration/current-runtime/visual/performance signoff. |

## 3. Route schematic (XZ top-down, không phải camera game, không tỷ lệ)

```text
          −X (Tây)         0 (trục tiến −Z)              +X (Đông)
z +5       ┌─────────────────────────────────────────────────────┐
z 0        │               CP0 M9_LAMP                           │
z −6       │     lamp, static lesson/shadows → fresh G ở hub      │
z −12.1    ├────────────── HallGrate nguyên ───────────────────────┤
z −12.8    │               CP1 M9_COLUMNS                        │
z <−15     ├────────────── trigger gallery 2 form ────────────────┤
z −18      │  pier cũ  [vị trí A thử, nếu chọn]       pier cũ      │
z −20.6    │     form trái (−2)     [so sánh]      form phải (+2)  │
z −22      │                                         cuff note   │
z −23.6    │ [docket hiện có]        direct aisle                  │
z −28      ├────────────── LiftGrate nguyên ───────────────────────┤
z −31      │                CP2 M9_LIFT                          │
z <−35     ├────────────── trigger boss 3 form ───────────────────┤
z −41      │                   STATION                           │
z −42      │  heel slot 0       slot 1 (−43.2)       heel slot 2  │
z −46.4    │                 CP3 M9_CASE (sau subdue)              │
z −49      │                 pinned case (−1.5,−49)              │
z −54      └── fresh G case → VII → CP4/open → ending → VIII ─────┘
```

**Critical:** lamp→gallery 2 forms→lift→boss 3 forms→case. **Optional:** sau/ngoài gallery, có thể ghé cuff Đông và/hoặc docket Tây trên cùng sàn phẳng, trở về direct aisle. Cả hai optional thực tế có sẵn, không sao chép thêm cái thứ ba; không đổi gate, case, CP hoặc trigger. Tọa độ dưới đây là hypothesized test anchors, không được coi là geometry đã nghiệm thu.

## 4. Hai biến thể đã xem xét — owner chọn A

### A · Đối chiếu bằng điểm nhìn, giữ Ma Nhãn hiện tại — LOCKED

Trong bài học **non-attacking 2-form gallery**, chuyển duy nhất một pier Tây hiện có từ (−5.8,−18) tới gần (−0.8,−18). Giữ hình/collider khớp, các pier khác, sàn, gauge/lighting cycle, trigger và mọi heel không đổi. Người chơi ở (0,−16.5) nhìn hai silhouette; ray eye→heel Tây (−2,−20.6) theo lý thuyết gặp pier, phải nhích sang vai trái gần (−3.4,−16.8) để thấy dấu; heel Đông có thể đọc từ giữa. Xác nhận bằng thực tế theo seed, không hard-code “bên Tây = thật”; thực tế reveal thay đổi mỗi cycle/seed.

- Vì gallery không attack, đây là chỗ thử tìm góc quan sát mà không bắt kỹ năng mới. Nếu bước lệch và thấy bụi gạt, người chơi tự chọn body; G vẫn dùng quy tắc 8.8m/LOS sẵn có. Nếu không G nhưng nhìn đúng dấu và đánh trúng thật vẫn qua như trước.
- Cả người chơi và Kagari phải có hai đường vòng và không kẹt, cả form có thể tiếp cận bằng Vesper; clear trigger z<−15 không thể né qua ngoài. Không gọi pier là cover khỏi đòn (hit resolver không có cam kết occlusion). Không chuyển thành câu đố bắt bấm ghi chú.
- Paper ray math không phải PASS. Một pier cao có thể che cả người/heel ở yaw45°, camera nghiêng và khuất Kagari; existing dressing/arch có thể vẫn đặt theo tọa độ cũ. Giữ matching mesh/collider, test actual camera/Low/grayscale và ray mask1. Nếu làm cue không đọc được hoặc path fail trong bounded lease, HOLD và trả owner điều chỉnh; không tự sinh thêm hệ pathfinding, navmesh hoặc đổi camera. Không áp thay đổi đến trạm boss.

### B · Đối chiếu chủ động bằng G, giữ geometry — NOT SELECTED (không code)

Không di chuyển pier. Chỉ ở gallery non-attacking, đề xuất thay **tùy chọn đọc** của G: trong tầm ngắn thử nghiệm khoảng 2.5m, dựa khoảng cách XZ tìm **candidate gần nhất** không phụ thuộc slot thật. Nếu không có candidate trong tầm, gần ngang nhau không thể phân biệt, hoặc ray tới candidate đã chọn bị cản thì từ chối; không tự chuyển sang một slot khác (ngưỡng ambiguity cần chốt/test khi owner duyệt). Hai hình vẫn có dấu vật lý như hiện tại; player tự tới vị trí muốn kiểm chứng.

- Đúng body thật: nhấn G mới grounded làm nổi dấu hiện có, ghi `read_cycle=cycle` như cũ. Sai body: không dấu thật, không mới ghi read/target, không HP/style/soul, có thể đổi vị trí và thử lại ngay; không reset read hợp lệ đã có trong cycle, không nói sẵn slot thật từ xa. Không biến G thành tấn công, khóa target hoặc radar.
- Đây là **thay đổi semantics optional của Ma Nhãn**, phải được owner chấp thuận cụ thể, không phải chỉ art. Prototype gallery mới, **live 3-form station giữ luật current observe ≤8.8m clear LOS**, trừ khi owner sau này duyệt spec riêng. Mục tiêu chuyển bài học tự nhìn/đối chiếu sang boss, không ép lao sát vào range4.9 để đọc. `_contact()`, light/dim/attack windows, shared HP, seed, truthful current-cycle read không đổi; G không mandatory và đúng contact không G vẫn qua.
- Nếu người chơi chỉ spam G, nhầm một lần bị phạt chờ, hoặc thấy input làm điều khác hinge context balcony, HOLD. Preserve priority existing balcony (thử near-note G và Watch G riêng). Không thêm reticle/hud marker phát chỉ số đúng hoặc giả vệt gót trên các hình sai.

## 5. Proposed beat packet (không chốt thêm luật)

| Beat | Hành động / lựa chọn | Hệ quả & mục tiêu |
|---|---|---|
| Arrival / Hầm đèn | Từ CP0, nhìn ngọn đèn và ba bóng tĩnh, bước gần (0,−6) thực hiện fresh grounded Inspect đủ reach. | Hình đi qua bụi, heel mark hiện trong bài học dựa trên vết chạm, không cần hiểu lore/học skill từ menu. Gate0/CP1 chỉ sau inspect. Không bắt ngắm màn hình chờ hoạt cảnh. |
| Teach / Gallery non-attacking | Theo A đã chọn, đổi điểm nhìn quanh một pier; G hiện tại tùy chọn, không áp B proximity. So sánh dấu gót/khung nền, có thể bỏ G nếu mắt tự đọc. Thử chém sai một lần, sau đó chém đúng; cycle tiếp theo không reset cả vùng. | Không HP/credit từ bóng giả. True hit hợp lệ trong gallery clear bài học, không boss damage/XP. Người chơi hiểu tiêu chí xác thật là vật lý, không phải thứ tự trái→phải; gate1 mở, CP2. |
| Quiet / Điều tra hồ sơ | Direct aisle → CP Lift, hoặc rẽ Đông đọc cuff date, Tây xem docket hai đường cùng nơi, hoặc cả hai theo ý. Tăng sightline/affordance bằng props hiện có, nếu cần bố trí vật chứng rõ trên chính note/docket; không thêm letter, marker, checklist hay lời lặp. | Người chơi tự ghép “có ngày xin đình chiến” và “có hai tuyến đến một nơi”; chỉ dự kiến tăng chiều sâu nhận thức. Cuff ghi flag đã có, docket là read local, không làm thay đổi mục tiêu hoặc chỉ số. Cả hai bỏ qua vẫn hiểu câu hỏi qua pinned case. |
| Test / Station | Từ CP2 đi z<−35, thấy ba forms và dấu gót live. Lựa đường tiếp cận theo dấu hiện tại, nếu dark thì đổi vị trí/đọc lại khi relight (sẵn có, không kéo dài). Đánh thật bằng Kane/Vesper, U guide optional chỉ sau read hợp lệ. Mỗi lần relight xem lại dấu, không lặp theo slot học thuộc. | Real current hit mới giảm pool145; wrong/dark no credit/HP, multi-form query một hit tới receiver thật. Các hình tắt/bật theo cycle, không teleport trong active. Không thay attack timing, no compulsory G/U/Perfect Guard, ordinary clear vẫn có. |
| Revelation / Case | Nocthar khuất phục, các bóng tắt; CP3 trước chính pinned case. Người chơi tự tiếp cận, fresh G grounded trong reach. | Chỉ đây trao Seal VII. Hộp mở thấy các thư còn sáp nguyên; note có thể thay dòng đáp hợp lý, không biến thành ba seal hoặc conclude ai đã chặn thư. Tur chỉ xác nhận biết nơi phía dưới. 4 ending beats → Results VIII; cold giữa subdue/case không bắt đánh boss lại. |

**Visual locked 2B/3B/4A:** dùng mái vòm/cột/lamps/bronze/vellum/ink sẵn có; làm rõ nhịp đèn/điểm nhìn như hiện tại, ink hai tuyến và sáp nguyên của đúng docket/case. Không kéo dài timing, không thêm hint, giữ phản hồi vật lý. Exact contextual line 3C OPEN, không chỉnh Story/line count; proposal riêng (chưa duyệt) KANE ở optional docket: “A road marked on paper doesn't mean the letters arrived.” Không chặn work đã duyệt. Chỉ làm rõ bằng chứng hiện tại, bớt cạnh tranh nền xám với dấu gót. Đọc cả Low, grayscale, mute: silhouette giống nhau, chỉ dấu thật chạm nền/dust bị xô. Không thêm giả dấu chân lên tile nền, marker persistent hay warning icon/flashes/attack-area graphic; cue theo pose/vũ khí, đèn/dust vật lý không báo slot đáp án từ xa. Chỗ note/docket là loại vật chứng giấy riêng, không cùng “màu thật” với enemy. Không sửa lighting dim để thiên vị hit, không dùng hình concept thay bằng chứng Godot.

## 6. Ràng buộc / lease / parallel delivery

- Giữ chính xác room counter 0…4, 5 CP, `balcony` flag hiện tại, note priority & route reach, docket local eligibility, two grates, gallery/boss z triggers, case transaction, seal VII once, predecessor VI unlock, acknowledged handoff, replay. Không schema migration. Tuyệt đối không dùng note/docket hoặc G/U làm key bắt buộc. No new target, loot, mastery income, stats, minboss, XP, ending, collectible or new district. No Part II; R06 deferred. Main first-clear Kane, Kagari chỉ hỗ trợ hiện tại. 
- Approved plan scope A: geometry lease `game/campaign/nocthar/route/vault_floor.gd` only (one existing pier), visual lease `game/campaign/nocthar/art/vault_look.gd`, `game/campaign/nocthar/art/archive_kit.gd` và `petition_counter.gd` existing palette/geometry. No route/Watch/shade_form/run/story/hint changes, B not selected, no new item/flag/payout. Focused regional tests `nocthar_pilot_gallery_smoke.gd` and `nocthar_pilot_art_smoke.gd`. See [test-first plan](../../superpowers/plans/2026-12-30-nocthar-vii-pilot.md). IV gate đã qua, reviewed post-IV reconciliation cho phép đúng hai lease local đã nêu; không thêm scope. 
- **Parallel execution after IV release:** approved G Dev Astra6.2 High owns only one-pier Floor geometry and unique local test; V Designer Astra6.2 Max owns only existing physical lamp/docket/case art and unique local test. Independent QA Astra6.2 Ultra drives genuine baseline and exact integrated candidate; OC/Advisor Astra6.2 Ultra review and integrate one milestone branch. No shared saves/combat/API/registry. Max four active children and two local Godot-heavy jobs; distinct isolated worktrees. One full canonical suite via proven exact local or hosted equivalent, plus independent native and owner visual gates before VII release. No new hint/story/3C wording or wider scope.
- Estimate for future approved bounded pilot: design + review ~0.5 agent-person-day; A ~1.5–2.5 developer+QA days (collision/camera/ray/companion), B ~1.5–2 days (semantics/input/negative tests). Rough effort, not schedule, hardware FPS or player duration. No new art/audio generation planned; reuse original archive props and palette. If pilot doesn't show genuine new decisions, stop instead of adding empty rooms or forcing wait.
- Time target R01-07 unchanged. IV 5B chosen: natural first-clear with reasonable optional exploration, main-only separately, exclude menu/idle. Log direct/optional/story/retry categories; exact reasonable amount/difficulty still measurement detail, no forced duration. Explore small first-time sample 3–5 players + experienced replay, not representative; record predictions/why they picked true body, wrong reads and routes, not just minutes. No claim 3–5 h until first-time full campaign timing.

## 7. Validation if approved (NOT_RUN)

1. Baseline exact SHA/current main, before capture; preserve actual earned Gharoth VI handoff to VII and title Continue; no original owner save. Existing `tests/playtest/nocthar_rules_smoke.gd`, `nocthar_art_smoke.gd`, `nocthar_story_smoke.gd`, `nocthar_petition_counter_smoke.gd` + focused new red→green regional test if accepted. No fixture-generated damage/award/teleport in native journey; fixture scope labelled separately.
2. For selected **A**, use seed covering west and east truth (and repeated relights), record actual eye→sole ray blocked center/clear side, distance, player/companion path and physical body reach around pier, both sides clear without hidden camera or crossing closed gate; no false cover. Validate pier visual hull equals solid, correct dressing moved, no duplication. B proximity semantics is NOT SELECTED; do not implement or test a new interaction. Keep original Ma Nhãn ray/eligibility and balcony priority; test actual blocked vs clear ray, wrong/dark state and per-cycle reset under unchanged rule, no new read requirement or target. Neither option touches true/false hit authority.
3. Actual native route combinations: first-time-style direct path **no optional Ma Nhãn G in Gallery/Station, no U/Perfect Guard; mandatory fresh Lamp and Case G still required**, still clear by physical marks and ordinary Vesper. Additional routes deliberately miss/choose false and then correct, change position when blocked, observe real within same cycle, hit across multiple forms, dark contact rejected, shared HP stable across relight and correct receipt once. Seed set spanning all three boss slots; no forced memorization. Log actual chosen route, slot/cycle/HP, wrong count, camera, deaths/retries. Gallery correct hit clears without combat credit; true boss subdual does not award VII.
4. Optional: direct no cuff/docket, docket-only, cuff-only, both. Test quiet reach/fresh G, held/airborne/early/outside, old note priority within 2m and rooms1/2/3 preserved. Docket never writes save, comparison at **same balcony flag** byte-identical; cuff vs no cuff expected flag+dialogue difference, all other committed entitlements same, precursor six bytes unchanged. Cold retry/Continue before lift, after subdual closed case (no VII), postcase pending/skip/watch, replay retains one seal. No false shadow kill/loot in Results, genuine Results→VIII.
5. Actual Godot captures baseline/candidate at same camera yaw45°, pitch−52°, zoom16.5, 720/1080/min-max zoom/resize, Low FX + grayscale + mute: lamp true dust, gallery blocked→clear (or wrong-to-right candidate), optional docket/note (read and decline), live station false and real/next cycle, closed case after subdual, fresh open, ending/Results. Do not count concept art. Test pointer, keyboard, simulated gamepad, focus/back/modal/input leak. Human leading cues probe: ask which body and why, what the two optional records imply, what unopened wax can and can't prove. If they cannot distinguish cues without labels, visual/depth HOLD even if technical green.
6. Independent QA exact SHA: `python scripts/validate_project.py`, `python scripts/run_smokes.py`, actual VI→VII→VIII and authored negative cases. Linux qualification only, no Windows/controller/FPS/visual taste claim; owner approves taste separately. Preserve fixed-seed Lab if shared code unexpectedly touched, stop before scope creep. Capture actual elapsed human pilot data separately from simulation. Only exact approved scope may merge/push main, VII rollout after IV.

## 8. Owner decision record (30/12, 17:41 ICT)

**1. Pilot điều tra phòng cột** (A đã chốt; B chỉ lịch sử)
- [x] A. Dịch một cột hiện có để người chơi đổi góc nhìn rồi tự đối chiếu dấu gót; giữ Ma Nhãn.
- [ ] B. Giữ layout, cho kiểm chứng candidate gần nhất bằng một lần G ở gallery an toàn; live boss giữ quy tắc Ma Nhãn hiện tại.
- [ ] E. Khác hoặc kết hợp (mô tả; cần review lại scope).

Ghi chú 1: A; một pier hiện có, safe gallery; giữ Ma Nhãn/live boss, no B.

**2. Trọng tâm nhìn bằng mắt** (có thể kết hợp)
- [ ] A. Phân biệt bụi bị gạt và đế gót thật, ưu tiên contrast hình dạng cả Low/grayscale.
- [x] B. Nêu rõ ngọn đèn đổi nhịp/điểm nhìn, giúp phát hiện bằng chứng bị che; không tăng thời gian chu kỳ.
- [ ] C. Giữ visual hiện trạng ngoài thay đổi tối thiểu cần cho pilot.
- [ ] E. Khác.

Ghi chú 2: B; nhịp đèn và góc nhìn current, không đổi duration/true cue.

**3. Nhánh hồ sơ sứ giả** (có thể kết hợp; luôn optional)
- [ ] A. Giữ cả cuff/docket như cũ, cải thiện đường tiếp cận và khả năng đọc bảng.
- [x] B. Tăng rõ hai tuyến mực/cùng nơi trên chính docket và hình sáp thật ở case; không thêm giấy tờ hoặc lượt tương tác.
- [x] C. Nghiên cứu tối đa một câu ngữ cảnh từ bằng chứng hiện có (duyệt lời trước), không xác định phe chặn thư/không flag mới.
- [ ] E. Khác.

Ghi chú 3: B+C; existing ink/wax on docket/case, exact optional câu chữ chưa duyệt.

**4. Hỗ trợ khi người chơi đọc sai**
- [x] A. Chỉ dùng dấu gót và phản hồi vật lý đang có; thử lại tự nhiên ở góc khác.
- [ ] B. Nghiên cứu một gợi ý ngắn theo ngữ cảnh khi read bị cản/ngoài tầm, không nêu slot thật hoặc tự chọn target. Rà giao diện sau resize.
- [ ] C. Giữ hoàn toàn gợi ý hiện hành, đo xem pilot đã đủ rõ chưa.
- [ ] E. Khác.

Ghi chú 4: A; chỉ feedback vật lý hiện có, không new hint.

**5. Đánh giá kết quả pilot**
- [x] A. Ưu tiên người mới tự nhận ra dấu thật qua nhiều cycle/seed, bỏ G/U vẫn vượt được.
- [ ] B. Ngoài A, thu phản hồi người chơi tự diễn giải quan hệ cuff/docket/case và kiểm lời không suy luận sai.
- [ ] E. Khác.

Ghi chú 5: A; multi-seed/cycle nhận biết, no optional Gallery/Station G/U clear, mandatory Lamp/Case G retained; human separate.

**6. Duyệt bước kế tiếp**
- [x] A. Chốt các lựa chọn đã tick; OC cập nhật packet và đối chiếu IV pilot trước rollout VII; cần scope duyệt trước Dev.
- [ ] B. Xem revised paper packet trước, chưa triển khai.
- [ ] C. Tạm giữ, sửa theo ghi chú.

Ghi chú 6: A; lock/prepare after IV, review learnings before VII rollout.

**Disposition:** owner VII choices recorded, IV release/visual confirmed and post-IV scope reconciled. Bounded VII dispatch authorized per owner 6A after IV; exact dialogue wording OPEN/omit. No new save, runtime QA PASS, asset or campaign acceptance claimed by paper packet.
