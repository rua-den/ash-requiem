# ASH REQUIEM — Combat Depth R2: five-weapon depth & skill expansion

**Ngày:** 2027-01-02 (ICT)  
**Trạng thái:** Owner đã chọn **B — Cả 5 vũ khí** ở vòng chọn phạm vi. Owner sau đó yêu cầu mở rộng skill, refer đúng **Devil May Cry / Onimusha 3 / Bastion**. Tài liệu này thay bản đề xuất chỉ giữ 10 skill; toàn bộ chiêu mới, cách equip/unlock và tác động lên runtime/save vẫn là PROPOSAL để owner duyệt, không phải lệnh thay code.  
**Team:** OC (Dot) `gpt-6.2-astra / ultra` theo dispatch; Advisor (Dot) `gpt-6.2-astra / ultra` đã đọc code độc lập. Independent QA dành cho candidate sau implementation, chưa chạy ở vòng thiết kế này.  
**Base:** remote main `fd835d4785e243daeb07d2e44f61a36dd3503dff`, tree `4b9ab9299962458b20d502d10ccfe99a77994ba0`; source RC kỹ thuật tương đương `dcaed712d20d1fc1148a3e3596a08b7ae7f73539` (307/307 Linux; Windows app/physical/GPU/human play chưa được chứng minh). Không sửa artifact RC beta 0.9.0 của W5.

## 1. Vì sao

Mục tiêu không phải có thêm nhiều nút đánh, mà làm cho người chơi **biết lúc nào dùng vũ khí nào và tại sao phải đổi vũ khí**. Game đã có 5 weapon kits, 10 Active Skills, hai slot, skill cooldown độc lập per weapon, authored combo/cancels, Weapon Mastery, boss progression, Ultimate, enemy pair, resistance table và 5 sân mini-boss. Không xây lại M1a của roadmap 20/12.

Code hiện tại có một pattern đáng kiểm: hầu hết skill có cùng follow-up trở về light opener và hit cancel delay 0,1 giây. Một số skill mạnh hơn move thường về từng thông số; điều này chưa đủ để kết luận OP, vì cooldown, phạm vi, cơ hội hợp lệ, hit/whiff, đối thủ và risk đều khác nhau. R2 sẽ kiểm mạnh/yếu bằng cùng bối cảnh thay vì tăng damage hàng loạt.

**Order:** R2 combat identity cả 5 → R2 progression (đợt riêng) → enemy/boss counterplay (đợt riêng). Cả 5 nằm trong một R2 milestone; chia các nhóm data để tránh xung đột, không biến thành pilot hai vũ khí rồi dừng chờ. Hướng mở rộng skill thêm **một alternate active mỗi vũ khí** được trình trong R2 này theo yêu cầu mới, sau baseline và trước progression/counterplay. Mastery technique sâu, thêm mode, Hub và Part II vẫn không thuộc wave đầu.

## 2. Three reference games and alternatives

Khánh đã xác nhận **Devil May Cry, Onimusha 3, Bastion** là ba nguồn tham chiếu gốc của Ash, đúng với README/charter Combat Lab, sử dụng cho lần mở rộng này. Nếu một design log cũ khác trio thì cần reconcile ở vòng ghi spec đã duyệt, không âm thầm sửa docs hiện tại. DMC5 bên dưới chỉ là ví dụ có nguồn chính thức từ dòng DMC, không tự khẳng định chỉ phần 5.

- **DMC**: Matt Walker (producer Capcom) phân tích series qua launcher/air combo, Style Rank, weapon và style switching trong combat ([Capcom interview, PlayStation.Blog](https://blog.playstation.com/2019/03/08/old-dante-new-tricks-capcom-talks-devil-may-cry-5-out-today-on-ps4/)). Áp dụng vào Ash: skill mở một quyết định tiếp theo (punish chính xác / đổi weapon hợp lệ / đổi vùng đánh), không chỉ xả damage lúc CD xong. Không copy tên hoặc chuỗi move, không nâng air budget/cancel-all.
- **Onimusha 3**: manual gốc PC do Capcom phát hành, lưu ở máy chủ Ubisoft, in trang 20 mô tả hai loại Hissatsu với timing khác theo đối thủ/đòn và có trường hợp không áp dụng; in trang 23 soul rơi, tự chủ động thu và có hạn dùng; in trang 27 enhance/training ([manual, p.20](https://ftp.ubi.com/emea/onimusha3/ONI3_PC_MAN_UK_HR.pdf#page=18), [p.23](https://ftp.ubi.com/emea/onimusha3/ONI3_PC_MAN_UK_HR.pdf#page=21), [p.27](https://ftp.ubi.com/emea/onimusha3/ONI3_PC_MAN_UK_HR.pdf#page=25)). Áp dụng: đọc đòn/spacing trước khi commit; skill tạo cửa sổ để **người chơi tự chọn hút soul** hoặc tiếp công, nhưng không tự hút, không sinh soul gratis hoặc thêm Issen thay hệ đã khóa của Ash.
- **Bastion**: Supergiant giải thích movement, phòng thủ, địa hình, tận dụng khoảng hở và weapon có thể phối hợp/viable cả game ([Bastion FAQ](https://www.supergiantgames.com/blog/bastion-faq/)). Áp dụng: shape dễ đọc ở góc isometric, các weapon/skill chọn khác nhau theo tuyến/phân bố địch, giữ hai slot và loadout ngang sức mạnh, không vũ khí mới mặc định hơn cũ.

Ba nguồn là **nguyên lý thiết kế**; skill đề xuất của Ash phía dưới là original. Không lấy frame, damage, resource economy hay HUD của game tham chiếu.

| Approach | Trade-off | Recommendation |
|---|---|---|
| B1. Tinh chỉnh cả 10 hiện có, không thêm move | Chi phí thấp, nhưng chưa đáp ứng yêu cầu mở rộng skill mới | Baseline / foundation, không phải điểm dừng |
| **B2. 5 alternate active skill (mỗi weapon một), giữ 2 slot A/B** | Tổng 15 chiêu để học/chọn; buộc đánh đổi vai trò khi equip; cần runtime registry/chọn skill và một số khả năng hẹp, không cần nút mới | **Khuyến nghị owner duyệt wave 1** |
| B3. Thêm 10 ngay / kỹ thuật ngữ cảnh Mastery / phím skill C,D / skill tree active | Nhiều sự đa dạng nhưng rủi ro trùng move, input buffer, HUD, save, progression và balance tăng mạnh | Giữ 5 concept reserve; không làm đồng loạt hay thêm nút |

B2 tuân thủ phạm vi owner chọn trước đó là **cả năm vũ khí**, và mở rộng đủ chứ không thay bằng pilot hai vũ khí. Tất cả 10 skill hiện có vẫn có ý nghĩa/continue support. Thực hiện theo vòng data-first audit cả năm trước; không ép tune từng skill nếu evidence không cần. Chiêu mới dùng alternate cùng slot, không hứa triển khai hay tự mở khóa trước owner duyệt cách equip.

## 3. Goals, constraints và non-goals

### Locked / giữ nguyên
- R02-01: hai weapon slots, progression giới hạn vũ khí trong Story. R02-02: combo/cancel đã author, không cancel-all. R02-03: giữ air combat. R02-04: Vesper precision/counter, Moon armor break/stagger. R02-06: skill cooldown, Ultimate Demon Energy. R02-08: boss rewards.
- R03: không Character Level; Skill Tree Passive, Weapon Skill tách riêng; Mastery từ sử dụng thực tế; respec 70%, không xoá mastery/boss unlock. Cinders mua Passive/Upgrade, không tự tăng income.
- R05: counterplay đa dạng, quái có cặp vai trò và kháng/nhược; boss có mechanic riêng; Difficulty không thay đội hình/AI; vẫn thắng bằng một vũ khí hợp lệ. Bảng resistance hiện có giữ nguyên trong combat pass.
- True Issen kích hoạt bằng dodge theo Q2; giữ Perfect Guard/Deflect/Chain Issen, stamina/dodge/guard, locomotion, camera, air budget, Issen authority. Không thêm bất tử hoặc tăng khả năng tắt recovery hàng loạt.
- `;` / `P`, right-stick ngang, cooldown tiếp tục chạy khi stowed, HUD/binding hiện tại, Q1 cancel graph, Q3/Q4 Kagari, Q5 độ dài close beta và NG+ giữ nguyên.
- Handoff hiện tại: W5 do Khánh chơi beta; Windows/FPS chưa có bằng chứng và đã được hoãn cho tiến độ hiện tại, không đánh đồng Linux/headless với rendered/physical/human.

### Goals
1. Cả 5 weapon kit có một lợi thế bắt nguồn từ cách đánh/đích đánh/vị trí/commitment, không chỉ theo DPS.
2. Với mỗi skill, có cơ hội hợp lệ, hậu quả khi hụt, và hành động tiếp hợp lý giúp tạo một quyết định thật. Không có skill/cặp vũ khí thắng mọi ngữ cảnh chỉ vì spam lúc hết cooldown.
3. Giữ nguyên yêu cầu Story solo Vesper có thể đi toàn Part I; đổi weapon là có lợi chứ không bắt buộc. Chỉ tuyên bố end-to-end PASS nếu thực sự chạy clean-save Normal, input chỉ Vesper, đến ending; nếu không, ghi rõ chỉ chứng minh fixture/encounter cụ thể.
4. Không phá coupling status, posture, Issen, phase gates, projectile attribution, skill cooldown, XP, Style và Demon Energy.
5. Dành baseline lặp lại cho 5 skill mới và hai đợt tiến độ/encounter tiếp theo.
6. Sau wave đầu, người chơi có thể chọn kit theo vai trò bằng **15 known skills tổng cộng, tối đa hai chiêu A/B per equipped weapon**, chỉ chọn trước encounter theo loadout; không thể dùng tất cả 15 cùng lúc.

### Non-goals
Không thêm nút skill C/D, không thêm vũ khí/character, không universal hit cancel, không reset CD do đổi slot/skill, không auto Issen/absorb, không tính thêm XP/Style/Demon từ visual/mark/chuyển vị trí. Không đổi Skill Tree Passive, Cinders income/cost, resistance, boss unlock, HP, map, difficulty, Corruption, companion, Hub/roguelite/Part II. Save schema/persistent equip là design gate riêng sau prototype, không trong lần thử nghiệm ban đầu. Không làm 5 reserve concept cùng wave 1. Không đổi animation/VFX wholesale; cần cues đủ đọc chức năng và hit geometry (graybox trước, polish sau).

## 4. Weapon identity và 10 skill

Các số dưới đây là **baseline hiện có tại SHA**, không phải balance targets. Dữ liệu nằm trong `game/weapons/<id>/skills/skill_set.tres`, Jupiter có thêm `bow_tuning.tres`. Sau khi thu baseline mới đề xuất số; mọi thay đổi có cặp before/after và lý do giữ.

| Vũ khí | Identity | Cơ hội tỏa sáng | Giá phải trả |
|---|---|---|---|
| Vesper (katana) | Precision / counter (**LOCKED**) | Đọc đòn, phản đúng, đâm trừng phạt khoảng hở | Miss/thrust lệch hoặc stance vô ích để lại recovery; counter không thay Issen |
| Moon (gauntlets) | Armor break / stagger (**LOCKED**) | Tạo posture break và khoảng trống trong đội hình | Cận chiến, startup chậm, khó vào khi đang bị ép |
| Ember & Rime (twin blades) | Mobility / combo elemental (**PROPOSAL**) | Qua kẽ địch, duy trì chuỗi lửa/băng/shatter | Hai hit không tự đảm bảo; dễ bị ngắt khi lao không đúng lúc; không mặc định phá armor |
| Mars (chain whip) | Vị trí / isolation / space control (**PROPOSAL**) | Kéo một mục tiêu vào tầm hoặc đẩy vòng vây ra xa để chủ động reset | Tầm tối thiểu/hướng kéo, đối thủ bất động, wall; knockback làm mất thế tấn công gần |
| Jupiter (bow) | Range / alignment (**PROPOSAL**) | Chọn góc bắn, đích dàn rộng hoặc xếp hàng | Startup và đường bay, vị trí bị áp sát hoặc chặn; không free evade |

### 4.1 Vesper — kiếm phản công, không phải lối đánh an toàn mọi lúc

**A: Riposte** — 0,5 s stance, 45 HP / 50 posture khi đáp trả, CD 8 s.  
- Use: chọn đúng thời điểm có đòn chặn được phía trước; biến thế phòng thủ thành một lần trả đòn. Không tự trả đòn với đòn unblockable, đánh từ sau hoặc hết cửa sổ.
- Success: slash đáp trả có hit thật → chọn light opener/launcher đã hợp lệ, hoặc swap hợp lệ sang Moon để tạo áp lực. Đối với boss/elite còn posture, tuân thủ reaction của chúng.
- Whiff: stance không có đòn vào → mất cooldown và trải recovery như hiện có; không thêm guard/dodge/swap cancel sớm. I-frame đáp trả hiện có chỉ trong startup+active của answer; kiểm đòn thứ hai, không kéo dài sang move/swap khác.
- Balance hypothesis: stance 30 ticks nhận answer trực tiếp có thể cạnh tranh Perfect Guard 12 ticks + deliberate Deflect/True Issen. Đo đúng cả chi phí/cơ hội/risk, **không kết luận Riposte OP trước test**. Chỉ xem xét window, cooldown, answer/payoff trên data nếu có bằng chứng.

**B: Single Point** — thrust 3 m, 50 HP, góc hẹp 12°, CD 10 s.  
- Use: punish địch đang hở ở tuyến đã đọc đúng; không trở thành phiên bản tốt hơn của normal dash trong mọi bối cảnh. Normal dash cũng ~3 m nhưng 20 damage baseline khác risk/angle/cooldown.
- Success: hit đúng mục tiêu → chọn opener hiện có hoặc swap sau hit-recovery để khai thác khoảng hở.
- Whiff: thrust lệch tuyến/sát tường không tự chọn đích mới hay thêm invulnerability; cam kết recovery. Không tăng steering vô hạn.

### 4.2 Moon — đấm để mở thế trận, không chỉ gây HP

**A: Armor Break** — startup 0,36 s, 30 HP / 70 posture, CD 9 s.  
- Use: chủ động bào posture địch giữ giáp; lợi thế ở elite/lancer và khoảng hở đã đọc. Phân biệt với normal charged heavy (45 HP / 55 posture ở đòn đầy charge): skill bỏ thời gian charge đổi lấy cooldown.
- Success: nếu phá posture thật, lựa chọn tiếp heavy/light hợp lệ của Moon hoặc swap sang Vesper để punish. Nếu đối thủ chưa break thì không giả một “cửa sổ break”. Không giật boss qua phase hoặc tự launch khi chưa đủ điều kiện.
- Whiff: chậm và trượt ở tầm cận chiến phải chịu phạt; không cho free guard/dodge. Kiểm khi có địch thứ hai.
  
**B: Quake** — 3 m, 25 HP, stun 0,9 s theo tuning, CD 14 s.  
- Use: dừng nhịp tấn công của nhóm gần, tạo một khoảng cho reposition/manual absorb hoặc đổi vũ khí; vai trò ưu tiên interruption/chặn áp lực.
- Success: stun/hit theo receiver hiện có; dùng khoảng trống để tiếp combo, hút soul nếu an toàn hoặc đổi sang vũ khí khác. Không tự hút soul, không cấp bất tử; boss áp dụng quy tắc riêng.
- Whiff: mất cơ hội và cooldown, recovery vẫn là mục tiêu cho quái ngoài vòng.

### 4.3 Ember & Rime — nối vị trí với elemental pressure

**A: Twin Pass** — lướt 3 m, hai cửa sổ (18 HP/cut, fire rồi ice), CD 8 s.  
- Use: băng qua một hướng địch đã đọc, đặt burn/chill bằng hit thật và tạo shatter theo status system. Không phát status vào mục tiêu vừa miss.
- Success: kiểm riêng cả hai hit vào cùng địch, hoặc hit hai địch khác. Chỉ trigger existing status rules có đủ điều kiện; không “tặng shatter” cho mọi cast. Light opener/đổi slot chỉ tại điểm hợp lệ của action, không cancel bỏ hit thứ hai trong active. Sau hit có thể tiếp tục combo ở vị trí mới hoặc chuyển sang Mars/Moon khi cần control.
- Whiff: lướt qua/nhầm line vẫn có commitment; collision không xuyên vật cản, không thêm i-frame; nếu chỉ hit lần đầu thì không nhận giả phần payoff của lần hai.
- Balance hypothesis: Twin có thể áp đảo khi shatter và cooldown đều thuận lợi; đo true HP loss, status contribution và extra XP, không tăng hit count để farm Mastery/Demon.

**B: Ash-Frost Ring** — vòng 2,2 m, 35 HP, burn+chill, CD 12 s.  
- Use: status setup ở nhóm sát người, khác Quake (interrupt ngay) và Cyclone (đẩy ra xa); bán kính nhỏ hơn, mang risk đứng trong đám.
- Success: tiếp nhịp elemental/normal attacks hoặc swap trong recovery hợp lệ. Kiểm xác suất shatter/pressure thực từ status hợp lệ, không tự bonus vì “dùng đúng element”.
- Whiff: tốn cooldown, không tự kéo địch hay free disengage; không biến thành AoE lớn tương tự Moon/Mars.

### 4.4 Mars — điều khiển vị trí, không phải quét HP đại trà

**A: Hook Pull** — arc hẹp, 1,8–6 m hiện có, 16 HP / 30 posture, CD 7 s.  
- Use: bắt một grunt/caster có thể kéo về khoảng chiến đấu thuận lợi. Gặp elite/boss/puppet phải dùng `grapple_response` hiện có (pull/zip/refusal theo target); không ép kéo cơ thể không hợp lệ.
- Success: đọc vị trí mới → đánh light hiện có hoặc swap sang Vesper/Moon nếu địch đã nằm trong reach; nếu đang zip, chờ zip xong. Không cho carry pose/input sai qua teleport.
- Whiff: ở trong vùng quá sát, lệch góc, bị chắn, target chết hoặc refusal không nhận kéo miễn phí; cooldown/commitment giữ nguyên. Không kéo xuyên wall và không skip boss mechanic.
- Balance hypothesis: phân biệt vai trò với normal chain grapple; lợi thế cooldown qua khoảng cách và kiểm soát, không trội về cả reach, damage và recovery trong mọi tình huống.

**B: Chain Cyclone** — 360°, 4 m, 30 HP, knockback hiện 7 m/s, CD 14 s.  
- Use: tạo không gian thoát vòng vây, chia đội hình, khác Ring thiên elemental và Quake thiên interruption.
- Success: dùng khoảng cách vừa tạo để reposition/absorb hoặc đổi Jupiter bắn từ xa. Nếu đẩy địch ra ngoài melee range, đó là trade-off, không tự hút địch về để tiếp combo.
- Whiff: recovery bị phạt khi địch không trong tầm; no extra invulnerability/guard cancel, không biến thành universal damage circle.

### 4.5 Jupiter — đọc góc bắn và giữ khoảng cách

**A: Scatter Arrows** — 5 tên xoè 12°, 12 HP/tên, CD 9 s.  
- Use: áp lực phân tán, nhiều địch ở fan. Đo close-range single-target overlap, không mặc định tất cả tên trúng và luôn thắng melee. Projectile collision thực, không qua wall.
- Success: bắn xong đánh thêm bow light/charged shot theo luật hiện có, hoặc hết recovery/đủ điều kiện switch sang vũ khí cận chiến nếu bị áp sát.
- Whiff: đã nhả tên không tương đương xác nhận hit; giữ commitment, không free hop/dodge ngoài cơ chế hiện hành.

**B: Piercing Arrow** — một tên xuyên tối đa 4 mục tiêu, 55 HP, CD 12 s.  
- Use: thưởng việc chọn được line, xếp mục tiêu đúng tuyến, punish từ khoảng cách phù hợp; không universal shotgun mạnh nhất.
- Success: projectile bay thật theo đường bắn, có thể tiếp chuẩn bị charge hoặc chuyển slot khi luật swap cho phép.
- Whiff: line trống, wall hoặc đối thủ đổi góc không tự homing, không trả cooldown. Arrow bay sau swap vẫn thuộc Jupiter/attack instance ban đầu, không tạo hit-confirm mới cho weapon khác hoặc cấp XP sai.

## 5. Skill expansion — original Ash concepts (proposal, chưa có code)

### 5.1 Loadout: giữ A/B, mở lựa chọn thật

Mỗi vũ khí giữ skill A gốc và B gốc. Wave 1 thêm một **alternate** cho một slot cụ thể; equip chọn *gốc hoặc alternate* vào slot đó, không cộng thêm nút, không lấp slot B trước khi B hợp lệ. Hai weapon slots hiện hành giữ nguyên. 15 skill known tổng sau wave 1; không có nghĩa 15 đồng thời usable hoặc đã unlock sớm. Khi cả A/B đều unlock, người chơi chọn loadout (tối đa 2 chiêu/weapon), mỗi slot chỉ một skill; chọn ở Training hoặc trước run, không giữa arena/boss và không reset CD bằng thay loadout/travel/retry trái contract.

**Recommendation**: prototype trong Training/unscored session, lựa chọn session-only. Không vào scored Lab/Story/rematch, không ghi chiến tích/currency/persistent XP/save mới; thử cả default loadout 10 hiện có. Alternate prototype dùng **clean profile no-power**: không có Weapon Mastery damage/CD multipliers, A+/B+, upgrade hoặc Passive bonus tự kế thừa; không sửa cách 10 skill gốc xử lý buff hiện tại. Khi cần stress test, dùng max fixture **test-only, explicit** và báo rõ multiplier áp cho test; không biến fixture thành production behavior hay tự cho alternate hưởng rank/cost của slot trước D4. Sau khi owner xem tính đọc được + rủi ro, separately approve Armory selection, persistent ID registry, old-save default A/B, unlock and upgrade resolution + UI label/pad focus. Chưa tăng Cinders sink, không sửa upgrade A+/B+ hiện có thành một skill mới. Không cho alternate B bypass boss Seal/Mastery gate. Phương án sau prototype: alternate unlock theo vị trí weapon/boss gate + Mastery đã có, chỉ unlock/sidegrade (không thêm tầng Cinders trước R2 progression review). Nếu cần cost hoặc rank riêng, đề xuất riêng với measured economy. Số chính xác chưa chốt.

Không dùng input hold/chord để lách slot count; không contextual auto thay chiêu đang equip khi enemy gần/xa. Active alternate là action chủ động, có telegraph, hit/recovery/cooldown signature của riêng nó. Không loadout reroll trong fight. Giữ cùng slot cooldown hiện hành; prototype test nếu chọn lại trước trận không làm reset cooldown giữa encounter/swap.

### 5.2 Wave 1 — 5 alternate active skills

**Tất cả tên, shape và reward dưới đây là thiết kế đề xuất để test; không chốt damage/CD/frame.** Mỗi chiêu có clip startup/active/recovery đọc được; attack direction snapshot lúc commit theo target/facing rule hiện hành, không tự homing. Hit/miss = receiver thực nhận attack theo framework hiện có. Một skill mới không làm skill cũ vô dụng; acceptance có cả scene skill gốc tốt hơn và scene alternate tốt hơn. Mỗi chiêu dưới đây không tạo thêm i-frame, cancel sớm khi miss, Issen auto, soul auto, phase skip hay passive skill XP.

#### Vesper — Epitaph Cut / Mộ Tuyến (B alternate, thay Single Point)

- **Fantasy/role**: kiếm sĩ nhìn điểm yếu, rạch một đường mỏng rồi tự tìm đúng góc kết liễu. Một cú chém ngắn, hẹp, gây hit thật; trên eligible enemy bị trúng mới đặt *seam* đọc được. Sau đó trong cửa sổ ngắn, một normal melee hit chủ động đúng góc lateral đối với hướng đánh ban đầu vào **chính mục tiêu đó** tiêu thụ seam một lần và nhận bonus posture giới hạn vào chính hit. Không có đòn damage tự động.
- **Trade-off**: khác Single Point có reach/gap-close và HP punish tức thì. Epitaph cần spacing, target sống, thời gian và phía trống; yếu khi bị nhiều địch chặn flank hay boss vừa đóng phase. Miss/blocked hit không đặt seam, đánh sai góc không ăn thưởng, timeout/target death/phase exit làm mất cơ hội. Không có safe-stun, auto-counter hoặc i-frame.
- **Sequence**: đọc telegraph → PG/deflect hay dodge theo luật Ash; khi hở địch cast Epitaph → normal follow-up hợp lệ và di chuyển thật sang góc đọc được để hit. Hoặc bỏ seam để swap Moon / hút soul khi được khoảng trống. Wave đầu seam consume chỉ bởi Vesper thường (không tạo vô hạn chaining giữa vũ khí). Không đổi Issen authority; hit seam là normal attack với một bounded posture modifier, không ghi số hit mới. 
- **Prototype boundary / gates**: new scoped transient per-target seam state (one active target/player, origin/facing snapshot, short expiry/one consume), visualization + geometry. Boss chưa áp seam trong prototype (boss vẫn nhận hit thông thường theo cap); chỉ mở nếu boss-target review sau đó chấp thuận. Prove same target/qualifying angle once, wrong angle/target/blocked/timeout/phase/remove/reset no consume; two threats vs original Single Point, ordinary Issen remains meaningful.

#### Moon — Anvil Gate / Cổng Đe (B alternate, thay Quake)

- **Fantasy/role**: dập đất trước mặt tạo một *vệt cổng đe* ngắn có hàng mép rõ, ưu tiên posture đối thủ trong lane hẹp hơn 360°; tạo opening cho armor break. Dùng vào shield/lancer, elite xếp trước/sau; không đồng thời stun cả vòng như Quake.
- **Trade-off**: cần commit hướng và ở gần, lưng trống; một nhóm vây từ hai bên làm Quake ưu thế. Phạt miss khi lane trống/địch lách, recovery không miễn phí. Không thêm giáp cho người chơi, knockup bất hợp lệ hoặc bảo đảm break/launch boss.
- **Sequence**: Anvil → nếu break thật thì heavy Moon hoặc lawful switch Vesper punish; nếu chỉ chip posture thì tiếp đọc đòn. Nếu đã mở lối ở phía trước, có thể tự absorb/reposition thay vì damage tiếp.
- **Prototype boundary / gates**: lane/cone geometry và posture profile reuse receiver trước; không áp hard stun mới. Mọi hit obey wall/collision & boss phase rules; test same group front vs ring, no effect behind/wall, no forced stagger boss, risk by flanker. Không mặc định tầm A/B rộng hơn gốc.

#### Ember & Rime — Cross Weave / Đan Tro Băng (A alternate, thay Twin Pass)

- **Fantasy/role**: hai lưỡi tạo hai đường chém chéo trước chân trong hai cửa sổ hữu hình, một fire, một ice; hướng chốt khi bắt đầu. Diện tích giao nhau hữu ích khi địch đi qua đúng junction, không lao xuyên 3 m như Twin Pass. Người chơi chọn đứng đón thay cho chase.
- **Trade-off**: giữ vị trí gần hơn, dễ bị ngắt giữa hai beat, địch chạy khỏi vùng/né góc có thể chỉ trúng một nhát. Không guaranteed burn/chill/shatter; từng hit áp đúng elemental via normal status, không compound miễn phí. Twin Pass vẫn thắng lúc cần vượt vị trí/đổi side.
- **Sequence**: Cross Weave → nếu đủ hit/status, light follow-through hoặc legal swap Moon khi elite posture cao; nếu hở sau cast, manual absorb; nếu bị ngắt sau beat đầu, không thưởng hit thứ hai.
- **Prototype boundary / gates**: hai hit windows có **hai damage geometry thực khác nhau, giao nhau** và cue tương ứng, không chỉ VFX khác trên cùng arc. CombatAction hiện dùng shared geometry: phương án D3 đề xuất scoped optional per-window geometry override riêng cho action này, chỉ prototype nếu owner duyệt D3. Existing action defaults/shared arc không đổi; test geometry theo từng window, giao điểm, first-only/second-only, miss ngoài vùng, wall và interruption. Nếu không thực hiện được đúng geometry với extension hẹp, không vẽ hai dải khác nhau để che chung hitbox; dừng và trình fallback để owner design review trước. Không damage zone lingering, no autopivot midcast, no added i-frame; explicit actual-hit bookkeeping/status ordering; XP attribution only real health loss, no double credit simply from pattern.

#### Mars — Reave Line / Khâu Xích (B alternate, thay Chain Cyclone)

- **Fantasy/role**: một quét xích có hướng trước mặt, đưa eligible light bodies về một corridor được vẽ ngắn; dịch vị trí có giới hạn chứ không kéo cả sân hay hút tất cả vào chân. Đây là *group alignment* đối với scattered targets, khác Hook Pull single target và Cyclone tản vòng.
- **Trade-off**: nếu đứng sai góc, kéo các mục tiêu về đường áp lực thay vì an toàn; bỏ 360-degree peel của Cyclone. Boss, anchored/immovable targets và geometry không bị ép di chuyển; no teleported overlap / phasing through walls. Attacker vẫn commit giữa vung.
- **Sequence**: quét có hit → align hai grunt/caster → lawful swap sang Jupiter Piercing Arrow bắt line, hoặc giữ Mars để cô lập / bước ra và manual absorb. Sau sai vị trí phải reposition chứ không free undo.
- **Prototype boundary / gates**: new scoped directional placement only if existing knockback/grapple cannot express; use receiver response and safe displacement checks, target max and distance bounded from measurement; no lingering tether, no hit re-trigger on motion. Test two grunts + wall, lone target, resistant response, many targets, boss immovable, swap after recovery. Prove Cyclone better when surrounded.

#### Jupiter — Twin Rail / Song Tuyến (A alternate, thay Scatter Arrows)

- **Fantasy/role**: bắn hai đường tên song song offset trái/phải hướng ngắm, không fan rộng; hai lanes và khoảng hở giữa có cue rõ. Đọc đội hình trước khi commit; phù hợp hai mục tiêu hai bên hành lang.
- **Trade-off**: ít projectile hơn Scatter và blind center, mục tiêu áp sát giữa hai lane có thể không trúng; mất coverage fan. Piercing Arrow B vẫn giữ role một line nhiều địch xếp hàng; alternate không lấy piercing đa mục tiêu mặc định, không tự homing.
- **Sequence**: dùng góc an toàn/line do Mars tạo → Twin Rail vào hai mục tiêu song song, sau release giữ recovery; nếu threatened thì chỉ đổi theo luật; projectile bay sau swap vẫn thuộc Jupiter cast. Không free dodge/steering sau release.
- **Prototype boundary / gates**: new per-projectile origin lateral offset using projectile path/geometry; collision ray/path independent, prevent accidental inside-wall origin; aim indicator readability in iso (including small/large targets); no additional duplicate hit on one receiver from the same path beyond defined cast policy. Large enemy overlap must be measured relative to Scatter rather than granted guaranteed double. Test two lanes, empty center, walls, after-swap original attribution, boss cap across projectiles.

### 5.3 Reserve — 5 concept tiếp theo, chưa vào wave 1

| Weapon / alternate slot | Concept | Niche & trade-off | New mechanism / caution |
|---|---|---|---|
| Vesper / B | **Dusk Gate / Bước Tàn Ảnh** | Chém ngắn rồi bước chéo lùi tạo khoảng để reset hoặc soul; từ bỏ gap-close/damage của Single Point, không invulnerability | Bounded authored reposition, ground collision, no early evade/cancel; tránh trùng dodge |
| Moon / A | **Kiln Press / Dập Khuôn** | Cận chiến commit giữ lực để bẻ posture, release timing chọn risk/output; không sửa Armor Break thành “buff phải có” | Hold/release có thể xung đột buffer/pad; nếu không phân biệt được charged heavy thì bỏ |
| Twin / B | **Tempered Exit / Hàn Bộ** | Một nhát cắt lùi có vệt băng hẹp, tạo khoảng rời mê cung địch thay Ring AoE; không cấp i-frame/air dash/auto soul | Grounded collision, interruption, one hit only; chưa cần thêm movement authority |
| Mars / A | **Thread Cut / Cắt Neo** | Quất dây tuyến hẹp phá windup thông thường qua hit/posture hợp lệ, không kéo mục tiêu; đổi isolation lấy stop pressure | Không universal interrupt, boss attack mechanic không thay đổi; nguy cơ trùng normal lash |
| Jupiter / B | **Tension Thread / Dây Canh** | Hai mũi tạo tuyến canh hướng có cue, lần đầu eligible enemy cắt qua mới nổ một hit hữu hạn; mất immediate Pierce | New short-lived hazard/anchor/cap/cleanup/projectile ownership; tuyệt đối no repeated tick reward/boss pin; cân nhắc bỏ nếu complexity cao |

Wave 2 nếu được chọn là 20 known skills tổng, vẫn A/B; chỉ đi khi wave 1 chứng minh alternate meaningful và owner duyệt riêng. Reserve không phải backlog chắc chắn. **Mastery technique variant** (thay đổi hành vi chiêu hiện hành tại rank thay vì thêm tên active) là một approach khác; không vừa cộng technique vào active pool vừa cấp stat A+/B+ mà không review loot/economy/save. Nếu owner ưu tiên progression qua Mastery, review A+/B+ semantics trước.

### 5.4 Các combo demonstration (chỉ đúng legal action gates)

- Moon Anvil Gate → actual posture break → Vesper Single Point: *mở* rồi *punish*. Nếu break không xảy ra, không tự cấp stagger/cancel.
- Mars Reave Line → Jupiter Piercing Arrow: thay scatter bằng lane và tốn 2 cooldowns; nếu có 2 đường tách khỏi nhau thay vì xếp hàng, Jupiter Twin Rail phù hợp hơn. Không lùa boss.
- Vesper Epitaph → flank + normal hit consume → chờ legal swap sang Twin Cross Weave đối phó nhóm tiếp theo. Nếu địch thứ hai áp lực, bỏ consume và phòng thủ; *đánh đổi* quan trọng hơn forced sequence.
- Twin Cross Weave áp elemental pressure → legal swap Mars Cyclone để tách đám hoặc Moon Quake khi cần interrupt. Tách vì input/bối cảnh, không bonus shatter/XP vì weapon switching.
- Skill control (Anvil / Dusk Gate reserve / Cyclone current) tạo **cơ hội**, không bảo đảm thời gian, để người chơi quyết định Manual Absorb so với tiếp combo. Không loot inflation.

## 6. Follow-up, whiff, defense và swap — luật toàn arsenal

**Không mở rộng input/cancel graph ngay bằng cách thêm nhiều row.** `ActionRunner._fire_buffered()` nối normal attacks theo authored window, không chứng nhận hit; chỉ thêm `follow_up_ids` / `cancels` không đảm bảo hit-only. `Player._can_interrupt_action()` định nghĩa recovery hit/whiff, và `PlayerWeapons.switch_legal()` dùng gate này. Giữ route sẵn có trong audit và prototype; chỉ retune authored window theo evidence. Epitaph/skill hit-dependent phải dùng true-hit mechanism hẹp, không chỉ thêm follow_up_ids để giả hit-confirm. Nếu shared runner/registry hoặc input intent phải đổi, ghi explicit design/implementation boundary, OC sở hữu, kiểm toàn arsenal và owner duyệt trước; không tự rewrite core.

- Startup/active committed; chỉ existing recovery legal được dodge/guard/swap. Whiff không làm mở **điểm cancel sớm mới**. Existing queued normal light theo authoring không biến thành free escape hay skill-based Issen. Launcher/air đi theo luật sẵn có, không thay juggle.
- Mỗi equipped skill A/B một cast, cooldown tính khi cast dù miss; cooldown hiện có per weapon+slot tiếp tục khi cất, chết/restart reset theo contract. Giữ skill two-slot, không thêm reset CD do swap hoặc cấp nhiều lượt.
- Input ambiguity cần chứng minh: `PlayerSkills.pull_press()` buffer index, rồi switch có thể xảy ra trước `try_start()`. **Đề xuất semantics để owner review:** một skill được buffer khi đang giữ vũ khí cũ không tự bắn skill khác ở slot mới; một swap đã chấp nhận sẽ bỏ buffered intent cũ, đòi fresh press cho skill mới. Không biến simultaneous press thành combo tắt cooldown, cũng không phá intentional light carry. Đây là yêu cầu test trước; nếu code hiện tại khác và cần sửa shared input, tách fix hẹp được design approve riêng (không đổi phím). Nếu owner muốn chord switch+skill riêng, đó là option riêng, không ngầm triển khai.
- No added armor/invulnerability from skill/swap; Riposte answer existing i-frame kiểm bằng two-threat. True Issen, PG/Deflect và dodge giữ nguyên timing/resource. Không đổi input collector, global buffer hoặc snap steering để cứu riêng một vũ khí.
- Projectiles/status của weapon cũ vẫn quy thuộc đúng cast/weapon, không tạo hit-confirm cho weapon đang cầm sau đó. Grapple/zip phải kết thúc trước swap nếu luật hiện hành cấm. Boss health/ward/surrender/order/crown giữ nguyên.
- `boss_limits` giới hạn **mỗi skill cast trên receiver/phase 60%** (tính cả posture multiplier); không tự diễn giải thành giới hạn nhiều cast hay áp vào Ultimate. Baseline old concern Ultimate 80/pha cánh Malachar 64 và Gharoth 2 feeder: repro trên RC trước, giữ riêng nếu cần design điều chỉnh.

## 7. Measurement matrix — cả 5 vũ khí, không làm 5 campaign độc lập

### Stage 0 — frozen RC baseline (có thể cùng lúc W5)
- RC beta giữ nguyên cho Khánh tự chơi. Thu observations/log tự chia sẻ từ W5 về skill thấy có ích, skill bị miss/khó đọc, lý do đổi vũ khí, chapter/boss khó/nhạt; tách bot/fixture/human, không chờ W5 để lập spec, không chốt số dựa vào log cũ.
- Cùng scene/seed/Normal/fighter Kane, profile mới no upgrades/no Vows và không chỉnh AI bất lợi; capture move timings, HP, posture, cooldown, damage taken, TTK. So ordinary combo/defense không dùng skill, skill dùng đúng ngữ cảnh, và dùng ngay khi ready. Đo cả opportunity, attempted, accepted/denied, hit/hit-or-miss, whiff bị phạt, invalid/locked get no effect. Không so raw damage thiếu context.
- Training/Lab: cả A/B của 5 weapon có sẵn đúng mode, dùng existing arena/fixtures. Confirm mỗi skill ít nhất có qualified opportunity, miss và interruption/obstruction theo design. Không tạo menu/mode mới.
- Human goal: người mới sau khi thử có thể giải thích khi nào dùng từng chiêu và khi nào nên tránh; không bắt học bằng hard counter/tăng HP. Ghi sample size nếu có người chơi; không gọi bot là người.

### Stage 1 — roles, matchups và switch (toàn 5, không pilot-only)

| Scenario | Compare | Outcome evidence / guardrail |
|---|---|---|
| Basic grunt + two-threat, caster ngoài tầm | Vesper / Moon / Twin / Mars / Jupiter (5 single-slot), normal route vs context skill | Read bố cục, không một skill cooldown giải quyết mọi tình huống mà vẫn an toàn đa số; basic moves còn hữu dụng |
| Elite + grunt, shield/lancer | Vesper precision vs Moon posture; Twin/Mars/Jupiter dùng đúng cơ hội có sẵn | Moon tạo cơ hội break/control, Vesper có punish phù hợp; mỗi vũ khí có đường thắng, không thêm mandatory swap |
| Caster phân tán, lancer+assassin, nhóm sát người | Twin mobility/status; Mars isolate/displace; Jupiter fan/line; Vesper/Moon như đối chứng | Các AoE Ring/Quake/Cyclone có payoff khác nhau; Jupiter fan vs pierce khác nhau theo bố trí, không bằng cách buff all |
| Đổi slot | Vesper↔Moon, Ember & Rime↔Mars, Mars↔Jupiter (bao phủ cả năm); regression các slot khác bằng smoke | Distinct reason để swap, no early whiff bypass, no buffered wrong-slot cast/CD reset, projectile/grapple ownership correct |
| Boss | Known Varkhan/Kagari/Bragor live witness; broad existing `weapon_skills_boss_smoke` 10 skills/boss variants; late Gharoth/Azrakar/Malachar mechanics regression | Không skip phase/ward/seal/protect/order, cap theo receiver/instance đúng, normal/Issen vẫn có đường thắng; frozen boss test ≠ full live fight |
| Progression stress | All five basic and max mastery/upgrade, unlock B before/after earned seal; actual single/two slot | No unlock leak, no hidden gain caused by skill tuning; không đòi tổng XP/Style/Demon before=after, đòi đúng event attribution; current max +damage factor 1.25×1.10=1.375; CD max .8×.85=.68 standard weapons; Twin **không có mastery CD rung, max .85**; ordinary damage upgrade ×1.10. Đây là stress baseline, không phải target |

Ngăn test matrix nổ số: không nhân toàn bộ boss x toàn bộ slot pair x mọi Difficulty x every profile. Dùng 10-skill smoke hiện tại làm broad correctness, một vài native route witness cho payoff, 3 pair tiêu biểu cho swap, progression min/max cho regression. Bounded repeat with same seed/changing one variable; nếu cần thêm seed để xác nhận repeatability, ghi rõ lý do. Không full suite mỗi worker; full gate theo AGENTS trên candidate tích hợp khi có thay đổi combat/input/shared logic lớn. UI check headless không thay physical pad/native render.

### Stage 2 — all-five tuning & integration
- Sau baseline **cả năm**, gom findings theo vai trò. Chỉnh tối thiểu từng skill/weapon ở Resources/action data/tuning và presentation liên quan, không tune chung runner hoặc đổi locked keys. Các axes có thể xét: startup/recovery, range/cone/radius, cooldown, HP/posture/knockback/status potency, authored queue windows đã hợp lệ. Không đoán số mới trước khi thấy bảng so sánh.
- Chia 3 work lanes dự kiến theo file lease: precision + posture (Vesper/Moon); mobility + control (Twin/Mars); range (Jupiter). Tách data/authoring sources; OC giữ common hub; nếu hai lane chạm file dùng chung, OC serialize. Kiểm exact paths và worktree ở implementation plan sau khi spec approved.
- Baseline và after dùng cùng fixture/seed/profile; mỗi thay đổi có hypothesis và metric. Giữ nếu phát huy niche, miss/defense vẫn có risk, không làm một skill vượt mọi move trong cả scenario. Nếu không, rollback tuning của skill đó. Không tự thêm move để bù.
- Tích hợp cả năm hiện tại vào candidate baseline, verify cross-pair, 10 skill/cooldown/locked/whiff/input và status/XP/Style/Demon event authority. Sau đó prototype mới theo stage 3; không full suite mỗi worker.
- Owner xem video/ảnh nếu rendered environment có thật; nếu không NOT_RUN. Đánh giá W5 độc lập baseline, không tự tuyên bố human feel pass. Source/QA exact SHA và baseline/candidate test evidence riêng.

### Stage 3 — expansion prototype, all five alternates
- First frozen data-only audit, then prototype all five in Training/unscored. Same choice UI/session: gốc/alternate for assigned slot only, no new input. Regular 10 skills are the control; A/B buffs/unlock/save untouched. Alternate default tests run explicit clean no-power profile without inherited Mastery/upgrade/A+/B+/Passive bonuses; if measuring high-power stress, opt into an explicitly identified test-only max fixture (document multipliers, never silently inherit production slot bonuses before D4).
- Per skill proof: 1 direct success, at least 1 miss/wrong geometry, 1 interruption or obstruction, 1 real live encounter where alt advantageous, 1 original advantageous. New transient/stateful mechanic gets unit+integration cleanup tests (death/retry/exit/timeout/phase/target death); projectile/movement uses collision and correct record attribution. Baseline same seed/opponent/profile with actual cast timing; report TTK, damage/posture, hit opportunity, whiff risk, health loss, CD, resource events, actual defensive use and opportunity to manually absorb.
- Cross-swap/intent tests on actual inputs: two fresh skill presses old/new slot vs simultaneous swap+skill, held press, cooldown ready and denied, locked B, rematch and death/restart, Arrow late impact. No silently casting a different selected skill on accepted switch. No new early whiff routes; third-party receiver and boss cap preserved. Reuse broad existing 10-skill + boss fixture suite, extend only the needed 5 cases and candidate manifest; one integrated full gate when source freezes, not each worker.
- Measure attributable real health-loss events (Mastery, Style, Demon, soul drop, status ownership): preserve existing rules and origins, not identical aggregate totals. No XP from mark expiry/displacement, VFX or duplicate tick; if actual route adds legitimate hit, report delta and why. Current Mastery +1 per qualifying real blood-loss hit and cap120/arena remain; reroll farm separate progression review.
- Pilot in isolation doesn't prove full campaign accessibility. Once owner authorizes persistent alternate loadouts/campaign unlock phase, replay new/old default save through actual unlock path and check old save migrate/default fallback, invalid selection, rematch no progression mutation, mode exclusion; only then include in scored Lab/Story. Clean-save Normal Vesper-only journey to ending if claiming whole Part I viability; otherwise report limited tested encounters.
- Human W5 stays on RC; prototype owner test distinct later, ask about choice rationale and visual clarity, not merely clear speed. Native-render and physical device NOT_RUN if unavailable, no pretending headless confirms lanes/feel. Prune a candidate if no distinct role or new mechanic too invasive, present replacement for that weapon to owner, not ship a knowingly dominant alternate.

## 8. Đợt tiếp sau R2 combat (đã duyệt hướng 1–3; chưa duyệt chi tiết)

### Progression R2
Đọc `arsenal_rules.tres`: Moon Seal I, Twin III, Mars V, Jupiter VII; Skill B Vesper II, Moon IV, Mars VI, Jupiter VIII, Twin Mastery 1. Mastery 60/180/450, per arena cap120; upgrade 120/240 và respec 70%. Tất cả số except Design Lock refund là PROVISIONAL. Đo full campaign mới: XP by weapon and mode, Cinders/milestone by chapter, thời điểm B thực sự được dùng, legitimate replay vs reload map exploit. Jupiter B mở VIII gần Finale là rủi ro usefulness hiện có, cap120 reset per-arena có thể farm; không tự đổi bảng hiện hành trong R2 combat.

Sau evidence, chọn riêng unlock/persistence cho 5 alternate, upgrade resolution (current A+/B+ giữ cũ, alternate chưa giả định dùng chung), và technique variant nếu muốn. Owner đã yêu cầu thiết kế expansion, chưa duyệt save/schema/economy, không mở thêm C/D button. Giữ boss unlock/Weapon Mastery permanent; không tăng income vì có thêm sink; tách skill-tree Edge/Vigil/Pyre XP với weapon mastery XP. Đề xuất chỉnh distribution/curve chỉ khi owner duyệt.

### Enemy & Boss Depth R2
Dùng identity năm vũ khí làm input: enemy pairs có pressure/exploitation đọc được; teach→apply→test, không đồng thời hit không thể đọc; có weakness/resist mềm, không hard counter bắt swap. Vesper/neutral và single-slot critical path vẫn hợp lệ. Hiện `resistances.tres` neutral Vesper/grunt, Moon x1.25 elite/lancer x.75 burster, Twin x1.25 caster x.75 elite, Mars x1.25 assassin x.75 lancer/chainbearer, Jupiter x1.25 burster/chainbearer x.75 caster/assassin; boss subclasses neutral, Issen/status exempt. Giữ trước, điều chỉnh sau đo. Mini-boss reward hiện lore/no souls or Cinders; chỉ nghiên cứu reward/optional encounters sau progression, không thêm bắt buộc. Boss mechanic signature preserved; difficulty scales numeric timing/HP/damage, not composition/AI. Không thêm mandatory rooms, phần II hay Hub ở pass này.

## 9. Deliverable & acceptance (design gate, chưa phải implementation checklist)

1. Một design identity/reference matrix bao phủ 5 weapon, 10 existing skill roles và 5 alternate concepts wave 1, 5 reserve; 15 known sau wave 1/two slots per weapon, không tăng nút. Mỗi chiêu có hit/whiff/collision, role và graph gate rõ.
2. Baseline before/after exact source SHA + fixture/seed/profile/device; native gameplay/headless evidence rõ mức độ; không cần actual GPU để đo sim gameplay, nhưng rendered/physical/human ghi NOT_RUN nếu thiếu.
3. All 5 weapon và từng alternate có payoff chứng minh ở niche; gốc cũng có use case tốt hơn. Vesper-only journey chỉ PASS nếu actual clean-save Normal đi ending bằng input Vesper; nếu không, scope encounter evidence. Distinct reason to swap; no unintended combo/early-whiff/defense bypass; cooldown/XP/status boss/phase no regression. Don't demand equal TTK across all enemies — roles deliberately differ.
4. Current progression gates/saves/economy untouched in prototype; never persist/select alternate in scored contexts before unlock/save/economy review. No fake XP/Style/Demon/soul; check per attributable real event, report actual deltas. New technique/upgrade/encounter scope for later review.
5. Chọn số balance dựa baseline/evidence, không xem placeholder là số chốt. New mechanic boundary only per five prototype proposals; no shared rewrite. Nếu role không đạt, rollback/replace with owner design decision.
6. Independent QA exact integrated candidate; RC baseline archived and still playable; tested SHA/handoff/report theo format repo. Không claim human pass bằng bot; owner mới chốt feel/tuning.

**Cần owner duyệt (đề xuất chốt từng quyết định):**
- **D1 — Scope:** 5 alternate wave 1 (recommended) / cả 10 thêm ngay / chỉ tuning 10 cũ. Cả năm weapon vẫn in scope.
- **D2 — Loadout:** chọn alternate cùng slot A/B trước run, 2 active/weapon (recommended), hoặc contextual variant Mastery, hoặc thêm phím (không khuyến nghị). Prototype Training unscored, session-only, no persistence. Khánh có thể đổi slot/chiêu cụ thể.
- **D3 — Mechanics to prototype:** chọn Epitaph seam + Anvil posture lane + Cross Weave two intersecting real damage-geometry windows (scoped optional per-window override; old shared geometry/defaults untouched) + Reave safe group alignment + Twin Rail two parallel arrows (recommended), hoặc đổi bất kỳ concept sang reserve/phiên bản đơn giản hơn. Không chốt số trước test; transient seam/directional displacement/projectile offset cần scoped design ownership, không rewrite framework.
- **D4 — Unlock later:** mở sau existing weapon/boss/Mastery requirements, sidegrade no new Cinders cost (recommended để test), hoặc review own cost/skill technique. Never bypass B gates. Save/UI/upgrade policy là phase separate, không auto approve từ D1/D2.
- **D5 — Input:** old-weapon buffered skill không tự cast selected skill trên new weapon sau accepted swap, fresh press để cast (recommended) hoặc explicit swap+skill chord cần design riêng.

Builder check đã hoàn thành và làm rõ hai boundary (Cross Weave geometry, alternate power). Bước tiếp theo: owner design approval cho spec này; chỉ sau duyệt mới `superpowers:writing-plans`. No production code, no test execution, no repo commit/push in this design round. W5 RC owner baseline remains independent.

## Sources (exact remote SHA)
- [Current handoff](https://github.com/rua-den/ash-requiem/blob/fd835d4785e243daeb07d2e44f61a36dd3503dff/docs/HANDOFF_2027-01-01.md) · [RC report](https://github.com/rua-den/ash-requiem/blob/fd835d4785e243daeb07d2e44f61a36dd3503dff/docs/qa/PART_I_CLOSE_BETA_RC_REPORT.md)
- [Design Lock R02/R03](https://github.com/rua-den/ash-requiem/blob/fd835d4785e243daeb07d2e44f61a36dd3503dff/docs/ASH_REQUIEM_DESIGN_LOCK.md#L33-L76) · [R05](https://github.com/rua-den/ash-requiem/blob/fd835d4785e243daeb07d2e44f61a36dd3503dff/docs/ASH_REQUIEM_DESIGN_LOCK.md#L139-L181)
- [Gameplay Contract existing skills/cancels](https://github.com/rua-den/ash-requiem/blob/fd835d4785e243daeb07d2e44f61a36dd3503dff/docs/GAMEPLAY_CONTRACT.md#L63-L95) · [plan T1–T9](https://github.com/rua-den/ash-requiem/blob/fd835d4785e243daeb07d2e44f61a36dd3503dff/docs/campaign/PART_I_DEPTH_WAVES_PLAN.md#L129-L160)
- Shared gate references: `game/player/player_skills.gd` L105–140/L248–276, `player.gd` L784–801/L941+, `player_weapons.gd` L272–340, `game/combat/action_runner.gd` L284–328. All skill resource paths in §4; references from official publishers/manufacturers in §2.
- [Arsenal data](https://github.com/rua-den/ash-requiem/blob/fd835d4785e243daeb07d2e44f61a36dd3503dff/game/progression/arsenal/arsenal_rules.tres#L7-L31) · `mastery_observer.gd` L55–84 · [enemy resistance](https://github.com/rua-den/ash-requiem/blob/fd835d4785e243daeb07d2e44f61a36dd3503dff/game/enemy/resistances.tres#L5-L16) · `game/weapons/framework/boss_limits.gd` L42–69.
- Existing evidence harnesses: `weapon_skills_smoke`, `weapon_skills_boss_smoke`, `katana_ground_endings_smoke`, `enemy_depth_smoke`, `weapon_switch_smoke`, `arsenal_mastery_smoke`, `arsenal_unlock_smoke`, `difficulty_timing_smoke`, `boss_rematch_smoke`, `tests/tools/arsenal_boss_bot/`, `scripts/progression_curve.py`/ `skill_tree_balance.py` (primarily passive-tree; weapon Mastery/campaign measures separately).

