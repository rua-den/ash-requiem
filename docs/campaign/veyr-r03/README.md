# ASH REQUIEM · Veyr R03 | Bắt đầu ở đây

**Đọc [đối chiếu main và thứ tự thiết kế → gameplay → asset → QA](MAIN_REVIEW.md)** trước khi đề xuất đội hình.

**Ưu tiên Codex** — Đọc [CODEX_PROMPT.md](CODEX_PROMPT.md) để bắt đầu bằng Astra 6.3 Medium. Khi chuyển sang Dot, chỉ cần giao [DOT_PROMPT.md](DOT_PROMPT.md). Xem [bàn giao](HANDOFF.md), [phối hợp](DOT_START.md), [M0–M6](IMPLEMENTATION.md) và [benchmark Dot](../../agents/OPENAI_DOT_BENCHMARK.md).

**Nghiệm thu** — Linux PASS là đủ cho M6. Chủ dự án tự kiểm tra Windows.

**Trạng thái** — Thiết kế được chọn làm cơ sở triển khai. Chưa phải tính năng trong bản chơi. Mốc đối chiếu [main 8a8771a](https://github.com/rua-den/ash-requiem/tree/8a8771a07285e36753b42a83fd9d9f23909a4570). Nếu main tiến thêm, kiểm tra diff Campaign và cập nhật kế hoạch tích hợp trước khi sửa. Không ghi đè thay đổi mới của người khác.

![Bản đồ Veyr nhìn từ trên xuống](ASH_Veyr_R03.svg)

- [HTML tương tác](ASH_Veyr_R03.html) — tải raw rồi mở bằng trình duyệt. Chọn A, B hoặc cả hai, bật kho tùy chọn và bấm từng nhóm. SVG bên trên trích nguyên từ HTML.
- [encounters.json](encounters.json) — thứ tự tuyến, ID ổn định, loại và điểm trên sơ đồ của 45 đối thủ, 5 checkpoint và 4 rương. Đây là dữ liệu thiết kế. Chuyển thành resource của game, tránh đọc thư mục docs khi chạy.
- [check_r03.py](check_r03.py) — chạy `python docs/campaign/veyr-r03/check_r03.py` từ gốc repo. So khớp SVG, HTML và JSON, kiểm tra tám cách đi. Dùng Python 3.9+ không bật -O.
- Đọc [AGENTS](../../../AGENTS.md), [Campaign đang chạy](../../../game/campaign/README.md), [cốt truyện](../../story/README.md) và [P01–02, B01A–C, R05](../../../image/SHOTS.md). R03 thay số lính, checkpoint và đường đi của Veyr trong các bản R01/R02. Giữ các mốc truyện và thứ tự tám ấn.

## Phạm vi và thứ tự ưu tiên

Giữ Campaign tách Lab, người chơi điều khiển Kane cầm Vesper. Giữ hai phim và skip độc lập, Veyr Echo ở hai bia, gợi ý Boss ngay cả khi bỏ qua bia. Thế giới bán mở có Hub, quay lại vùng đã mở. Blender làm bộ phận dùng lại, Godot ráp màn. Tiến trình gồm Soul, cây kỹ năng, Vesper, Relic và Ma Ấn. Đợt này làm đường đi và trạng thái phần thưởng của Veyr. Không tự dựng toàn bộ Hub, hệ nâng cấp hoặc AI Kagari.

| Cách đi | Lính | Boss | Tổng |
|---|---:|---:|---:|
| A hoặc B | 33 | 1 | 34 |
| A hoặc B và kho K | 36 | 1 | 37 |
| Cả hai nhánh | 41 | 1 | 42 |
| Cả hai nhánh và kho K | 44 | 1 | 45 |

Toàn bản có 31 G, 7 C, 5 S, 1 H và 1 V. H là lính búa ở sân, V là Boss độc lập. Đếm theo ID duy nhất trong một lượt. Không cộng người chơi, cảnh phim, retry, xác hoặc bản sao.

## Sổ trận

Các chữ cùng hàng mô tả quân số, không bắt buộc ra đòn cùng lúc. Chi tiết hành động và tọa độ từng đối thủ có trong JSON.

| ID | Địa hình | Đội hình theo nhịp | Mục tiêu |
|---|---|---|---|
| 01a–b | Bãi tro 0 m | G → G | Sau dấu chân Ma Nhãn mới báo động. Cho thử đỡ ở xe đổ. |
| 02a–b | Cổng +3 m | GG → GG | Học đổi mục tiêu. Mở CPR và tự chọn đường. |
| A1–4 | Kênh −2 m | C → GGC → GG → GC | Trụ cắt đường đạn, cửa xả, vượt dốc. T01 và nhìn thấy T04. |
| B1–4 | Đập +8 m | S → SGG → GG → GS | Dụ khiên húc, thoát kẹp hai bên, hạ cầu. T02 ở chân trụ. |
| 04a–c | Sân +5 m | GGG → GGG → H | Vượt sân, chiếm tời, học khe né và khóa ngực. Mở CP1. |
| 05a–b | Xưởng +8 m | C → GG | Học lại Caster, cho xem búa chạy trước, tắt máy mở CPX. |
| 05c–d | Xưởng nguội | GGC → SGG | Qua lò, khiên húc trước rồi thêm hai lính. Mở tời kho. |
| K | Nhánh đông | GGC | Tùy chọn. Chỉ nhóm này giữ T03. |
| 05e | Cửa đỏ | GCS | Có chỗ ngắt tầm bắn. Đánh xong bật CP2. |
| 06 | Sân cờ +12 m | V | Một Varkhan. Hạ cờ, trao ấn I và mở lối. |

Cao độ và kích thước chỉ là giả thuyết dựng thử. Giữ kết nối, thứ tự dạy cơ chế, vị trí tương đối và các lối thoát. Đo bằng camera, chuyển động và tầm đánh thật trước khi khóa kích thước.
