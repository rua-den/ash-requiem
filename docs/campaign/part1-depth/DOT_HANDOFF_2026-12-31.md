# Bàn giao cho Dot · Part I · 31/12/2026

[CI trên main đã PASS](https://github.com/rua-den/ash-requiem/actions/runs/52934743961) cho `814f941d` ngày 31/12/2026.

## Điểm tiếp quản

Bắt đầu từ `origin/main` tại [814f941d](https://github.com/rua-den/ash-requiem/commit/814f941d9a234f875ea30cfa7707db95f9183d78) hoặc bản mới hơn. Chạy `git fetch origin`, kiểm tra `git status -sb` và `git worktree list` trước khi làm. Nhánh `work/part1-nocthar-vii-pilot` giữ handoff và một số biên bản riêng. Toàn bộ mã gameplay đã lên main. Không cần merge lại nhánh này hay áp lại các bản HOLD cũ.

Đọc [AGENTS.md](../../../AGENTS.md) theo cột Dot, [Design Lock](../../ASH_REQUIEM_DESIGN_LOCK.md), [kế hoạch Stage A](../PART_I_CONTENT_DEPTH_AUDIT_AND_DELIVERY.md), [sổ phát hành](CODEX_PART_I_PROGRESS.md) và [đánh giá Stage C](STAGE_C_CAMPAIGN_REVIEW.md). Các ghi chú pending trong [nhật ký Codex](CODEX_HANDOFF_2026-12-31.md) là lịch sử. Ưu tiên trạng thái phát hành mới nhất.

## Đã hoàn thành

- Chín pilot Part I đã lên main. Hai lượt tiếp theo của Stage C xử lý né tay đá ở VIII và lệnh bắn khi đang chạy ở VI.
- Stage D đã giao hai thay đổi ở V. [Tháp Nerissa](evidence/nerissa-tower/README.md) cho phép bước tây để phản công bằng Vesper, bước đông để tách khỏi địch. Đường bỏ tập ở bờ vẫn hợp lệ.
- [Vệt nước khi kiếm vọng trúng](evidence/nerissa-wake/README.md) biến mất ở tick 5, bọt tan hết ở tick 11 trong 23 tick hồi chiêu cũ. Khi Kane chết hoặc lưu checkpoint thất bại, hiệu ứng phải tắt ngay. Không đổi sát thương, nhịp tên hoặc thưởng khi thử lại.
- Mã ngoài tài liệu trên main khớp `622ceba3a3876b015a0a5b17f766395c2dbb2ca0`. Godot 4.8 trên Linux đã qua validator, 4/4 bài tập trung, 269/269 canonical, 9/9 cặp đối chiếu và [15/15 bước từ hồ sơ mới](evidence/nerissa-wake/journey.json). QA độc lập SHIP, Designer cùng OC và Advisor duyệt hình theo ủy quyền. Owner chưa xác nhận đã xem ảnh. ZIP Win64 được xuất và kiểm tra tính toàn vẹn trên Linux, chưa chạy trên Windows.

## Việc tiếp theo khi owner cho tiếp tục

1. Tiếp tục Stage D theo từng milestone. OC Dot và Advisor chọn phạm vi sau khi đối chiếu IV và VII để tránh lặp cơ chế. Chưa chốt chương kế tiếp. Có thể khảo sát trước khả năng nhận biết nguồn sát thương ở V bằng [clip 720p](evidence/nerissa-wake/film2.mp4) và [1080p](evidence/nerissa-wake/film2wide.mp4). Agent User nhận ra nhát kiếm đầu nhưng chưa xác định rõ đòn sau là mũi tên. Đo lại trước khi quyết định có cần sửa.
2. Giữ tối đa hai agent và hai Godot job đồng thời theo yêu cầu owner. Kiểm tra tiến trình thực trước khi cấp lượt. Không dựa vào thư mục scratch của Codex trên máy Dot. Viết packet, TDD RED rồi GREEN, chơi và chụp native, QA độc lập đúng SHA, review hình, validator và canonical PASS trước khi tích hợp. Báo cáo mỗi 30 phút. Tách HOLD ngoài phạm vi để phần khác vẫn chạy được.
3. Agent User chỉ là mô phỏng. Dùng [phiếu quan sát](PILOT_PLAYTEST.md) và [CSV trống](first-play.csv) cho người thật. Chưa có kết luận thời lượng 3–5 giờ, thiết bị vật lý hay Stage E. Giữ nguyên camera, core, save, ADR và quyết định owner đã khóa. Không tăng HP, spam hoặc kéo đường đi để câu giờ. Không làm R06 hay Part II.

Codex dừng theo yêu cầu owner để giữ quota tuần. Không có milestone mới đang triển khai.
