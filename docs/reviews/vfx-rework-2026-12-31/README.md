# Bàn giao: làm lại VFX combat (dở dang)

Viết 2026-12-31. Người nhận đọc file này trước, rồi `AGENTS.md`. Nhánh này tách từ `main` tại `770aa120`, chỉ có tài liệu và ảnh, không đổi code game.

## Chủ dự án muốn gì
- 24/12: thêm nhiều VFX. Xem bản đầu thì chê: "hiệu ứng flash quá nhìn rẻ tiền", yêu cầu tìm VFX miễn phí xịn về dùng, code mạnh và tối ưu.
- 31/12: dừng ở đây, viết bàn giao cho người khác làm tiếp. Chủ dự án **chưa duyệt** hình nào trong bộ mới.

## Đang ở đâu
| Phần | Nhánh, commit | Tình trạng |
|---|---|---|
| Bản đầu, bị chê | PR #98 | Không chạy trong game. Đừng dùng lại hình của nó |
| Va chạm | `lane/v2-combat` `1473965d` | Xong vòng hình 1 trên 3 dự định. Issen, đòn nhẹ, nặng, Slam, đỡ hoàn hảo, quái chết. Code hiệu ứng boss và chương III đã sửa theo, chưa chụp ảnh |
| Vệt vũ khí | `lane/v3-blade` `0d739bf3` | Xong vòng hình 1 trên 3 cho katana, song đao, găng, roi, cung |
| Quái trúng đòn, số sát thương | chưa có code | Quái vẫn trắng xóa cả người khi trúng đòn; số sát thương quá to so với nhân vật |

Hai lane dừng giữa chừng vì hết hạn mức tài khoản, không phải vì xong. Code chưa ai review.

**Đã chạy trên Linux (31/12, code trên hai nhánh, không phải trên `main` mới):**
- `lane/v2-combat`: 18/19 test liên quan đạt, validator OK. `combat_fx_smoke` đỏ vì test còn hỏi tên loại cũ (`stroke`, `arc`, `ring`, `crack`, `crown`) mà bể hiệu ứng mới đã bỏ. Viết lại phần đó theo tên loại mới, giữ ý kiểm tra số lượng tối đa.
- `lane/v3-blade`: 20/20 test liên quan đạt, validator OK.
- Chưa làm: so trận Lab cùng seed trước và sau, đo CPU và draw call, bộ test đầy đủ, xem trên GPU thật.

## Ảnh
Trong [pictures/](pictures). Mỗi ảnh là chuỗi khung liên tiếp sau lúc chạm, chụp bằng phần mềm, không có GPU. Màu sáng ngoài đời có thể khác.

| Thư mục | Nội dung |
|---|---|
| `rejected-v1`, `rejected-v1-boss` | Bản bị chê (`after_*`) và game trước đó (`before_*`). Có hai ảnh màn Credits |
| `impact-before`, `impact-round1` | Va chạm: bản bị chê và bản mới vòng 1 |
| `blade-before`, `blade-round1` | Vệt vũ khí trước và sau. `blade-before` còn có ảnh quái trúng đòn (`hit_*`), báo đòn (`tell_*`) và số sát thương |

Xem trước: [Issen](pictures/impact-round1/lab_issen.webp), [Slam](pictures/impact-round1/lab_slam.webp), [đỡ hoàn hảo](pictures/impact-round1/lab_guard.webp), [roi](pictures/blade-round1/lab_chain_whip_2x.webp), [katana](pictures/blade-round1/lab_katana_2x.webp).

**Nhận xét của điều phối về vòng 1:**
- Tốt hơn hẳn: Issen là nét mực mảnh ánh vàng rồi loang thành tro. Slam nứt đất có than hồng và bụi cuộn ra. Đỡ hoàn hảo tóe tia rồi để lại khói đen. Roi thành sợi than hồng mảnh thay cho dải cam bè.
- Còn yếu: đòn nặng hơi nhạt. Bụi của Slam trông như mây rời. Vệt katana và găng vẫn hơi trắng và nhỏ ở camera thật. Issen bị số sát thương che một phần.

## Chuyển sang `main` mới
**Đừng merge thẳng hai nhánh.** Chúng tách từ code ngày 24/12, mang theo cả bản bị chê, và xung đột ở 8 file (va chạm) và 8 file (vệt vũ khí). `main` cũng đã viết lại lịch sử ngày 31/12. Tạo nhánh mới từ `main`, rồi lấy từng phần.

`main` hiện đã có những thứ sau, phải tôn trọng:
- `game/vfx/issen/issen_stroke.gd`: nét Issen. `docs/NEXT_SESSION.md` ghi giữ theo ảnh duyệt R02. Đề xuất: giữ nét, chỉ thêm mực và tro phía sau.
- `game/vfx/impact/ground_impact.gd`: phản hồi đất cho đòn nặng và Slam. Thay hay giữ là việc phải hỏi chủ dự án; đừng để hai hệ chạy chồng.
- Gameplay Contract mục 9: không vẽ ký hiệu, chớp cảnh báo hay vùng đòn của quái. Hiệu ứng mới không được làm sống lại chúng.
- `scripts/check_fx_parity.py`: so Effects Low và High cùng seed.

**Lấy gì từ `lane/v2-combat`:**
1. `game/vfx/combat/` (trừ các file `main` không cần), `game/vfx/textures/`, `scripts/build_vfx_textures.py`.
2. Chỗ nối vào game nằm ở các commit cũ hơn cùng nhánh: `f4247b6b` (đấu trường), `fc9a5b2b` (chương III, Kagari), `d338041a` (Varkhan, Kagari boss). Nối lại bằng tay: `playtest_arena.gd`, `arena_style_wiring.gd` rồi tới các boss.
3. `hit_spark.gd` và `ash_burst.gd` đã đổi ở cả hai bên. Nhiều nơi gọi `AshHitSpark.spawn`, giữ nguyên chữ ký hàm.

**Lấy gì từ `lane/v3-blade`:** `game/vfx/trail_ribbon.gd`, `game/vfx/shaders/blade_trail.gdshader`, `game/vfx/textures/trails/`, rồi áp thay đổi ở `sword_trail.gd`, các rig và file `*_trail.tres`.

## Việc còn lại, theo thứ tự
1. Hỏi chủ dự án ảnh vòng 1 có đúng hướng không, và chọn thay hay giữ phần đất nứt hiện có của `main`.
2. Chuyển sang nhánh mới từ `main` như trên. Chụp cùng một cảnh với bản đang chạy trên `main`, đặt cạnh nhau.
3. Làm phần quái trúng đòn: viền ngà vàng và ám màu 25-35%, giữ 2 khung, hết trước khung 10. Rồi thu gọn số sát thương.
4. Hai vòng hình nữa cho cả hai lane, trên sàn tối và sàn sáng. Theo ghi chép research, Vườn và chương III xử lý màu tuyến tính nên giá trị trên 1 thành trắng bệt; **chưa kiểm lại**.
5. Chụp và sửa hiệu ứng boss, chương III.
6. Bản quyền: `lane/v2-combat` **chưa có** `PROVENANCE.md` cho texture, chưa có dòng trong `THIRD_PARTY_NOTICES.md`, `scripts/scan_provenance.py` và màn Credits. `lane/v3-blade` có `PROVENANCE.md` nhưng cũng chưa có mấy dòng chung đó. Phải xong trước khi merge.
7. Thêm vật liệu mới vào `vfx_warmup.gd`, sửa `combat_fx_smoke`, đo chi phí ở cảnh 12 quái, so trận Lab cùng seed.

## Luật hình đã chốt khi làm
- Tối, tiết chế: mực, tro, than hồng, vàng cũ, đỏ máu. Trắng tinh chỉ ở lõi nhỏ, 1-3 khung.
- Mỗi đòn một điểm sáng chính. Thứ tự: lóe, hình chém, tia lửa, khói, vết trên đất. Không hiện cùng lúc.
- Tan bằng vân nhiễu, không viền cứng, không vòng tròn trắng.
- Hiệu ứng chỉ là hình: không ghi trạng thái combat, không dùng bộ sinh số ngẫu nhiên của combat, không đổi thời gian.

## Nguồn và nghiên cứu
- [RESEARCH.md](RESEARCH.md): cách dựng, kỹ thuật Godot, bảng thời gian. Số khung là đề xuất của người nghiên cứu, không phải đo từ game thật.
- [SOURCES.md](SOURCES.md): địa chỉ, bản quyền, mã SHA-256. File gốc không nằm trong git, phải tải lại.
- Texture đang dùng: Unity Labs (CC0), XSXB-Slash (MIT, một phần do AI tạo theo ghi chú của tác giả), nét cọ Dino0040 (CC0), vết nứt tự vẽ bằng script.
- itch.io chặn tải tự động. Chủ dự án có thể tự tải [Binbun Hit FX](https://binbun3d.itch.io/hit-fx); kết quả tìm kiếm ghi CC0, chưa đọc được trang để xác nhận.
- [capture/](capture): hai script dựng cảnh chụp ảnh, viết cho code cũ. Đổi đuôi về `.gd`, sửa đường dẫn `_out`.
