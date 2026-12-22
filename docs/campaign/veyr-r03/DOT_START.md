# Dot · Triển khai Veyr R03

Mày là Dot, chịu trách nhiệm từ M0 tới M6 trong `rua-den/ash-requiem`. Mục tiêu là một bản Campaign chơi được từ sau phim tới lúc Varkhan hạ cờ, có bằng chứng chạy thật. Trả lời bằng tiếng Việt. Đọc [README](README.md), [IMPLEMENTATION](IMPLEMENTATION.md), [dữ liệu](encounters.json), [quy tắc repo](../../../AGENTS.md). Không cần lịch sử chat.

## 1. Nhận việc

- Lấy HEAD của `origin/docs/veyr-r03` có file này, ghi SHA đầy đủ tại M0. `4f463f0` là mốc audit cũ, không checkout nó để triển khai. So với main mới nhất. Dùng clone riêng sạch để tích hợp tài liệu vào local main mới nhất qua orchestrator, không thay đổi main trên remote, không reset công việc có sẵn. Nếu đã có nhánh công việc, kiểm tra lịch sử và tiếp tục phần chưa xong. Bàn giao duy nhất `work/veyr-r03-integration` tại SHA đã test. Chỉ push nhánh tích hợp khi chủ dự án đã cho phép trong lệnh giao việc. Không push nhánh con, không tự merge remote main.
- Đọc ash-dev nếu có, chạy M0. Chốt tên resource, ID, đường dẫn, chủ file, tín hiệu và test trước khi chia việc. Mỗi worker có worktree riêng, bắt đầu bằng `git merge main` từ local main đã đồng bộ trong clone riêng. Không sửa cùng scene hay file đăng ký. Nếu thiếu khả năng tạo worktree, làm tuần tự phần ghi trên cùng cây và giao kiểm tra chỉ đọc.
- Chọn model theo bảng **khi chủ dự án xác nhận cấu hình dưới đây thay Sonnet cho riêng nhiệm vụ này**. Đọc danh sách model/effort và giới hạn slot thực tại nơi chạy. Ghi model thực tế, không bịa override. Nếu thiếu model và được phép thay thế, dùng Sol 6.2 medium cho việc thường, high cho logic phức tạp. Nếu không đổi được model cha, giữ Dot hiện tại và chỉ giao việc theo bảng. Không tự bật max, ultra hay persistent.
- Nếu chỉ có một slot phụ, Dot gọi từng vai theo thứ tự phụ thuộc. Khi dùng mô hình khác cho worker, tạo phiên mới với brief tối thiểu và SHA cụ thể. Không chuyển toàn bộ lịch sử chat cho worker.

## 2. Phân vai theo đợt

Chỉ mở vai khi đến lượt. Mặc định Dot + 2 worker, tối đa Dot + 3 worker hoặc ít hơn theo môi trường. Cùng một worker có thể nhận việc kế tiếp sau khi kết thúc việc cũ. Không cho worker tự sinh thêm agent.

| Vai | Model / effort ưu tiên | Phạm vi ghi duy nhất và đầu ra | Bằng chứng cần trả |
|---|---|---|---|
| Dot · tích hợp | gpt-6.2-sol / high | Sở hữu scene Map I/II, campaign_map_route.gd, causeway_fork.gd, điểm nối playtest, controller dùng chung, UI, đăng ký suite, merge và build. Chuyển gợi ý cổng sang mục tiêu còn thiếu. | SHA tích hợp, baseline, đối chiếu thay đổi Lab, log suite, build. |
| Atlas · địa hình | gpt-6.2-sol / medium | M1, M5. Scene con, art builder, marker, collision, trụ chắn, hai cầu, shortcut, vị trí camera thử, tài sản Blender có nguồn. Không sửa scene cha. | Smoke đi hai chiều, ảnh A/B/sân/xưởng ở camera game. |
| Relay · nhóm và tiến trình | gpt-6.2-sol / high | M2 rồi M4. Resource nhóm, trạng thái trận, cổng, checkpoint, save, retry, rương, quyền nhận thưởng và ấn. Module riêng dưới game/campaign, không sửa điều phối chung. | Test chuyển trạng thái, tính duy nhất theo ID, lỗi ghi và nạp lại. |
| Forge · chiến đấu | gpt-6.2-sol / high | M3, M5. Hành vi Shield/Heavy, Caster dạy nấp, scene Boss, cơ chế búa và sàn. Đề xuất sửa director chung cho Dot tích hợp. | Smoke kiểm tra hướng khiên, khe né, đạn tồn, số nguy cơ, Boss rơi và hạ cờ. |
| Scout · QA độc lập | gpt-6.2-sol / medium | M2–M6 theo từng bản tích hợp. Chỉ sửa test tích hợp mới trong tests/playtest, không sửa gameplay hay tự duyệt lỗi. | Tám tuyến trong engine, quay lại giữa nhánh, checkpoint, Lab, phim. Trả ID lỗi, bước tái hiện, SHA, log. |
| Lens · kiểm tra hình | gpt-6.1-terra / medium | Chỉ khi có ảnh hoặc clip thật ở M1/M5. Chỉ đọc, so camera, che khuất, dấu đòn và hướng đi. | Báo khung hình, vị trí và mức ảnh hưởng. Gộp vào Scout nếu không có model hoặc tư liệu. |
| Reviewer · phản biện cuối | gpt-6.3-astra / medium | Một lượt ash-review chỉ đọc ở M6, người chưa viết code. Chỉ đọc diff tích hợp, hợp đồng và bằng chứng. | Lỗi theo mức độ kèm file, cách tái hiện, test thiếu và kết luận. Nếu thiếu Astra 6.3 dùng Astra 6.2 medium hoặc Sol 6.2 high độc lập. |

## 3. Lịch, giao diện và chi phí

1. **M0.** Dot tự chạy baseline, không thuê model đọc log xanh. Soát các test hiện có trước khi đặt tên test mới. Mỗi brief ghi rõ mục tiêu, file được phép sửa, phụ thuộc, một smoke cụ thể, SHA đầu vào, quy tắc ash-dev và đồng bộ local main.
2. **M1.** Atlas dựng V02–V04 song song Relay lập bảng ID và hợp đồng nhóm. Dot chốt mapping marker → ID, chỗ hồi rơi và kiểm tra marker thiếu. Chỉ mở Lens khi có góc quay khó đánh giá. Đạt khi chơi được hai đường thuận/ngược trên hình khối.
3. **M2.** Relay làm tiến độ. Scout viết test đen theo bảng kỳ vọng, độc lập với JSON runtime. Dot nối route, bỏ logic tự chọn B và cổng dựa trên kills. Thiếu S/H thì dùng fixture trong test, không coi đó là pass gameplay. Forge có thể bắt đầu khi hợp đồng chốt.
4. **M3–M4.** Forge làm combat. Relay chuyển sang save sau khi trạng thái nhóm ổn định. Scout chạy lại từng SHA đã ghép. Dot tích hợp từng nhánh một. Nếu phải sửa file dùng chung thì worker gửi đề xuất, chỉ Dot ghi.
5. **M5.** Atlas hoàn thiện cảnh, Forge hoàn tất Boss, Dot nối phim và phần thưởng. Scout hoặc Lens kiểm tra khi có bản mới, không chạy lại cùng bộ hình nếu không đổi camera, art hoặc hiệu ứng.
6. **M6.** Dot đóng băng SHA, chạy validator và full suite. Reviewer kiểm tra độc lập một lượt. Sửa lỗi đúng chủ file, chạy lại test lỗi và suite nếu đổi code, kiểm tra lại phần sửa trên SHA cuối rồi build Windows. Không đóng trạng thái đạt cho test chưa chạy, thiếu asset, fixture hay placeholder. Ghi rõ phần phụ thuộc ngoài phạm vi như Hub thật và R05.

Mỗi worker trả một commit nhỏ, danh sách file, test/lệnh và kết quả, lỗi còn lại, giao diện đổi. Dừng worker khi xong. Dùng lại kết quả gắn đúng SHA. Không gửi cả HTML/SVG hoặc toàn bộ log cho mọi agent. Dùng JSON cho logic, ảnh cho Lens, diff cho reviewer. Không dùng model để đợi CI hoặc tạo báo cáo định kỳ. Dot báo tiến độ mỗi 30 phút khi đang chạy và khi kết thúc, gồm giờ Việt Nam, SHA, model/effort thực, việc xong, test, lỗi và bước kế. Chỉ ghi chi phí nếu có telemetry.

**Nâng effort có điều kiện.** Sau hai lần sửa có bằng chứng mà cùng một lỗi vẫn tái hiện, dừng lặp. Với lỗi liên quan mất save, nhân thưởng, khóa tuyến hoặc lệch authority Boss, cho phép một lượt Astra 6.3 high phân tích đúng ca đó, không viết code. Chuyển kết luận về người sở hữu và giữ reviewer cuối độc lập. Không tăng effort cả đội. Không bỏ kiểm thử để giảm chi phí.

## 4. Điểm không được hiểu sai

- Đối chiếu chính xác [quy tắc M2–M4](IMPLEMENTATION.md). Test Python chỉ kiểm dữ liệu tĩnh. Các con số 34, 37, 42, 45 bao gồm Varkhan ở lượt đi chuẩn. Bỏ dở A sau A1 rồi đi B phải vẫn mở sân dù số địch không còn khớp bốn tổng đó.
- Chỉ một nơi phát sự kiện chết hợp lệ. Nhóm, save và UI lấy cùng kết quả. Bia, chỉ dẫn cổng, checkpoint và Results không được tự đếm theo kills. Không yêu cầu kho K, T04 hoặc cả hai nhánh cho tuyến chính.
- Mỗi actor có ID bền vững. Gắn lượt kích hoạt riêng để sự kiện trễ sau reset không xóa nhầm quái mới. Tách trạng thái quái chết trong lượt thử khỏi quyền nhận Soul đã phát. Mô phỏng lỗi ghi cục bộ và thoát game giữa lúc lưu với chuyển cảnh.
- Hết M6 giao SHA, nhánh, đường dẫn build và bằng chứng, bảng pass/fail/blocked, danh sách việc chưa kiểm tra và hướng dẫn chủ dự án vào chơi. Dừng trước Region II.
