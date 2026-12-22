# OpenAI Dot · Kết quả benchmark do chủ dự án cung cấp

Ghi nhận ngày 22/12/2026 cho các lần soạn prompt sau. Đây là số liệu chủ dự án cung cấp từ Dot. Chưa chạy lại độc lập. Giữ nguyên tên model, cách ghi effort, thứ hạng và thời gian gốc.

| Hạng tốc độ | Model | Effort | Test đúng | CPU hai ca nặng |
| ---: | --- | --- | ---: | ---: |
| 1 | `gpt-6.2-sol` | xHigh | 80/80 | 1,22 s |
| 2 | `gpt-6.1-sol` | xHigh | 80/80 | 1,43 s |
| 3 | `gpt-6.2-astra` | xHigh | 80/80 | 1,73 s |
| 4 | `gpt-6-astra` | xHigh | 80/80 | 2,29 s |
| 5 | `gpt-6-sol` | xHigh | 80/80 | 2,76 s |
| 6 | `gpt-5.6-luna` | xHigh | 80/80 | 3,09 s |
| 7 | `gpt-6-luna` | xHigh | 80/80 | 3,10 s |
| 8 | `gpt-6.1-terra` | xHigh | 80/80 | 3,16 s |

## Cách dùng khi soạn prompt

- Dẫn lại bảng này khi cần kết quả cũ. Với API dùng tên effort viết thường, xHigh tương ứng `xhigh`. Kiểm tra tên model và effort khả dụng trên Dot tại thời điểm giao.
- Cả tám đạt 80/80. Thứ hạng phản ánh CPU ở hai ca nặng. Không có số đo thời gian model suy luận, thời gian chờ agent, chi phí, số lần sửa, chất lượng Godot hay thời gian tới commit được duyệt. Không suy ra Sol giao code nhanh hơn Astra theo tỉ lệ này.
- Cấu hình Veyr do chủ dự án chọn riêng cho OpenAI Dot gồm bốn dev `gpt-6.2-astra` high, một OC và một QA cùng `gpt-6.2-astra` ultra. Hai mức này chưa được so sánh trong bảng. Xem [prompt chạy Veyr](../campaign/veyr-r03/DOT_PROMPT.md). Không áp tên model này cho Claude.
- Khi có số liệu production mới, thêm mốc riêng, giữ bảng gốc. Ghi mã tác vụ, SHA đầu/cuối, phần cứng, model, effort, thời điểm giao, bắt đầu làm, commit đầu, tích hợp, QA đạt, thời gian chờ, số lần sửa và chi phí nếu có. So sánh các tác vụ tương đương, tránh cộng thời gian của các dev chạy song song thành thời gian chờ của người dùng.
