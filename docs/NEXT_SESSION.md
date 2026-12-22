# Tiếp quản phiên sau

Cập nhật 2026-12-22 22:30, giữa đêm tự chạy. Phiên mới đọc file này trước, rồi `AGENTS.md`. Chi tiết và lịch sử: [STATUS.md](STATUS.md).

## Cách làm việc chủ dự án đã chốt
- Phiên chính chỉ điều phối: viết brief, đọc diff, merge, chạy bộ test cuối, báo cáo bằng tiếng Việt. Sonnet viết code, mỗi lane một worktree, không đụng file của nhau.
- Test xanh và review hết blocker thì merge luôn vào `main` local rồi báo SHA. Chủ dự án tự push.
- Worktree mới có thể xuất phát từ `origin/main` cũ, nên lane phải chạy `git merge main` trước.
- Limit 5h chạm 97% thì dừng và viết handoff. Lịch chạy lại: 01:40 ngày 2026-12-23, chỉ còn nếu phiên Claude chưa đóng.

## Đã vào `main` local, chưa push
Mốc đã kiểm tra: `c368769`. Bộ test đầy đủ 150/150, `validate_project.py` OK, build Windows và mở thử exe ở chế độ headless đều được.
- **Model quái mới** thay toàn bộ bộ xương, theo ảnh đã duyệt. Chỉ đổi hình. Bốn quái trên màn hình chậm hơn khoảng 5% mỗi khung hình (đo trước vòng chỉnh màu cuối).
- **Sát thủ** ở A3, B3, 05c, mỗi nhóm thay một lính thường, giữ nguyên 45 ID. Lỗi cho True Issen khi cú lao đã trượt đã sửa ở `44f36cb`, review lần hai đạt.
- **Test Issen P5**: mép sân, góc, chuỗi Deflect, bấm loạn.
- **`run_smokes.py`**: một bài treo không còn làm hỏng cả lượt chạy.

## Đang làm, chưa merge
Xem `git worktree list` và `git log main..<nhánh>`.
- **Cảnh trao ấn B01C** (`worktree-agent-a67b7d6d51cba03aa`, bản đầu `dfe2916`): chạy trọn 9,6 giây, đang trau chuốt áo choàng, cổng vòm, thanh kiếm, dáng Kane, dòng chữ.
- **UI vũ khí** (`worktree-agent-aef01643296f9fb83`): làm lại Armory và màn chọn vũ khí. Ảnh cũ ở `.agent-work/previews/weapon-ui/before/`.
- **`show_fps_smoke` trượt thất thường** (`worktree-agent-a963a746a3d8a2485`): đang tìm gốc lỗi.

## Cần chủ dự án chơi thử
1. Campaign mới, nhánh B tới sân, kéo tời, hạ lính búa, mở lối tắt về ngã rẽ. Không dùng save 17:05 vì save đó đã xong B.
2. Nhánh A, làm tương tự.
3. Vào A, bỏ giữa chừng ở A2 rồi sang B.
4. Đánh sát thủ ở A3 hoặc B3: đọc đòn có kịp không, máu 40 và sát thương 16 có hợp không.

Có log mới trong `docs/playtests/` thì đọc log trước khi hỏi. Event campaign: `interact`, `group_start`, `group_clear`, `group_retreat`, `checkpoint`.

## Chờ chủ dự án quyết
- Vùng trúng đòn của Varkhan vẫn cao 5,2 m, model mới khoảng 4 m.
- Bấm né đều nhịp mà không nhìn đòn vẫn ra True Issen tới khoảng 1/4 số lần (mẫu nhỏ, số liệu trong `docs/qa/P5-gate-report.md`).
- Sát thủ trắng xóa khoảng 0,4 giây khi lao, do hiệu ứng chớp chung của mọi quái.
- Hook `C:/GitHooks/commit-msg` xóa dòng `Co-Authored-By: Bifrost` mà tổ chức yêu cầu. Không lách hook.

## Để sau
Kinh tế Campaign, Kagari đồng hành và Region II.

## Lưu ý máy này
- Không có `gh`, SSH tới GitHub bị từ chối từ phiên Claude, nên chưa xem được CI và không biết remote có gì mới.
- Import của Godot có thể sửa nhiều file `.import` đang được git theo dõi. Hoàn lại, đừng commit.
