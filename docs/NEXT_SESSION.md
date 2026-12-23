# Tiếp quản phiên sau

Cập nhật 2026-12-23, cuối phiên cloud. Phiên mới đọc file này trước, rồi `AGENTS.md`. Chi tiết và lịch sử: [STATUS.md](STATUS.md).

## Bắt đầu phiên mới
1. Toàn bộ việc ngày 23/12 nằm trên nhánh `claude/modest-shannon-cd7j37`. `origin/main` vẫn ở `c370a9c`, cũ hơn nhiều. Chạy:
   `git fetch origin main claude/modest-shannon-cd7j37`, rồi `git log --oneline -3 origin/main origin/claude/modest-shannon-cd7j37`.
   Nếu chủ dự án chưa merge thì làm tiếp từ nhánh này, đừng bắt đầu từ `main`.
2. Nếu `docs/playtests/` có log mới hơn 2026-12-23 16:48 thì đọc trước khi hỏi.
3. Máy mới: chạy `godot --headless --import` một lần trước bộ test, rồi hoàn lại các file `*.import` bị sửa. Thiếu bước này thì vài test đỏ giả ("no resource loaders", "Could not find type").
4. Làm theo mục "Việc kế tiếp".

## Đang ở đâu
- P0 đến P6 đạt (P3 đến P6 theo quyết định của chủ dự án). P7 còn mở. Ưu tiên: chốt v1 Combat Lab, chưa mở nội dung mới.
- Lần kiểm tra cuối (Linux): test 173/173, validator OK, soak 150 giây sạch, review không có lỗi chặn, build Windows được. Chưa mở exe, chưa chạy test trên Windows, chưa đo GPU.

## Đang dở, tối 23/12 (phiên cloud làm tiếp từ đây)
Chủ dự án đã đồng ý cả hai việc từng hỏi: P4, P5, P6 là PASS theo quyết định của chủ dự án, và luật chống lặp của Style lên 5 đòn.

**Đã merge vào `claude/modest-shannon-cd7j37`, mỗi lane mới chạy test riêng của nó:**
- P4, P5, P6 ghi PASS, phần chưa kiểm bằng tay nằm đầu mỗi báo cáo.
- Map 2: tường vô hình trên mọi mép rơi được (`a828830`). Cú lao thật của Varkhan vào tường chưa thử.
- Roi: đòn kéo không còn tự bước vào vùng mù của chính nó (`65153f0`). Bot spam đòn nặng sống 51-112 giây thay vì 19-22 giây, vẫn thua cả 3 trận. Đánh xa giữ nguyên.
- Menu chính: mô tả nút hiện ở một dòng cố định cho chuột, bàn phím và tay cầm (`9e1804b`).

- Style: chuỗi 5 đòn lặp lại giờ bị tính là lặp (`a31a3f0`, `loop_transition_memory` 5). `run_smokes.py style` 3/3 trên Windows trước khi merge. Bot có thêm cột "% looped".

**Số bot của luật Style, Windows, seed 1, cùng một trận, chỉ khác luật (4 đòn rồi 5 đòn).** Đo trước bản sửa roi. Lượt 4 đòn đủ 45 trận cộng 6 trận đòn nặng; lượt 5 đòn mới xong 10 trận thì chủ dự án bảo dừng.

| Vũ khí, kiểu đánh | % bị tính lặp | Style mỗi phút | Rank cao nhất |
|---|---|---|---|
| Song đao, spam nhẹ | 33,5 / 46,6 | 914 / 829 | S / A |
| Song đao, thường | 9,9 / 23,9 | 1033 / 961 | S / S |
| Katana, spam nhẹ | 35,8 / 83,3 | 784 / 542 | A / A |
| Katana, thường | 28,6 / 57,7 | 790 / 652 | A / A |
| Găng, spam nhẹ | 64,1 / 64,1 | 978 / 978 | A / A |
| Găng, thường | 19,9 / 24,3 | 1270 / 1241 | S / S |
| Roi, đa dạng | 0 / 1,0 | 1536 / 1528 | SS / SS |
| Katana, găng, song đao, đa dạng | 0 / 0 | không đổi | không đổi |

Đánh đa dạng bằng cung chưa có số với luật 5 đòn. Với luật 4 đòn nó đã bị tính lặp khoảng 16%, nên xem kỹ.

**Còn lại:**
1. Chạy bot đủ 3 seed cho cả hai luật trên code hiện tại (đổi tạm số 5 về 4 cho lượt đối chứng, đừng commit). Số thô trên Windows không lên git: `python scripts/run_lab_bot.py --weapons katana,gauntlets,twin_blades,chain_whip,bow --habits varied,normal,repeat --seeds 1,2,3 --budget 0`, `--out` riêng cho mỗi lượt. Đừng sửa code khi bot đang chạy.
2. Khi review, đọc kỹ `tests/playtest/style_farming_smoke.gd`: lane đã đổi kịch bản "đánh đa dạng" (giữ phím hất thay vì chạm, đổi nhịp) và đổi một test từ 5 sang 7 đòn. Lane bị dừng trước khi giải thích, phiên chính chưa kiểm hai chỗ này.
3. Bộ test đầy đủ trên bản đã merge, `validate_project.py`, một `ash-review` chỉ đọc, build Windows. **Chưa bước nào chạy trên bản gộp**, trừ validator. Riêng lane menu đã chạy đủ 174/174.
4. Cập nhật báo cáo P6, P7 và `P7-known-issues.md` (BL-loop5, map 2, roi, mô tả nút).

## Cách làm việc chủ dự án đã chốt
- Phiên chính chỉ điều phối: viết brief, đọc diff, merge, chạy bộ test cuối, báo cáo bằng tiếng Việt. Sonnet viết code, mỗi lane một worktree, không đụng file của nhau.
- Test xanh và review hết blocker thì merge luôn vào `main` local rồi báo SHA. Chủ dự án tự push `main`. Ở phiên cloud, chủ dự án đã cho push việc xong lên nhánh của phiên để khỏi mất code.
- Chủ dự án không thích bị hỏi nhiều: tự tra trước, chỉ hỏi khi thật cần quyết.
- Worktree mới có thể xuất phát từ `origin/main` cũ, nên lane phải chạy `git merge main` trước.
- Limit 5h chạm 97% thì dừng và viết handoff. Hook nhắc việc này nằm trong `.claude/settings.local.json` và `.agent-work/usage_guard.py`, chỉ có trên máy của chủ dự án.
- Trả lời chủ dự án bằng tiếng Việt, ngắn, xưng hô mày/tao.

## Đợt mới nhất 23/12, code game tới `6f10858`
Cùng nhánh `claude/modest-shannon-cd7j37`, đã push, chưa vào `origin/main`. Kết quả kiểm tra nằm trong [báo cáo P7](qa/P7-gate-report.md).
- **Log 16:46 và 16:48** là chế độ luyện (`combat_lab`), không phải trận tính điểm. Số liệu nằm trong báo cáo P4 đến P7.
- **Menu chính** có nút **3-WAVE CHALLENGE** cho trận tính điểm.
- **Render scale "Auto"** là mặc định: GPU quá tải kéo dài thì hạ 100, 85, 70%, không tăng lại giữa trận. Mức 100% lưu từ trước được đọc thành Auto; chọn lại 100% thì giữ. Chưa có số đo GPU thật.
- **"2880x1620" trong log cũ không phải số điểm ảnh**, chỉ là cửa sổ nhân tỉ lệ giao diện. Dùng `render_px`. Hệ số sửa sai theo số đó đã bỏ, nên 85% và 70% giờ nét hơn và nặng hơn trước.
- **GPU 25 ms ở 1080p, Effects High:** chưa rõ nguyên nhân, độ phân giải không giải thích hết.
- **Bot trận tính điểm:** `python scripts/run_lab_bot.py`, 57 trận, bảng số trong [báo cáo P6](qa/P6-gate-report.md). Chưa chỉnh số cân bằng nào.

## Đợt trước 23/12, code tới `20d48e2`
Cùng nhánh `claude/modest-shannon-cd7j37`, đã push, chưa vào `origin/main`. Test 172/172 trên Linux, review không có lỗi chặn.
- **Log chơi:** gom lại ghi mỗi giây một lần. Có thêm `session_kind` (lab, endless, training, tutorial, combat_lab, campaign), loại quái, `soul_dropped`, `soul_expired`, `absorb_refused`, `run_end` (rank, điểm, thưởng), và số liệu cho từng lần khựng hình. Trên Linux không đo được là nhẹ hơn. Chưa kiểm trên Windows, nhất là đoạn cuối log khi bấm Stop.
- **Rơi vực map 1:** tường vô hình trên lan can (lớp vật lý 6, chỉ chặn người chơi trong Campaign), lan can thật ở mép nam của sân, chỗ hồi sinh chỉ lưu trên sàn. Bệ bánh xe nước không còn nhảy tắt xuống kênh được, phải đi cầu thang; chủ dự án đã được báo. Map 2 có chỗ hồi sinh mới; tường vô hình đã thêm ở đợt tối 23/12.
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
**Việc còn thiếu để đóng P7** (số của bot không thay được):
- Một trận 3-WAVE CHALLENGE do người chơi tới màn kết quả. Mục tiêu là 5-10 phút, bot chỉ mất khoảng 2-3,5 phút, nên có thể trận còn ngắn. Log đó cho luôn FPS thật.
- Mở exe trên máy Windows khác không có Godot, một người mới chơi thử, và tay cầm thật. Chủ dự án có thể quyết định bỏ, khi đó ghi là bỏ, không ghi là đã test.
- Chủ dự án nhận hay không nhận v1.

**Khi có log chơi mới:**
1. Ưu tiên trận Lab tính điểm (`session_kind: lab`). Hai log 16:46 và 16:48 là `combat_lab`, chế độ luyện từ nút ENTER LAB, không có wave hay thưởng. Đọc log, trả lời từng mục trong danh sách chơi thử bằng số liệu: thời gian trận và từng wave, rank, True Issen thành công và bị từ chối, hút hồn được và mất, nguồn sát thương nhận vào.
2. So rank và thưởng Lab với số Style mới (0,40). Chỉ chỉnh tiếp khi log Lab cho thấy lệch. Không hạ chuẩn test.
3. Xem các dòng `hitch`: `logger_ms`, `physics_ticks`, `pipelines_new`. Đó là căn cứ để chọn chỗ sửa cho BL-hitch. Hai lần khựng nặng nhất trước đây xảy ra khi không còn quái, nên đừng tối ưu code chiến đấu khi chưa có số.
4. Cập nhật báo cáo P4 đến P7 theo bằng chứng mới. Không tự đánh dấu PASS thay chủ dự án.

**Khi chưa có log:** xem các dòng chưa ghi "Fixed" trong [P7-known-issues.md](qa/P7-known-issues.md), phần lớn là dọn code hoặc chưa tái hiện được. Việc cụ thể còn lại:
- Bot: cung mới có 1-2 trận mỗi kiểu (`--budget 900` để chạy đủ).
- Thưởng Cinder gần như không theo cách đánh. Đây là số cân bằng, đừng tự chỉnh.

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
- Skill bị khóa ở nhánh Edge hơi tối, có cần sáng hơn không. Tên công cụ đã gen ba tấm tranh skill.
- Sau buổi chơi: nhận hay từ chối v1 (P7-F06).
- Lời nhắc ở rương T04 có làm người chơi tưởng mở được không. Lính búa (4,7 giây) và Varkhan (khoảng 22 giây) có chết quá nhanh không.
- Hook `C:/GitHooks/commit-msg` xóa dòng `Co-Authored-By: Bifrost`. Chủ dự án bảo bỏ qua, không lách hook.

## Để sau
Kinh tế Campaign, Kagari đồng hành và Region II.

## Lưu ý riêng cho máy Windows của chủ dự án
- Bốn worktree trong `.codex/worktrees/` không phải của phiên này, đừng xóa.
- Ảnh xem trước (`.agent-work/previews/`) và số thô của bot (`.agent-work/lab-bot/`) không vào git. Bản của phiên cloud mất khi máy cloud bị thu hồi; chạy lại bot để có số thô mới.
- `origin` bị từ chối SSH từ phiên Claude; dùng `git@github-personal:rua-den/ash-requiem.git` thì đọc được. Không có `gh` nên chưa xem được CI.
- Import của Godot có thể sửa nhiều file `.import` đang được git theo dõi. Hoàn lại, đừng commit.
