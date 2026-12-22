# Tiếp quản phiên sau

Viết ngày 2026-12-22. Phiên mới đọc file này trước, rồi `AGENTS.md`. Chi tiết và lịch sử: [STATUS.md](STATUS.md). Phiên cũ đã đóng, không còn agent nào chạy.

## Cách làm việc chủ dự án đã chốt
- Phiên chính chỉ điều phối: viết brief, đọc diff, merge, chạy bộ test cuối, báo cáo bằng tiếng Việt. Sonnet viết code, mỗi lane một worktree, không đụng file của nhau.
- Test xanh và review hết blocker thì merge luôn vào `main` local rồi báo SHA. Chủ dự án tự push.
- Worktree mới có thể xuất phát từ `origin/main` cũ, nên lane phải chạy `git merge main` trước.

## Đã xong
- Sửa lỗi lỡ trận 04c và B4 ngược (`7dcfd12`, `df3b8dd`), thêm log tiến trình campaign (`015ee67`). Windows headless 140/140 tại `df3b8dd`, sau đó chỉ thêm tài liệu.
- Chưa ai chơi tay bản này.

## Việc 1: chơi thử (chủ dự án)
1. Campaign mới, nhánh B tới sân, kéo tời, hạ lính búa, mở lối tắt về ngã rẽ.
2. Nhánh A, làm tương tự.
3. Vào A, bỏ giữa chừng ở A2 rồi sang B.

Có log mới trong `docs/playtests/` thì đọc log trước khi hỏi. Các event mới là `interact`, `group_start`, `group_clear`, `group_retreat`, `checkpoint`. Đạt khi cả ba lượt tới CP1, mở được lối tắt, không kẹt, nhóm đã xong không sinh lại. Để ý thêm chỗ loay hoay ở ngã rẽ và rơi liên tiếp ở mép tây sân.

## Việc 2: duyệt model quái (chủ dự án)
- Chủ dự án đã quyết bỏ bộ xương, đổi sang model CC0. Mẫu nằm ở nhánh local `art/enemy-model-candidates` (`83c25bb`), **chưa duyệt, chưa merge, chưa thay gì trong game**.
- Ảnh: `.agent-work/previews/enemy-models/`, xem `01_lineup.png` và `03_gameplay_candidates.png` trước. Thư mục này không vào git, chỉ có trên máy này. Dựng lại bằng `tests/tools/enemy_model_preview.gd` trên nhánh đó.
- Nguồn: Quaternius Modular Character Outfits - Fantasy, bản Standard miễn phí. License CC0 và SHA-256 ghi trong `PROVENANCE.txt`. Bản miễn phí chỉ có đồ Peasant và Ranger, giáp ghép thêm từ đồ có sẵn.
- Điểm yếu thấy trên ảnh: đầu búa còn là khối hộp thô, Varkhan cao khoảng ba lần Kane, kiếm của lính mảnh và tối nên khó thấy.
- Chưa có báo cáo của lane này vì phiên bị dừng: số tam giác, dung lượng texture và lỗi animation cần kiểm tra lại.

## Việc 3: sau khi ảnh được duyệt
- **Lane A, ngoại hình:** thay model toàn bộ quái theo ảnh đã duyệt, sửa các điểm yếu ở trên. Không đổi sát thương, hitbox hay nhịp đòn. Đo hiệu năng khi có bốn quái trên màn hình.
- **Lane B, sát thủ mới:** nhanh, vòng ra sườn, lao chém rồi lùi, máu ít, báo đòn rõ, có smoke riêng. Làm với model tạm nếu lane A chưa xong.
- Sau khi merge, thay một số lính thường ở A3, B3, 05c bằng sát thủ. Giữ nguyên 45 ID để save và điều kiện qua cửa không đổi.
- Tiếp theo mới tới cảnh trao ấn B01C. Kinh tế Campaign, Kagari đồng hành và Region II để sau.

## Lưu ý máy này
- Hook `C:/GitHooks/commit-msg` xóa dòng `Co-Authored-By`, nên các commit thiếu dòng Bifrost mà tổ chức yêu cầu. Không lách hook, chờ chủ dự án hoặc admin quyết định.
- Không có `gh`, SSH tới GitHub bị từ chối từ phiên Claude, nên chưa xem được CI.
