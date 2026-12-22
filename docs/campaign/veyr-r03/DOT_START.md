# Dot · Hợp đồng phối hợp Veyr R03

[DOT_PROMPT.md](DOT_PROMPT.md) là lệnh chạy duy nhất quy định model, effort, số agent và thứ tự giao việc. Áp dụng trong đợt OpenAI Dot này khi chủ dự án giao lệnh. [Bảng benchmark](../../agents/OPENAI_DOT_BENCHMARK.md) lưu riêng để tham khảo về sau.

## 1. Nhận việc

**Luôn chạy audit tại mục 0 của [DOT_PROMPT.md](DOT_PROMPT.md) trước.** Ngay sau audit, gửi một bản tóm tắt bằng tiếng Việt theo mục 0A gồm lực lượng thực tế và đề xuất, kế hoạch, short goal và tiêu chí PASS. Dừng ở CHỜ XÁC NHẬN. Chỉ khi chủ dự án duyệt bản vừa trình mới được chạy hoặc tiếp tục với team, worktree và SHA hiện có. Áp dụng cho cả Dot và CODEX_LEAN. Không setup lại, chạy lại M0, tạo team thứ hai hay merge main vào cây đang sửa. Nếu chuyển từ Dot sang Codex phải xác nhận bàn giao. Codex dùng [CODEX_PROMPT.md](CODEX_PROMPT.md). Dot nhận việc từ Codex theo [HANDOFF.md](HANDOFF.md), kiểm tra bản ghi trên nhánh tích hợp trước khi xin duyệt. Chỉ một OC có quyền ghi.

Các bước khởi tạo sau chỉ áp dụng cho lượt mới đã xác nhận, không áp dụng để resume.

- Lấy HEAD của `origin/main` có file này, ghi SHA đầy đủ tại M0. `4f463f0` là mốc audit cũ, không checkout nó để triển khai. So với main mới nhất. Tài liệu đã nằm trên main. Lượt mới dùng main hiện tại làm gốc trong clone riêng. Không merge lại nhánh tài liệu cũ, không sửa remote main hoặc reset việc có sẵn. Nếu đã có nhánh công việc, kiểm tra lịch sử và tiếp tục phần chưa xong. Bàn giao duy nhất `work/veyr-r03-integration` tại SHA đã test. Chỉ push nhánh tích hợp khi chủ dự án đã cho phép trong lệnh giao việc. Không push nhánh con, không tự merge remote main.
- Đọc ash-dev nếu có, chạy M0. Chốt tên resource, ID, đường dẫn, chủ file, tín hiệu và test trước khi chia việc. Mỗi worker có worktree riêng, bắt đầu bằng `git merge main` từ local main đã đồng bộ trong clone riêng. Không sửa cùng scene hay file đăng ký. Nếu thiếu khả năng tạo worktree, làm tuần tự phần ghi trên cùng cây và giao kiểm tra chỉ đọc.

## 2. Hợp đồng trước khi tách việc

- OC ghi SHA gốc, đường dẫn được sửa và người giữ từng file. D1 tạo marker theo ID. D2 ánh xạ ID sang nhóm. D3 báo kết quả combat. D4 lưu trạng thái đã xác thực. OC nối các module vào scene cha. Không để hai bên tự sở hữu cùng một trạng thái.
- D1 → D2 cung cấp marker actor, lối vào theo hướng và điểm cứu rơi, không đổi UV thành mét trực tiếp. D2 → D3 cấp actor_id và attempt_id. D3 → D2 báo hạ hợp lệ kèm hai ID, tách khỏi despawn, ngã hay thu hồi pool.
- D2 → D4 chuyển tập nhóm hoàn tất và credit thưởng. D4 lưu theo run_id và actor_id để chống nhận lại khi retry. D4 → OC trả trạng thái hồi phục hoặc lỗi ghi. OC điều khiển UI, phim và cổng từ cùng trạng thái. D2 không tự ghi file, D4 không tự đếm kills. Tên tín hiệu cụ thể theo API có sẵn.
- Mỗi brief ghi rõ ash-dev, SHA sạch, worktree, đường dẫn, phụ thuộc, bài test và thay đổi đầu tiên. Khi worker được gọi lại, dùng SHA tích hợp mới nhất đã kiểm tra. Không tạo thêm lớp điều phối nếu Dot đã là OC.

## 3. Cách bàn giao sớm

Mỗi phần có thể chạy độc lập được đưa vào hàng tích hợp ngay. Ghi người phụ trách, SHA đầu/cuối, lệnh smoke, kết quả, SHA sau ghép và thời điểm QA nhận. Nếu phần mới phụ thuộc một commit chưa có, đánh dấu đang đợi commit nào và chuyển ngay sang phần sẵn sàng. Không chờ đủ bốn dev mới ghép. Trả slot đã xong cho QA. Một người kiểm thử độc lập, bốn dev đều tự test. Không tạo thêm đội riêng cho từng lần chạy suite.

QA ghi lỗi theo SHA với bước tái hiện, kết quả mong đợi, thực tế và mức ảnh hưởng. OC chuyển về đúng người sửa. Chạy lại test lỗi trên SHA sau ghép. Ở lượt review cuối QA chỉ đọc, OC đối chiếu riêng các test mà QA viết.

## 4. Điểm không được hiểu sai

- Đối chiếu chính xác [quy tắc M2–M4](IMPLEMENTATION.md). Test Python chỉ kiểm dữ liệu tĩnh. Các con số 34, 37, 42, 45 bao gồm Varkhan ở lượt đi chuẩn. Bỏ dở A sau A1 rồi đi B phải vẫn mở sân dù số địch không còn khớp bốn tổng đó.
- Chỉ một nơi phát sự kiện chết hợp lệ. Nhóm, save và UI lấy cùng kết quả. Bia, chỉ dẫn cổng, checkpoint và Results không được tự đếm theo kills. Không yêu cầu kho K, T04 hoặc cả hai nhánh cho tuyến chính.
- Mỗi actor có ID bền vững. Gắn lượt kích hoạt riêng để sự kiện trễ sau reset không xóa nhầm quái mới. Tách trạng thái quái chết trong lượt thử khỏi quyền nhận Soul đã phát. Mô phỏng lỗi ghi cục bộ và thoát game giữa lúc lưu với chuyển cảnh.
- M6 hoàn tất khi Linux PASS. Windows do chủ dự án tự kiểm tra, không build hoặc chờ Windows. Giao SHA, nhánh và bằng chứng Linux, bảng pass/fail/blocked, danh sách việc chưa kiểm tra và hướng dẫn chủ dự án vào chơi. Dừng trước Region II.
