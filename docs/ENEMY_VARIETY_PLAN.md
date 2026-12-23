# Kế hoạch quái: trả xương về, thêm đa dạng

Lập 2026-12-23 theo góp ý của chủ dự án: model người chỉ dành cho boss và quái mạnh. Quái cũ (xương) vẫn ổn, chỉ cần đa dạng thêm. Commit `a398937` (22/12) đã đổi toàn bộ quái sang người, sai bối cảnh.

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
