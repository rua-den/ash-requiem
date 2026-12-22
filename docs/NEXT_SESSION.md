# Tiếp quản phiên sau

Cập nhật 2026-12-23 rạng sáng, giữa đêm tự chạy. Phiên mới đọc file này trước, rồi `AGENTS.md`. Chi tiết và lịch sử: [STATUS.md](STATUS.md).

## Cách làm việc chủ dự án đã chốt
- Phiên chính chỉ điều phối: viết brief, đọc diff, merge, chạy bộ test cuối, báo cáo bằng tiếng Việt. Sonnet viết code, mỗi lane một worktree, không đụng file của nhau.
- Test xanh và review hết blocker thì merge luôn vào `main` local rồi báo SHA. Chủ dự án tự push.
- Worktree mới có thể xuất phát từ `origin/main` cũ, nên lane phải chạy `git merge main` trước.
- Limit 5h chạm 97% thì dừng và viết handoff.

## Đã vào `main` local, chưa push
Mốc đã kiểm tra: `b48f10b`. Bộ test đầy đủ 161/161, `validate_project.py` OK, build Windows và mở thử exe ở chế độ headless đều được. Mốc này còn một lỗi review chặn ở menu tay cầm (xem dưới); mốc không có lỗi chặn nào là `bf72031`, nhưng menu ở đó chưa dùng được bằng tay cầm.
- **Model quái mới** thay toàn bộ bộ xương, theo ảnh đã duyệt. Chỉ đổi hình. Bốn quái trên màn hình chậm hơn khoảng 5% mỗi khung hình (đo trước vòng chỉnh màu cuối).
- **Sát thủ** ở A3, B3, 05c, mỗi nhóm thay một lính thường, giữ nguyên 45 ID. Lỗi cho True Issen khi cú lao đã trượt đã sửa ở `44f36cb`, review lần hai đạt.
- **Test Issen P5**: mép sân, góc, chuỗi Deflect, bấm loạn.
- **Cảnh trao ấn B01C** (`03e398c`): 9,6 giây, bỏ qua được mọi lúc, review đạt. Có test cho lỗi ghi save, pause, thoát giữa cảnh. Ảnh ở `.agent-work/previews/b01c/round2/`. Ở góc máy xa, ngón tay Kane khó thấy và tay che gần hết ấn sau khi cầm lên.
- **Bộ đếm FPS** không còn nhảy số hai lần sau khi game khựng (`c716b29`).
- **`run_smokes.py`**: một bài treo không còn làm hỏng cả lượt chạy.

- **UI vũ khí và chọn nhân vật** (`e88bc9c`, `b48f10b`): nhân vật diễn đòn thật, so sánh với món đang cầm, mọi đòn nằm trong khung. Ảnh ở `.agent-work/previews/weapon-ui/round2/`. Lần đầu xem một món trên tay thường khựng 18-65 ms.
- **Tay cầm dùng được mọi menu** (`b48f10b`): A chọn, B quay lại. Mới thử bằng tín hiệu giả lập.
- **Test cho gate P4, P6, P7** (`bf72031`): 7 bài mới, số liệu trong `docs/qa/P4-gate-report.md`, `P6-gate-report.md`, `P7-gate-report.md`. Không gate nào được đánh dấu đạt.

## Đang làm, chưa merge
Lane I (nhánh `worktree-agent-a7682421217c7a77f`):
- Lỗi chặn: gán Đánh nhẹ vào B thì B ở màn chọn nhân vật lại chọn thay vì quay lại.
- Màn kết quả: B chỉ được chuyển sang nút Main Menu, không tự thoát.
- Intro Veyr: B bỏ qua từng đoạn như Esc. Màn chọn vũ khí: ẩn gợi ý đổi ô khi trùng nút.
- Nhạc menu vẫn phát khi thoát game nên có lúc báo `2 resources still in use at exit`.
- Gợi ý phím ở pause, nhãn V và nút đổi ô theo thiết bị đang dùng.

Xong thì merge, chạy toàn bộ test, build lại Windows.

## Cần chủ dự án chơi thử
1. Campaign mới, nhánh B tới sân, kéo tời, hạ lính búa, mở lối tắt về ngã rẽ. Không dùng save 17:05 vì save đó đã xong B.
2. Nhánh A, làm tương tự.
3. Vào A, bỏ giữa chừng ở A2 rồi sang B.
4. Hạ Varkhan và xem hết cảnh trao ấn, rồi thử bỏ qua cảnh ở lượt sau.
5. Đánh sát thủ ở A3 hoặc B3: đọc đòn có kịp không, máu 40 và sát thương 16 có hợp không.

Có log mới trong `docs/playtests/` thì đọc log trước khi hỏi. Event campaign: `interact`, `group_start`, `group_clear`, `group_retreat`, `checkpoint`.

## Chờ chủ dự án quyết
- Trận Lab quá ngắn so với tiêu chí P7 (5-10 phút): bot không biết chết dọn xong trong 47-106 giây, chủ dự án thắng trong khoảng 95 giây. Kéo dài trận hay sửa tiêu chí bằng ADR?
- Style: lặp một đòn vẫn lên SS sau 75 giây (kịch bản giả lập). Đánh đa dạng chỉ hơn bấm một nút 1,19 lần với katana, 1,08 lần với găng.
- Pháp sư trong Lab không chờ lượt tấn công: có lúc 3-4 mối đe dọa cùng lúc, khoảng 1/20 phát bắn bắt đầu ngoài màn hình.
- Vùng trúng đòn của Varkhan vẫn cao 5,2 m, model mới khoảng 4 m.
- Bấm né đều nhịp mà không nhìn đòn vẫn ra True Issen tới khoảng 1/4 số lần (mẫu nhỏ, số liệu trong `docs/qa/P5-gate-report.md`).
- Sát thủ trắng xóa khoảng 0,4 giây khi lao, do hiệu ứng chớp chung của mọi quái.
- Hook `C:/GitHooks/commit-msg` xóa dòng `Co-Authored-By: Bifrost` mà tổ chức yêu cầu. Không lách hook.

## Để sau
Kinh tế Campaign, Kagari đồng hành và Region II.

## Lưu ý máy này
- Không có `gh`, SSH tới GitHub bị từ chối từ phiên Claude, nên chưa xem được CI và không biết remote có gì mới.
- Import của Godot có thể sửa nhiều file `.import` đang được git theo dõi. Hoàn lại, đừng commit.
