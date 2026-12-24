# Kế hoạch quái: trả xương về, thêm đa dạng

Lập 2026-12-23 theo góp ý của chủ dự án: model người chỉ dành cho boss và quái mạnh. Quái cũ (xương) vẫn ổn, chỉ cần đa dạng thêm. Commit `a398937` (22/12) đã đổi toàn bộ quái sang người, sai bối cảnh.

**Trạng thái: đợt 1 và đợt 2 xong, code tới `a438370`, đã vào `main`.** Test 179/179, review không có lỗi chặn, build và soak sạch: [báo cáo P7](qa/P7-gate-report.md). Đợt 3 trở đi: xem "Kế hoạch dài" bên dưới, không còn chờ chủ dự án chơi thử. Ảnh xem trước nằm trong `.agent-work/previews/enemy-looks/` của máy cloud, không vào git.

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
Mỗi lane là một Sonnet trong một worktree tách từ `main` local. Lane xong là merge vào `main` local; chủ dự án push. Cột trạng thái cập nhật sau mỗi lần merge.

| Đợt | Lane | Việc | File sở hữu | Xong khi | Trạng thái |
|---|---|---|---|---|---|
| 3 | F | Bot chơi Endless tới chết, bật/tắt quái mới; đo né được hay không theo thời gian phản xạ; ảnh camera thật; quái ở ENTER LAB tự về chỗ | `tests/tools/lab_bot/`, `scripts/run_lab_bot.py`, `arena_lab_range.gd`, số của hai quái mới | bảng số, ảnh, smoke liên quan xanh | xong, `b700d39` |
| 3 | H | **Lỗi cũ, làm trước:** Kagari bấm né nhưng đi 0,00 m (thiết kế 3 m), vì `player_motor.gd` bác mọi yêu cầu trên 8 m/s. Skill tăng tầm né có thể làm Kane và Warden dính theo | `player_motor.gd`, `player.gd`, smoke | mọi nhân vật né đúng tầm đã ghi, có và không có skill; bot tính điểm của Kane y hệt | xong, `3deaa3c`; số bot của Kagari đo trước đó dùng cú né hỏng, cần đo lại ở 5b |
| 3 | G | Khiên lính khiên phải có tay cầm; dáng 4 khác dáng 1; quái nổ mang bom | `shield.tscn`, `grunt_looks.tres`, `burster.tscn`, `enemy/models/` | ảnh trước/sau, tối đa 14 lệnh vẽ mỗi con | xong, `653b52d` |
| 4 | 4a | Công bằng của hai quái mới: tín hiệu lính giáo chỉ báo khi True Issen với tới; quái nổ không đi mãi dưới người đang ở trên không. Tái hiện trước, chỉ sửa cái tái hiện được | chỉ `.gd` và `.tres` số trong `lancer/`, `burster/`, smoke của chúng | mỗi lỗi một smoke đỏ trước, xanh sau | xong, `89909e4` |
| 4 | 4b | Hình: (1) bỏ khiên ở dáng lính thường 1, 2, 5 vì không đỡ được gì; (2) màu nghỉ không trùng màu trạng thái: lính giáo hết xanh ngọc, pháp sư 7 hết đỏ hồng và hết đầu trọc, quái nổ thân cháy đen và chỉ bom có màu cam; (3) ảnh thử đầu xương 1,0 / 0,72 / 0,62 | `looks/`, `enemy_model.gd`, `enemy_mesh_merge.gd`, `lancer.tscn`, `burster.tscn`, `spear.tscn`, `enemy_model_smoke` | bảng ảnh ở camera thật, có bản đen trắng, có cháy, lạnh, choáng, tín hiệu đòn; mũ, mắt, đầu khớp nhau; bot tính điểm y hệt | xong, `0b6a243`; còn chờ chủ dự án chọn cỡ đầu |
| 5 | 5a | **Endless theo hồi.** Wave 1-6 y như cũ. 7-11 "Khoảng cách": quái nổ, lính giáo. 12-16 "Tầm nhìn": pháp sư với lính giáo hoặc lính thường. 17-21 "Sườn": sát thủ với pháp sư hoặc quái nổ. Rồi xoay vòng đội hình. Mỗi hồi mở bằng một wave nhẹ | `arena_waves.gd`, `playtest_arena.gd`, `endless_variety.*`, smoke của nó | không đội hình nào lặp trong 10 wave liền (7 đến 30); tối đa 5 quái, 2 lượt đánh; pháp sư và lính giáo không đánh từ ngoài màn hình; không tạo quái mới giữa trận; soak sạch; ảnh thật wave 7, 12, 17 | xong, `d946f345` |
| 5 | 5b | Đo lại bằng bot sau 5a | báo cáo | bảng ghép cặp như mục "Cách đọc số" | xong (xem "Số của 5b" và "Phần bổ sung của 5b") |
| 6 | 6a | Thêm 2 dáng lính thường bằng kiếm và mũ có sẵn trong repo, không khiên; dáng 5 hết giống dáng 2 | `looks/` | phân biệt được 7 dáng ở camera thật, cả đen trắng | xong; nâng số lính tạo sẵn lên 7 |
| 6 | 6b | Ảnh thử quái bay: đầu lâu có cánh xương, dựng từ đồ có sẵn, có bóng dưới đất. **Chỉ ảnh, chưa có gameplay** | thư mục tạm | ảnh gửi chủ dự án | lane rảnh |
| 6 | 6c | Ảnh và mô tả "kẻ cướp hồn": xương đi tới hút hồn rơi, đánh trúng thì ngắt. **Chỉ ảnh và mô tả** | thư mục tạm | gửi chủ dự án | sau 5b |
| rảnh | 7a | Dọn khóa cũ trong bộ nhớ chống lặp Style (`style_meter.gd:192-199`) | `style_meter.gd`, smoke | số khóa có chặn qua 1.000 mạng, điểm y hệt | lane rảnh |
| rảnh | 7b | Cập nhật `smoke_durations.json` | file đó | cùng số test | sau 5a |

**Số của lane F** (bot, không phải người chơi)
- Phản xạ 250-350 ms thì đi bộ thoát được cả hai con. Né thoát được với Kane; Kagari trượt vì lỗi ở lane H.
- Lính giáo: đi lùi trúng 100%, bước ngang thoát. Quái nổ: chạy ra, giết sớm hoặc hất đều được.
- Endless, 3 seed, wave đạt được khi bật / tắt quái mới: katana 16, 16, 13 / 9, 6, 9; găng 9, 8, 5 / 7, 9, 5; cung 5, 5, 6 / 5, 7, 6. Wave 4 và 7 không phải bức tường; wave 3 (elite đầu tiên) mới là chỗ mất nhiều máu nhất.
- Quái nổ bị bot giết 32 con, chưa nổ trúng lần nào. Có thể quá hiền, nhưng 3 seed chưa đủ để chỉnh.

**Số của 5b** (bot, không phải người chơi; 24/12, sau 5a). 120 trận Kane (20 seed × 3 vũ khí × bật/tắt) và 33 trận Kagari (seed 1-6, dừng sớm vì sắp hết hạn mức). Không lỗi script, không trận nào chạm 600 giây, không kẹt. "Tắt" = chỉ còn lính thường và elite. Ghép cặp cùng seed.

| Kane | wave đạt được, trung vị bật / tắt | số cặp bật hơn / kém / bằng | giây sống, bật / tắt | Đạt ngưỡng 20% và 8/10 |
|---|---|---|---|---|
| katana | 15 / 9,5 | 16 / 3 / 1 | 160 / 90 | **có** |
| găng | 6 / 7,5 | 5 / 9 / 6 | 68 / 81 | không |
| cung | 6 / 6 | 8 / 7 / 5 | 89 / 94 | không |

| Sát thương mỗi con ra sân (Kane, bật) | lính thường | lính giáo | pháp sư | sát thủ | quái nổ | elite |
|---|---|---|---|---|---|---|
| katana | 2,8 | 3,0 | 8,6 | 1,6 | 0,3 | 32 |
| găng | 5,1 | 10,3 | chưa đủ | - | 1,3 | 36 |
| cung | 3,5 | 15,5 | - | - | 0 | 47 |

| Chết theo hồi (Kane, bật) | 1-6 | 7-11 | 12-16 | 17-21 | 22+ | Đòn kết liễu |
|---|---|---|---|---|---|---|
| katana | 0 | 4 | 7 | 7 | 2 | elite 12, lính 5, pháp sư 2, giáo 1 |
| găng | 11 | 8 | 1 | 0 | 0 | lính 8, elite 7, giáo 5 |
| cung | 13 | 7 | 0 | 0 | 0 | giáo 8, elite 8, lính 4 |

- **Tường là wave elite (bội số của 3), không phải wave mở hồi.** Chết / tới được, bật: wave 6 15/51, wave 9 11/33, wave 12 4/17, wave 15 3/12; wave 7 1/36, wave 17 1/9 (mẫu nhỏ). Elite gây 46% sát thương của Kane ở cả bật và tắt.
- **Quái mới giúp katana đi xa hơn**, không đổi gì rõ cho găng và cung. Nguyên nhân chưa tìm.
- **Lính giáo đắt cho găng và cung:** mỗi con gây 2 đến 4 lần lính thường. Đây là tỉ số trong cùng trận, không phải so ghép cặp.
- **Quái nổ quá hiền:** bot giết 124, tự nổ 5, nổ trúng 2 lần (Kane).
- **Sát thủ:** mẫu nhỏ, chỉ katana tới được. Các trận không ghi sát thủ có đánh từ ngoài màn hình hay không.
- **Kagari so Kane** (5-6 cặp mỗi ô): không ô nào đạt ngưỡng; katana 12 / 12, găng 6 / 7, cung 6 / 6 (bật). Cung của Kagari kém hơn khi bật quái mới ở cả 5 cặp (79 / 115 giây), nhưng mẫu chưa đủ 10.
- So với số cũ 3 seed: katana vẫn cùng chiều (bật đi xa hơn). Găng và cung vẫn không khác rõ.

**Phần bổ sung của 5b** (bot, Linux, 24/12). 10 seed mỗi ô, ghép cặp bật / tắt quái mới; không lỗi script, không kẹt. Không ô nào đạt ngưỡng 20% và 8/10.

| Trung vị wave đạt được, Kane | katana | găng | cung |
|---|---|---|---|
| bắt đầu ở wave 7 | 18 / 17 | 11,5 / 11 | 9 / 9 |
| bắt đầu ở wave 12 | 19 / 19,5 | 15 / 15 | 14,5 / 14 |
| bắt đầu ở wave 17 | 30,5 / 26,5 | 20 / 21 | 20 / 19,5 |

- Kagari, trận tự nhiên: katana 10,5 / 10 và cung 6,5 / 5,5 (seed 7-10, bổ sung cho seed 1-6 ở trên), găng 4 / 4 (seed 1-10).
- Găng đo **sau** khi sửa `BL-speedcap`, katana và cung đo trước đó; đối chứng katana, cung, roi trong Lab y hệt trước và sau.
- Găng trước / sau `BL-speedcap`, trận tự nhiên, cùng 10 seed: Kane bật 7,5 / 6, tắt 7 / 6; Kagari bật 6 / 4, tắt 5,5 / 4. Kém hơn 27 cặp, hơn 9, bằng 4. Nguyên nhân là nhịp bấm đòn lao của bot, xem [NEXT_SESSION.md](NEXT_SESSION.md).
- Cung vẫn chịu lính giáo nặng nhất: mỗi con 13 đến 19 sát thương khi bắt đầu ở wave 7 và 12, lính thường 2 đến 7.
- Quái nổ vẫn hiền: ở wave 17 trúng 4 trên 63 con bị giết (katana và cung).

Đo lại đường né (`--escape`, một lần mỗi ô, trễ 0-700 ms tính từ lúc quái bắt đầu vung):

| | đi bộ, lính giáo | né, lính giáo | đi bộ / né, quái nổ |
|---|---|---|---|
| Kane | thoát tới 350 ms | trúng ở 0, 100, 700 ms | thoát mọi độ trễ |
| Kagari | thoát tới 350 ms | trúng ở 0, 700 ms | thoát mọi độ trễ |

Né quá sớm thì trúng vì lính giáo còn xoay theo. Kagari giờ né thoát được (lỗi ở lane H đã hết).

**Đề xuất, chưa đổi số nào:** (1) nếu muốn đổi độ khó thì xem elite trước; (2) chạy các trận bắt đầu ở wave 7, 12, 17 (`--start-wave`) và đủ 20 seed Kagari; (3) xem lại lính giáo với găng, cung và ngòi quái nổ sau khi có người chơi thử.

Quái mới vào Campaign ở map 3, không đổi roster Veyr: [Garden R01](campaign/garden-r01/PLAN.md).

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
| Cỡ đầu xương, sau khi có ảnh | giữ 1,0 nếu không chọn khác |
| Varkhan đổi nhịp ở 50% máu | để sau |
| Thú bốn chân từ gói CC0 bên ngoài; giấy phép và nội dung gói chưa kiểm | chỉ khi vẫn thấy thiếu sau đợt 5 |
| Chọn một phần thưởng giữa các wave Endless | charter chặn tới khi P7 đạt |
| Chạy CI trên nhánh này (tay, hoặc mở PR); merge `main`; nhận v1 | |

### Đã cân nhắc rồi bỏ
Bơm máu hay sát thương, quái thứ sáu, lượt đánh thứ ba. Làm sáng model người (đụng trận tính điểm). Quái trồi từ đất (người chơi sẽ tưởng chưa đánh được nó). Tách `player.gd` (không có lỗi nào đứng sau). Đổi elite cho khác Varkhan, trừ khi chủ dự án thấy nhầm.

## Kiểm tra cuối mỗi đợt
Xem "Cổng sau mỗi đợt" ở trên. Kết quả ghi vào [NEXT_SESSION.md](NEXT_SESSION.md).
