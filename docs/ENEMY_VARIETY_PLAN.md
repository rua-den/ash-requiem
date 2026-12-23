# Kế hoạch quái: trả xương về, thêm đa dạng

Lập 2026-12-23 theo góp ý của chủ dự án: model người chỉ dành cho boss và quái mạnh. Quái cũ (xương) vẫn ổn, chỉ cần đa dạng thêm. Commit `a398937` (22/12) đã đổi toàn bộ quái sang người, sai bối cảnh.

**Trạng thái: đợt 1 và đợt 2 xong, code tới `a438370`, đã push lên nhánh của phiên, chưa vào `main`.** Test 179/179, review không có lỗi chặn, build và soak sạch: [báo cáo P7](qa/P7-gate-report.md). Đợt 3 trở đi: xem "Kế hoạch dài" bên dưới, không còn chờ chủ dự án chơi thử. Ảnh xem trước nằm trong `.agent-work/previews/enemy-looks/` của máy cloud, không vào git.

## Kết quả
- **Dáng xương:** lính 5 dáng, pháp sư 2 dáng, sát thủ trùm đầu. Dữ liệu ở `game/enemy/models/looks/`. Mỗi con 11 lệnh vẽ (trước khi gộp mesh là 39-54, lính người là 11; lính giáo 14).
- **Chỉ đổi hình:** bot trận tính điểm, 6 trận (katana, và roi đánh đa dạng) cho số y hệt trước khi đổi. 2 trận spam đòn kéo của roi lệch vì chính đòn đó được sửa.
- **Endless:** wave 1-3 như cũ, lính giáo từ wave 4, quái nổ từ wave 7, tối đa 1 con nổ và 2 lính giáo mỗi wave, tổng số quái không đổi. Dữ liệu ở `game/playtest/endless_variety.tres`. Kỷ lục Endless cũ vẫn giữ nhưng không còn ngang hàng với lượt mới.
- **ENTER LAB:** hai loại mới đứng yên tới khi người chơi lại gần 4 m hoặc đánh trúng.
- **Quái tự nổ** không cho kill, soul, Mastery hay Style. Log ghi `grunt_self_burst`.

| Số ban đầu, chưa ai chơi thử | Máu | Sát thương | Báo trước | Tầm |
|---|---|---|---|---|
| Lính thường (để so) | 60 | xem `grunt_tuning.tres` | như cũ | như cũ |
| Quái nổ | 35 | 24 | ngòi 1,2 giây | bán kính 2,5 m |
| Lính giáo | 60 | 18 | 0,65 giây, khóa hướng 0,35 giây trước khi đâm | 1,2 đến 6,2 m, rộng 1,1 m |

## Ai mặc gì
| Quái | Model | Ghi chú |
|---|---|---|
| Lính thường (grunt) | **Xương**, nhiều dáng | Minion, Rogue, Warrior, khác vũ khí, khiên, màu |
| Pháp sư (caster) | **Xương** (Mage) | ít nhất 2 dáng |
| Sát thủ (assassin) | **Xương** (Rogue) | máu thấp, không phải quái mạnh; giữ viền vàng báo đòn |
| Elite, lính khiên, lính búa | Người, giữ nguyên | quái mạnh |
| Varkhan | Người, giữ nguyên | boss, cảnh trao ấn dùng rig này |

## Đợt 1, bốn lane song song (Sonnet, mỗi lane một worktree)
| Lane | Việc | File được đụng | Xong khi |
|---|---|---|---|
| A · dáng xương | Animator chạy được cả rig KayKit lẫn rig người. Trả xương cho ba loại trên, grunt có từ 4 dáng, caster từ 2. Chỉ là hình ảnh: máu, hitbox, nhịp đòn không đổi | `game/enemy/models/`, Model trong `assassin.tscn` | `enemy_model_smoke` bao cả hai rig và mọi dáng; ảnh xem trước |
| B · quái nổ (burster) | Xương không vũ khí chạy tới, cháy ngòi có báo trước rồi nổ. Buộc người chơi chọn: hạ sớm, hất ra xa hay né | `game/enemy/burster/` | smoke riêng, đủ hợp đồng quái mục 9 |
| C · lính giáo (lancer) | Xương cầm giáo, đâm thẳng tầm xa, hướng khóa trước. Lùi thì trúng, bước ngang thì thoát | `game/enemy/lancer/` | smoke riêng, đủ hợp đồng quái mục 9 |
| D · lỗi còn sót | Roi: quái áp sát trong lúc vung vẫn lọt vùng mù. Map 2: test tường yếu, cú lao thật của Varkhan chưa thử | `player.gd`, `player_targeting.gd` và smoke của hai phần đó | tái hiện trước, sửa sau |

## Đợt 2, sau khi merge đợt 1
| Lane | Việc |
|---|---|
| E · đưa vào game | Hai loại mới xuất hiện trong **Endless** từ các wave sau và chọn được trong **Combat Lab luyện tập**. Tạo sẵn trong pool để không khựng, log ghi đúng loại, tôn trọng lượt đánh của director |
| F · đo | Bot và soak Endless: thời gian sống, nguồn sát thương, bộ nhớ. Không chỉnh số cân bằng của quái cũ |

**Không đổi trong đợt này:** trận tính điểm 3-WAVE CHALLENGE (đội hình, 40 quái, bảng kỷ lục) và 45 ID quái của Campaign. Hai thứ này đang chờ chủ dự án chơi để đóng P7, đổi bây giờ thì số đo cũ mất giá trị.

## Kế hoạch dài, từ đợt 3 (chốt 23/12 sau vòng phản biện của ba advisor: gameplay, hình ảnh, kỹ thuật)
Mỗi lane là một Sonnet trong một worktree tách từ **nhánh của phiên**, không từ `main`. Lane xong là merge và push ngay, vì máy cloud có thể mất. Cột trạng thái cập nhật sau mỗi lần merge.

| Đợt | Lane | Việc | File sở hữu | Xong khi | Trạng thái |
|---|---|---|---|---|---|
| 3 | F | Bot chơi Endless tới chết, bật/tắt quái mới; đo né được hay không theo thời gian phản xạ; ảnh camera thật; quái ở ENTER LAB tự về chỗ | `tests/tools/lab_bot/`, `scripts/run_lab_bot.py`, `arena_lab_range.gd`, số của hai quái mới | bảng số, ảnh, smoke liên quan xanh | xong, `b700d39` |
| 3 | H | **Lỗi cũ, làm trước:** Kagari bấm né nhưng đi 0,00 m (thiết kế 3 m), vì `player_motor.gd` bác mọi yêu cầu trên 8 m/s. Skill tăng tầm né có thể làm Kane và Warden dính theo | `player_motor.gd`, `player.gd`, smoke | mọi nhân vật né đúng tầm đã ghi, có và không có skill; bot tính điểm của Kane y hệt | đang chạy |
| 3 | G | Khiên lính khiên phải có tay cầm; dáng 4 khác dáng 1; quái nổ mang bom | `shield.tscn`, `grunt_looks.tres`, `burster.tscn`, `enemy/models/` | ảnh trước/sau, tối đa 14 lệnh vẽ mỗi con | xong, `653b52d` |
| 4 | 4a | Công bằng của hai quái mới: tín hiệu lính giáo chỉ báo khi True Issen với tới; quái nổ không đi mãi dưới người đang ở trên không. Tái hiện trước, chỉ sửa cái tái hiện được | chỉ `.gd` và `.tres` số trong `lancer/`, `burster/`, smoke của chúng | mỗi lỗi một smoke đỏ trước, xanh sau | đang chạy |
| 4 | 4b | Hình: (1) bỏ khiên ở dáng lính thường 1, 2, 5 vì không đỡ được gì; (2) màu nghỉ không trùng màu trạng thái: lính giáo hết xanh ngọc, pháp sư 7 hết đỏ hồng và hết đầu trọc, quái nổ thân cháy đen và chỉ bom có màu cam; (3) ảnh thử đầu xương 1,0 / 0,72 / 0,62 | `looks/`, `enemy_model.gd`, `enemy_mesh_merge.gd`, `lancer.tscn`, `burster.tscn`, `spear.tscn`, `enemy_model_smoke` | bảng ảnh ở camera thật, có bản đen trắng, có cháy, lạnh, choáng, tín hiệu đòn; mũ, mắt, đầu khớp nhau; bot tính điểm y hệt | đang chạy |
| 5 | 5a | **Endless theo hồi.** Wave 1-6 y như cũ. 7-11 "Khoảng cách": quái nổ, lính giáo. 12-16 "Tầm nhìn": pháp sư với lính giáo hoặc lính thường. 17-21 "Sườn": sát thủ với pháp sư hoặc quái nổ. Rồi xoay vòng đội hình. Mỗi hồi mở bằng một wave nhẹ | `arena_waves.gd`, `playtest_arena.gd`, `endless_variety.*`, smoke của nó | không đội hình nào lặp trong 10 wave liền (7 đến 30); tối đa 5 quái, 2 lượt đánh; pháp sư và lính giáo không đánh từ ngoài màn hình; không tạo quái mới giữa trận; soak sạch; ảnh thật wave 7, 12, 17 | chờ 4a, 4b |
| 5 | 5b | Đo lại bằng bot sau 5a | báo cáo | bảng ghép cặp như mục "Cách đọc số" | chờ 5a |
| 6 | 6a | Thêm 2 dáng lính thường bằng kiếm và mũ có sẵn trong repo, không khiên; dáng 5 hết giống dáng 2 | `looks/` | phân biệt được 7 dáng ở camera thật, cả đen trắng | chờ 4b |
| 6 | 6b | Ảnh thử quái bay: đầu lâu có cánh xương, dựng từ đồ có sẵn, có bóng dưới đất. **Chỉ ảnh, chưa có gameplay** | thư mục tạm | ảnh gửi chủ dự án | lane rảnh |
| 6 | 6c | Ảnh và mô tả "kẻ cướp hồn": xương đi tới hút hồn rơi, đánh trúng thì ngắt. **Chỉ ảnh và mô tả** | thư mục tạm | gửi chủ dự án | sau 5b |
| rảnh | 7a | Dọn khóa cũ trong bộ nhớ chống lặp Style (`style_meter.gd:192-199`) | `style_meter.gd`, smoke | số khóa có chặn qua 1.000 mạng, điểm y hệt | lane rảnh |
| rảnh | 7b | Cập nhật `smoke_durations.json` | file đó | cùng số test | sau 5a |

**Số của lane F** (bot, không phải người chơi)
- Phản xạ 250-350 ms thì đi bộ thoát được cả hai con. Né thoát được với Kane; Kagari trượt vì lỗi ở lane H.
- Lính giáo: đi lùi trúng 100%, bước ngang thoát. Quái nổ: chạy ra, giết sớm hoặc hất đều được.
- Endless, 3 seed, wave đạt được khi bật / tắt quái mới: katana 16, 16, 13 / 9, 6, 9; găng 9, 8, 5 / 7, 9, 5; cung 5, 5, 6 / 5, 7, 6. Wave 4 và 7 không phải bức tường; wave 3 (elite đầu tiên) mới là chỗ mất nhiều máu nhất.
- Quái nổ bị bot giết 32 con, chưa nổ trúng lần nào. Có thể quá hiền, nhưng 3 seed chưa đủ để chỉnh.

**Bẫy đã biết**
- Thu đầu: nhân bản `Skin` rồi mới sửa, làm **sau** khi gộp mesh, nếu không mũ và nón giữ nguyên cỡ. Mắt là mesh riêng. Lính giáo và quái nổ không dùng bộ dáng, nên thông số phải nằm ở `AshEnemyModel`. Không phóng xương `head`, vì clip có khóa tỉ lệ của nó. Mấy điều này đọc từ code, chưa thử.
- Endless không có `encounter`, nên `ranged_view` không bao giờ được đặt (`playtest_arena.gd:165`). Đặt nó cũng chỉ chặn pháp sư; lính giáo cần kiểm tra riêng. Pháp sư và sát thủ chưa được tạo sẵn trong pool của Endless.

### Cách đọc số của bot
- Ghép cặp cùng seed, 10 seed mỗi vũ khí. Báo trung vị, độ lệch và số cặp cùng chiều. Trận chạm giới hạn thời gian báo riêng.
- Lệch từ 20% trở lên **và** ít nhất 8/10 cặp cùng chiều thì mới đi tìm nguyên nhân. Không tự chỉnh số chỉ vì bot.
- Sát thương tính theo mỗi con quái ra sân, không theo tổng, vì tổng chỉ phản ánh số lần xuất hiện.
- Bot không nói được vui hay không, dễ học hay không.

### Cổng sau mỗi đợt
Smoke của lane, rồi một lần full suite, `validate_project.py`, một `ash-review` chỉ đọc, push. Có code game thì thêm build Windows; đụng vòng đời hay pool thì thêm soak; đụng code chiến đấu chung thì chạy lại 8 trận bot tính điểm.

### Dừng và báo khi
- trận bot tính điểm đổi số mà không ai định đổi;
- `combat_lab.tres` hoặc đội hình Campaign lọt vào diff;
- cùng một test đỏ hai lần sau khi sửa, hoặc muốn xanh thì phải hạ ngưỡng;
- hai đợt liền không có gì người chơi thấy hoặc đo được.

### Chờ chủ dự án quyết (việc khác vẫn chạy)
| Việc | Advisor khuyên |
|---|---|
| Đưa quái mới vào Campaign: đổi loại 4 con, giữ ID và vị trí. 04a.02 và 05e.01 thành lính giáo, 05d.03 và K.01 thành quái nổ | nên, không cần chờ P7 vì P7 chỉ xét Combat Lab |
| Cỡ đầu xương, sau khi có ảnh | giữ 1,0 nếu không chọn khác |
| Varkhan đổi nhịp ở 50% máu | để sau |
| Thú bốn chân từ gói CC0 bên ngoài; giấy phép và nội dung gói chưa kiểm | chỉ khi vẫn thấy thiếu sau đợt 5 |
| Chọn một phần thưởng giữa các wave Endless | charter chặn tới khi P7 đạt |
| Chạy CI trên nhánh này (tay, hoặc mở PR); merge `main`; nhận v1 | |

### Đã cân nhắc rồi bỏ
Bơm máu hay sát thương, quái thứ sáu, lượt đánh thứ ba. Làm sáng model người (đụng trận tính điểm). Quái trồi từ đất (người chơi sẽ tưởng chưa đánh được nó). Tách `player.gd` (không có lỗi nào đứng sau). Đổi elite cho khác Varkhan, trừ khi chủ dự án thấy nhầm.

## Kiểm tra cuối mỗi đợt
Xem "Cổng sau mỗi đợt" ở trên. Kết quả ghi vào [NEXT_SESSION.md](NEXT_SESSION.md).
