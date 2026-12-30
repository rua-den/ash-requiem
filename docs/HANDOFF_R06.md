# ASH REQUIEM · Bàn giao R06 cho thread mới

> R07–R09 đã hoàn tất sau lần bàn giao này. Đọc [mốc mới nhất](NEXT_SESSION.md) và [báo cáo R09](campaign/endgame-r01/r09/README.md) trước khi tiếp tục.

## Đọc trước khi làm

- Repo `rua-den/ash-requiem`. Lúc bàn giao, `main` và `origin/main` cùng ở `696fb00e`, sạch, một worktree. Game R06 là `7c493eae`, sau đó chỉ thêm tài liệu.
- R06 đã xong. Linux Godot 4.8 đạt validator, 253/253 smoke trong 859 giây, bot, 9/9 kiểm tra UI và QA độc lập. Camera và vị trí nhân vật trùng 15/15 góc so với R05. Chưa thử tay cầm thật, Windows hoặc FPS GPU.
- Đọc `AGENTS.md`, mục R06 đầu `docs/NEXT_SESSION.md` và `docs/campaign/endgame-r01/r06/README.md`. Kiểm tra `git status -sb`, `git worktree list`, `git log -3 --oneline`, `git ls-remote origin refs/heads/main` và các tiến trình Godot trước khi chạy. Nếu main đã tiến lên, giữ các thay đổi mới. Không quay về nhánh R03.

## Ưu tiên của chủ dự án

Hình ảnh trước FPS. Giữ camera yaw 45°, pitch 52°, zoom 16,5 và tracking. Giữ gameplay, va chạm, khả năng nhìn nhân vật. Mọi quái và boss đều ẩn cảnh báo và vùng đòn. Giữ tư thế, âm thanh, đạn thật, phản hồi khi trúng, hiệu ứng đồng minh và bẫy môi trường. Bỏ qua Windows. Giữ Kane một skin mới, hai skin cũ mở ở NG+. Kagari một skin, chơi được ở dev, đồng hành theo đoạn truyện.

## Đề xuất R07 nếu chủ dự án tiếp tục cảnh quan

1. Làm mẫu Veyr V3–V4 trước. Bổ sung gỗ, nẹp sắt và độ sâu dưới cầu V3. Tăng kích thước bánh răng, máy móc và gỗ vỡ ở rìa V4. Giữ khoảng giao tranh giữa sân. Bắt đầu từ `game/campaign/veyr/terrain/{siege_works,land_edges}.gd`. So ảnh xong mới nhân rộng.
2. Garden G3/G5 cần bờ đá vôi tự nhiên hơn, G4 cần chi tiết giữa hồ. Giữ nước đóng băng. Morthis M1 cần tượng và vòm lớn hơn. Độ lệch màu vùng sàn R05 → R06 là Veyr 8,4 → 6,3, Garden 0,5 → 1,9 và Morthis 3,9 → 1,0 trên thang 255. Hình khối vẫn khác tranh. Đừng lấy màu làm phần trăm giống goal.
3. So từng góc theo thứ tự Goal R02 | R06 | bản mới. Tranh nằm trong `docs/campaign/endgame-r01/r02/concept/`. V3/V4 ở hàng dưới của `Veyr-R02-01-04.png`. Trên máy cũ có `.agent-work/previews/r06-final/` và `.agent-work/previews/r06/AshRequiem.html`. Đây là file ngoài Git. Nếu thiếu, chụp trước khi sửa theo `docs/campaign/endgame-r01/r04/README.md` và `r03/probes/shots.json` cùng cây tài liệu. Dùng 720p High, seed 27. Sau khi hình đạt mới đo 10d–10f, tách kết quả llvmpipe khỏi GPU.

## Team Codex đề xuất để tiết kiệm token

Dùng đúng cột host trong AGENTS hiện hành. Kiểm tra model, effort và giới hạn trước khi gọi. Nếu thiếu model, báo và xin duyệt thay thế. Với Codex, giữ một OC, tối đa hai agent con và hai tác vụ Godot nặng đồng thời.

| Thứ tự | Vai trò | Model và effort | Phạm vi |
| --- | --- | --- | --- |
| Xuyên suốt | OC hiện tại | gpt-6.3-astra medium | Chốt tiêu chí, tích hợp, kiểm tra và báo cáo |
| 1 | Advisor | gpt-6.2-sol high | Đọc riêng, nêu rủi ro và hướng xử lý ngắn rồi kết thúc |
| 2 | Designer kiêm UI/UX | gpt-6.2-sol medium | V4, land_edges.gd, veyr_foundry_art |
| 2 | Developer | gpt-6.2-sol high | V3, siege_works.gd, veyr_aqueduct_art |
| 3 | QA độc lập | gpt-6.2-sol medium | Ngữ cảnh mới, ash-review một lượt trên SHA tích hợp và ảnh thật |

Chỉ gọi vai trò cần thiết. Với một lỗi nhỏ, dùng một worker. Với V3/V4, hai worker chạy song song trong worktree riêng, mỗi bên chạy `git merge main` trước, dùng `ash-dev`, chỉ nhận ảnh liên quan và trả SHA, kết quả, đường dẫn, vấn đề còn lại. OC chạy bot, kiểm tra resize và UI, `python scripts/validate_project.py` và một lượt `python scripts/run_smokes.py --jobs 2` trên bản tích hợp. Dùng chung kết quả cho QA. Không chuyển cả lịch sử chat hoặc đổ log thành công vào thread. Commit theo mốc. Tuân thủ quyền push của phiên mới, không force push.
