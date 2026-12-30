# ASH REQUIEM — Design Lock (Vòng 01–04)

**Ngày ghi nhận:** 2026-12-30  
**Nhánh lưu trữ:** `design/conversation-lock-r01-r04`  
**Phạm vi:** các lựa chọn trực tiếp của chủ dự án trong bốn vòng brainstorm.  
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

- Tài liệu này lưu quyết định brainstorm R01–R04 để các vòng sau không hỏi lại hoặc vô tình làm mất lựa chọn.
- Khi có lựa chọn mới, cập nhật đúng mục và ghi rõ quyết định nào bị supersede; không xóa lịch sử.
- Nội dung trong tài liệu này chưa tự động sửa code, gameplay contract hay ADR. Thay đổi hệ thống được bảo vệ vẫn phải đi qua quy trình ADR/owner approval của repo.
- Khi có xung đột giữa ghi chú brainstorm và code/ADR hiện hành, báo rõ xung đột và phạm vi; không âm thầm chọn một phía.
- Design Lock là định hướng gameplay/story cấp game; ADR và contract hiện tại vẫn quyết định implementation cho đến khi được cập nhật và chấp nhận chính thức.

## 8. Current next step

Tiếp tục vòng brainstorm tiếp theo về Monster & Boss Design. Các câu hỏi cần được trình bày dạng checklist, mỗi câu có một ô ghi chú riêng để chủ dự án có thể chọn một hoặc nhiều phương án và bổ sung ràng buộc. Chưa có quyết định nào của Vòng 05 trong tài liệu này.
