# Kế hoạch quái: trả xương về, thêm đa dạng

Lập 2026-12-23 theo góp ý của chủ dự án: model người chỉ dành cho boss và quái mạnh. Quái cũ (xương) vẫn ổn, chỉ cần đa dạng thêm. Commit `a398937` (22/12) đã đổi toàn bộ quái sang người, sai bối cảnh.

**Trạng thái: đợt 1 và đợt 2 xong, code tới `a438370`, đã push lên nhánh của phiên, chưa vào `main`.** Test 179/179, review không có lỗi chặn, build và soak sạch: [báo cáo P7](qa/P7-gate-report.md). Còn đợt 3, chờ chủ dự án chơi thử. Ảnh xem trước nằm trong `.agent-work/previews/enemy-looks/` của máy cloud, không vào git.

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

## Đợt 3, chờ chủ dự án chơi thử
- Đưa quái mới vào Campaign (Map 2) hoặc trận tính điểm.
- Chỉnh số quái mới theo log chơi thật.
- Quái không phải dạng người (thú, bay): cần asset CC0 mới, phải duyệt ảnh trước.

## Kiểm tra cuối mỗi đợt
`run_smokes.py`, `validate_project.py`, một `ash-review` chỉ đọc, build Windows, soak khi đụng vòng đời quái. Kết quả ghi vào [NEXT_SESSION.md](NEXT_SESSION.md).
