# ASH REQUIEM · tình trạng bàn giao

## Đọc trước: [handoff 2027-01-01](HANDOFF_2027-01-01.md)

VFX chọn lọc đã vào `main`, mục VFX bên dưới là lịch sử.

## VFX combat · bàn giao phần dở (31/12)

Hình mới cho va chạm và vệt vũ khí mới xong vòng 1, chưa vào game, chủ dự án chưa duyệt. Bắt đầu từ [bản bàn giao kèm ảnh](reviews/vfx-rework-2026-12-31/README.md). Đừng merge thẳng `lane/v2-combat` và `lane/v3-blade`.

## R09C · Chốt đợt chỉnh sàn

Game `f80a9a86` trên main cục bộ, kế thừa [R09B](campaign/endgame-r01/r09b/README.md). Ván cầu V3 sáng hơn, G4 có phản chiếu cành và hoa sát hai bờ. Tro M1 và M5 mịn hơn, M3 cũng thay đổi nhẹ do dùng chung vật liệu. Vùng đo V3 vẫn tối hơn tranh, giữa hồ G4 sáng hơn tranh. Giữ nguyên camera, nhãn tương tác và luật ẩn cảnh báo đòn quái. Kết thúc đợt chỉnh sàn tại đây, chuyển sang hạng mục tiếp theo theo yêu cầu chủ dự án. Chưa tối ưu FPS.

Linux đạt validator, 253/253 smoke, Veyr A/B với giao tranh dựng sẵn, bot Garden U/D và Morthis qua giếng nhận Seal III. QA độc lập duyệt mã và ảnh. 15/15 góc trùng camera và vị trí nhân vật R09B, sáu góc sau resize 720p/1080p và 9/9 kiểm tra menu với chuột, bàn phím, tay cầm mô phỏng. Chưa thử tay cầm thật, bỏ qua Windows. Ảnh và thư viện so sánh R02, R09B, R09C ở `.agent-work/previews/close/` trên máy dựng.

## R09B · Sàn, vật thể và chữ trên map

Game `cd65a904` trên `main`. [Báo cáo, số đo màu và cách kiểm tra](campaign/endgame-r01/r09b/README.md). Validator, 253/253 smoke, bot, kiểm tra UI và QA độc lập đạt trên Linux. Camera trùng R09 ở 15/15 góc, giữ tắt báo đòn và vùng đánh của quái. Nhãn hiện trong 4 m, tương tác vẫn ở 2,45 m. Ảnh và thư viện so sánh nằm trong `.agent-work/previews/art2/` trên máy dựng.

Màu cục bộ gần tranh hơn ở cả ba khu. Cần cải thiện ánh sáng cầu V3, bờ và bóng phản chiếu G4, vệt tro M1/M5. Giữ nguyên camera, tiếp tục ưu tiên hình ảnh. Hoãn tối ưu FPS và bỏ qua Windows theo chỉ đạo mới nhất.

## R07–R09 · Đã tích hợp cả ba khu

Game `1633fe6a` trên `main`. [Báo cáo và cách chụp lại](campaign/endgame-r01/r09/README.md). Linux đạt validator, 253/253 smoke, bot, kiểm tra UI và QA độc lập. Giữ nguyên camera ở 15/15 góc, va chạm và luật ẩn cảnh báo đòn quái. Đã dọn worktree. Ảnh và thư viện nằm trong `.agent-work/previews/r09/` trên máy dựng.

Chưa khớp hoàn toàn R02. V3 còn tối, giữa hồ G4 còn đơn giản, tượng M1 còn bị cắt một phần. Sai lệch màu cục bộ tăng nhẹ ở cả ba khu. R10 dự kiến đo 10d–10f khi chủ dự án chốt hình. Tách FPS GPU khỏi kết quả llvmpipe, giữ nguyên chất lượng khi đo.

## R06 · Cảnh quan Veyr, Garden và Morthis

Đã gộp và push bản game `7c493eae` lên `main` theo yêu cầu chủ dự án. Các worktree R06 đã dọn. [Báo cáo, phép đo và cách chụp lại](campaign/endgame-r01/r06/README.md). Validator, 253/253 smoke, bot và QA độc lập đạt trên Linux. Camera và vị trí nhân vật trùng bản trước ở cả 15 góc. Giữ nguyên va chạm và luật ẩn cảnh báo đòn quái. Ảnh, HTML, ZIP và clip V2/M4 nằm ở `.agent-work/previews/r06/` trên máy chụp.

Chưa khớp hoàn toàn tranh R02. Nếu tiếp tục, ưu tiên kết cấu cầu V3 và máy móc ở mép V4, bờ đá G3/G5, chi tiết giữa hồ G4 và tỷ lệ tượng M1. Chưa đo lại FPS trên GPU.

## R05 · Đã tích hợp chất liệu sàn ba khu

Bản game `743a9871` đã push trực tiếp lên `main` theo yêu cầu chủ dự án. Các worktree R05 đã dọn. [Báo cáo Linux và cách tạo lại ảnh](campaign/endgame-r01/r05/README.md). Validator, 253/253 smoke, bot và QA độc lập đạt. Cả 15 góc giữ nguyên camera và vị trí nhân vật. Giữ luật ẩn cảnh báo đòn quái. Ảnh đối chiếu, HTML và ZIP ở `.agent-work/previews/r05/` trên máy chụp. Chưa khớp 100% tranh R02. Nếu tiếp tục, ưu tiên giảm lặp ở V4, chỉnh bóng nước G4 và giảm tương phản vết nứt M2.

## R04 · Sàn ba khu đã tích hợp

Bản game `bf9e0962` trên `main` đã push theo yêu cầu riêng cho R04. Đã gộp và dọn các worktree. [Báo cáo và cách chụp lại 15 góc](campaign/endgame-r01/r04/README.md). Validator và 253/253 smoke đạt trên Linux, QA độc lập đã duyệt. Giữ nguyên camera và luật ẩn cảnh báo đòn quái. Các ảnh đối chiếu và bản HTML ở `.agent-work/previews/r04/` trên máy chụp. Chưa khớp hoàn toàn tranh goal, đặc biệt ở mép đá, kiến trúc và phối cảnh. Hướng tiếp theo là hoàn thiện hình khối ở bờ kênh Veyr, bậc hồ Garden và chân vách Morthis, giữ nguyên phần chơi.

## Lịch sử trước R04

## R03 · Tiếp tục sau khi gián đoạn

- Chủ dự án đã yêu cầu nhập R03 vào `main` cục bộ. Đã nhập bản sàn `80ad5115`, bộ đếm render của bot `cb7c7724` và bản bỏ cảnh báo đòn địch `562f05fe`. Chỉ chủ dự án push. Bỏ qua Windows. Những yêu cầu không merge bên dưới là lịch sử.
- Giữ yaw 45°, pitch 52°, zoom 16,5 và tracking. Quy tắc mới ở [Gameplay Contract §9](GAMEPLAY_CONTRACT.md#9-enemy-contract) áp dụng cho tất cả quái và boss. Giữ tư thế ra đòn, âm thanh, đạn thật, va chạm, phản hồi khi trúng đòn, hiệu ứng đồng minh và bẫy môi trường. Đã sửa cả hướng dẫn trong game.
- Trên Linux với Godot 4.8, QA độc lập duyệt `f5f0821c`. Validator và toàn bộ 253/253 smoke đạt trong một lượt (2 jobs, 871 giây, exit 0). Đã kiểm tra Veyr A/B bằng fixture, Garden U/D bằng bot seed 1 và Morthis qua giếng bằng bot seed 1. Bot thắng Garden ở cả hai nhánh và Morthis, không chết. Đã kiểm tra menu, focus, resize 720p ↔ 1080p, chuột, bàn phím và tay cầm mô phỏng. Chưa kiểm tra tay cầm vật lý.
- Ưu tiên tiếp theo là so sánh sàn ba vùng với ảnh goal ở camera hiện tại. Chưa chốt mức khớp hình ảnh. Đã loại thử nghiệm chia nhỏ hình học vì không tăng tốc ổn định. Lượt bot đo 720p High, llvmpipe 4 luồng trước khi bỏ cảnh báo đạt 2,77 / 2,59 / 2,34 FPS ở 10d / 10e / 10f. Đây là kết quả render bằng CPU trên Cloud. Chưa xác nhận tăng FPS trên GPU.
- Nếu bị ngắt, kiểm tra `git status -sb`, `git worktree list`, `git log -5 --oneline` và các thay đổi chưa commit ở từng worktree. Kiểm tra tiến trình trước khi chạy lại. Máy cũ có thể còn `source .agent-work/env`, `.agent-work/quiet-regression.{sha,log,exit}` và ảnh `.agent-work/previews/`. Không cộng dồn kết quả từ nhiều lượt.
- Máy mới cần có commit trên nhánh đã push hoặc bản sao Git. Với bundle, chạy `git bundle verify /path/ash-r03-main.bundle` rồi `git fetch /path/ash-r03-main.bundle refs/heads/main:refs/heads/recovered-r03` trong repo. Kiểm tra nhánh vừa khôi phục trước khi tích hợp tiếp. Bundle chỉ chứa lịch sử Git đã commit.

---

## Lịch sử bàn giao

## R03 Windows to Cloud

Start with [CLOUD_HANDOFF.md](campaign/endgame-r01/r03/CLOUD_HANDOFF.md). Visual HOLD. No merge to main.

## R03 · Windows RTX A1000

[Phép đo Morthis](campaign/endgame-r01/r03/windows/README.md) · [Gallery chờ Huy duyệt](campaign/endgame-r01/r03/gallery/index.html). Đã đo 720p, 1080p M4/M5, A/E/C và Auto, thêm lượt đảo C/A. M5 nhanh hơn khi đứng yên. Combat 10d và 10e chậm hơn cả hai lượt. Chưa chốt tăng tốc toàn tuyến. Giữ Visual HOLD, không merge main. Phần bàn giao Linux dưới đây là lịch sử.

## R03 · chuyển lại Codex

Đọc [CODEX_HANDOFF.md](campaign/endgame-r01/r03/CODEX_HANDOFF.md). Ba vùng đã tích hợp; Linux Godot 4.8 validator + 253/253 tại 473bc72. Visual owner HOLD, Morthis performance HOLD; chưa chạy bản Windows trên Windows. Không merge main trước khi chủ dự án duyệt.

## S27 · Veyr, Garden và Morthis R02 · 2e91e88

- Đã đổi kiến trúc, bề mặt và đường viền cảnh. Camera và vùng va chạm giữ nguyên. QA đã kiểm tra chân bể 08c tại bản local 73cd40f.
- Linux Godot 4.8 đạt 252/253, sau đó sửa tương phản tời ở bản local e90fdb6 và chạy lại 10/10 đạt. Menu 9/9, Veyr đi A/B, bot thắng Garden U/D và Morthis seed 1. Chưa có template Windows 4.8.
- So a70d61b ở 720p High, 30 khung tĩnh mỗi điểm, llvmpipe. Sân chuông M4 tăng trung vị 991 → 1194 ms và 567 → 706 ms khi đảo thứ tự. Tải máy dao động, chưa có số GPU.
- Chờ duyệt ảnh thực tế. Tiếp theo tách chi phí vật liệu và hình học M4/M5 trên GPU trước khi mở rộng. Chưa push.

## Sprint 25–26 · Morthis · 6877c21

[Đọc kết quả bốn phiên và plan cập nhật](campaign/endgame-r01/SPRINT_25_28.md). Log `99cd04a` từ bản `4e54772a`. Đã tách shader đá, sửa Auto, thêm profiler và kiểm trên Linux. Chi phí shader giảm ở góc cố định. Khi đánh, p95 gộp giảm ở 10e nhưng tăng ở 10f và 10z. Cần đối chiếu GPU Windows tại giây 133–135 qua 10e và khi quay về cảnh nhẹ. Chưa xác định nguyên nhân bước nhảy, giữ High. Các mục dưới đây là lịch sử.

## Sprint 21–24 · Hoàn tất trên main local

[Thay đổi và bằng chứng](campaign/endgame-r01/SPRINT_21_24.md). Mã game `9c7eb91e`. Bản Windows 0.8.9 đã qua 253/253 smoke, 15 mốc hành trình và QA độc lập. Gói Dot `.agent-work/Sprint21-24-Dot.bundle` cần nền `22b7f727`. Nếu máy khác mới có `05e83376`, lần lượt lấy các bundle Sprint13-16, Sprint17-20 và Sprint21-24. Ảnh và phim ở `.agent-work/previews/s21-24/`. Giữ ZIP 0.8.8. Không push hay phát hành.

Kế hoạch đã duyệt đến S24 đã xong. Việc còn lại cần thiết bị hoặc người thật gồm thử pad vật lý, máy sạch và chấm trải nghiệm. Khi có yêu cầu mới, đối chiếu HEAD, worktree và tiến trình trước khi bắt đầu. Kiểm UI/UX mỗi sprint. Bên dưới là lịch sử.

## Sprint 17–20 · Hoàn tất trên main local

[Mã game và kết quả](campaign/endgame-r01/SPRINT_17_20.md). Bản Windows 0.8.8 tại `11711a14`, 252/252 smoke, 15 mốc hành trình Phần I. Gói bàn giao `.agent-work/Sprint17-20-Dot.bundle` cần nền `f88ceb1a`. Video ở `.agent-work/previews/s17-20/{Gharoth-Nocthar,Azrakar}.mp4`. Chưa push hay phát hành. Các mốc dưới đây là lịch sử.

## Sprint 13–16 · Hoàn tất trên main local

[Xem kết quả và giới hạn](campaign/endgame-r01/SPRINT_13_16.md). Mã game `13829d9e`, preset Windows `222ee80e`. Đã đóng gói 0.8.7, 252/252 smoke, bot đi hết Phần I. Video ở `.agent-work/previews/s13-16/{Veyr,Home}.mp4`. Gói `.agent-work/Sprint13-16-Dot.bundle` cần nền `05e83376`. Chưa push hay phát hành. Bên dưới là lịch sử.

## Sprint 9–12 · Đã hoàn tất trên main local

[Bằng chứng và giới hạn](campaign/endgame-r01/SPRINT_9_12.md). Mã game `0e4383b0`, 252/252 smoke. Đã sửa gợi ý Armory Characters và công cụ chụp menu, kiểm tra 12 màn hình ở hai kích thước. Mỗi sprint tiếp tục kiểm UI/UX theo AGENTS.md. Gói Dot `.agent-work/Sprint1-12-Dot.bundle` cần nền `4f77993c`. Không push. Ưu tiên tiếp theo là kiểm tra HUD khi chiến đấu và thông báo chồng nhau khi đổi thiết bị. Bên dưới là lịch sử.

## Sprint 5–8 · Đã tích hợp và kiểm tra trên main local

- [Báo cáo đồ họa và kiểm thử](campaign/endgame-r01/SPRINT_5_8.md). Mã game `e3d9507c`, các commit sau chỉ cập nhật tài liệu. AA theo renderer, bờ xa Veyr, ánh sáng cả chín vùng, nền Combat Lab, Results, chọn nhân vật và Armory đã vào main. Không cần áp lại các nhánh cũ.
- Validator và 251/251 smoke đạt. QA độc lập duyệt kỹ thuật, có lưu ý nhỏ về thư mục thử gallery. Bot đã đi từ hồ sơ trắng qua Part I và tải lại, Lab hạng S. Bản ZIP 0.8.6 mới thay thế gói Sprint 4 trùng tên. SHA-256 mới nằm trong báo cáo.
- Trên máy này, `.agent-work/Sprint5-8-Previews.zip` có 53 ảnh. `.agent-work/Sprint1-8-Dot.bundle` chứa main từ nền `4f77993c`. Dot tiếp quản theo đội Dot. Chỉ chủ dự án push.
- Ưu tiên tiếp theo là độ rõ giáp tối ở Garden và Nerissa, vật liệu từng địa hình và đo frame time trên thiết bị thực. Chưa có xác nhận của người chơi P7-F06. Các mục Sprint 1–4 dưới đây là lịch sử.

## Sprint 2–4 · Đã hoàn tất kiểm tra nội bộ trên main local

- Xem [bằng chứng, cấu hình đo và giới hạn](campaign/endgame-r01/SPRINT_2_4.md). Đã tích hợp mẫu Aqueduct, nhánh sửa đường Gharoth và bổ sung 22 hồ sơ ảnh. OC cùng Advisor đã duyệt hai mẫu. QA độc lập không thấy lỗi chặn. Yêu cầu tạm tránh cửa sổ khi chủ dự án chơi LoL đã kết thúc.
- Part I chạy từ hồ sơ trắng đến khi tải lại sau kết thúc, đủ tám ấn và chín tệp không đổi. Combat Lab hạng S, bản ZIP Windows 0.8.6 đã kiểm và thử khởi động. Không đẩy main hoặc phát hành. Khi chuyển sang Dot, dùng [đội Dot](../AGENTS.md#team-routing) và lấy đúng main local.
- Mã game `23bf4384` đã qua validator và 250/250 smoke trong 1.143 giây, hai tiến trình, không lỗi script. Các commit sau chỉ cập nhật tài liệu. Gói `.agent-work/Sprint1-4-Dot.bundle` cần nền `4f77993c`. Ảnh ở `.agent-work/Sprint2-4-Previews.zip` trên máy này, không nằm trong Git.
- Tiếp theo, ưu tiên nối bờ xa Aqueduct ở zoom 24 và đánh giá nhịp khám phá ở vùng khác trước khi nhân rộng. Chưa có kết quả chơi thật, tay cầm, FPS trên thiết bị hoặc phê duyệt P7-F06. Không cần làm lại Sprint 1–4.

## Sprint 1 · Đã kiểm tra và tích hợp trên main local

- Validator đạt. Trên mã game `a838eaa1`, bộ kiểm thử hoàn chỉnh đạt 248/248 trong 1.202 giây với hai tiến trình, tất cả exit 0 và không có lỗi script. QA độc lập không phát hiện lỗi chặn. Các commit sau mốc này trong Sprint 1 chỉ cập nhật tài liệu.
- Đã xuất và kiểm tra tính toàn vẹn của `build/AshRequiem-0.8.6-win64.zip`, SHA-256 `ad093e02274727fcb3cd025449a58b8b8ca98d15a9bf740e6e6e5b224edd6c06`. Số phiên bản vẫn là 0.8.6. Bot Combat Lab với katana, seed 1 thắng ba đợt, hạng S, 152 giây mô phỏng trên `4a9ba7c6`. Sau lượt bot chỉ sửa hướng dẫn xe đầu ở VI và tài liệu.

- Mốc bắt đầu `4f77993c` đã gồm Part I và R06 qua `a9069ec4`. Hai bản sửa Veyr và nền Gharoth từng lưu trong gói bàn giao bên dưới đã được áp dụng. Đừng áp lại, ghép lại #105 hoặc lấy hiệu ứng cũ từ #98. Các mục R06 và R05 phía dưới là lịch sử.
- `8fea2344` đã tích hợp sửa nhãn Memory tại A3. Bài `veyr_memory` qua cả chiều thuận và ngược, có kiểm tra khóa Kagari, bánh xe và thưởng khi chơi lại. Validator đạt. Kết quả 248/248 trước Sprint 1 chỉ thuộc bản nền.
- Mốc tích hợp gameplay `a838eaa1` gồm công cụ quan sát Veyr `2c00036b`, đối chiếu nền VI `3a569a75`, hướng dẫn theo từng rễ `6dcc0564`, mặt đường `4a9ba7c6` và chuyển mục tiêu ngay lúc xe đầu thoát. Không đổi AI, sát thương, thời điểm đòn đánh hoặc luật lưu.
- [Bằng chứng và cách chạy Sprint 1](campaign/endgame-r01/SPRINT_1.md). OC06 còn chờ Huy duyệt ảnh, OC15 mới hoàn thành một phần. Giữ zoom mặc định 16,5. Lúc zoom sát 5, một số địch hoặc rễ ở xa nằm ngoài khung hình.
- Khi chuyển máy, kiểm tra SHA thật của `main` và các commit còn ở máy cũ trước khi nhận việc. Chỉ một OC ghi tích hợp. Dùng [đội theo nơi khởi chạy](../AGENTS.md#team-routing). Ảnh và log chưa đưa vào Git nằm ở `.agent-work/previews/s1-veyr`, `.agent-work/previews/s1-gharoth` và `.agent-work/s1-i-v` trên máy chạy.

## Codex tiếp quản R06 · dừng Dot 27/12/2026 14:05:14 ICT

Owner yêu cầu “update plan đi tao cho codex làm”; **Dot đã dừng**, không tự bật lại. [Prompt Codex R06](campaign/endgame-r01/CODEX_PROMPT.md) · [handoff chính xác, 2 patch NOT_RUN và cách kiểm tra](campaign/endgame-r01/handoff-r06/HANDOFF.md). PR106 vẫn cùng nhánh codex/part1-repair, R05 public97299b34f723973cf6462b4f1dcf2e3d396f84f0 [official247/247](campaign/endgame-r01/evidence/ci-97299b3-r05/README.md), independent15/15 + Lab20/20 exact; handoff docs-only. R06 owner đã cho phép cụ thể 5 C còn lại, một A3.02 stock skeleton pilot, VI đúng một shader. C/A và VI WIP chính xác được giữ qua patch, **chưa import/test/visual, chưa áp runtime public**. Tiếp tục Codex bằng kiểm tra fixture/hash/source rồi review thật. 17/19 broad; OC06/OC15 chưa tự động PASS. Main vẫn I–V, không merge #105 trước. Giữ roster Codex đã duyệt, tối đa hai Godot nặng, quota 3% handoff; không lách tool denial mới nào.


## Cập nhật Dot R05 · 27/12/2026 13:40 ICT

[Ledger R05](campaign/endgame-r01/DOT_QUALITY_R05.md): hai caster xương gốc Veyr A1.01/A2.03 thu nhỏ đầu riêng .62, giữ rig/gậy/phân vai và hai look cũ, không đổi màu/human/combat. Native 720/1080 before/after thực tế cùng cover/dodge/hit; [hình và raw](campaign/endgame-r01/evidence/oc06-ash-caster-r05/README.md) và [independent exact a4d4111b 15/15 + Lab20/20](campaign/endgame-r01/evidence/quality-final-a4d4111b/README.md). [Official R04 246/246](campaign/endgame-r01/evidence/ci-179b93f-r04/README.md) đã kiểm chứng đúng cây nguồn; official R05 247-case gate riêng pending tại mốc này. Main vẫn 1a4c18a, PR106 draft. Original17/19 broad; OC06 HOLD và OC15 PARTIAL, không suy diễn owner visual acceptance, không sửa/lách loam hoặc merge. Chỉ sau mốc public R05 mới đề xuất batch nhỏ năm caster còn lại dùng đúng .62 và cân nhắc một pilot A xương theo review Advisor; không mở rộng hệ thống.

## Cập nhật Dot R04 · 27/12/2026 13:11 ICT

[Ledger R04](campaign/endgame-r01/DOT_QUALITY_R04.md): hoàn chỉnh visual Watch sword đúng 28/28 G thật thuộc 17 nhóm, A720+B/K1080 actual union45/45 actors, real Retry+reopen; IV optional quench reject tray trước mandatory scarred anvil với 3/3 actual optional/direct/cold, prior saves và final IV bytes không đổi. [Final exact independent runtime d23 15/15 + Lab20/20](campaign/endgame-r01/evidence/quality-final-d23f6ad/README.md), [R03 official 244/244](campaign/endgame-r01/evidence/ci-87c7f44-r03/README.md); R04 official gate riêng. Original17/19, no owner visual acceptance. R05 chỉ đề xuất read-only caster native role pilot, không thay combat/shared Lab/loam. Không merge trước visual decision và exact required check.

## Cập nhật Dot R03 · 27/12/2026 12:46 ICT

Owner giao OC+Advisor tự chọn hai cải tiến bounded. [R03 quality ledger](campaign/endgame-r01/DOT_QUALITY_R03.md): Veyr 01a/01b G giờ humanoid ash-iron một kiếm không shield, actual native 720/1080/min/max; VI actual optional ration shelf trên đường đã sửa, direct/cold/read đều xác minh không đổi save/credit/gate. [Exact new independent 15/15 và Lab20](campaign/endgame-r01/evidence/quality-final-10d35b2/README.md) trên source freeze `10d35b25860891bb70f196114aa2722e429666d8`; official canonical R03 vẫn gate riêng tại checkpoint này. Giữ 17/19 broad; hai pilot scoped GO, OC06 visual HOLD và OC15 broader pacing partial. Không sửa loam/không lách giới hạn, không merge khi chưa duyệt art và exact gate. Chi tiết source/commit/QA có trong ledger.

## Cập nhật Dot · 27/12/2026

Huy đã duyệt Dot tiếp tục đủ sáu lane trên đúng PR #106. Sổ tiến độ và đường dẫn bằng chứng mới: [DOT_REPAIR_EXECUTION.md](campaign/endgame-r01/DOT_REPAIR_EXECUTION.md). Các bảng Codex bên dưới là mốc lịch sử, không phải danh sách việc đang chạy. Sau sửa có 17/19 ticket được xử lý trong phạm vi xác minh riêng; OC06 hình ảnh tổng thể vẫn HOLD, OC15 nhịp/độ đa dạng còn partial. Runtime `4c34d190902aca1420fa7f49d2baa033a1dec66d` độc lập 15/15 FINAL_VERIFIED + Lab20/20. [Canonical final](campaign/endgame-r01/evidence/ci-7628a6f-final/README.md) **241/241 PASS** trên chính tree `831f72830aba2b1e8247248616539aedc8b8abd7` của PR source `7628a6f676daae49dca66dbd4b37c91b1be2c5f3` (synthetic merge được fetch đối chiếu); chỉ test smoke Veyr navigation và docs khác runtime freeze. Evidence-only docs về sau không tự coi là CI trên SHA mới; kiểm green khi merge gate yêu cầu. Không tự nhận owner đã duyệt art, không sửa Gharoth loam hoặc lách phạm vi, không merge main khi còn HOLD. Giữ nguyên roster Codex; Dot riêng.


## Part I · PR #106 · 26/12/2026

**HOLD** trên [codex/part1-repair](https://github.com/rua-den/ash-requiem/pull/106). Đọc [DOT_PROMPT.md](../DOT_PROMPT.md) để nhận việc và [19 ticket](campaign/endgame-r01/OC_CRITICAL_PLAYTEST.md) để đối chiếu cách tái hiện. Các mục S3 trở xuống là lịch sử. Nguồn đủ Part I từ c4e85fb, main ở 1a4c18a khi tiếp nhận. Không ghép chồng PR #105 hoặc đổi nền VI. Không tự nhận duyệt mỹ thuật.

| Người phụ trách lượt Codex | Phạm vi đã sửa | Bằng chứng cần kiểm lại trên HEAD |
|---|---|---|
| OC | 01, 04, 10, 16 · giữ focus trong màn hình, đọc hồi sinh Kagari, ưu tiên bánh xe, về Campaign, ẩn Skip cuối phim | throne_chooser, throne_epilogue, veyr_memory, cold complete và ảnh Replay |
| Gameplay | 02 · G / D-pad xuống cho thế giới, không dùng Jump, giữ phím combat khi đổi cấu hình | campaign_interact, input_conflict, veyr_seal_scene và hành trình sạch |
| Visual | 03 · hiệu ứng, sát thương thực, Style, âm thanh theo từng đòn hợp lệ và thanh HP chung Nocthar | campaign_boss_contact, nocthar_rules, azrakar_rules, throne_course |
| OC | 08, 09, 18 · đếm bài bỏ qua, Reset key bindings, ẩn ô vũ khí thừa trong truyện | tutorial, hud_hints, kiểm tra lưu cấu hình và ảnh |
| QA | Phát hiện xung đột phím với Lab, Gameplay đã sửa. Advisor hỗ trợ ưu tiên. | Chạy lại khi tích hợp, không lấy số pass cũ để đóng ticket |

Đợt tiếp theo ưu tiên xác nhận 01–04, sau đó 05 camera A4, 07 trạng thái Kagari, 13 mục tiêu cũ và 14 tư thế. 06 vẫn chờ chủ dự án duyệt. Đợt C còn 11, 12, 15, 17, 19 cùng các chứng cứ còn thiếu ở bảng trên. Chưa thử tay cầm vật lý, Windows, âm thanh nghe thật hoặc FPS phần cứng. Chưa xác minh quota 5h. Dot chỉ nhận lượt khi chủ dự án chuyển giao và không còn người ghi trùng file.

### Bằng chứng và cách nhận lượt

- 20 smoke riêng biệt đã qua trong các lượt sửa trên Linux Godot 4.8. Lỗi giữ phím sau F1, phím tấn công trùng G hoặc D-pad xuống, bấm Enter trước layout và chuyển cảnh nhận ấn ở giây 0 đều có regression. Đọc kết quả CI trên đúng HEAD của PR #106 trước khi đóng.
- [Lượt chơi c5c09645](https://github.com/rua-den/ash-requiem/actions/runs/51960595071) đạt FINAL_VERIFIED từ HOME trống, đủ tám ấn, rút quân thủ công, xem đủ năm cảnh, mở lại đúng nút Replay và giữ nguyên 9 file. Hai ảnh 720p và 1080p đều thấy nút. Sau đó đã sửa đọc phím ở frame đầu khi tải lại Veyr. Kiểm tra lại SHA mới trong receipt.json trên nhánh qa/part1-repair-checks, không merge nhánh QA. Sáu lỗi import texture phụ cũ của Quaternius vẫn còn.
- Khi nhận lượt, chạy git fetch và xác nhận nhánh, SHA, người giữ việc, PR cùng kết quả mới nhất. Chạy các lệnh trong DOT_PROMPT.md. Nếu CI lỗi thì sửa lỗi trước Wave B. Ghi rõ bằng chứng của từng SHA. Đừng dùng save thật.

## S3 · 0.8.6 · 26/12/2026

- Nền là `main` tại `c78a3541`. Chương III dùng trạng thái lệnh thực của Kagari. Tại 10e, bấm lệnh lần đầu để tạo vùng rồi chọn địch và bấm lại khi Pull sáng. Mục tiêu bị chặn không làm mất lượt.
- Nút thắt cuối ưu tiên hơn hồi chiêu. Dâng hồn rút thời gian hồi. Giữ nguyên save, sát thương, thời lượng và điều kiện kết thúc chương.
- Kiểm tra bằng `python scripts/run_smokes.py command_badge companion morthis_route morthis_real` và `python tests/tools/morthis_bot/run_morthis_bot.py --configs base nocmd --seeds 1 --jobs 2` với GODOT_BIN trỏ tới Godot 4.8. Ảnh dựng từ `tests/tools/morthis_bot/pictures.gd` với `only=commands` có đặt sẵn mục tiêu, không dùng làm số liệu chơi.
- Đối chiếu CI và ảnh với PR 0.8.6. Còn cần kiểm tra tay cầm vật lý, phần cứng Windows và độ dễ hiểu với người chơi mới.

## S2 · 0.8.5 · 26/12/2026

- PR #100 đã tích hợp vào main tại `35fa97d6`. Giữ nét Issen và vùng tĩnh của Kagari theo [ảnh duyệt R02](https://github.com/rua-den/ash-requiem/tree/e0f50501d21ba99a443cc550a3d58a18a615adc1/docs/reviews/vfx-r02).
- Ưu tiên đọc hướng đánh Heavy, điểm chạm đất của Slam và báo đòn boss. Hiệu ứng tiếp xúc không được thay đổi sát thương, thời gian hay hình học vùng nguy hiểm.
- Sau khi import Godot 4.8, chạy `GODOT_BIN=godot python3 scripts/check_fx_parity.py` để so Low và High cùng seed qua bốn vũ khí và hai cách đánh. Chạy `python3 scripts/run_soak.py --seconds 60 --jobs lab:0` với cùng GODOT_BIN để kiểm tra vòng đời qua chuyển cảnh.
- Đối chiếu CI và ảnh ở PR trước khi phát hành. Linux headless và ảnh dựng bằng phần mềm không đo được thời gian dựng hình trên GPU thật. Còn cần kiểm tra tay cầm vật lý và nghe bản phối trong game.

## S1 · 0.8.4 · 25/12/2026

- Mốc gốc trên GitHub là `main` tại `310db25e`. Khi tiếp quản, lấy HEAD đã tích hợp mới nhất. Nhánh handoff ngày 24/12 đã nằm trong lịch sử này.
- Results chương III đếm mỗi kẻ địch có ghi nhận hạ trong save một lần, kể cả qua Retry. Xác đổ theo kẻ giữ dây, lính triệu hồi và Morthis không cộng điểm. Không đổi định dạng save.
- Sau ba lần ngã mà chưa cắt dây khi không có kẻ giữ dây, mục tiêu giải thích đòn nhẹ và hiện phím Heavy. Credits trong Controls tách từ #98, giữ nguyên VFX của main.
- Xem kết quả CI trên PR 0.8.4 và chạy lại bot với `base nocmd holder jjj` trên seed 1–3 khi đổi gameplay. Không suy diễn từ bot sang trải nghiệm người chơi.
- Tiếp theo thử hình Issen và vùng thời gian Kagari trong cảnh thật, duyệt trước khi mở rộng. Vẫn cần nghe bản phối, kiểm tra tay cầm vật lý và GPU thật.

## Lịch sử 24/12

## Phiên cloud 24/12, phần hai: chương III Morthis, làm tiếp từ đây
Chủ dự án yêu cầu: tăng chiều sâu cốt truyện và combat, rồi làm chương sau Kagari. Quyết định: [ADR-0029](adr/0029-morthis-chapter-and-companion.md), hợp đồng: [kế hoạch Morthis R01](campaign/morthis-r01/PLAN.md). **Chương đã mở** (`CampaignBook.MORTHIS_OPEN = true`); người chơi thấy nó khi save Vườn đã có cảnh hồi sinh. Chưa ai chơi tay.

**Có gì mới:** Kagari đi cùng và nhận lệnh (U, tay cầm Y): dừng thời gian một vùng, rồi kéo một con vào. Xác bị giật dây chỉ chết khi dây bị cắt (đòn nặng, hất, kết liễu trên không, Slam, Issen); con giữ dây còn sống thì đòn nặng chỉ làm xác ngã. Giữ nút hút hồn lâu hơn thì dâng hồn cho Kagari. Boss Morthis bị khuất phục, không chết; nút thắt cuối do Kagari cắt.

**Kiểm tra (Linux, code `30b55dc4`):** 200/200 test, validator OK, 8 trận Lab cùng seed bốn vũ khí y hệt `48c93957`, build Windows được. Một review chỉ đọc tới `eedf8fc2`, tìm hai lỗi, đã sửa trong `30b55dc4`; phần sau đó điều phối tự đọc. Chưa chạy exe trên Windows, chưa thử tay cầm, chưa đo GPU.

**Số của bot, seed 1-3, từ menu tới cảnh kết, không dịch chuyển:**

| Cách chơi | Qua | Chết | Tổng giây |
|---|---|---|---|
| Có lệnh Kagari | 3/3 | 2 | 169, 181, 240 |
| Không lệnh | 3/3 | 10 | 236, 479, 297 |
| Có lệnh, đánh con giữ dây trước | 3/3 | 3 | 168, 218, 293 |

Boss 720 máu cộng ba hồn thoát ra ở nửa máu: 6 seed chết 6 lần có lệnh, 15 lần không; trận thắng trung vị 71 giây, dưới mức 75 của plan, giữ nguyên vì 810 máu chỉ làm chết nhiều hơn.

**Việc còn lại:**
1. Chủ dự án chơi thử chương III và duyệt bốn đề xuất truyện: vòm đổ giết hai người của Kagari; tên Kane từ lô K-ANE; xác 0730 là đồng đội cũ; Morthis sống.
2. Người chỉ bấm đòn nhẹ không cắt được dây; sau ba lần ngã màn hình chỉ phím đòn nặng. Chưa rõ người chơi có hiểu không.
3. Results đếm cả xác nằm xuống theo con giữ dây là quái đã hạ. HUD trong trận đếm đúng.
4. Đã sửa sau đó: 10a và 10b thêm quái (hết 10a là 3 xác, 10b là 4); âm thanh riêng cho dây, Morthis và vùng của Kagari; dấu "!" không đè chữ ARMOR; vệt ngón tay dừng ở mép sân; tên Kagari có viền tối.
5. Công cụ bot: `python3 tests/tools/morthis_bot/run_morthis_bot.py --configs base nocmd holder jjj --seeds 1 2 3`.

## Phiên cloud 24/12, phần một
Phần chính đã vào `main` qua PR #93 (`50411e07`). Phần đo Vườn và biển ở Veyr (`d7697551`) đi PR kế tiếp. Push thẳng lên `main` từ cloud bị hook của môi trường chặn, nên đi qua PR rồi merge khi CI xanh; chủ dự án đã cho toàn quyền làm vậy.

**Kiểm tra (Linux):** 192/192 test đạt, validator OK, review không có lỗi chặn (chỉ đọc tới `4e430120`; phần K6 sau đó do điều phối tự đọc diff), soak 120 giây sạch, build Windows được, gói mở headless 600 frame không lỗi script. Chưa chạy exe trên Windows, chưa ai chơi tay.

**Đã xong, 8 mục của danh sách cũ:**
1. Checkpoint có tên đọc được ở cả hai chương; dòng Retry và mục tiêu Veyr cũng hết lộ mã.
2. Lời thoại Kagari thành phụ đề thấp; cô đứng thấp trên màn hình thì câu đó lên dải trên.
3. Vùng tĩnh 08a dời 1 m vào trong, bán kính giữ 5 m. Nhãn tời cao hơn đầu Kane, tời Vườn có màu xanh đồng.
4. 07c không lỗi: bot giết quái nổ lúc ngòi cháy 0,62 trên 1,2 giây. `garden_teach_smoke` chứng minh đòn dạy ở 07a, 07c, U3, D1 đều trúng Kane đứng yên trong phòng thật; bot không bị chạm ở 07a và D1 vì lao sát vào vùng trống bên trong.
5. U3 và D1 đổi thứ tự đợt và chỗ đứng: sát thủ và Chainbearer ra đòn 10/10 lượt, trước là 0/10.
6. Sát thủ Endless đánh từ ngoài màn hình là có thật, chỉ khi zoom sát (15 trên 163 đòn; zoom mặc định 0/134). Đã dùng luật của lính giáo, còn 7 đòn lệch sát mép.
7. Smoke Vườn cộng lại khoảng 50 giây trên Linux, dưới trần 120. Số 140-150 giây cũ là ước tính trên Windows, chưa đo lại.
8. 5b đủ số, xem [ENEMY_VARIETY_PLAN.md](ENEMY_VARIETY_PLAN.md).

**Ngoài danh sách:** HUD Campaign chỉ còn số quái, thời gian, Style; tiêu đề dời lên sát dòng mục tiêu. `BL-speedcap` đã merge.

**Găng kém đi trong Endless là do bot, không phải lỗi:** sau khi sửa đòn lướt, cùng 40 cặp seed thì găng kém hơn ở 27, hơn ở 9, bằng ở 4. Bot bấm đòn lao theo nhịp cố định cả khi đã sát quái; trước đây găng không nhúc nhích, giờ lao 2,8 m và xuyên qua đám quái. Bỏ riêng đòn lao khỏi nhịp của bot: 17 kém, 19 hơn, 4 bằng. Riêng Kane vẫn thấp hơn một chút (7 xuống 6 wave), chưa rõ có phải nhiễu. Đòn lao của katana cũng xuyên qua mục tiêu y như vậy. Không đổi code. Bảng kỷ lục Lab giữ nguyên, nên điểm găng và song đao cũ nằm chung với điểm mới.

**Vườn, 80 lượt bot (4 vũ khí, có và không phòng thủ, 5 seed, hai nhánh):** Campaign chỉ phát Vesper (katana), ba vũ khí kia là giả định. Katana 20/20 lượt thắng, 0 lần chết; máu thấp nhất 55 (có phòng thủ) và 20 (không). Không kẹt, không rơi, không lỗi script. Kagari là chỗ nguy hiểm duy nhất; với katana và găng, đòn nổ sát người (điều phối tự thêm, chưa duyệt) gây nhiều sát thương nhất. Không hút hồn, không phòng thủ, 1 lượt mỗi vũ khí: katana chết 1 lần rồi thắng. Roi không phòng thủ thua Kagari 10/10 khi bot đứng 3,5 m, thắng 5/5 khi đứng 1,3 m: do khoảng cách, không phải vũ khí hỏng.

**Việc còn lại, theo thứ tự:**
1. **Chờ chủ dự án chơi thử:** đòn lao khi đã sát quái thì xuyên qua mục tiêu, mọi vũ khí. `P3-F03` trong `FEATURE_CATALOG.md` có nhắc "bounded target magnetism". Sửa thì đổi cả katana và làm lệch điểm trận Lab, nên không tự làm trước khi có người thấy khó chịu.
2. Bot: chỉ lao khi còn ngoài tầm, để số găng sau này đúng hơn.
3. Lính giáo với cung: ghi Kane đang làm gì lúc trúng đòn. Cung chịu nhiều nhất.
4. D2: vùng tĩnh rộng hơn kênh 0,5 m mỗi bên, chỉ là hình, để nguyên.

**Advisor đề xuất, không làm:** đổi số elite, quái nổ hay lính giáo (chỉ có bằng chứng từ bot); xóa bảng kỷ lục Lab (mất cả kỷ lục katana, cung, roi).

**Chủ dự án chốt 24/12, lần hai:** được merge luôn; test lỏng (chỉ test liên quan, validator, CI) để đi nhanh; thêm nhiều VFX và làm lại nhạc nền, SFX bằng nguồn miễn phí.

**Chủ dự án chốt 24/12:** từ giờ điều phối tự gọi advisor bàn rồi tự quyết, xong tới đâu push tới đó, được merge vào `main`. Quyết định này thay các câu "không push" ở dưới và trong `AGENTS.md`.

## Phiên local đêm 23 rạng 24/12, đã xong
**Chương Vườn đã mở** (`CampaignBook.GARDEN_OPEN = true`, `ea710335`). Người chơi có ấn I (xong Veyr) thấy nút "CONTINUE TO THE GARDEN" ở Results và màn chọn chương ở Campaign. Chưa ai chơi tay.

**Phiên cloud:** `main` trên GitHub còn cũ. Bắt đầu từ nhánh `handoff/...` mới nhất, không từ `main`. Ảnh xem trước và số thô của bot chỉ có trên máy chủ dự án. Clone mới phải chạy `godot --headless --import` một lần trước khi test: thiếu nó thì `garden_rebirth_smoke` và `garden_route_smoke` đỏ giả ("no resource loaders" ở `AR1_R0*.webp`).

**Kiểm tra:** code game ở `ea710335` (các commit sau đó chỉ đổi tài liệu và công cụ bot). Trên Windows, 190/190 smoke đạt, nhưng không phải trong một lượt: lượt đầu 178/190, 12 cái dài bị ngắt vì quá 300 giây khi máy bị việc khác chiếm CPU; chạy lại 12 cái đó với giờ chờ dài hơn thì đạt hết. Validator OK. Build Windows được, exe mở headless 600 frame không lỗi. Review chỉ đọc tới `d46a0237` cộng `bc7504e9`: không có lỗi chặn; phần đòn đầu của quái (`dd2d0638`) và commit mở cờ thì điều phối tự đọc diff, chưa có review riêng.

**Đã merge trong phiên này:** viền sáng cho vùng nguy hiểm; G5 route; sửa lỗi logger ở trận Kagari; 5a Endless theo màn; sửa nút Continue và Replay của Vườn; G9 hồi sinh; G6 đo nhóm quái và cú quét đầu của Chainbearer; gộp smoke Vườn; bot đi trọn đường từ Results của Veyr tới hết hồi sinh (`run_garden_bot.py --journey`); ghi save Veyr an toàn hơn; đòn đầu của lính giáo 07a, quái nổ 07c, pháp sư 08a không bị đòn nhẹ cắt; mở Vườn; 5b.

**Chủ dự án chốt trong phiên này:** câu hỏi nào có đề xuất thì làm theo đề xuất, khỏi hỏi. Theo đó: cho sửa ghi save Veyr, cho sửa `BL-speedcap`, đầu xương giữ cỡ 1,0. **Khi bàn giao thì push** `main` local lên `handoff/<ngày-giờ>` và mọi nhánh liên quan chưa merge; không push thẳng lên `main`; nhánh nào không lên được thì liệt kê kèm lệnh. Ngoài lúc bàn giao thì không push. Chủ dự án đang chơi game thì không mở cửa sổ và chạy nhẹ.

**Chờ chủ dự án xem khi rảnh** (việc khác vẫn chạy):
- Chơi thử Vườn. Bot không né, không đỡ vẫn thắng trọn chương, 0 lần chết.
- Đòn nổ khi đứng sát Kagari là điều phối tự thêm, tắt bằng `burst_enabled = false` trong `boss/kagari_tuning.tres`.
- Cảnh R03: tranh vẽ hai tay đã nắm nhau, nên cô "đưa tay" chỉ là ánh sáng lan tới. Muốn đúng kịch bản thì cần tranh mới. Tiếng tim đập đang mượn tiếng bước chân.
- Ảnh trên máy chủ dự án, trong `.agent-work/previews/`: `garden-g10`, `garden-g9`, `garden-rims`, `endless-5a`, `garden-g7`, `garden-g8`, `grunt-looks-6a`, `enemy-looks-4b`.

## Đang ở đâu
- P0 đến P6 đạt (P3 đến P6 theo quyết định của chủ dự án). P7 còn mở. Ưu tiên: chốt v1 Combat Lab, và Campaign tới hết màn Kagari theo lệnh mới 23/12.
- Lần kiểm tra cuối (Linux, code `a438370`): test 179/179, validator OK, soak 150 giây sạch, review không có lỗi chặn, build Windows được. Chưa mở exe, chưa chạy test trên Windows, chưa đo GPU.

## Đợt tối 23/12, đã xong (code game `6a5e513`)
Trên nhánh `claude/modest-shannon-cd7j37`, đã push, nay đã vào `main`. Kết quả kiểm tra: [báo cáo P7](qa/P7-gate-report.md).
- **P4, P5, P6** là PASS theo quyết định của chủ dự án. Phần chưa kiểm bằng tay nằm đầu mỗi báo cáo.
- **Map 2:** tường vô hình trên mọi mép rơi được (`a828830`). Đọc code thì quái không bị tường này chặn; cú lao thật của Varkhan đã thử ở đợt quái.
- **Roi:** đòn kéo không còn tự bước vào vùng mù của chính nó (`65153f0`). Bot spam đòn nặng sống 51-112 giây thay vì khoảng 20 giây, vẫn thua 3/3. Phần còn sót sửa ở đợt quái.
- **Menu chính:** mô tả nút hiện ở một dòng cố định cho chuột, bàn phím và tay cầm (`9e1804b`).
- **Style:** chuỗi 5 đòn lặp lại bị tính là lặp (`a31a3f0`). Bot 60 trận mỗi luật, bảng trong [báo cáo P6](qa/P6-gate-report.md): spam nhẹ song đao hết chạm S, spam nhẹ katana và roi mất khoảng 30% điểm mỗi phút, đánh đa dạng gần như không đổi. Cung đánh đa dạng bị tính lặp 21% số lần ghi điểm (trước 16%) nhưng không mất điểm; chưa rõ vì sao bị tính lặp.
- **Kịch bản "đa dạng" trong `style_farming_smoke`** đổi là đúng: bản cũ với katana chỉ lặp 5 đòn mặt đất, chưa từng trúng đòn hất, đòn trên không hay Slam. Ngưỡng của test giữ nguyên.

## Đợt quái, đêm 23/12, đã xong (code game `a438370`)
Chủ dự án chốt: model người chỉ dành cho boss và quái mạnh, còn lại là xương. Kế hoạch, kết quả và số liệu: [ENEMY_VARIETY_PLAN.md](ENEMY_VARIETY_PLAN.md).
- Lính, pháp sư, sát thủ là xương trở lại, nhiều dáng. Elite, lính khiên, lính búa, Varkhan vẫn là người.
- Hai loại mới, **quái nổ** và **lính giáo**, có trong Endless và ENTER LAB. Trận tính điểm và đội hình Campaign không đổi.
- Roi: giữ phím tiến khi quái đã sát người không còn đẩy người chơi vào vùng mù (`581aabb`). Varkhan lao thật cạnh tường map 2 không kẹt, không rơi (`e41dea0`).
- **Map mới tới màn Kagari** (chủ dự án chốt 23/12): [kế hoạch Garden R01](campaign/garden-r01/PLAN.md), có bảng lane và trạng thái. Chạy song song với kế hoạch quái.
- **Việc kế tiếp: bảng "Kế hoạch dài" trong [ENEMY_VARIETY_PLAN.md](ENEMY_VARIETY_PLAN.md).** Lấy lane đầu tiên chưa xong. Lane tách từ `main` local. Lane ghi "đang chạy" mà code không có trên nhánh thì máy cũ đã mất, làm lại. Góp ý nhỏ của review nằm ở `BL-newfoes` trong [P7-known-issues.md](qa/P7-known-issues.md).

## Cách làm việc chủ dự án đã chốt
- Phiên chính chỉ điều phối: viết brief, đọc diff, merge, chạy bộ test cuối, báo cáo bằng tiếng Việt. Sonnet viết code, mỗi lane một worktree, không đụng file của nhau.
- Test xanh và review hết blocker thì merge luôn vào `main` local rồi báo SHA. Chủ dự án tự push `main`. Ở phiên cloud, chủ dự án đã cho push việc xong lên nhánh của phiên để khỏi mất code.
- **Tự test, đừng đẩy sang chủ dự án** (chốt 23/12): cho bot chơi đúng chế độ thật, chụp ảnh ở camera thật rồi tự xem, đo bằng số. Kết quả trên Linux tính là pass, không đòi chạy lại trên Windows, nhưng ghi đúng là "pass trên Linux". Chuyện thích hay không thì chụp ảnh gửi chủ dự án xem. Chỉ còn nhờ: tay cầm thật và quyết định nhận bản. Số của bot không ghi thành người chơi.
- Chủ dự án không thích bị hỏi nhiều: tự tra trước, chỉ hỏi khi thật cần quyết.
- Worktree mới có thể xuất phát từ `origin/main` cũ, nên lane phải chạy `git merge main` trước (ở phiên cloud thì tách thẳng từ nhánh của phiên, vì `origin/main` cũ hơn nhiều).
- Limit 5h chạm 97% thì dừng và viết handoff. Hook nhắc việc này nằm trong `.claude/settings.local.json` và `.agent-work/usage_guard.py`, chỉ có trên máy của chủ dự án.
- Trả lời chủ dự án bằng tiếng Việt, ngắn, xưng hô mày/tao.

## Đợt mới nhất 23/12, code game tới `6f10858`
Cùng nhánh `claude/modest-shannon-cd7j37`, đã push, nay đã vào `main`. Kết quả kiểm tra nằm trong [báo cáo P7](qa/P7-gate-report.md).
- **Log 16:46 và 16:48** là chế độ luyện (`combat_lab`), không phải trận tính điểm. Số liệu nằm trong báo cáo P4 đến P7.
- **Menu chính** có nút **3-WAVE CHALLENGE** cho trận tính điểm.
- **Render scale "Auto"** là mặc định: GPU quá tải kéo dài thì hạ 100, 85, 70%, không tăng lại giữa trận. Mức 100% lưu từ trước được đọc thành Auto; chọn lại 100% thì giữ. Chưa có số đo GPU thật.
- **"2880x1620" trong log cũ không phải số điểm ảnh**, chỉ là cửa sổ nhân tỉ lệ giao diện. Dùng `render_px`. Hệ số sửa sai theo số đó đã bỏ, nên 85% và 70% giờ nét hơn và nặng hơn trước.
- **GPU 25 ms ở 1080p, Effects High:** chưa rõ nguyên nhân, độ phân giải không giải thích hết.
- **Bot trận tính điểm:** `python scripts/run_lab_bot.py`, 57 trận, bảng số trong [báo cáo P6](qa/P6-gate-report.md). Chưa chỉnh số cân bằng nào.

## Đợt trước 23/12, code tới `20d48e2`
Cùng nhánh `claude/modest-shannon-cd7j37`, đã push, nay đã vào `main`. Test 172/172 trên Linux, review không có lỗi chặn.
- **Log chơi:** gom lại ghi mỗi giây một lần. Có thêm `session_kind` (lab, endless, training, tutorial, combat_lab, campaign), loại quái, `soul_dropped`, `soul_expired`, `absorb_refused`, `run_end` (rank, điểm, thưởng), và số liệu cho từng lần khựng hình. Trên Linux không đo được là nhẹ hơn. Chưa kiểm trên Windows, nhất là đoạn cuối log khi bấm Stop.
- **Rơi vực map 1:** tường vô hình trên lan can (lớp vật lý 6, chỉ chặn người chơi trong Campaign), lan can thật ở mép nam của sân, chỗ hồi sinh chỉ lưu trên sàn. Bệ bánh xe nước không còn nhảy tắt xuống kênh được, phải đi cầu thang; chủ dự án đã được báo. Map 2 có chỗ hồi sinh mới; tường vô hình đã thêm ở đợt tối 23/12.
- **Giao diện:** hai nhánh Steady Draw ghi rõ mức, hai thẻ vũ khí bằng nhau (`loadout_smoke` xanh cả trên Linux), kiểu cửa sổ và độ phân giải chỉ lưu khi bấm Keep.
- **Giới hạn nhỏ:** trên dốc gắt, lan can sát người vẫn tính là sàn, nên chỗ hồi sinh có thể sát mép (vẫn trên sàn). Đi từ map 2 về map 1 thì log vẫn ghi `unfinished`.

## Phiên cloud 23/12, code tới `f7181df`
Nằm trên nhánh `claude/modest-shannon-cd7j37`, nay đã vào `main`. Chủ dự án tự merge và push `main`.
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
- **Style:** một đòn hoặc chuỗi cố định tới 4 đòn (nay là 5) dừng ở A (700 điểm). Một nhát trúng nhiều quái tính là một đòn. Đỡ hoàn hảo và Issen không bị phạt.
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
- Thưởng Cinder gần như không theo cách đánh. Đây là số cân bằng, đừng tự chỉnh.

Kiểm tra cuối mỗi đợt: `python scripts/run_smokes.py --jobs 10` (khoảng 6 phút), `python scripts/validate_project.py`, một `ash-review` chỉ đọc, `python scripts/build_windows.py`. Thêm `python scripts/run_soak.py --pack build/windows/AshRequiem.exe` khi đụng vòng đời arena hoặc bộ nhớ.

## Danh sách chơi thử cho chủ dự án (gom P4 đến P7)
**Quái mới, xem trước tiên:** vào ENTER LAB, lại gần con xanh (lính giáo) và con cam (quái nổ). Bước ngang có né được giáo không, vòng nổ có dễ thấy không, dáng xương nào chưa ưng. Rồi chơi Endless qua wave 7.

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
