# ASH REQUIEM — Từ Combat Lab đến chương chơi đầu tiên

Kế hoạch đề xuất ngày 20/12/2026 · [main 99e1651](https://github.com/rua-den/ash-requiem/tree/99e1651b9d141a907be4758d5b49631f8c2b837d) · 0.8.3 · Godot 4.8.stable.official.6b1d9928d · Windows trước.

**Bản kế tiếp nên cho người chơi tự vào trận, thực hiện một combo trên không, hiểu vì sao mình chết và Retry ngay.** Bản sau đó mới thử cảm giác tự tạo combo khác nhau giữa hai lượt chơi. Mốc sản phẩm đầu tiên sau v1 là một chương có thể chơi lại từ đầu đến boss, dài khoảng 15–20 phút.

[Hiện trạng](#base) · [10 ngày đầu](#first) · [Lỗi và QA](#qa) · [Kỹ năng](#skills) · [Run và boss](#run) · [Campaign](#story) · [Phát hành](#ship) · [Quyết định](#decisions)

<a id="base"></a>
## 1. Điểm xuất phát

- [Trạng thái máy đọc](PROJECT_STATUS.json) ghi P3 PASS, P4–P7 IN_PROGRESS, trọng tâm P4-F05. [Các báo cáo QA](qa/) đã có bản nháp. Thực hiện được trong game, có smoke và được người chơi nghiệm thu là ba mức bằng chứng riêng.
- [Bản đồ mã nguồn](../game/README.md) đã có Kane, Kagari, năm vũ khí, hai slot, Training, Lab ba wave, Endless, tutorial, Armory, bảng thành tích cục bộ, grunt, caster, elite. Giữ các đường vào này để so sánh khi thử feature mới. Không lập lại task xây từ đầu.
- [Workbook](wiki/plan_workbook.html) ngày 18/12 chốt ưu tiên v1 + cảm giác điều khiển/hiệu năng, sau đó **campaign cùng roguelite**. Dùng số M0–M5 của workbook ở đây. [Roadmap dài hạn cũ](LONG_TERM_ROADMAP.md) gọi v1 là M1 và còn để ba lựa chọn ở M3. Cách ghép hai chế độ bên dưới vẫn cần thử.
- [PR #81](https://github.com/rua-den/ash-requiem/pull/81) là ứng viên UX tách khỏi main. [CI 105/105](https://github.com/rua-den/ash-requiem/actions/runs/50593726127) thuộc bản đó. Không tính tính năng hoặc kết quả CI này cho main. Các PR cũ như [#57](https://github.com/rua-den/ash-requiem/pull/57) phải so với mã hiện hành trước khi dùng lại.
- [Cây kỹ năng](../game/progression/skill_tree/skill_tree_flags.gd) đã có thể thử trong editor, mặc định tắt khi phát hành. [P7](qa/P7-gate-report.md) đã ghi nhận một bản Windows 4.8 chạy headless. Phải xuất và kiểm tra lại đúng bản ứng viên mới.
- [Charter](PROJECT_CHARTER.md), [hợp đồng gameplay](GAMEPLAY_CONTRACT.md) và [catalog](FEATURE_CATALOG.md) giữ nguyên. Mã công việc dưới đây chỉ để chia PR. Mọi tên chiêu, ngưỡng thử mới và ước lượng đều là đề xuất. Không cấp PASS, đổi save, bật cờ hay phê duyệt sản xuất nội dung bằng tài liệu này.

### Các bản có thể giao chơi thử

| Mốc | Người chơi nhận được gì | Công dự kiến, ngày-người | Điều kiện chuyển tiếp |
|---|---|---:|---|
| M0 + M0.5 | Một vòng Lab tin cậy, input rõ, build đo được | 8–14 cho đợt đầu, ước lượng lại lỗi còn mở ngày 3 | Đủ bằng chứng P4–P7, xử lý blocker/major, owner nghiệm thu |
| M1a | Hai cách đánh thử, mỗi cách có một active và một nhánh combo | 5–8 | Chọn được build và đánh lại được khi tắt hướng dẫn |
| M1b | So sánh tiến độ cây và kỹ năng mới | 4–7 | Có quyết định giữ tắt, chỉnh hoặc mở thử cây |
| M2a | Một lựa chọn giữa hai trận, một mini-boss thử nghiệm | 6–9 | Chơi lại cùng seed để so hai lựa chọn |
| M2b | Run trọn vẹn có rẽ nhánh và boss hai pha | 10–16 | Chạy hết, thua, Retry và nhận thưởng đúng một lần |
| M3 | Chương 1 từ mở cảnh đến kết chương | 8–13 | Người mới đi trọn một chương, người cũ có lý do chơi lại |
| M4 / M5 | Mở rộng có kiểm soát, demo Windows | 12–20 cho một gói nội dung, 5–9 cho RC | Chốt chi phí mỗi phòng, kiểm quyền tài sản, test máy sạch |

Ước lượng tính cả code, smoke và sửa trong phạm vi từng lát, chưa tính chờ người chơi, phần cứng, model đặt ngoài hay xử lý toàn bộ phát hiện lịch sử. Không cộng thành ngày phát hành. Chỉ ước lượng tiếp chương 2 sau khi đo chi phí chương 1.

<a id="first"></a>
## 2. M0 + M0.5 — lịch 10 ngày làm việc đầu tiên

Bốn luồng tối đa. Một người tích hợp giữ file dùng chung như arena, player, input và project settings. Nếu hai PR cùng cần một file thì chốt giao diện trước và ghép nối tiếp. Chạy lại các ca giao nhau trên SHA đã ghép.

| Ngày | Việc có thể bắt đầu | Đầu ra để kiểm tra cuối ngày |
|---|---|---|
| 1 | QA ghim SHA, Godot, seed và profile sạch. UI đối chiếu #81. Combat thử lại 2 fix gần nhất. Build truy nguồn atlas | Bảng tái hiện theo ID, danh sách file, log gốc và ba tài sản có/thiếu quyền |
| 2 | Combat thử launch sát tường và Deflect sau khi caster chết. UI thử pause lúc loading, giữ lock rồi nhả. QA chạy lại ba smoke từng đỏ | Ca fail tối thiểu trước fix, phân biệt sai gameplay với nhiễu máy chạy |
| 3 | Đánh giá đủ 64 mục review, phân công từng blocker/major còn đúng. Đo vào trận lạnh/ấm. So bản UX và main | Chốt phạm vi RC đầu, ước lượng lại, bỏ task đã có bằng chứng sửa |
| 4–5 | Ghép từng sửa input, combat, lưu kết quả. Chạy ma trận avatar × vũ khí. Tách PR hiệu năng khỏi thay đổi hành vi | Bản nội bộ có thể chơi liên tục, diff và số đo trước/sau mỗi sửa |
| 6 | Chạy P4 và P5, ghi video combo, log Issen, phân tích thất bại theo tick | Phiếu kết quả, ca hỏng tái hiện được, danh sách chưa chạy |
| 7 | P6, stress Endless, so cài đặt hiệu ứng, kiểm tải lại scene và giải phóng pool | Trace khung hình, bộ nhớ, hình cảnh đông, kết quả farm rank |
| 8 | Đo ba lượt Lab trọn vẹn, một người mới tự chơi. Tách thời gian đọc menu và thời gian giao tranh | Quyết định thử chỉnh nhịp hay giữ Lab ngắn và đề xuất sửa tiêu chí |
| 9 | Khi đủ điều kiện đóng gói, xuất ứng viên, chạy máy sạch, pad thật, 10 lần restart | ZIP + hash, log bàn phím/pad và các lỗi chưa giải quyết |
| 10 | Rà từng mục P4–P7, chạy lại sau fix. Chốt GO hoặc HOLD kèm lý do | Biên bản trên đúng SHA. Nếu HOLD, đưa các ca còn đỏ lên đầu đợt kế |

Nếu thiếu pad, tiếp tục test bàn phím và đo hiệu năng. Đánh dấu phần pad NOT_RUN. Nếu chưa rõ quyền atlas, giữ bản nội bộ đến khi có bằng chứng hoặc thay bằng tài sản hợp lệ.

<a id="qa"></a>
## 3. Các gói sửa và nghiệm thu v1

### 3.1. UX-01 — ghép bản chơi thử sau khi đối chiếu #81

| Tình huống | Điều kiện đạt | Smoke hiện có hoặc trên #81 |
|---|---|---|
| Endless wave 2, Kagari 26/80 HP, bấm F1 rồi đứng yên 10 giây, lặp bằng H | Đọc được bảng liên tục, HP, giờ trận và tọa độ từng địch giữ nguyên. Đóng một lần, hướng đang giữ hoạt động, không tự đánh. Esc → Controls → Back vẫn ở Pause | hud_pause, hud_hints, playtest_ux_flow trên #81 |
| Giữ khóa mục tiêu, pause, nhả khóa rồi resume. Bấm trợ giúp lúc load, Results, loadout | Lock hết đúng lúc, không cướp focus, không kẹt sau màn loading. Thử H đã remap. Chốt xử lý F1 trùng phím trong Settings | target_lock, pad_pause, loading_screen, input_conflict |
| Tab đến từng thẻ, mũi tên, Back và Enter Battle. Thử chuột, Enter, J, phím đã đổi | Enter trên thẻ sang CTA, Enter trên mũi tên đổi đồ. Một slot trống hoặc đủ hai đều vào đúng một trận. Footer phản ánh focus, phím cũ hết hiệu lực theo cấu hình | loadout, shell |
| Chết khi còn giữ nút đánh, sau đó dùng ↓ hoặc S đã remap và xác nhận | Main Menu nhận focus ban đầu, khoảng chống bấm nhầm còn hiệu lực. Retry đúng một lần, DAMAGE TAKEN khớp log | run_end, run_records |
| Lab, Training, Endless ở 720p và 1080p | Mode đúng cả hai màn. Kagari hiển thị 6 s, 10 HP, +1.5 s khi ward đang chạy. Phân biệt melee và projectile, không suy tầm tối đa từ một lần trúng | select_lazy_preview, armory |

Ghi tách ba cột cho mỗi ca gồm input mô phỏng, ảnh render, thao tác vật lý. Trên #81 đã có ảnh 720p và probe 10 giây. Ca phím vật lý vẫn cần làm. Nếu #81 đổi SHA, đọc lại diff pause, loadout và Results trước khi kết luận.

### 3.2. Thứ tự xử lý [review 18/12](reviews/full-review-2026-12-18.md)

Review ở `590816d` ghi 26 blocker, 17 major, 9 minor, 7 vi phạm quy ước, 5 lỗ hổng test. Bảng chia đủ 64 ID, khoảng số tính cả hai đầu. Mỗi mục cần một dòng kết luận trên base mới với repro, bằng chứng, người phụ trách và SHA sửa. Ưu tiên blocker đang tái hiện. Giữ nguyên report gốc.

| Gói / vị trí chính | ID | Ca cần chứng minh trước khi đóng |
|---|---|---|
| C01 · combat, enemy | R-1-01, R-1-02 | Kiểm lại `39a2943` bằng 3 mũi tên lên elite vỡ posture, đủ 3 phản ứng và đúng HP. Kiểm `3de7c2b` bằng tường, góc, khoảng trống hợp lệ |
| C02 · player, combat | R-1-03…09 | Shooter chết hoặc tái sử dụng không cho Chain. Nhập hướng cùng combo tại biên cửa sổ và ±1 tick. Pause giữ hitstop. Mất focus không xóa stun, hoàn dodge hay làm lệch slow motion. So tuning với dữ liệu |
| I01 · input, settings | R-2-01…05 | Nhả lock trong pause, đổi stick sang phím rồi nhả, replay có ability, từ chối bind hỏng, remap Restart trong Training |
| T01 · targeting, bow | R-3-01…03, R-6-01…04 | Đảo thứ tự hai mục tiêu đồng khoảng cách, khuất tường, lệch độ cao và ngoài màn. Cùng ý định cho cùng nạn nhân hợp lệ. Tắt rig không làm thay đổi tính hợp lệ của phát bắn |
| E01 · enemy, encounter | R-5-01, R-5-02, R-5-04, R-5-06 | Launch sát tường giữ hurtbox theo độ cao. Perfect Guard đạn khi caster trên không. Tái sử dụng địch không kế thừa phạt style. Bộ đếm theo dõi ổn định qua nhiều wave |
| D01 · stats, record, profile | R-5-03, R-5-05, R-5-07…10, R-8-02, R-8-04, R-8-09 | Version sai kiểu, NaN, lỗi ghi và preset lỗi không làm mất profile. Đếm đúng killing blow, Chain, thưởng và kỷ lục sau khởi động lại. Log chia sẻ không lộ đường dẫn/phím thô. Kiểm kiểu tham chiếu wave |
| U01 · UI, display | R-8-01, R-8-03, R-8-05…08, R-9-01 | Pad xác nhận được từ menu. Đổi display hai lần rồi hủy, cấu hình lỗi, focus Results, rebind loadout. Chất lượng hiển thị đúng setting đang áp dụng |
| F01 · loading, audio, FX | R-4-01…07 | Pause ngay lúc warmup, vào lại 10 lần. So tài nguyên thực sự giữ, kích thước log, pool, cấp phát khi quét đòn và hiện số damage |
| V01 · model, presentation | R-7-01…05, R-9-02, R-10-04 | So hai tay đòn mở, chân khi launch, trail trên năm vũ khí, lời hướng dẫn với bind. Đổi skin/tắt hình ward không được thay đổi logic |
| Q01 · runner, CI | R-10-01…03, R-10-05…08 | Loại arena cũ khi Retry, đo pool riêng và khi chạy chung, test FPS khi stall. Thử cố ý tắt burn, thiếu bow, import lỗi và lọc 0 test để chứng minh runner bắt lỗi |
| L01 · manifest, export | R-11-01…02 | Đối chiếu edge.png, vigil.png, pyre.png với nguồn, quyền và notices. Mở gói xuất kiểm thực tế kể cả khi tắt cây. Thêm ca thiếu manifest phải bị phát hiện |

### 3.3. Kịch bản người chơi và tiêu chí giữ bản

**Mốc đo Q01 ngày 20/12 trên mã game 99e1651** — Godot 4.8.stable.official.6b1d9928d trên Linux headless, suite 4 luồng đạt 103/104 trong 222 giây. Riêng `show_fps_smoke` thất bại vì hai mẫu sau frame 950 ms cách nhau 2 ms. Chạy riêng 1 luồng đạt 1/1 trong 9 giây. Giữ R-10-03 mở. Đề xuất lặp 10 lần mỗi cấu hình và ghi dấu thời gian thực tế của callback trước khi sửa bộ lấy mẫu. Chưa đủ bằng chứng kết luận nguyên nhân do tải CPU.

- [P4-F05/F06](qa/P4-gate-report.md) — Katana rồi Gauntlets, mỗi bộ 20 lần liên tiếp opener → launch → air light ×2 → slam. Ghi lần đứt, hướng, độ cao và khả năng thấy điểm rơi. Lặp ở 30 FPS và VSync off, thêm 60/120 nếu máy đáp ứng. Thử góc tường, ba grunt và elite chưa vỡ posture. Không cho juggle vô hạn.
- [P5-F04/F07](qa/P5-gate-report.md) — cùng encounter chạy chủ động, chờ phản đòn, mash và đánh hỗn hợp. Ghi số True/Deflect/Chain hợp lệ, kích hoạt ngoài ý muốn, thời gian, damage taken, rank và lần hút soul bị phạt. Thử Chain sát biên, ngoài màn, sau vật cản và khi mục tiêu vừa chết.
- [P6-F06](qa/P6-gate-report.md) — so spam một chiêu, đổi vũ khí và chơi đa dạng trước caster + grunt. Xem lại video xem có nhận ra nguồn đạn và tín hiệu đòn khi hiệu ứng chồng nhau. Nếu chờ hoặc spam luôn thắng cả rank lẫn tốc độ, tách đề xuất cân bằng có dữ liệu.
- [P7-F02…06](qa/P7-gate-report.md) — hai lượt thắng cũ khoảng 96 giây, mục tiêu 5–10 phút. Đo ba lần sạch trước. Nếu vẫn quá ngắn, dựng biến thể ba wave dạy áp sát → ưu tiên caster → xử lý elite dưới áp lực. Đo thời gian đánh và khoảng trống riêng, không kéo dài bằng đợi spawn hoặc tăng HP đồng loạt. Nếu giữ bản ngắn, trình quyết định đổi tiêu chí riêng.
- Máy Windows sạch không cài Godot, kiểm lưu setting, một người mới tự chơi, 10 vòng thắng/thua/Retry/Menu. Pad thật kiểm drift, deadzone, nửa/toàn hành trình, đường chéo, nhấn/nhả, rút khi giữ, chuyển bàn phím, cắm lại và reset. Chỉ chốt P7-F06 khi owner ghi nhận trên đúng gói.

### 3.4. Hiệu năng có thể đo lại

Ghim build, máy, GPU/driver, độ phân giải cửa sổ và viewport, preset, VSync, fighter/skin, seed. Mỗi cấu hình thử 3 lần lạnh và 5 lần ấm qua menu thật. Đo từ xác nhận đến frame điều khiển đầu, lần dùng VFX đầu, wave đông nhất, kill, Results và Retry. Tách CPU/GPU, median/p95/p99, khung dài nhất, số frame trên 33,3 ms, draw calls, pool misses và RAM sau 10 lần Retry. Không dùng log lấy mẫu mỗi giây để suy p99 từng frame.

Mục tiêu charter là 60 FPS trên máy tham chiếu. Dùng 16,67 ms/frame để tìm đoạn vượt ngân sách, báo cả spike. So Kane với Kagari R34 và Low/Normal/High. Mỗi lần chỉ đổi một yếu tố như giữ resource, cấp phát truy vấn hoặc nhãn damage. Giữ tối ưu khi cải thiện lặp lại và replay, hình cảnh báo, thời điểm điều khiển không lùi. Không quy đổi FPS từ llvmpipe sang Windows.

<a id="skills"></a>
## 4. M1 — kỹ năng làm thay đổi quyết định

### 4.1. M1a — hai build để thử trước

**Câu hỏi thử nghiệm** — sau khi đổi build, người chơi có đổi cách lấy vị trí, thời điểm đánh hoặc cách kết thúc combo không? Nếu họ chỉ nhìn damage, dừng mở rộng và sửa hai mẫu.

1. Trong Training thử nghiệm, cho chọn một active và một nhánh combo phù hợp với hai vũ khí đang mang. Màn chọn ghi điều kiện, cái giá phải trả, ví dụ theo bind hiện tại và cách bỏ chọn. Giữ nguyên ability của Kagari và bản sắc Kane.
2. Active có một hành động input riêng, remap được trên bàn phím/pad. Kiểm xung đột trước khi gán. Dùng hồi chiêu theo tick cho mẫu đầu. Không tự tiêu soul, không thay nút Issen, không hồi chiêu khi pause. Nếu lệnh bị từ chối thì không trả chi phí.
3. Combo đi qua cửa sổ nối chiêu hiện có. Dữ liệu mô tả vũ khí, đòn trước, hit confirm, trạng thái đất/không, lựa chọn kế tiếp và điều kiện thoát. Một lần nhấn chỉ chọn một chuyển tiếp. Không thêm cancel toàn cục.
4. Đưa hai mẫu vào một trận ba mục tiêu cố định. Lượt đầu hiện gợi ý, lượt sau tắt. Ghi lần dùng hợp lệ, lý do hụt, lần bấm nhầm, thời gian hạ nhóm và damage taken. Hỏi người chơi khi nào họ sẽ **không** dùng chiêu đó.

| Mẫu | Cách đánh thử | Cái giá và ca biên |
|---|---|---|
| A · Ash Step + Katana | Sau hit xác nhận, bước chéo sang sườn rồi chọn chém kết thúc hoặc giữ vị trí | Không có bất tử. Kẹt tường thì dừng ở điểm hợp lệ, không xuyên địch hoặc tự tìm mục tiêu khuất |
| B · Cinder Pull + Gauntlets | Kéo một grunt đang hở vào tầm rồi nối uppercut có sẵn hoặc đánh đất | Có hồi phục sau kéo hụt. Không kéo elite còn posture, không hồi ngân sách juggle, không kích Issen |

**Chia PR** — S1 thêm điều kiện và test Training cho A. S2 thêm B, chỉ tách phần dùng chung khi B thực sự cần. S3 nối lựa chọn vào loadout thử và HUD sẵn có. S4 kiểm replay, tắt cờ và A/B trên cùng seed. Phạm vi chính là [moveset](../game/combat/moveset/), [weapon definitions](../game/weapons/), [input](../game/player/player_input.gd) và [slot](../game/player/player_weapons.gd). Logic chạy trên mô phỏng 60 Hz, hiệu ứng chỉ đọc kết quả.

**Tiêu chí thử đề xuất** — ít nhất 4/5 người làm lại được một nhánh đã chọn trong ba lần thử không gợi ý. Thu ít nhất một lý do có chủ đích để dùng mỗi build. Kiểm nhả nút, giữ nút, hết cooldown đúng biên, pause, mất focus, đổi vũ khí, chết, Retry. Khi tắt thử nghiệm, so trace cùng input với base. Smoke cần thêm cho active và nhánh combo, chạy kèm player_weapons, weapon_switch, defense_timing, gauntlet_chain, character.

### 4.2. Danh sách ứng viên nếu hai mẫu đạt

Mục tiêu workbook là 6–8 active và ít nhất 10 combo. Hai mẫu trên cộng bốn active sau thành sáu. Chỉ chọn thêm khi có vai trò còn thiếu.

| Active dự kiến | Quyết định mới | Giới hạn thử |
|---|---|---|
| Ember Brand | Đánh dấu một mục tiêu rồi đổi vũ khí để phá dấu | Một dấu, xóa khi chủ thể chết hoặc được pool tái dùng |
| Hollow Bell | Đẩy lùi nhóm đang áp sát để tạo nhịp hút soul | Không tự hút, không ngắt đòn không thể chặn |
| Thread Anchor | Đặt mốc rồi chủ động quay lại | Một lần, cùng phòng, cấm qua tường, hủy khi chuyển phòng |
| Ash Volley | Cam kết đứng yên để bắn quạt theo hướng đã chọn | Có thời gian chuẩn bị, đạn kiểm vật cản, không tự khóa ngoài màn |

| Vũ khí | Nhánh 1 | Nhánh 2 | Trường hợp phải thử |
|---|---|---|---|
| Requiem Blade | Sau bước chéo chọn chém sườn | Sau light thứ hai, kết thúc sớm bằng đòn đẩy | Lệnh hướng trùng tick với heavy |
| Radiant Fists | Sau kéo nối uppercut sẵn có | Sau kick trúng, chọn lùi giữ khoảng cách | Không đè charge hoặc chuỗi kick hiện tại |
| Ember & Rime | Sau hai hit cùng mục tiêu, đổi bên | Air hit nối đáp đất nhanh | Địch chết giữa hai hit, góc tường |
| Gravechain | Trúng ở đầu roi thì thu mục tiêu nhẹ | Sau quét chọn đẩy nhóm thay vì kéo | Nhiều collider, elite giữ posture |
| Ashen Longbow | Sau bắn trúng, bước ngang nạp phát kế | Sau bash trúng, lùi để lấy góc bắn | Đạn đến sau đổi slot, vật cản sát lưng |

Mỗi nhánh cần so với moveset hiện tại, bỏ mẫu trùng chức năng. Đưa vào từng cặp theo vũ khí. Đo tỷ lệ chọn, số nối thành công trên số cơ hội, tỷ lệ ngắt và khả năng đọc đòn trên cả hai fighter. Chưa mở khóa bằng Mastery đến khi chứng minh nhánh có giá trị trong Training.

### 4.3. M1b — kiểm cây trước khi ghép với boon

- [Đường tiến độ](progression_curve.md) sau chỉnh đã dùng Cinder ×3 và ngưỡng Mastery 100/300/750. Bot Lab khoảng 33–39 lượt, Endless wave 8 từng cần 104 lượt vì Pyre. Không áp hệ số ×3 thêm lần nữa.
- Chạy lại `python scripts/progression_curve.py` và `python scripts/skill_tree_balance.py` với baseline mới. Tách EMPTY, MID, MAX A/B theo năm vũ khí. [Ngân sách hiện có](skill_tree_balance.md) hướng đến MID +10–15%, MAX +25–35% tốc độ hạ địch, không vượt +50%, damage taken không giảm quá khoảng 30%. Đối chiếu cửa sổ phòng thủ riêng.
- Theo dõi 30 lượt mỗi hồ sơ thử, đánh dấu lượt 1/5/10/20/30. Ghi node đầu, lần chờ Mastery khi đủ tiền, tỷ lệ hút lúc còn địch, số lần Pyre không tiến triển. Kiểm người chơi thích guard và người chơi thiên tấn công. Phân biệt kết quả bot và người thật.
- Nếu Pyre tiếp tục kẹt, thử một thay đổi nguồn XP ở profile thử, giữ nguyên chi phí. Nếu MID yếu, thử dời một lợi ích sớm hơn rồi đo lại MAX. Tách hai PR. Khi thử refund, lỗi ghi không được báo thành công hoặc mất điểm. Cây vẫn OFF nếu chưa chốt nhịp và tương thích save.

<a id="run"></a>
## 5. M2 — một run có lựa chọn và boss

### M2a. Thử rẻ nhất trước khi xây bản đồ

Trong biến thể Endless tách bảng thành tích, sau wave 2 dừng mô phỏng, hiện ba lựa chọn, chọn một hoặc bỏ qua rồi đánh wave 3. Chơi lại cùng seed, đổi lựa chọn. Thử cả hai fighter, slot 2 trống và đổi vũ khí giữa wave. Không hiện khi còn đòn gây sát thương đang xử lý. Ưu tiên Defeat nếu người chơi chết cùng tick với địch cuối. Back xem lại mô tả, xác nhận hai lần vẫn chỉ cấp một hiệu ứng.

| Boon mẫu | Đổi cách chơi | Điều kiện từ chối hoặc kết thúc |
|---|---|---|
| Edge · Crosscut | Sau hit, đổi vũ khí mở nhánh kết thúc một lần | Chỉ khi có hai slot, mất quyền khi hụt hoặc hết cửa sổ |
| Vigil · Reprisal | Perfect Guard cho phép bước chỉnh hướng trước đòn tiếp | Một lần, không kéo dài cửa sổ guard, không tự phản |
| Pyre · Afterglow | Hút soul khi còn địch cho một lần đẩy lùi bằng heavy | Hút bị ngắt không cấp, không tự hút, không tích nhiều lần |

Chuẩn bị lựa chọn dự phòng hợp lệ cho một slot, chẳng hạn kết thúc light sớm để lùi. Lọc theo loadout trước khi bốc. Không nhân bản thẻ để lấp chỗ. Nếu thiếu lựa chọn thì hiển thị số còn lại và Skip. Đo số lần đổi chiến thuật ở wave kế, thời gian đọc, thẻ bỏ qua và lý do. Nếu cả ba chỉ khác nhau về số damage hoặc một thẻ luôn được chọn, sửa pool trước M2b.

### M2b. Lượt chơi 15–20 phút đề xuất

| Chặng | Thời gian | Trải nghiệm và kiểm tra |
|---|---:|---|
| Chọn fighter và loadout | 1 phút | Xem lại skill và vũ khí, Back không tạo run |
| Sân ngoài | 2 phút | Grunt phân tán dạy chia góc, nhận boon đầu |
| Ngã rẽ | 3–4 phút | Chọn đường caster nhiều vật chắn hoặc cận chiến đông. Xem nguy cơ và loại thưởng trước khi chọn |
| Đấu elite | 3 phút | Phá posture, chọn lúc hút soul. Thưởng thứ hai sau khi an toàn |
| Điểm nghỉ | 1 phút | Chọn hồi phục hoặc đổi một boon. Không làm mới miễn phí bằng đóng/mở |
| Cổng trong | 2–3 phút | Phối hợp grunt và caster để luyện tín hiệu boss. Kiểm nguồn đòn ngoài màn |
| Boss và kết quả | 3–5 phút | Hai pha, tổng kết, Retry hoặc về chọn chương. Tách giờ đọc khỏi giờ chiến đấu |

Dùng [EncounterRunner](../game/playtest/encounter/encounter_runner.gd) cho từng phòng. Bộ điều phối run giữ seed, chỉ số phòng, đường đã chọn, danh sách boon và trạng thái kết thúc. Sinh phòng theo danh sách hợp lệ có thứ tự ổn định, tách ngẫu nhiên VFX khỏi thưởng. Đầu tiên dùng phòng soạn tay. Chỉ thêm sinh thủ tục nếu người chơi đoán được mọi lựa chọn quá sớm.

**Boss thử — Warden, tên tạm.** Dùng hình đại diện có quyền sử dụng, trước hết thử bằng elite trong phòng riêng. Pha 1 có chém ngang báo bằng vai và âm trầm, đâm thẳng có vạch đất. Né ngang để đánh sườn hoặc phản đúng nhịp để bào posture. Pha 2 sau lần phá posture đầu hoặc ngưỡng HP dự phòng chỉ chuyển một lần khi đòn hiện tại kết thúc. Thêm đòn trì hoãn và vùng cấm có lối thoát. Báo rõ đòn không thể guard bằng hình và âm. Issen tạo cơ hội trừng phạt, không bỏ qua pha. Người không dùng Issen vẫn có đường thắng.

**Điều kiện đạt** — kiểm seed cố định trên cả hai nhánh, 100 seed tự động không có ngõ cụt, thẻ vô dụng hoặc spawn ngoài sàn. Thử chết lúc chuyển pha, pause khi chọn, thoát giữa phòng, rút pad, Retry 10 lần, projectile còn bay và boss chết cùng tick. Không còn token, lock, ward, boon, đạn hay HUD của lượt cũ. So ít nhất năm lượt thắng của người chơi, ghi thời lượng từng phòng, số lần trúng từng đòn boss và lý do chết. Nếu người chơi không giải thích được cách tránh đòn, sửa tín hiệu trước khi chỉnh damage.

<a id="story"></a>
## 6. M3 — campaign dùng chung vòng chơi

**Mô hình đề xuất** — mỗi chương là một run. Giữ cố định bối cảnh, biến cố, boss và kết chương. Cho thay đổi đường đi, đội hình và boon. Dùng màn chọn chương gọn ở bản đầu. Hoãn hub đi lại, NPC, cửa hàng và cinematic dài cho đến khi biết người chơi muốn làm gì giữa hai run.

| PR | Phạm vi chương 1 | Nghiệm thu |
|---|---|---|
| N1 | Một thẻ mở cảnh có Skip, mục tiêu tới cổng, một câu riêng cho Kane/Kagari | Skip và đọc hết tạo cùng trạng thái đầu trận. Lần chơi lại không bắt xem |
| N2 | Hai tuyến quay về cùng cổng, mỗi tuyến có một mẩu lore ngắn và tín hiệu báo đòn boss | Người chơi biết mục tiêu, có thể bỏ qua lore mà vẫn đọc được đòn |
| N3 | Boss M2, thẻ kết chương, mở lại chương và chọn chơi lại đường khác | Thắng mở khóa đúng một lần, thua không ghi đã hoàn thành. Không tạo nút chương 2 chưa chơi được |
| N4 | Thử người mới từ profile sạch và người đã thắng | Ghi chỗ dừng, lý do Retry, đường thứ hai có được chọn và số lần cần người hướng dẫn |

### Trạng thái, mất gì khi chết và bảo vệ dữ liệu

| Trạng thái | Chết / Retry | Thắng / về menu |
|---|---|---|
| Fighter, skin, loadout hợp lệ | Giữ lựa chọn, làm sạch input và trạng thái chiến đấu | Giữ lựa chọn như cơ chế sẵn có |
| Máu, cooldown, boon, phòng | Bắt đầu lại chương, mất lợi ích tạm. Thử lại cùng seed trong QA | Dọn sạch trước khi vào mode khác |
| Tiến độ truyện | Giữ các chương đã hoàn thành trước đó | Chỉ đánh dấu sau khi thắng và ghi thành công |
| Cinders và Mastery | Tôn trọng chính sách banking hiện hành khi cây được bật, không nhân thưởng vì Retry | Một giao dịch cho một lượt, báo đúng trạng thái nếu ghi lỗi |
| Thành tích | Tách Lab, Endless chuẩn, thử nghiệm có boon và chương | Không ghi điểm build thử vào bảng chuẩn |

Bản đầu chưa lưu giữa phòng. Hiển thị điều này trước khi rời run. Nếu test cho thấy người chơi bỏ vì phải chơi lại quá dài, thử checkpoint tại điểm nghỉ và đánh giá lại nguy cơ nhận thưởng hai lần. Trước khi thêm dữ liệu truyện lâu dài, lập thiết kế migration riêng, thử profile cũ, file hỏng, ghi bị từ chối và hạ phiên bản bằng bản sao. Không ghi đè dữ liệu chưa đọc được. Tắt tính năng phải trở về menu hiện tại và vẫn đọc profile cũ.

<a id="ship"></a>
## 7. M4 và M5 — mở rộng sau khi chương 1 chơi được

| Gói | Làm trước | Quyết định dựa trên bằng chứng |
|---|---|---|
| Địch | Thử một lính khiên ép áp sườn rồi một kẻ lao thẳng ép né ngang. Dùng tuning riêng, lịch lượt đánh, park/reset/unpark như hệ hiện tại | Chỉ giữ khi người chơi đổi chiến thuật. Có phản ứng với launch, posture, Issen, ngoài màn và tranh token rõ ràng |
| Arena | Biến thể sân mở và hành lang có vật chắn, cùng nhóm địch | So che khuất, camera sát tường, đường đi, tia bắn, khoảng né và chi phí render. Giữ bản có quyết định vị trí khác biệt |
| Hero | Một skin ứng viên mỗi lần, so Kane hiện tại và Kagari R34 với mẫu mới ở cùng camera, sáng/tối | Duyệt dáng đứng, guard, launch, slam, năm grip, chuyển tay, bow, trail và silhouette lúc giao tranh. Kiểm rig, quyền, tải lạnh và chi phí bộ nhớ trước khi nhân rộng |
| Âm thanh và tiếp cận | Phân biệt caster, đòn không chặn, cửa sổ phản và phá posture bằng âm + hình. Kiểm giảm rung, hiệu ứng thấp, tắt âm | Người thử vẫn đọc được tín hiệu khi thiếu màu hoặc âm. Không đổi thời điểm hit để khớp hiệu ứng |
| Nội dung tiếp | Chỉ soạn chương 2 khi biết thời gian tạo phòng, chi phí art và tỷ lệ chơi lại chương 1 | Mỗi chương thêm một câu hỏi chiến đấu và một kết quả truyện. Không đặt trước số chương dựa trên một prototype |
| Demo Windows | Gói sạch gồm exe, notices, cách mở log đã lọc và known issues. Kiểm font VI/EN ở 720p, glyph pad, đường dẫn có dấu, mất focus và không có mạng | Mở được trên máy khác, không cần editor, không chứa log riêng hoặc profile dev. Có ZIP cũ để quay lại |
| Phát hành | Chọn kênh sau demo. Tách thành tích, cloud save, định giá và trang cửa hàng khỏi logic đánh | Chỉ lên lịch tích hợp sau khi chốt kênh, định danh profile và xung đột save. Không phát hành tự động |

### Trình tự ghép và cách quay lại

1. Chụp baseline rồi đối chiếu UX-01. Tách sửa combat, input, record và runner thành các PR có repro riêng. Chạy lại flow sau mỗi lần ghép thay đổi pause, loadout hoặc Retry.
2. Đo M0.5 song song trên bản cố định. Sau khi ghép các sửa đúng hành vi, đo lại trước khi nhận tối ưu. Bản làm thay đổi trace ngoài phạm vi phải tách ra.
3. Sau nghiệm thu v1 và quyết định phạm vi tiếp, M1a chạy trong Training. M1b đo riêng, không để chỉ số cây che lỗi active. M2a có thể thử với cây tắt. M2b cần M2a và boss thử đạt, M3 cần vòng chơi ổn định.
4. Mỗi thử nghiệm dùng đường vào riêng hoặc cờ mặc định tắt. Khi thất bại, tắt thử nghiệm, chạy lại Lab/Training/Endless và so profile trước/sau. Nếu đã ghi dữ liệu mới, kiểm kế hoạch tương thích trước khi quay lại build cũ.

<a id="decisions"></a>
## 8. Các quyết định cần chốt đúng lúc

| Khi nào | Khuyến nghị để thử | Khi nào thay đổi |
|---|---|---|
| Trước ghép UX | Dành F1 cho Help và cảnh báo trùng, giữ H làm alias khi rảnh | Nếu có profile đã gán F1, thiết kế xử lý minh bạch, không âm thầm mất bind |
| Sau ba lần đo Lab | Giữ mục tiêu 5–10 phút và thử biến thể ba wave | Nếu bản dài chỉ thêm thời gian chết, trình phương án Lab ngắn với ADR riêng |
| Sau P4 | Giữ dodge mặt đất, chưa thêm air dash | Chỉ thử riêng nếu video cho thấy thiếu lựa chọn trên không dù đã đọc đúng tín hiệu |
| Sau M1a | Một active và một nhánh mỗi lần thử | Tăng slot khi có bằng chứng người chơi đọc được HUD và không xung đột pad |
| Sau M1b | Cây mặc định OFF, Training có thể thử build | Chỉ mở khi số liệu, profile và trải nghiệm người mới đều đạt |
| Sau M2 | Một chương mỗi run, chưa có hub và checkpoint giữa trận | Xét điểm nghỉ nếu bỏ cuộc nhiều vì thời lượng. Xét hub nếu có nhiều hoạt động giữa lượt |
| Trước M4 | Giữ hai fighter, duyệt model ở camera gameplay | Chỉ đổi đồng loạt sau khi bộ mẫu qua ma trận vũ khí và ngân sách máy tham chiếu |

## 9. Phiếu giao việc và cách xác minh

Mỗi PR ghi **ID, base/head, hành vi trước/sau, file sở hữu, phần không đổi, ca tái hiện, lệnh chạy, kết quả, ảnh hoặc log đã lọc, rủi ro, cách quay lại**. Dùng PASS, FAIL, NOT_RUN riêng cho từng loại bằng chứng. Lưu capture tạm trong `.agent-work/previews/`. Không đưa raw AppData vào Git.

```sh
godot --version
python scripts/validate_project.py
GODOT_BIN=godot python scripts/run_smokes.py --jobs 4
GODOT_BIN=godot python scripts/run_smokes.py --no-import --jobs 1 show_fps
```

Trên Windows dùng đường dẫn Godot console đúng pin trong GODOT_BIN và [quy trình build](BUILD.md). Kiểm tổng số smoke thực chạy và lỗi import. Giữ kết quả lần chạy chung kể cả khi chạy riêng xanh. Khi thay đổi timing, input hoặc replay, so cùng seed và chuỗi input trên các mức render, ghi tick lệch đầu tiên và review độc lập.

**Việc mở đầu cho người nhận kế hoạch** — đối chiếu lại head #81, tái hiện R-2-01 cùng R-4-02 trong một lượt vào Endless, chạy đối chứng R-1-01/R-1-02 và xác minh L01. Đây là bốn đầu việc có thể bắt đầu mà không cần quyết định về campaign hay chỉnh cân bằng.
