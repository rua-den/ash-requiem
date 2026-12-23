# Tiếp quản phiên sau

Cập nhật 2026-12-23, phiên cloud buổi chiều. Phiên mới đọc file này trước, rồi `AGENTS.md`. Chi tiết và lịch sử: [STATUS.md](STATUS.md).

## Bắt đầu phiên mới
1. Chạy `git status -sb` và `git log --oneline -5`. Chủ dự án có thể đã push hoặc commit thêm.
2. Xem `docs/playtests/` có log mới hơn phiên 2026-12-23 16:48 không. Có thì đọc trước khi hỏi.
3. Làm theo mục "Việc kế tiếp".

## Đang ở đâu
P0 đến P3 đạt. P4 đến P7 còn mở, chủ yếu chờ chủ dự án chơi tay. Ưu tiên đã đề xuất: chốt v1 Combat Lab trước, chưa mở nội dung lớn mới.

## Cách làm việc chủ dự án đã chốt
- Phiên chính chỉ điều phối: viết brief, đọc diff, merge, chạy bộ test cuối, báo cáo bằng tiếng Việt. Sonnet viết code, mỗi lane một worktree, không đụng file của nhau.
- Test xanh và review hết blocker thì merge luôn vào `main` local rồi báo SHA. Chủ dự án tự push.
- Worktree mới có thể xuất phát từ `origin/main` cũ, nên lane phải chạy `git merge main` trước.
- Limit 5h chạm 97% thì dừng và viết handoff. Hook nhắc việc này nằm trong `.claude/settings.local.json` và `.agent-work/usage_guard.py`, chỉ có trên máy này.
- Trả lời chủ dự án bằng tiếng Việt, ngắn, xưng hô mày/tao.

## Đợt mới nhất 23/12, code game tới `6f10858`
Cùng nhánh `claude/modest-shannon-cd7j37`, đã push, chưa vào `origin/main`. Kết quả kiểm tra nằm trong [báo cáo P7](qa/P7-gate-report.md).
- **Log 16:46 và 16:48** là chế độ luyện (`combat_lab`), không phải trận tính điểm. Số liệu nằm trong báo cáo P4 đến P7.
- **Menu chính** có nút **3-WAVE CHALLENGE** cho trận tính điểm. Mô tả nút chỉ hiện khi rê chuột, bàn phím và tay cầm không thấy.
- **Render scale "Auto"** là mặc định: GPU quá tải kéo dài thì hạ 100, 85, 70%, không tăng lại giữa trận. Mức 100% lưu từ trước được đọc thành Auto; chọn lại 100% thì giữ. Chưa có số đo GPU thật.
- **"2880x1620" trong log cũ không phải số điểm ảnh**, chỉ là cửa sổ nhân tỉ lệ giao diện. Dùng `render_px`. Hệ số sửa sai theo số đó đã bỏ, nên 85% và 70% giờ nét hơn và nặng hơn trước.
- **GPU 25 ms ở 1080p, Effects High:** chưa rõ nguyên nhân, độ phân giải không giải thích hết.
- **Bot trận tính điểm:** `python scripts/run_lab_bot.py`, 57 trận, bảng số trong [báo cáo P6](qa/P6-gate-report.md). Chưa chỉnh số cân bằng nào.

## Đợt trước 23/12, code tới `20d48e2`
Cùng nhánh `claude/modest-shannon-cd7j37`, đã push, chưa vào `origin/main`. Test 172/172 trên Linux, review không có lỗi chặn.
- **Log chơi:** gom lại ghi mỗi giây một lần. Có thêm `session_kind` (lab, endless, training, tutorial, combat_lab, campaign), loại quái, `soul_dropped`, `soul_expired`, `absorb_refused`, `run_end` (rank, điểm, thưởng), và số liệu cho từng lần khựng hình. Trên Linux không đo được là nhẹ hơn. Chưa kiểm trên Windows, nhất là đoạn cuối log khi bấm Stop.
- **Rơi vực map 1:** tường vô hình trên lan can (lớp vật lý 6, chỉ chặn người chơi trong Campaign), lan can thật ở mép nam của sân, chỗ hồi sinh chỉ lưu trên sàn. Bệ bánh xe nước không còn nhảy tắt xuống kênh được, phải đi cầu thang; chủ dự án đã được báo. Map 2 có chỗ hồi sinh mới nhưng chưa có tường vô hình.
- **Giao diện:** hai nhánh Steady Draw ghi rõ mức, hai thẻ vũ khí bằng nhau (`loadout_smoke` xanh cả trên Linux), kiểu cửa sổ và độ phân giải chỉ lưu khi bấm Keep.
- **Giới hạn nhỏ:** trên dốc gắt, lan can sát người vẫn tính là sàn, nên chỗ hồi sinh có thể sát mép (vẫn trên sàn). Đi từ map 2 về map 1 thì log vẫn ghi `unfinished`.

## Phiên cloud 23/12, code tới `f7181df`
Nằm trên nhánh `claude/modest-shannon-cd7j37`, chưa vào `origin/main`. Chủ dự án tự merge và push `main`.
- **Log 14:38 và 14:40** đều là Campaign, Kane, katana, không có trận Lab. Số liệu nằm trong báo cáo P4 đến P7.
- **Style:** R-5-06 đã sửa, `loop_gain_scale` 0,65 xuống 0,40. Đánh đa dạng hơn lặp một nút 1,69 lần (katana), 1,51 lần (găng). Spam găng giờ lên A, cung đánh đa dạng lên S. Chưa kiểm bằng trận Lab thật.
- **Skill tree:** dùng lại 27 tranh của chủ dự án, có trong bản build. Chủ dự án xác nhận tự gen và giữ quyền ngày 23/12; tên công cụ chưa ghi. Hình vẽ bằng code chỉ là dự phòng.
- **Armory:** camera đứng yên theo từng vũ khí, nhân vật không bị giật khi cầm cung. Roi Mars được kéo gần, đầu roi ra ngoài khung. Test bao cả skin Crimson Shroud và Kane R4.
- **Áo choàng Kagari** (skin tím mặc định): nửa dưới không còn tách khỏi nửa trên khi vung nhanh.
- **Kiểm tra trên Linux:** 169/170, cái đỏ là `loadout_smoke`, đã sửa ở đợt trên. Nguyên nhân là chiều cao lẻ, không phải thiếu font. Review không có lỗi chặn.

## Đã vào `main` ngày 23/12
Mốc code đã kiểm tra: `526329f`. Bộ test đầy đủ 169/169, `validate_project.py` OK, build Windows và mở thử exe headless đều sạch, review không có lỗi chặn. Chưa ai chơi tay bản này.
- **Lab dài hơn:** 40 quái thay vì 12, vẫn 3 wave, tối đa 5 con sống, máu không đổi. Bot mất 144-309 giây. Ước tính người chơi 5-8 phút, chưa đo.
- **Pháp sư trong Lab** chờ lượt đánh, đạn đang bay tính là một mối đe dọa, chỉ bắt đầu bắn khi ở trong màn hình. Campaign, Endless, Training không đổi.
- **Style:** một đòn hoặc chuỗi cố định tới 4 đòn dừng ở A (700 điểm). Một nhát trúng nhiều quái tính là một đòn. Đỡ hoàn hảo và Issen không bị phạt.
- **True Issen:** từ 2 lần bấm né không ra Issen trong 90 tick thì lần sau chỉ là né thường. Nhịp 60 tick vẫn ra 17,1%, cố ý không chặn.
- **Varkhan:** vùng trúng đòn 4,1 m, khớp model. **Sát thủ:** viền vàng thay cho trắng xóa, thời điểm giữ nguyên.
- **Thưởng Lab** về mức cũ: Cinder nhân 0,319 (42/46/52 ở B/A/S), Mastery nhân 0,68 Edge, 0,335 Vigil, 0,24 Pyre. Các số nằm trong `combat_lab.tres`.
- **Bảng kỷ lục Lab mới** thay bảng cũ theo quyết định của chủ dự án (`records_revision = 2`). Endless giữ nguyên.
- **Hiệu ứng Cinder Step và hồn** làm lại, ảnh ở `.agent-work/previews/cinder-fx/`. Màu hồn đổi từ xanh nhạt sang vàng ngà, chờ chủ dự án xem.
- **Đạn pháp sư** là cầu lửa tím có đuôi, tầm trúng không đổi. Ảnh ở `.agent-work/previews/caster-bolt/`.
- **Sửa lỗi chiến đấu:** trúng đòn không còn trả lại lượt né, Alt-Tab không thoát choáng, pháp sư không kẹt trên không, cung không xuyên tường, roi kéo được lính và sát thủ đang bay.
- **Phần vỏ:** Effects đổi ngay trong Pause, cây kỹ năng có sao lưu khi file hỏng, bản phát hành kèm `GODOT_ENGINE_NOTICES.txt`.
- **Khoảng 32 lỗi nhỏ đã sửa.** Dễ thấy nhất: pháp sư Lab hủy phát bắn khi ra ngoài màn hình, True Issen bị từ chối có báo trên HUD, hỗ trợ ngắm không xoay về quái sau tường, skin chibi đấm đúng tay, vệt gió cho găng, song đao và roi, hoàn tác cài đặt màn hình đúng.
- **Log chơi** ghi thêm từng đòn trúng kể cả đòn kết liễu, hút hồn, True Issen bị từ chối, rank và thời gian từng wave (`hit_dealt`, `soul_absorbed`, `absorb_lost`, `issen_refused`, `style_rank`, `wave_clear`).
- Danh sách lỗi: [P7-known-issues.md](qa/P7-known-issues.md). Sáu lỗi lớn đã sửa hết, nguồn hai phim mở đầu đã ghi theo xác nhận của chủ dự án ngày 23/12. Đừng hỏi lại.

## Việc kế tiếp
Không còn lane, worktree hay tiến trình nào của phiên trước đang chạy. Bài lặp dài gần nhất trên bản build `526329f` sạch: 16 trận Lab, 48 lần restart, Endless tới wave 223, bộ nhớ không tăng dần ([báo cáo P7](qa/P7-gate-report.md)).

**Khi có log chơi mới:**
1. Ưu tiên trận Lab tính điểm (`session_kind: lab`). Hai log 16:46 và 16:48 là `combat_lab`, chế độ luyện từ nút ENTER LAB, không có wave hay thưởng. Đọc log, trả lời từng mục trong danh sách chơi thử bằng số liệu: thời gian trận và từng wave, rank, True Issen thành công và bị từ chối, hút hồn được và mất, nguồn sát thương nhận vào.
2. So rank và thưởng Lab với số Style mới (0,40). Chỉ chỉnh tiếp khi log Lab cho thấy lệch. Không hạ chuẩn test.
3. Xem các dòng `hitch`: `logger_ms`, `physics_ticks`, `pipelines_new`. Đó là căn cứ để chọn chỗ sửa cho BL-hitch. Hai lần khựng nặng nhất trước đây xảy ra khi không còn quái, nên đừng tối ưu code chiến đấu khi chưa có số.
4. Cập nhật báo cáo P4 đến P7 theo bằng chứng mới. Không tự đánh dấu PASS thay chủ dự án.

**Khi chưa có log:** chỉ còn các dòng MINOR chưa ghi "Fixed" trong [P7-known-issues.md](qa/P7-known-issues.md), phần lớn là dọn code hoặc chưa tái hiện được. Đừng chỉnh số cân bằng khi chưa có log.

Kiểm tra cuối mỗi đợt: `python scripts/run_smokes.py --jobs 10` (khoảng 6 phút), `python scripts/validate_project.py`, một `ash-review` chỉ đọc, `python scripts/build_windows.py`. Thêm `python scripts/run_soak.py --pack build/windows/AshRequiem.exe` khi đụng vòng đời arena hoặc bộ nhớ.

## Danh sách chơi thử cho chủ dự án (gom P4 đến P7)
Chơi bản exe trong `build/windows/`, trừ khi ghi khác. Exe không ghi log vào repo, nên muốn có log thì chạy từ editor (F5).
1. Ba trận Lab tính điểm trọn vẹn (nút **3-WAVE CHALLENGE** ở menu chính): thời gian, rank, có thấy quá dài hay quá hiền không. (P7, P6)
2. Trong Training, 20 lần liền: đánh thường, hất, hai đòn trên không, Slam. (P4)
3. Một trận cố lặp một đòn, một trận đánh đa dạng: rank mỗi trận. (P6)
4. Một lần Deflect, một lần True Issen, một lần Chain Issen. Để ý lần né đúng nhịp mà không ra Issen, và dòng "NO ISSEN · DODGING TOO OFTEN". (P5)
5. Hút hồn lúc an toàn và lúc bị đánh. Màu hồn mới có dễ thấy không. (P5)
6. Restart nhanh 10 lần: thắng, thua, Retry, Main Menu. (P7)
7. Nhờ một người chưa chơi bao giờ chơi thử, và mở zip trên máy Windows khác không có Godot. (P7)
8. Tay cầm thật, khi có. (P7)
9. Zoom gần nhất trong Lab: pháp sư ở mép màn hình có đi giật không. Skin chibi: cú đấm trái đầu chuỗi găng có tự nhiên không. Trong Pause gạt Effects Low rồi High xem có đổi ngay không.
10. Campaign mới từ đầu theo nhánh B rồi nhánh A, xem cảnh trao ấn, đánh sát thủ ở A3 hoặc B3. Không dùng save 17:05.

## Chờ chủ dự án quyết
- Luật chống lặp có nên bắt cả chuỗi 5 đòn không (`loop_transition_memory` 4 lên 5). Hiện spam đánh thường bằng song đao vẫn chạm S. Đề xuất: có, rồi chạy lại bot để so.
- Skill bị khóa ở nhánh Edge hơi tối, có cần sáng hơn không. Tên công cụ đã gen ba tấm tranh skill.
- Sau buổi chơi: nhận hay từ chối v1 (P7-F06).
- Lời nhắc ở rương T04 có làm người chơi tưởng mở được không. Lính búa (4,7 giây) và Varkhan (khoảng 22 giây) có chết quá nhanh không.
- Hook `C:/GitHooks/commit-msg` xóa dòng `Co-Authored-By: Bifrost`. Chủ dự án bảo bỏ qua, không lách hook.

## Để sau
Kinh tế Campaign, Kagari đồng hành và Region II.

## Lưu ý máy này
- Bốn worktree trong `.codex/worktrees/` không phải của phiên này, đừng xóa.
- Ảnh xem trước nằm trong `.agent-work/previews/`, không vào git.
- Không có `gh`, SSH tới GitHub bị từ chối từ phiên Claude, nên chưa xem được CI và không biết remote có gì mới.
- Import của Godot có thể sửa nhiều file `.import` đang được git theo dõi. Hoàn lại, đừng commit.
