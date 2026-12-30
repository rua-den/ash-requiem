# ASH REQUIEM — Handoff mở thread mới

**Codex takeover 30/12, 20:16 ICT:** [short exact Codex handoff](campaign/part1-depth/CODEX_HANDOFF_2026-12-30.md) supersedes the execution-status portions of this historical document. IV released main `d1fe12c`; VII exact product `a1bbbce` native + hosted canonical 258/258 PASS, work `ca3e42d` evidence, draft PR108. Owner visual VII PENDING; no VII main runtime, no additional code. Dot lanes ended. Read the short handoff first.

**Execution update 30/12, 18:44 ICT:** IV bounded pilot technical + owner visual gates passed; [exact execution receipt](campaign/part1-depth/evidence/bragor-iv/IV_PILOT_EXECUTION.md). No claim 3–5h, human comprehension, Windows/real hardware/FPS/export; 3C dialogue wording remains OPEN. IV release verified at `d1fe12c89091fe64c0073d658bf593a8076bda28`; [VII post-IV reconciliation](superpowers/plans/2026-12-30-nocthar-vii-pilot.md) confirms same owner choices and bounded dispatch. Historical chronology below preserved; VII implementation now authorized within exact reviewed local leases, not QA PASS.

**Ngày:** 2026-12-30  
**Mục đích:** tiếp tục brainstorm/game direction mà không mất các quyết định đã chốt. Cập nhật 30/12: owner duyệt high-level plan/team, yêu cầu đưa docs vào `main` trước và merge/push các bước đã được duyệt; đây chưa phải lệnh code cụ thể.

## 1. Bắt đầu từ đâu

- Repo: `rua-den/ash-requiem`
- Design branch: `design/part1-playtime-audit-handoff`
- Design Lock: [`docs/ASH_REQUIEM_DESIGN_LOCK.md`](ASH_REQUIEM_DESIGN_LOCK.md)
- Handoff này: [`docs/ASH_REQUIEM_THREAD_HANDOFF_2026-12-30.md`](ASH_REQUIEM_THREAD_HANDOFF_2026-12-30.md)
- **Plan mới — Part I Content Depth & Campaign Expansion:** [`docs/campaign/PART_I_CONTENT_DEPTH_PLAN.md`](campaign/PART_I_CONTENT_DEPTH_PLAN.md). Đây là working proposal để audit/mở rộng chiều sâu cả tám vùng và Finale, có playtime envelope giả thuyết và brief cho independent agent review. **Không phải owner decision / Design Lock.**
- **Stage A + delivery gates:** [`docs/campaign/PART_I_CONTENT_DEPTH_AUDIT_AND_DELIVERY.md`](campaign/PART_I_CONTENT_DEPTH_AUDIT_AND_DELIVERY.md): OC + Advisor đã audit nguồn/bằng chứng đủ 8 chương + Finale. Plan/team được chủ dự án duyệt; owner chọn IV Bragor trước rồi VII Nocthar (30/12, 17:03 ICT). Owner yêu cầu làm song song lúc 17:09 ICT; soạn [paper packet IV](campaign/part1-depth/BRAGOR_IV_PILOT_PACKET.md) và [paper packet VII](campaign/part1-depth/NOCTHAR_VII_PILOT_PACKET.md) song song trong thời gian chờ lựa chọn, rollout IV rồi VII. IV đã được owner trả lời `1A/2B/3B+C/4B/5B/6A` 17:14 ICT và duyệt build scope pilot sau xác minh. [Implementation plan](superpowers/plans/2026-12-30-bragor-iv-pilot.md). Câu thoại thêm IV chưa duyệt. VII owner trả lời `1A/2B/3B+C/4A/5A/6A` 17:41 ICT; [plan VII](superpowers/plans/2026-12-30-nocthar-vii-pilot.md) chuẩn bị song song. VII chưa triển khai cho tới IV release/visual + review bài học/owner scope; câu chữ thêm VII còn OPEN.
- Base source được xác minh khi audit lại: `main` tại `84e45f4274d108b39ded6c875e0c8d4350cabd4e`, sau game R09C `f80a9a86` chỉ đổi NEXT_SESSION. Đọc lại HEAD trước mỗi đợt tiếp theo, không áp baseline này vĩnh viễn.
- Design Lock đã chứa R01–R05 và audit thời lượng Part I. Handoff này là hướng dẫn tiếp tục hội thoại.

**Nguồn sự thật cho lựa chọn người dùng là Design Lock.** Đọc file này trước khi hỏi bất kỳ câu nào. Không hỏi lại những nội dung đã LOCKED. Plan Content Depth bổ sung hướng nghiên cứu, không thay thế các lựa chọn của chủ dự án.

## 2. Quy trình brainstorm bắt buộc

Người dùng muốn làm Game Director/Advisor theo cách hỏi rồi để họ quyết định. Advisor có thể phân tích trade-off, tìm mâu thuẫn và chỉ ra rủi ro, nhưng **không tự chọn hoặc đánh dấu phương án được khuyên dùng**.

Cho mỗi vòng:
1. Đọc Design Lock, ADR, contract, source code và các plan hiện tại trước khi viết câu hỏi. Không hỏi lại một tính năng đã tồn tại hoặc quyết định đã chốt.
2. Đưa 5–10 câu hỏi dạng checkbox. Mỗi câu phải có **một ô note riêng**. Cho phép tick nhiều đáp án ở một câu khi có thể kết hợp; giữ tùy chọn E/Khác khi phù hợp.
3. Không tô đậm, gắn badge hoặc ghi “recommended/best” cho đáp án. Không chọn thay người dùng.
4. Sau khi có câu trả lời: phân tích lựa chọn, kiểm tra xung đột với code/ADR/plan, ghi rõ LOCKED / OPEN / CONFLICT; không âm thầm tự giải quyết conflict.
5. Cập nhật tài liệu thiết kế liên quan trên GitHub và **commit/push sau mỗi vòng đã trả lời**. Xác minh file và commit trên branch trước khi chuyển vòng kế.
6. Chỉ thay đổi tài liệu trong workflow brainstorm. Không code, không gọi agents, không sửa project files/production ADR hoặc merge vào `main` trừ khi chủ dự án yêu cầu riêng.

Ngôn ngữ hội thoại: tiếng Việt, thân mật. Người dùng không muốn phải nhắc lại câu hỏi đã trả lời.

## 3. Các quyết định đã khóa

Đọc đầy đủ bảng và ranh giới ở Design Lock. Tóm tắt để định hướng:

### R01 — Core gameplay
- Hybrid combat lấy cảm hứng DMC / Hades / Souls.
- Stamina chỉ dùng Dash / Dodge / Block.
- Số lượng enemy phụ thuộc khu vực/encounter.
- Chết respawn và tích lũy Corruption.
- WASD + Lock-on; có lựa chọn Difficulty.
- Main Story Part I target 3–5 giờ.

### R02 — Weapons / combat
- Story Mode tối đa hai weapon slots; vũ khí mở theo Story progression.
- Combo mở rộng hơn, thêm cancel/follow-up; chưa có nghĩa là cancel tự do mọi đòn.
- Giữ Air Combat hiện tại.
- Vesper = Precision / Counter; Moon = Armor Break / Stagger.
- Style Rank tổng hợp theo chapter.
- Character Skill dùng cooldown; Ultimate tiêu Demon Energy.
- Kane không có dạng biến hình quỷ đầy đủ.
- Vũ khí và kỹ năng vũ khí mở qua tám Demon Lords.

### R03 — Progression
- Có boss thưởng vũ khí hoàn chỉnh, có boss mở weapon skill/technique.
- Không có Character Level.
- Skill Tree chỉ là Passive; Passive có thể tăng damage/defense và thông số vận hành, không tạo Active Skill/move mới.
- Cinders mua Passive và Weapon Upgrade.
- Weapon Mastery tăng qua sử dụng vũ khí thực tế, mở technique.
- Active Skill set riêng theo weapon đang trang bị.
- Không có stat growth trực tiếp theo Character Level.
- Respec hoàn 70% Cinders.
- Weapon Mastery và Boss unlocks là tiến trình đã mở khóa, không mất khi respec.
- Cinders economy không được cho phép farm vài lượt là max hết. Không tự tăng income chỉ vì có thêm currency sink.

### R04 — Kagari companion
- Ranged Support bằng cung, damage thấp; autonomous AI.
- Một nút lệnh theo ngữ cảnh.
- Roi kéo mục tiêu.
- Cung gây sát thương từ xa.
- Time Stop là local time domain tùy enemy class/resistance/duration.
- Soul Offering rút ngắn cooldown.
- Kagari không mất HP nhưng hành động có thể bị interrupt.
- Bond Kane–Kagari mở skill/synergy.
- Chủ dự án chọn E cho câu hỏi kiểu điều khiển hai nhân vật: “Mở khi New game+, và có thể đi lại từ đầu game.” Chỉ khóa thời điểm NG+ và đi lại từ đầu; chưa chọn switching/tag/campaign riêng. First-clear vẫn Kane, Kagari chỉ theo vai trò chapter.

**Boundary:** ADR-0029 cho Morthis vẫn giữ nguyên: Kagari ở Morthis không gây HP damage/credit, không có hurtbox/collider và không thể bị target. R04 là hướng mở rộng companion toàn game, không sửa ngầm chapter III.

### R05 — Monster & Boss Design
- Một quân đoàn quỷ thống nhất, đồng thời mỗi Demon Lord có lực lượng riêng (A+C).
- Roster tăng dần theo từng Demon Lord.
- Quái phối hợp theo cặp: một loại ép vị trí, loại kia khai thác sơ hở.
- Mỗi archetype có kháng/nhược điểm riêng theo vũ khí/trạng thái.
- Có một số Mini-boss cố định trong khu vực.
- Mỗi boss có mechanic đặc trưng mới, đồng thời có thể phối hợp mechanic cũ và kiểm tra weapon skills (A+D).
- Difficulty thay đổi HP/damage/speed cùng telegraph/recovery/độ nguy hiểm (A+B).
- Có Boss Rematch từ Hub, thông số campaign gốc.

R05 chưa khóa chi tiết: cơ cấu quân đoàn; số lượng archetype mới; ma trận resistance; số Mini-boss; phần thưởng Mini-boss; mechanic theo từng Lord; Difficulty numbers; Hub UX và rule ngăn nhận lại seal/reward.

## 4. Part I hiện tại — nội dung và tình trạng

Part I không còn chỉ là Veyr, Garden, Morthis. Current campaign story order:
1. I — Veyr
2. II — Garden (Kagari)
3. III — Morthis
4. IV — Foundry / Bragor
5. V — Nerissa
6. VI — Gharoth
7. VII — Nocthar
8. VIII — Azrakar
9. Finale — Throne / Malachar (trận thứ chín, không có ấn IX)

Sau khi thắng Malachar, người chơi còn phải tự ra lệnh rút quân; hai phía đưa người bị thương về; Cradle mở từ bên trong; Tur từ biệt; epilogue là hai quả táo. Part II / Heaven retaliation để riêng, không thêm vào scope Part I.

[`STORY_AND_ENCOUNTERS.md`](campaign/endgame-r01/STORY_AND_ENCOUNTERS.md) là encounter/story sequence; [`THRONE.md`](campaign/endgame-r01/THRONE.md) là finale. PR [#106](https://github.com/rua-den/ash-requiem/pull/106) đã merge và báo cáo journey 15/15 process, tám seals, Malachar, explicit withdrawal order và ending. Đây là test/continuity evidence; nó không phải xác nhận Windows, tay cầm vật lý, phần cứng/FPS, chất lượng audio hay final art.

## 5. Part I playtime — kết luận của audit 30/12

### Mục tiêu vs bằng chứng

- R01-07 giữ target **3–5 giờ** cho Main Story Part I.
- Bot fixed 60 Hz: số đo từng chapter cho tổng **khoảng 13m42s tới hết Seal VIII**, chưa cộng finale. Khi cộng các sự kiện finale được đo riêng, đường bot tối thiểu ở khoảng **14–15 phút**. Đây là phép cộng test segments, không phải stopwatch liên tục và không phải thời lượng người chơi.
- Veyr ~202s; Garden 259.8s (alternate 228.5s); Morthis 176.6s; Bragor 47.4s (frozen carried handoff 2.846 ticks); Nerissa 30.2s; Gharoth 37.1s; Nocthar 28.1s; Azrakar 40.5s across surrender + checkpoint-rescue processes. Chi tiết ở Design Lock §10.
- OC-15 đã gắn cờ pacing: I/II/III khoảng 203/260/177 sim seconds, còn nhiều room IV–VIII chỉ khoảng 30–49s; corridor/ending card lặp, thiếu traversal/story stakes/route variety.
- Provisional planning estimate cho first-time player hiện tại: **20–40 phút**, confidence thấp, chưa có người chơi thật đi từ profile trắng đến end. Không trình bày con số này như fact/test result.
- Target 3–5h vẫn LOCKED; hiện campaign chưa chứng minh đạt. Không kéo thời lượng bằng cách tăng HP hoặc spam enemy wave.
- Combat Lab / Endless là mode replayable riêng nên tổng thời gian “game” không có một giá trị hữu hạn. NEXT_FEATURES_VI M2b đề xuất 15–20 phút cho một roguelite run riêng; không phải độ dài story Part I. LONG_TERM_ROADMAP còn là draft.

### Tài liệu stale hoặc khác phạm vi

- Root README còn ghi version 0.8.6 và chỉ mô tả Veyr/Garden/Morthis; nó cũ hơn campaign reports.
- `docs/NEXT_SESSION.md` và Sprint 25–28 là ghi nhận mới hơn; dùng lịch sử Git/current file để xác định trạng thái.
- `docs/campaign/endgame-r01/DOT_HANDOFF.md` ngày 26/12 chụp trạng thái trước khi các chương sau được merge; các dòng 3/8 leaders là lịch sử, không phải trạng thái main hiện tại.
- Project Charter và PROJECT_STATUS vẫn mô tả Combat Lab v1/P7 gate. Không hiểu chúng là xác nhận full-game release.
- NEXT_FEATURES_VI và LONG_TERM_ROADMAP chứa proposal/draft, không tự biến thành quyết định chủ dự án.

Nguồn chính: [`OC_CRITICAL_PLAYTEST.md`](campaign/endgame-r01/OC_CRITICAL_PLAYTEST.md) OC-15, [`FROZEN_LINUX.md`](../tests/tools/part1_journey/evidence/FROZEN_LINUX.md), [Part I Journey README](../tests/tools/part1_journey/README.md), Sprints 17–28.

## 6. Vòng 06 — đã trình bày nhưng CHƯA được trả lời

Chủ dự án chưa tick bất kỳ lựa chọn nào. Các câu hỏi về Corruption vẫn tồn tại và không bị hủy. **Tuy nhiên, Vòng 06 được tạm hoãn** để ưu tiên audit và mở rộng chiều sâu level/campaign theo [Part I Content Depth Plan](campaign/PART_I_CONTENT_DEPTH_PLAN.md). Không tự động quay lại R06 trước khi owner review hướng campaign và quyết định thứ tự tiếp theo.

Các câu hỏi R06 gốc vẫn là:

1. **Bản chất Corruption**
   - A. Dấu vết sức mạnh quỷ Tur truyền vào Kane.
   - B. Linh hồn Kane bị bào mòn qua mỗi lần chết và hồi sinh.
   - C. Ảnh hưởng ô nhiễm từ Demon Realm và các Demon Lords.
   - D. Kết hợp A+B+C.
   - E. Khác.

2. **Mỗi lần chết làm Corruption tăng thế nào?**
   - A. Tăng một lượng cố định mỗi lần chết.
   - B. Tăng mạnh hơn nếu chết liên tục trước khi hoàn thành chapter.
   - C. Lượng tăng phụ thuộc nơi chết hoặc loại đối thủ.
   - D. Difficulty cao làm lượng Corruption tăng lớn hơn.
   - E. Kết hợp nhiều yếu tố trên.

3. **Cách thể hiện mức Corruption**
   - A. Thanh đo 0–100 hiển thị chính xác.
   - B. Chia 5 cấp độ với tên/trạng thái riêng.
   - C. Chỉ số ẩn, thể hiện qua hiệu ứng và phản hồi.
   - D. Không có meter; chỉ nhận biết qua ngoại hình/dialogue/môi trường.
   - E. Khác.

4. **Corruption tác động gameplay**
   - A. Risk/reward: tăng sức tấn công/năng lực quỷ nhưng có điểm yếu khác.
   - B. Chỉ gây bất lợi.
   - C. Mở passive modifier hoặc hiệu ứng vũ khí riêng, không tự tạo active skill mới.
   - D. Không ảnh hưởng combat; chủ yếu cốt truyện/hình ảnh.
   - E. Khác.

5. **Biểu hiện trong thế giới**
   - A. Ngoại hình Kane thay đổi dần.
   - B. Vesper/Moon biểu hiện Corruption riêng.
   - C. Kagari/NPC đổi dialogue, thái độ hoặc phản ứng.
   - D. Cutscene/sự kiện/ending có biến thể theo Corruption.
   - E. Kết hợp tất cả.

6. **Giảm/thanh tẩy Corruption**
   - A. Không thể giảm; tiến trình tích lũy vĩnh viễn.
   - B. Dùng Cinders.
   - C. Hiến Souls hoặc tài nguyên khác.
   - D. Nghi lễ, sự kiện cốt truyện hoặc đánh bại Boss nhất định.
   - E. Kết hợp nhiều cách.

7. **Corruption qua chapter**
   - A. Tích lũy xuyên suốt save Part I cho tới khi thanh tẩy.
   - B. Mang một phần sang chapter kế.
   - C. Reset khi hoàn thành chapter.
   - D. Story và mode khác lưu riêng.
   - E. Khác.

8. **Khi Corruption tối đa**
   - A. Ảnh hưởng trực tiếp ending, có thể có kết cục khác.
   - B. Kích hoạt event/challenge đặc biệt nhưng vẫn tiếp tục campaign.
   - C. Trạng thái sức mạnh quỷ tạm thời có lợi ích và rủi ro, không phải biến hình hoàn chỉnh.
   - D. Chỉ đổi hình ảnh/dialogue/phản ứng thế giới.
   - E. Khác.

## 7. Next thread checklist

1. Đọc [Design Lock](ASH_REQUIEM_DESIGN_LOCK.md), handoff này và [Part I Content Depth Plan](campaign/PART_I_CONTENT_DEPTH_PLAN.md).
2. Đọc [Stage A audit và delivery gates](campaign/PART_I_CONTENT_DEPTH_AUDIT_AND_DELIVERY.md) do OC + Advisor đối chiếu, xác minh lại HEAD nếu thay đổi. Phân biệt existing-and-verified / documented-but-unverified / proposed / missing / conflicting; không diễn giải historical bot PASS là current human timing.
3. Thứ tự rollout owner đã chọn: **IV (Bragor) rồi VII (Nocthar)**. Không hỏi lại. Theo yêu cầu song song mới, IV đã có lựa chọn/approval; triển khai đúng plan đã review, không chờ câu thoại chưa chốt. VII bounded choices đã chốt và chuẩn bị plan, nhưng runtime VII còn HOLD tới khi IV release/visual và đối chiếu bài học; không tự dispatch Dev VII sớm. IV triển khai/tích hợp trước, VII phải đối chiếu học được từ IV trước khi tích hợp. Chưa có quyền triển khai VII chỉ vì packet đã soạn.
4. Designer lập packet route chính/phụ, counterplay, payoff, checkpoint/save, camera và time budget theo plan. Owner duyệt packet trước khi dispatch Dev; tiếp tục owner-led sau từng kết quả. Hỏi bằng checkbox + note riêng khi cần owner decision; không chọn thay.
5. Giữ R06 Corruption ở trạng thái pending/deferred cho tới khi owner quyết định quay lại.
6. Sau mỗi vòng đã được owner trả lời/chốt, cập nhật đúng tài liệu, commit/push, kiểm tra diff và tích hợp các bước đã duyệt vào `main` theo yêu cầu mới. Đợt này tích hợp plan/docs trước, giữ design branch; không force push hay xoá branch. Mỗi production increment cần scope/packet đã được duyệt + gate kỹ thuật/visual tương ứng. Xác minh SHA/file trước khi chuyển vòng kế.

## 8. Điều không được làm

- Workflow brainstorm/audit này chỉ đọc và sửa tài liệu; không viết code, không dispatch Dev, không sửa runtime hoặc save schema trước khi scope/packet cụ thể được owner duyệt. OC + Advisor đã được gọi riêng cho audit này.
- Không merge design branch vào `main` nếu chủ dự án chưa yêu cầu.
- Không coi đề xuất của advisor, old plan, mockup hoặc bot smoke là quyết định/chứng minh player experience.
- Không claim 3–5h đạt khi chưa có timing từ người chơi thật.
- Không hỏi lại “Part I tới map nào?” — đã trả lời: hết VIII/Azrakar, sau đó Throne/Malachar và ending.
- Không thay đổi story Part II thành scope hiện tại.
- Không ghi bất kỳ nội dung nào trong Content Depth Plan thành LOCKED trước khi chủ dự án lựa chọn rõ ràng.
