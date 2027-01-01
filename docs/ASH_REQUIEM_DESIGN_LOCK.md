# ASH REQUIEM — Design Lock (Vòng 01–05)

**Ngày ghi nhận:** 2026-12-30  
**Nhánh gốc:** `design/conversation-lock-r01-r04`, tiếp nối `design/part1-playtime-audit-handoff`  
**Phạm vi:** lựa chọn trực tiếp của chủ dự án trong năm vòng brainstorm, ghi chú đã xác nhận và audit Part I.  
**Trạng thái:** decision record cho định hướng thiết kế; chưa phải implementation plan, chưa sửa code và chưa thay thế ADR đã được chấp nhận.

> Chỉ những lựa chọn và ghi chú do chủ dự án xác nhận mới được ghi là LOCKED. Những con số, phương án phân tích hoặc giả thuyết do advisor đưa ra không tự động trở thành quyết định.

## 0. Design pillars

- Thể loại: 3D Isometric Action RPG, bối cảnh hậu tận thế / dark fantasy.
- Trải nghiệm chiến đấu kết hợp cảm hứng từ **Devil May Cry, Hades và Souls**.
- Camera gameplay isometric hiện tại được giữ làm nền.
- Nhân vật điều khiển chính trong campaign là Kane; Kagari phát triển từ đối thủ thành companion.
- Xung đột trung tâm: chiến tranh giữa các thế lực thần/quỷ, con người bị biến thành lực lượng phục vụ chiến tranh.
- Phần I tập trung kết thúc chiến tranh tại Demon Realm; Heaven Realm retaliation thuộc ý tưởng Part II, không nằm trong scope triển khai hiện tại.

## 1. Design Lock 01 — Core gameplay

| ID | Quyết định | Trạng thái / ranh giới |
|---|---|---|
| R01-01 | Hybrid combat lấy cảm hứng từ DMC + Hades + Souls. | LOCKED |
| R01-02 | Stamina chỉ tiêu hao cho Dash, Dodge và Block. | LOCKED |
| R01-03 | Mật độ/số lượng enemy thay đổi theo khu vực và encounter. | LOCKED |
| R01-04 | Chết sẽ respawn và tích lũy Corruption. | LOCKED ở mức nguyên tắc; công thức và hệ quả chưa khóa. |
| R01-05 | Điều khiển di chuyển WASD kết hợp Lock-on. | LOCKED |
| R01-06 | Người chơi được chọn Difficulty. | LOCKED; chi tiết tác động từng mức để vòng sau xác định. |
| R01-07 | Thời lượng Main Story Part I mục tiêu 3–5 giờ. | LOCKED ở mức mục tiêu. |

**Chưa được xem là quyết định:** thang Corruption 0–100; penalty cụ thể khi chết; các hiệu ứng lên damage, ngoại hình, skill, dialogue hoặc ending; cơ chế cleanse; tỷ lệ phân bổ phong cách combat. Các nội dung đó vẫn cần được chọn riêng.

## 2. Design Lock 02 — Weapons, combat expression và character power

| ID | Quyết định | Trạng thái / ranh giới |
|---|---|---|
| R02-01 | Story Mode giữ tối đa hai weapon slots; vũ khí khả dụng bị giới hạn theo tiến trình Story. | LOCKED |
| R02-02 | Mở rộng combo và thêm lựa chọn cancel/follow-up tự do hơn. | LOCKED về định hướng; phạm vi cancel, cancel windows và giới hạn từng action còn cần đặc tả. |
| R02-03 | Giữ nguyên hệ thống Air Combat hiện tại. | LOCKED |
| R02-04 | Vesper thiên về Precision / Counter; Moon thiên về Armor Break / Stagger. | LOCKED về identity |
| R02-05 | Style Rank được tổng hợp ở cấp chapter và dùng để trao thưởng thành tích chapter. | LOCKED về nguyên tắc; công thức tổng hợp/reward chưa chốt. |
| R02-06 | Character skills dùng cooldown thông thường; Ultimate tiêu thụ Demon Energy. | LOCKED về mô hình tài nguyên; cách phân phối ultimate chưa chốt. |
| R02-07 | Kane không có một dạng biến hình quỷ hoàn chỉnh; sức mạnh quỷ thể hiện qua vũ khí và hiệu ứng. | LOCKED |
| R02-08 | Vũ khí và kỹ năng vũ khí được mở khóa qua việc đánh bại các Demon Lords. | LOCKED |

**Ghi chú boss rewards (làm rõ ở Vòng 03):** trong tám boss, có boss thưởng một vũ khí hoàn chỉnh; boss khác mở một weapon skill/technique cụ thể. Không mặc định tám boss tương ứng tám vũ khí. Bản đồ phân bổ phần thưởng theo boss chưa được chọn.

**Ràng buộc đang tồn tại trong code:** combo cancel hiện được author theo từng action; chưa có universal cancel-all. Mở rộng theo R02-02 cần giữ ranh giới rõ ràng và đánh giá ảnh hưởng tới [Gameplay Contract](GAMEPLAY_CONTRACT.md), không tự hiểu là mọi đòn đều cancel được sang mọi đòn.

## 3. Design Lock 03 — Progression, Skill Tree, Weapon Mastery

| ID | Quyết định | Trạng thái / ranh giới |
|---|---|---|
| R03-01 | Một số Boss mở khóa weapon hoàn chỉnh; một số Boss mở khóa weapon skill/technique. | LOCKED |
| R03-02 | Không có Character Level. | LOCKED |
| R03-03 | Skill Tree hiện tại chỉ là lớp Passive; Active Skills / weapon skills nằm ở hệ thống riêng. | LOCKED |
| R03-04 | Cinders dùng để mua/nâng Passive và Weapon Upgrades. | LOCKED |
| R03-05 | Weapon Mastery tăng thông qua việc sử dụng vũ khí thực tế và mở weapon techniques. | LOCKED |
| R03-06 | Mỗi vũ khí có bộ Active Skills riêng; đổi vũ khí sẽ đổi bộ Active Skills tương ứng. | LOCKED |
| R03-07 | Không tăng trực tiếp chỉ số nhân vật bằng Character Level. | LOCKED |
| R03-08 | Respec hoàn lại 70% chi phí Cinders. | LOCKED |
| R03-09 | Weapon Mastery và Boss rewards/unlocks là tiến trình đã mở khóa, không bị mất khi respec. | LOCKED |

### Clarification từ chủ dự án

- Passive có thể tăng damage, defense và các thông số vận hành khác. Đây vẫn là **passive tuning**, không phải tạo Active Skill, move mới hay moveset mới.
- “Không tăng trực tiếp chỉ số nhân vật” có nghĩa không có Character Level tự tăng chỉ số. Nó không phủ định passive modifier được mua trong Skill Tree.
- Respec 70% không xóa Boss unlocks hoặc Weapon Mastery.
- Cinders phải được cân bằng chặt: không để chỉ farm vài lượt là mở hết Skill Tree và Weapon Upgrades. Chưa chốt con số income, cost hoặc số run mục tiêu; không tự động tăng payout chỉ vì có thêm nơi tiêu Cinders.

### Các câu hỏi còn mở

1. 70% refund áp dụng chính xác cho full-tree respec, refund từng node, hay cả Weapon Upgrade refund.
2. Giá/cost curve của Passive và Weapon Upgrades; mục tiêu số lượt chơi để mở hết.
3. Weapon Mastery XP curve và danh sách technique theo từng vũ khí.
4. Cách chia Demon Energy Ultimate giữa hệ nhân vật và weapon-specific skill sets.

## 4. Design Lock 04 — Kagari companion

| ID | Quyết định | Trạng thái / ranh giới |
|---|---|---|
| R04-01 | Kagari là Ranged Support, sử dụng cung và có mức sát thương thấp. | LOCKED |
| R04-02 | Kagari có Autonomous AI, tự chọn mục tiêu và kỹ năng. | LOCKED |
| R04-03 | Một nút lệnh theo ngữ cảnh. | LOCKED |
| R04-04 | Roi có vai trò kéo mục tiêu về phía Kane/Kagari. | LOCKED |
| R04-05 | Cung có thể gây sát thương trực tiếp từ xa. | LOCKED; damage/credit rules chưa chốt. |
| R04-06 | Time Stop là local time domain; hiệu quả dựa theo enemy class, resistance và thời lượng hữu hạn. | LOCKED về mô hình |
| R04-07 | Giữ cooldown hiện tại; Soul Offering rút ngắn thời gian hồi. | LOCKED về mô hình |
| R04-08 | Kagari không mất HP, nhưng đòn đánh của địch có thể interrupt hành động của cô. | LOCKED |
| R04-09 | Bond giữa Kane và Kagari mở thêm skill/synergy. | LOCKED |

### Phân định với implementation hiện tại

- Companion trong Morthis đã có contextual command, Still Zone, Pull và Soul Offering.
- ADR-0029 là luật **riêng cho chương Morthis hiện tại**: Kagari không gây HP damage, không nhận kill/style/soul credit, không có collider/hurtbox và không thể bị target.
- Design Lock R04 mô tả hướng companion cấp toàn game. Các chương ngoài Morthis có thể mở rộng theo lựa chọn này; không tự sửa hoặc xóa các quy tắc Morthis đã được chấp nhận.
- Cung gây damage, interrupt và autonomous combat AI cần đặc tả riêng trước khi triển khai. Cần quyết định thêm cách tính kill credit, Style, soul và interaction với Kane.
- Bản đặc tả và triển khai **PROVISIONAL** cho các chương sau Morthis (chờ owner chốt): [ADR-0030](adr/0030-kagari-companion-after-morthis.md).

### Clarification — điều khiển Kagari và NG+

Khi hỏi hình thức điều khiển hai nhân vật sau khi hồi sinh Kagari, chủ dự án chọn E (Khác): “Mở khi New game+, và có thể đi lại từ đầu game.” **LOCKED** ở mức thời điểm mở NG+ và cho phép đi lại từ đầu; first-clear vẫn Kane với Kagari theo vai trò từng chương. **OPEN**: chọn Kagari riêng, đổi qua lại, Tag hoặc campaign riêng; E không xác nhận B/C/D. `CampaignBook.new_game_plus_available()` / `start_new_game_plus()` đã có gate hoàn thành Part I và quay Veyr, nhưng đó không phải bằng chứng đã có kiểu điều khiển Kagari qua toàn campaign. Không triển khai trong expansion pilot.

Tham chiếu: [ADR-0029 — Morthis Chapter and Companion](adr/0029-morthis-chapter-and-companion.md), [Morthis plan](campaign/morthis-r01/PLAN.md).

## 5. Những điểm phải giữ tách biệt

1. **Story unlock vs Lab loadout:** Lab hiện có lựa chọn loadout riêng; Story cần giới hạn theo chapter progression mà không làm mất loadout Lab đã lưu.
2. **Boss unlock vs Weapon Mastery:** boss là nguồn mở khóa nền tảng (vũ khí/technique cụ thể); mastery là tiến trình riêng tăng qua sử dụng.
3. **Passive vs Active:** Skill Tree không tạo move/active skill; các bộ Active Skill theo vũ khí thuộc hệ thống riêng.
4. **Character Level vs passive stats:** không có level-up stat growth; passive vẫn được phép tác động thông số.
5. **Game-wide Kagari vs Morthis:** companion toàn game có thể mở rộng, trong khi luật Morthis hiện tại tiếp tục được bảo toàn.
6. **Currency sink vs currency income:** thêm Weapon Upgrade không có nghĩa phải tăng lượng Cinders nhận được; economy cần được đo lại.

## 6. Implementation snapshot được kiểm tra khi ghi nhận

Đây là ghi chú đối chiếu, không phải yêu cầu sửa ngay:

- Weapon registry hiện chứa Katana/Vesper, Gauntlets/Moon, Twin Blades/Ember & Rime, Chain Whip/Mars và Bow/Jupiter; default loadout là Katana + Gauntlets. Registry hiện chưa thể hiện đầy đủ boss/chapter unlock progression.
- Weapon loadout có hai slot và hỗ trợ switch buffer/cancel theo action phase.
- Style Meter hiện có rank D/C/B/A/S/SS và settlement theo run; chapter aggregation/reward chưa được mô tả ở hệ thống hiện tại.
- Character kit hiện có cooldown framework. Kagari có Sigil Ward; Kane có Stilled Breath/Issen synergy. Demon Energy ultimate chưa thấy được xác định hoàn chỉnh trong kit hiện tại.
- Skill Tree đang là data-driven passive tuning; ADR-0027 xác định đây là lớp stat bổ sung chứ không tự thêm moves/weapons/mechanics.
- Mastery tracker hiện tại là Edge/Vigil/Pyre theo hành vi trong run; đây chưa phải Weapon Mastery vĩnh viễn theo từng vũ khí được chọn ở R03.
- Cinders banking hiện có quy tắc riêng và cap; cần đối chiếu lại economy khi thiết kế Weapon Upgrade. Không tự thay multiplier/cap ở bước ghi nhận này.

## 7. Source of truth và quy trình cập nhật

- Tài liệu này lưu quyết định brainstorm R01–R05 để các vòng sau không hỏi lại hoặc vô tình làm mất lựa chọn.
- Khi có lựa chọn mới, cập nhật đúng mục và ghi rõ quyết định nào bị supersede; không xóa lịch sử.
- Nội dung trong tài liệu này chưa tự động sửa code, gameplay contract hay ADR. Thay đổi hệ thống được bảo vệ vẫn phải đi qua quy trình ADR/owner approval của repo.
- Khi có xung đột giữa ghi chú brainstorm và code/ADR hiện hành, báo rõ xung đột và phạm vi; không âm thầm chọn một phía.
- Design Lock là định hướng gameplay/story cấp game; ADR và contract hiện tại vẫn quyết định implementation cho đến khi được cập nhật và chấp nhận chính thức.

## 8. Current next step

Vòng 05 đã hoàn tất. R06 Corruption tạm hoãn. OC + Advisor hoàn thành audit nguồn/bằng chứng; chủ dự án duyệt kế hoạch cấp cao/team và yêu cầu đưa docs vào main trước. Chủ dự án sau đó chọn trình tự “IV trước rồi tới VII được chứ” (30/12, 17:03 ICT). **LOCKED về thứ tự rollout:** IV Bragor trước, VII Nocthar sau. Lúc 17:09 ICT chủ dự án yêu cầu “ở dot làm hơi chậm nên mày làm song song đi”; OC tổ chức soạn song song hai paper packet trong giai đoạn chờ duyệt, không thay thứ tự tích hợp hoặc suy diễn duyệt code. **LOCKED IV pilot (17:14 ICT):** 1A collider giá phôi thấp, 2B đọc/ngắt Riveter ưu tiên (giữ cả hai lối counterplay), 3B+C cải thiện tương phản tray hiện có + đề xuất ≤1 câu chưa duyệt chữ, 4B existing props lạnh/dập/tôi (không thêm animated seam), 5B natural first clear optional vừa phải, main-only riêng, bỏ menu/idle, 6A build IV trong scope đã xác minh. Xem [implementation plan](superpowers/plans/2026-12-30-bragor-iv-pilot.md). **LOCKED VII pilot (17:41 ICT):** 1A dịch một cột Gallery hiện có, giữ Ma Nhãn và boss; 2B làm rõ nhịp đèn/điểm nhìn hiện có (không kéo dài); 3B+C cải thiện ink/wax trên docket/case cũ, ≤1 câu đề xuất exact words OPEN; 4A phản hồi vật lý hiện có, không hint mới; 5A nhận biết thân thật đa seed/cycle, đường không G/U vẫn hợp lệ; 6A chốt/chuẩn bị, review kết quả IV trước rollout VII. [VII executable plan](superpowers/plans/2026-12-30-nocthar-vii-pilot.md). **OPEN:** exact câu thoại của IV/VII, visual acceptance và human time/difficulty. VII production HOLD tới khi IV được duyệt release/visual và đối chiếu scope; không chạy code VII lúc này. Xem [paper pilot IV](campaign/part1-depth/BRAGOR_IV_PILOT_PACKET.md) và [paper pilot VII](campaign/part1-depth/NOCTHAR_VII_PILOT_PACKET.md). Xem [audit và delivery gates](campaign/PART_I_CONTENT_DEPTH_AUDIT_AND_DELIVERY.md). Câu hỏi phải ở dạng checklist; mỗi câu có ô ghi chú riêng; cho phép tick nhiều phương án khi chủ dự án muốn kết hợp lựa chọn. Không hỏi lại quyết định đã khóa.

## 9. Design Lock 05 — Monster & Boss Design

| ID | Quyết định | Trạng thái / ranh giới |
|---|---|---|
| R05-01 | Quân đoàn quỷ có một cấu trúc thống nhất; đồng thời mỗi Demon Lord có lực lượng/đội quân riêng. | LOCKED theo hai lựa chọn A + C; cách tổ chức chỉ huy và quan hệ giữa các lực lượng chưa chốt. |
| R05-02 | Roster tăng dần theo tiến trình Demon Lord; càng về cuối càng đa dạng. | LOCKED |
| R05-03 | Quái phối hợp theo cặp: một loại ép vị trí, loại kia khai thác sơ hở. | LOCKED |
| R05-04 | Mỗi archetype có kháng/nhược điểm riêng với một số vũ khí hoặc trạng thái. | LOCKED về nguyên tắc; ma trận cụ thể chưa chốt. |
| R05-05 | Có một số Mini-boss cố định trong các khu vực. | LOCKED về sự hiện diện; số lượng, vị trí và phần thưởng chưa chốt. |
| R05-06 | Mỗi boss có cơ chế đặc trưng mới; đồng thời hệ thống boss có thể kết hợp cơ chế đã học và kiểm tra cách sử dụng vũ khí. | LOCKED theo A + D; bảng phân phối cơ chế theo từng boss chưa chốt. |
| R05-07 | Difficulty điều chỉnh HP, damage, tốc độ, telegraph, recovery và độ nguy hiểm của đòn (telegraph phải tuân Gameplay Contract §9 hiện hành: pose/vũ khí; không khôi phục warning icon/flashes/attack-area graphics). | LOCKED theo A + B; không bao gồm thay đổi composition/AI đội hình ở lựa chọn hiện tại. |
| R05-08 | Có thể rematch boss từ Hub với thông số campaign gốc. | LOCKED về rematch; Hub chưa có implementation được xác nhận, vị trí/UX và cách mở màn rematch chưa chốt. |

### Clarification — Part I

Theo campaign structure và nội dung tích hợp trên `main`, Part I gồm tám vùng/ấn theo thứ tự:

1. I — Veyr
2. II — Garden (Kagari)
3. III — Morthis
4. IV — Foundry (Bragor)
5. V — Nerissa
6. VI — Gharoth
7. VII — Nocthar
8. VIII — Azrakar
9. Finale — Throne / Malachar (trận thứ chín, không có ấn IX)

Sau trận Malachar còn có mệnh lệnh rút quân, mở Nôi từ bên trong và epilogue; đó là điểm kết Part I.

Evidence: [STORY_AND_ENCOUNTERS.md](campaign/endgame-r01/STORY_AND_ENCOUNTERS.md), [THRONE.md](campaign/endgame-r01/THRONE.md), [PR #106 — Part I integration](https://github.com/rua-den/ash-requiem/pull/106). PR #106 đã merge; body ghi nhận lượt journey hồ sơ trắng đạt FINAL_VERIFIED 15/15, đủ tám ấn, Malachar, explicit withdrawal order và ending plates. Đây là bằng chứng tích hợp/kiểm thử campaign, không thay thế nghiệm thu thẩm mỹ, Windows, tay cầm vật lý, FPS phần cứng hay thử nghiệm người chơi.

`README.md` ở main vẫn mô tả build 0.8.6 với Campaign từ Veyr tới Morthis; thông tin đó cũ hơn các ghi nhận tích hợp Part I sau này. Không dùng riêng README để suy ra giới hạn nội dung hiện tại.

### Các ranh giới và câu hỏi còn mở từ Vòng 05

1. **Unified army + Lord-specific armies:** tạm ghi nhận như một quân đoàn thống nhất có các lực lượng chuyên biệt dưới từng Demon Lord. Chưa chốt cơ cấu chỉ huy, lòng trung thành và quan hệ đồng minh/cạnh tranh giữa các Lord.
2. **Roster scaling:** chưa chốt số archetype độc quyền mỗi vùng, tần suất giới thiệu, hoặc cách tận dụng lại biến thể cũ.
3. **Pair coordination:** code hiện có bounded coordination/director và nhiều archetype có vai trò riêng. Thiết kế phối hợp theo cặp cần tôn trọng telegraph rõ, không tạo simultaneous attacks không đọc được.
4. **Resistance table:** chưa xác định từng vũ khí/status có kháng/nhược điểm với loại quái nào; tránh biến nó thành bắt buộc đổi vũ khí nếu chưa có tín hiệu dạy rõ.
5. **Mini-boss:** chưa chốt một số lượng cụ thể, liệu mỗi mini-boss có reward/permanent unlock hay chỉ là encounter set-piece.
6. **Boss matrix:** tám Lord có tám identity; chưa gán rõ mechanic mới, cơ chế tái sử dụng và weapon mastery test nào cho từng boss.
7. **Difficulty:** chỉ khóa các biến số HP/damage/speed/telegraph/recovery/danger; chưa chọn con số, scaling curve hoặc accessibility guardrails.
8. **Boss Rematch Hub:** Hub chưa phải một hệ thống đã được xác nhận trong implementation hiện tại. Cần làm rõ Hub là khu vực in-world hay một màn menu/terminal; rematch không được cấp lại seal, boss reward hay progression payout không chủ đích.

### Snapshot code được đối chiếu cho Vòng 05

Roster hiện tại đã có Grunt, Caster, Elite, Lancer, Burster, Assassin, Chainbearer cùng các biến thể campaign-specific. Boss/chapter encounter hiện có nhiều cơ chế chuyên biệt: Kagari (ba phase), Morthis (puppet strings/knot gates), Bragor (armor plates/hammer/chain), Nerissa (reflection/exposure), Gharoth (feeders/cart), Nocthar (real body among projections), Azrakar (paired stone hands/surrender-cover), Malachar (human/true-form local ward and final order). Vòng 05 mở rộng định hướng chung, không phủ nhận các encounter riêng đã có.

Tham chiếu code: `game/enemy/grunt.gd`, `game/enemy/caster/caster.gd`, `game/enemy/elite.gd`, `game/enemy/lancer/lancer.gd`, `game/enemy/burster/burster.gd`, `game/enemy/chainbearer/chainbearer.gd`, và các thư mục `game/campaign/<region>/boss/`.



## 10. Part I scope and playtime audit

### 10.1 Story scope currently represented in the repository

Part I is no longer only Veyr → Garden → Morthis. The current campaign/story structure on `main` is:

1. I — Veyr
2. II — Garden (Kagari)
3. III — Morthis
4. IV — Foundry / Bragor
5. V — Nerissa
6. VI — Gharoth
7. VII — Nocthar
8. VIII — Azrakar
9. Finale — Throne / Malachar, the ninth fight but **no ninth seal**

The ending continues after Malachar's defeat: the player must separately issue the withdrawal order, the Cradle opens from the inside, both sides evacuate their wounded, Tur takes leave, and the two-apple epilogue completes Part I. Part II / Heaven's retaliation is not part of the current Part I deliverable and must not be silently added to this scope.

Canonical story order: [STORY_AND_ENCOUNTERS.md](campaign/endgame-r01/STORY_AND_ENCOUNTERS.md) and [THRONE.md](campaign/endgame-r01/THRONE.md).

### 10.2 Playtime target and evidence

**Existing owner Design Lock R01-07:** Main Story Part I target duration is **3–5 hours**. This remains the target; it has not been superseded.

The current repository does **not** contain a complete human end-to-end timing study proving that target. The best current timing evidence is deterministic bot traversal at 60 simulation ticks per second. The measurements below are not human playtime:

| Chapter | Observed bot evidence | Approx. simulation time |
|---|---:|---:|
| I — Veyr | 12,134 ticks on primary A route; alternate B route 13,083 ticks; frozen A has 11 distinct groups Map 1 + 6 Map 2, 18 fight entries with retry | 202.2 s (3m 22s) |
| II — Garden | 259.8 s primary U path; alternate D path 228.5 s | 259.8 s (4m 20s) |
| III — Morthis | 176.6 s | 176.6 s (2m 57s) |
| IV — Bragor | 2,846 ticks; frozen carried-profile handoff | 47.4 s |
| V — Nerissa | 1,811 ticks | 30.2 s |
| VI — Gharoth | 2,224 ticks | 37.1 s |
| VII — Nocthar | 1,685 ticks | 28.1 s |
| VIII — Azrakar | Surrender at 1,268 ticks, then checkpoint resume/rescue at 1,160 ticks | 40.5 s across two separate processes |

The arithmetic sum of those chapter observations is approximately **821.9 seconds / 13m 42s through Seal VIII**, before the Throne finale. This is a diagnostic sum across authored bot/test segments, not a continuous stopwatch measurement and not a human completion time. It includes the observed Azrakar surrender/checkpoint-rescue sequence; the chapters were not all timed in one uninterrupted process. The Throne has separately measured boss/ward/order/epilogue events (including a 4.5-second quiet apple beat), but no authoritative aggregate player-duration measurement. The bot's full direct route is therefore on the order of **14–15 minutes**, not a validated player estimate.

Do not mistake either of these process durations for gameplay length:
- The frozen Linux acceptance's 15 processes summed to 242.945 seconds of wall time, excluding a 32.639-second editor import.
- A separate OC native run recorded 735.54 seconds of wall time for its 15 processes and native frame capture.

Both are test-run wall time under automation, not the amount of time a person spends playing.

### 10.3 Provisional planning estimate, not a measured result

Until fresh-player timing exists, **20–40 minutes** is only a low-confidence planning estimate for a first-time player following the current mandatory route, allowing extra time for reading, learning, navigating and occasional retries. It is not a user-test result and should not be presented as a verified completion time. Optional exploration and replay are not fully represented in the bot route and may add time.

The gap between this provisional current-content estimate and the locked **3–5 hour** target is substantial. Do not solve it by merely inflating enemy HP, repeating packs or adding simultaneous attacks. The existing OC-15 review explicitly flags that I–III are about 203/260/177 simulated seconds, while many later rooms are only 30–49 seconds and their ending cards can be static. It calls for meaningful traversal, optional memorable story stakes and route connections, while preserving readability and not forcing optional content.

Before changing the target, obtain first-time human play data from clean profiles. Record active play time separately from menu time, paused time, reading time, cutscene time, retries and optional exploration. Include route/seed, deaths, retries, difficulty, optional branches/chests, and whether dialogue/cutscenes were watched or skipped. At least several first-time players and one experienced replay are needed to form a useful range. Do not use bot fixed-FPS seconds, CI wall time or process sums as a substitute.

Evidence:
- [OC Critical Playtest — OC-15 pacing/level variation](campaign/endgame-r01/OC_CRITICAL_PLAYTEST.md)
- [Part I frozen Linux journey](../tests/tools/part1_journey/evidence/FROZEN_LINUX.md)
- [Part I journey method and limits](../tests/tools/part1_journey/README.md)
- [Sprint 17–20](campaign/endgame-r01/SPRINT_17_20.md), [Sprint 21–24](campaign/endgame-r01/SPRINT_21_24.md), [Sprint 25–28](campaign/endgame-r01/SPRINT_25_28.md)

### 10.4 Separate modes and stale planning material

- Combat Lab and Endless are replayable non-story modes, so the overall game has no single finite total runtime. A story playtime estimate must be reported separately from those modes.
- [NEXT_FEATURES_VI.md](NEXT_FEATURES_VI.md) proposes an M2b roguelite-style run of **15–20 minutes**. That is one proposed run in a separate mode, not the length of Part I, and it must not be reported as an approved/implemented Part I runtime.
- [LONG_TERM_ROADMAP.md](LONG_TERM_ROADMAP.md) is explicitly a draft pending owner review/ADR. Its agent-assisted working-day estimates are production estimates, not player playtime.
- [PROJECT_CHARTER.md](PROJECT_CHARTER.md) and [PROJECT_STATUS.json](PROJECT_STATUS.json) still describe the protected Combat Lab v1 / P7 gate. They do not by themselves certify the full story campaign or release readiness.
- The root [README.md](../README.md) still says version 0.8.6 and describes the early Veyr/Garden/Morthis state. The later `NEXT_SESSION.md`, Sprint 25–28 and integrated campaign evidence are newer. Treat the README and the 26 Dec `DOT_HANDOFF.md` starting-state counts as historical/stale where they conflict with later commits.

**Current status:** the story architecture reaches the Part I ending and has a bot-verified progression path, but campaign length remains an open quality/design issue. Keep R01-07's 3–5 hour target visible until the owner explicitly revises it.
