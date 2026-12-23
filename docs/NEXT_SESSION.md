# Tiếp quản phiên sau

Cập nhật 2026-12-23, sau đợt tự chạy qua đêm và lần cập nhật wiki. Phiên mới đọc file này trước, rồi `AGENTS.md`. Chi tiết và lịch sử: [STATUS.md](STATUS.md).

## Bắt đầu phiên mới
1. Chạy `git status -sb` và `git log --oneline -5`. Chủ dự án có thể đã push hoặc commit thêm.
2. Xem `docs/playtests/` có log mới hơn phiên 2026-12-23 09:25 không. Có thì đọc trước khi hỏi. Ba phiên sáng 23/12 đã tóm tắt ở dưới.
3. Hỏi chủ dự án đã quyết gì ở mục "Chờ chủ dự án quyết". Chưa quyết thì chưa đổi những phần đó.

Không còn lane, agent hay lịch hẹn giờ nào cần chờ.

## Log chơi sáng 2026-12-23 (bản `72c43e2`)
Mới đọc số liệu, chưa sửa gì. Chủ dự án chưa kể cảm giác khi chơi, nên hỏi trước.
- **09:18, Campaign, 98 giây:** dọn A2, A3, A4, hạ lính búa trong 4,7 giây, mở CP1, qua bản đồ hai. Rơi khỏi đường 2 lần: khoảng (-11, -48) và mép đông sân (11, -125). Bấm rương T04 3 lần đều bị từ chối, vì rương cần đồng minh chưa có trong game.
- **09:19, Campaign, 145 giây:** dọn hết xưởng và kho K, hạ Varkhan trong khoảng 22 giây, còn 36/120 máu, không chết lần nào. Log không cho biết cảnh trao ấn được xem hết hay bỏ qua.
- **09:25, Kagari, 25 giây:** tới wave 4, không mất máu, thoát từ Pause.
- **Chung:** FPS trung vị 60, thấp nhất 31. Không đỡ đòn thành công lần nào. Trong A3 và 05c, hai nhóm có sát thủ, chủ dự án không mất máu.
- **Có thể vẫn là save cũ:** phiên đầu bắt đầu ngay ở A2, không có nhóm 01, 02 hay 04a, 04b. Vì vậy campaign mới từ đầu và nhánh B sau bản sửa cổng coi như chưa được thử.

Đáng xem xét, cần chủ dự án đồng ý: lời nhắc ở T04 có làm người chơi tưởng mở được không, và lính búa cùng Varkhan có chết quá nhanh không.

## Cách làm việc chủ dự án đã chốt
- Phiên chính chỉ điều phối: viết brief, đọc diff, merge, chạy bộ test cuối, báo cáo bằng tiếng Việt. Sonnet viết code, mỗi lane một worktree, không đụng file của nhau.
- Test xanh và review hết blocker thì merge luôn vào `main` local rồi báo SHA. Chủ dự án tự push.
- Worktree mới có thể xuất phát từ `origin/main` cũ, nên lane phải chạy `git merge main` trước.
- Limit 5h chạm 97% thì dừng và viết handoff. Hook nhắc việc này nằm trong `.claude/settings.local.json` và `.agent-work/usage_guard.py`, chỉ có trên máy này.
- Trả lời chủ dự án bằng tiếng Việt, ngắn, xưng hô mày/tao.

## Đã vào `main`
Mốc code đã kiểm tra: `d4d80bc`. Chủ dự án đã push tới `e18ffe3`. Từ mốc code tới đó chỉ có tài liệu, log và `project.godot` do editor xuống dòng lại (nội dung giống hệt khi bỏ khoảng trắng). Chưa chạy lại bộ test sau đó. Bộ test đầy đủ 161/161, `validate_project.py` OK, build Windows và mở thử exe ở chế độ headless đều sạch. Không còn lỗi review chặn nào.
- **Model quái mới** thay toàn bộ bộ xương, theo ảnh đã duyệt. Chỉ đổi hình. Bốn quái trên màn hình chậm hơn khoảng 5% mỗi khung hình (đo trước vòng chỉnh màu cuối).
- **Sát thủ** ở A3, B3, 05c, mỗi nhóm thay một lính thường, giữ nguyên 45 ID. Lỗi cho True Issen khi cú lao đã trượt đã sửa ở `44f36cb`, review lần hai đạt.
- **Test Issen P5**: mép sân, góc, chuỗi Deflect, bấm loạn.
- **Cảnh trao ấn B01C** (`03e398c`): 9,6 giây, bỏ qua được mọi lúc, review đạt. Có test cho lỗi ghi save, pause, thoát giữa cảnh. Ảnh ở `.agent-work/previews/b01c/round2/`. Ở góc máy xa, ngón tay Kane khó thấy và tay che gần hết ấn sau khi cầm lên.
- **Bộ đếm FPS** không còn nhảy số hai lần sau khi game khựng (`c716b29`).
- **`run_smokes.py`**: một bài treo không còn làm hỏng cả lượt chạy.

- **UI vũ khí và chọn nhân vật** (`e88bc9c`, `b48f10b`): nhân vật diễn đòn thật, so sánh với món đang cầm, mọi đòn nằm trong khung. Ảnh ở `.agent-work/previews/weapon-ui/round2/`. Lần đầu xem một món trên tay thường khựng 18-65 ms.
- **Tay cầm dùng được mọi menu** (`b48f10b`, `277e554`, `d4d80bc`): A chọn, B luôn quay lại kể cả khi gán Đánh nhẹ vào B. Ở màn kết quả B chỉ chuyển sang nút Main Menu. Mới thử bằng tín hiệu giả lập.
- **Thoát game** không còn báo rò rỉ tài nguyên (`7696d66`).
- **Test cho gate P4, P6, P7** (`bf72031`): 7 bài mới, số liệu trong `docs/qa/P4-gate-report.md`, `P6-gate-report.md`, `P7-gate-report.md`. Không gate nào được đánh dấu đạt.

- **Wiki** (`72c43e2`): `docs/wiki/index.html` đã có Veyr, kẻ địch mới, tên vũ khí hiện tại, bảng tay cầm và mục Tiếp theo. Phần tự sinh cập nhật bằng `python scripts/build_wiki.py`, phần còn lại sửa tay.

## Việc tiếp theo, không còn lane nào chạy dở
1. Hỏi cảm giác của ba phiên sáng 23/12, rồi sửa những gì chủ dự án nêu.
2. Làm theo các quyết định ở mục "Chờ chủ dự án quyết".
3. Nếu còn thời gian: giảm khựng khi xem một vũ khí trên tay lần đầu (chưa làm nóng shader trước), và phóng to nhân vật ở các đòn dài của Mars.

## Cần chủ dự án chơi thử
1. Campaign mới từ đầu, nhánh B tới sân, kéo tời, hạ lính búa, mở lối tắt về ngã rẽ. Không dùng save 17:05 vì save đó đã xong B.
2. Nhánh A từ đầu (phiên 09:18 chỉ có A2 tới A4).
3. Vào A, bỏ giữa chừng ở A2 rồi sang B.
4. Varkhan đã hạ được. Còn cần nhận xét về cảnh trao ấn: xem hết một lần, bỏ qua một lần.
5. Đánh sát thủ ở A3 hoặc B3: đọc đòn có kịp không, máu 40 và sát thương 16 có hợp không.
6. Xem Armory, màn chọn vũ khí, màn chọn nhân vật. Nếu có tay cầm thật thì đi hết menu bằng tay cầm.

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
- Bốn worktree trong `.codex/worktrees/` không phải của phiên này, đừng xóa.
- Ảnh xem trước nằm trong `.agent-work/previews/`, không vào git.
- Không có `gh`, SSH tới GitHub bị từ chối từ phiên Claude, nên chưa xem được CI và không biết remote có gì mới.
- Import của Godot có thể sửa nhiều file `.import` đang được git theo dõi. Hoàn lại, đừng commit.
