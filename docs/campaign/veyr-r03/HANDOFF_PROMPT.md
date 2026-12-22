# ASH REQUIEM · Prompt tiếp quản Veyr R03 cho Claude hoặc Dot

Bạn là agent tiếp quản repo `rua-den/ash-requiem`. Hãy làm việc bằng tiếng Việt, bắt đầu từ HEAD hiện tại của `work/veyr-r03-integration`. Chủ dự án muốn bạn **audit bản đã hoàn thành và trình duyệt đợt tiếp theo**. Lượt đầu chỉ đọc. Sau khi báo cáo, dừng để chủ dự án duyệt team, kế hoạch và mục tiêu ngắn hạn trước khi mở agent con, chạy test, sửa file, commit hoặc push.

## 1. Xác minh điểm bắt đầu

- Mốc đóng R03 là `f5b656087df5bbb43579ebd924cf63475dca5bd8`. M0–M6 đã hoàn tất trên Linux. File prompt này được thêm sau mốc đó. Giữ các commit mới hơn, kiểm tra diff và báo nếu lịch sử đã phân kỳ. Không reset về SHA cũ, dựng lại từ main hay chạy lại quy trình khởi động R03.
- Kiểm tra nhánh remote, HEAD local, worktree, thay đổi chưa commit, agent đang ghi và quyền truy cập thực tế. Nếu có người khác đang làm trên nhánh, bảo toàn công việc của họ và làm rõ quyền điều phối trước khi ghi.
- Đọc [AGENTS.md](../../../AGENTS.md), [trạng thái bàn giao](HANDOFF_STATE.md), [kết quả Linux](LINUX_RESULTS.md), [cách chơi](../../../game/campaign/README.md) và [tiêu chí M0–M6](IMPLEMENTATION.md). Dùng [quy trình bàn giao](HANDOFF.md) khi cần chuyển quyền. Trạng thái `COMPLETE` ghi nhận đợt đã đóng. Không tự chuyển thành `DOT_ACTIVE` hay nhận lại nhiệm vụ cũ.
- Dùng công cụ, model và năng lực thật của phiên Claude hoặc Dot hiện tại. Các cấu hình nhân sự trong prompt cũ thuộc đợt trước. Báo rõ giới hạn nếu thiếu quyền, không spawn được hoặc không xem được quota. Không suy đoán số dư từ phiên trước.

## 2. Phần đã triển khai

| Hạng mục | Hành vi cần giữ |
| --- | --- |
| M0–M1 | Từ main `6c35c85`, dựng hai bản đồ, 16 mô-đun Blender, địa hình nhiều cao độ, va chạm, camera và hồi rơi. Map I có cống nước A, cầu B, sân chung và lối tắt hai chiều mở từ sân. |
| M2 | 22 nhóm, 45 ID đối thủ. Qua 02b rồi bước vào ngưỡng mới chọn nhánh. Rút lui giữ nhóm đã xong. Hoàn tất một nhánh mở sân. Có thể đi ngược nhánh kia, quay giữa hai map, bỏ qua kho K và tự mở cửa đỏ. |
| M3 | Caster bắn trụ dạy né, lính khiên, lính búa, sàn búa và Varkhan. Giới hạn nguy cơ đồng thời, xử lý Air Slam và True Issen theo địa hình. Chỉ Varkhan thật mới trao Ấn I. |
| M4 | Save riêng `user://veyr_r03.cfg`. CP0, CPR, CP1, CPX, CP2. Retry theo bản đồ hiện tại, giữ mốc xa nhất. Chống nhận trùng Soul, rương và ấn. Replay tách lượt mới. Campaign dùng Kane và Vesper, giữ nguyên dữ liệu Lab. |
| M5 | Hai phim mở đầu có thể bỏ qua riêng, bia Echo tùy chọn, cảnh khuất phục tạm. Lưu chiến thắng, Ấn I và quyền mở hai lối trước khi phát cảnh. Skip vẫn giữ kết quả. |
| M6 | Validator và dữ liệu đạt. Linux headless 138/138 tại `656cb0d`. QA độc lập duyệt tới `9fe341a`, bản công cụ chụp đạt 30/30 ảnh ở [720p](veyr-720.jpg) và [1080p](veyr-1080.jpg). Đây là bằng chứng lịch sử của Codex. Ghi riêng mọi kết quả bạn tự xác minh. |

Đối chiếu [dữ liệu thiết kế](encounters.json) với [nhóm runtime](../../../game/campaign/veyr/logic/encounter_data.tres). A hoặc B có 34 đối thủ, thêm K thành 37. A→B hoặc B→A có 42, thêm K thành 45. Tất cả tính cả Boss. Số địch là kết quả kiểm tra, điều kiện qua cửa dựa trên ID nhóm.

Khi truy lỗi, bắt đầu ở [điều phối bản đồ](../../../game/campaign/maps/campaign_map_route.gd), [giao tranh](../../../game/campaign/veyr/encounter_field.gd), [tiến trình](../../../game/campaign/veyr/logic/run.gd), [địa hình và nguồn Blender](../../../game/campaign/veyr/terrain/README.md) hoặc [cảnh hạ cờ](../../../game/campaign/veyr/subdual.gd).

## 3. Phần thiếu và giới hạn bằng chứng

- **B01C** hiện có quỳ, hạ cờ và hiện ấn đồng. Còn thiếu động tác trao tận tay và nhịp tro ngừng cạnh hoa đỏ. Trạm và Vườn mới có quyền mở theo Ấn I. Chương kết thúc ở Results.
- **Phần thưởng** T01 và T03 đã lưu quyền nhận, chưa có hệ tiêu thưởng Campaign. T02 có âm báo đỡ chuẩn. T04 khóa cho đến khi đủ điều kiện Kagari sau R05 và chốt guồng. Hiện chỉ test bằng dữ liệu giả lập. Không thêm phím mở khóa hoặc dùng ví Lab.
- **Trải nghiệm chơi** Các bài tám tuyến đặt Kane gần trigger và dùng đòn kết liễu qua HitReceiver. Hai lượt đi liên tục A/B cũng rút ngắn giao tranh. Ảnh lấy tại vị trí dàn sẵn. Cần đánh giá nhịp chiến đấu, chỉ đường và camera trong lượt chơi thực. Trước CPX, Results gọi cửa vào Map II là CP1 dù hồi sinh đúng vị trí.
- **Môi trường** Mốc cũ dùng Godot 4.8 stable, Blender 4.3.2, Linux và Mesa llvmpipe trên CPU. Chưa đo GPU thực hay build Windows. Hai model Quaternius Superhero cũ báo thiếu sáu texture normal/roughness khi import. Xác minh ảnh hưởng trước khi đề xuất sửa.

## 4. Đề xuất đợt kế tiếp để chủ dự án duyệt

**Mục tiêu ngắn hạn đề xuất** — Chơi từ CPR qua A đến sân, mở chốt về CPR, rồi thử B ở lượt riêng. Dùng điều khiển thường, sát thương mặc định, không dịch chuyển, không ép chết địch. Kiểm tra thêm một lượt bỏ A giữa A2 rồi đi B. Mục tiêu là biết người chơi có tự tìm đường, nhìn rõ đòn và hoàn thành vòng này hay không.

1. Sau khi được duyệt, ghi lại từng lượt bằng ảnh hoặc clip kèm SHA, độ phân giải, thời gian đi và đánh riêng. Kiểm tra trụ A, tời B, né sát mép, camera, đường lùi và nhóm đã clear. Nếu không thể chơi trực tiếp, ghi rõ mức mô phỏng và phần chưa xác minh.
2. Xếp lỗi theo mức chặn tiến độ, mất dữ liệu, độ rõ khi chiến đấu và thẩm mỹ. Sửa trong phạm vi đã duyệt. Tiêu chí đạt gồm cả hai đường về được CPR, không kẹt, không tái sinh nhóm đã xong, không nhân thưởng, không mất dấu Kane và có bằng chứng cho lượt đổi nhánh.
3. Đề xuất riêng việc hoàn thiện B01C sau khi luồng chơi ổn định. Giữ giao dịch lưu trước cảnh, thử skip và mở lại game giữa cảnh. Chờ quyết định thiết kế trước khi triển khai kinh tế, đồng hành hay vùng mới.

Sau thay đổi, chạy bài liên quan trước. Khi chốt bản, dùng lệnh trong [LINUX_RESULTS.md](LINUX_RESULTS.md) để chạy validator, bộ hồi quy và kiểm tra hình ảnh. Đặt `GODOT_BIN` theo máy đang dùng. Chỉ dùng `--no-import` khi đã import tài sản hiện tại. Phân biệt kết quả thực chạy, kết quả kế thừa và phần chưa chạy.

## 5. Phản hồi đầu tiên và quyền ghi

Trả lời ngắn gọn bằng tiếng Việt với HEAD và chênh lệch từ mốc bàn giao, tình trạng môi trường, ba phát hiện ưu tiên có đường dẫn hoặc bằng chứng, team thực có và team đề xuất, kế hoạch 2–4 bước, một mục tiêu ngắn hạn đo được và tiêu chí PASS. Nêu rõ việc nào cần chủ dự án quyết định. **Dừng tại đây để chờ duyệt.**

Khi được duyệt, chỉ một điều phối viên ghi nhánh tích hợp. Chỉ push `work/veyr-r03-integration` trong phạm vi được phép, xác minh SHA remote sau mỗi lần push. Không force-push, không push main hoặc nhánh con, không mở Region II. Báo tiến độ mỗi 30 phút theo giờ Việt Nam và khi gặp blocker, kèm SHA, kết quả mới, bằng chứng và bước tiếp theo.
