# R04 · Đối chiếu sàn Veyr, Garden và Morthis

Mốc trước khi sửa là `a5ba0030`. Dùng [15 ảnh goal R02](../r02/concept/) với cùng vị trí [R03](../r03/probes/shots.json). Giữ nguyên camera và phần chơi. Đo bằng Godot 4.8 Compatibility, High, 1280 × 720, 4× MSAA, seed 27.

## Chụp lại trên Linux

Từ thư mục gốc, sau khi import project, dùng Godot có màn hình hiển thị. Đặt `GODOT_BIN` trỏ tới Godot 4.8. Dùng đường dẫn mới cho mỗi lượt để tách dữ liệu người chơi.

```bash
set -e
mkdir -p .agent-work/previews
touch .agent-work/.gdignore
cp docs/campaign/endgame-r01/r03/probes/{fast,stats}.gd .agent-work/
out="$(mktemp -d "$PWD/.agent-work/previews/r04-XXXXXX")"
mkdir "$out/user"
touch "$out/user/.ash-gallery-test"
export ASH_GALLERY_PROFILE="$out/user" XDG_DATA_HOME="$out/user" HOME="$out/user"
export ASH_R03_SHOTS="$PWD/docs/campaign/endgame-r01/r03/probes/shots.json"
export VIEWS=V1,V2,V3,V4,V5,G1,G2,G3,G4,G5,M1,M2,M3,M4,M5
"$GODOT_BIN" --disable-render-loop --audio-driver Dummy --rendering-method gl_compatibility \
  --disable-vsync --fixed-fps 60 --script res://.agent-work/fast.gd -- "$out"
```

Đây là cảnh dàn dựng trong game. Đối chiếu hai file `profile.json` để xác nhận camera, vị trí nhân vật và độ phân giải. Không suy ra FPS từ lượt chụp dùng `--fixed-fps`. Chạy bot riêng để kiểm tra tuyến chơi.

## Đối chiếu bản tích hợp `bf9e0962`

- Veyr có vệt bánh xe trên tro, đá ướt ở kênh, bọt xoáy dưới cống, vụn xỉ và nền lò đúc. Ranh giới giao tranh dùng dải sắt sát sàn. Giữ nguyên thời điểm chặn và collider.
- Garden tách mặt đá vôi, vân rễ, phiến đá dưới kênh, bóng cành ở hồ và đường lắng khoáng trên thềm. Một phần phản chiếu là họa tiết dựng trong shader.
- Morthis dùng tro tạt theo gió, đá ẩm quanh giếng, vết nứt tầng nghiêng và dấu đồng mòn trên sân chuông. Mặt sàn và vật trang trí không ghi vào trạng thái chiến đấu.

Đã đối chiếu đủ 15 cặp từ `profile.json`. Góc xoay, vị trí camera, zoom 16,5, điểm đặt và tọa độ nhân vật trùng mốc `a5ba0030`. Kiểm tra lại khi đổi kích thước cửa sổ trên V2/G2/M4 ở 1080p và V5/G4/M1 ở 720p.

| Khu | Độ lệch màu trước | Độ lệch màu sau |
| --- | ---: | ---: |
| Veyr | 20,7 | 7,6 |
| Garden | 14,5 | 4,6 |
| Morthis | 19,0 | 3,7 |

Các số trên mô tả **màu sàn gần nhân vật** theo thang 0–255. Thu hình về 800 × 450 bằng Lanczos, lấy trung vị từng kênh RGB trong elip tâm (400,225), bán kính (134,68), bỏ dải giữa có |x−400| ≤ 38. Tính trung bình trị tuyệt đối của chênh lệch với goal qua ba kênh và năm góc mỗi khu. Mẫu có thể lẫn bóng và vật thể. Không dùng số này để kết luận tỷ lệ khớp toàn hình. Ở V3 mẫu còn bị cây cầu và tời chi phối. Các mép đường, công trình, tỷ lệ phối cảnh và vị trí vật thể vẫn khác tranh concept.

## Kiểm tra trên Linux

- Veyr A/B và đường tắt đi bằng motor thật, dùng fixture xử lý trận đánh, không có khung hình ra ngoài camera.
- Bot Garden seed 1 thắng cả hai nhánh U/D trong 262,9 và 258,1 giây mô phỏng. Bot Morthis seed 1 qua giếng, thắng, nhận Seal III trong 176,4 giây. Cả ba không chết hay rơi khỏi sàn. Mười lần ghi tọa độ trên hành trình Morthis khớp mốc trước khi sửa.
- Menu, Settings, Credits và chọn nhân vật đạt 9/9 kiểm tra đổi kích thước, focus, chuột, bàn phím và tay cầm mô phỏng. Chưa thử tay cầm vật lý. Không chạy Windows. Cảnh báo VSync của Xvfb và sương thể tích trên Compatibility vẫn xuất hiện như bản trước.
- QA độc lập duyệt `bf9e0962`. Validator đạt, `python scripts/run_smokes.py --jobs 2` đạt 253/253 trong 780 giây, exit 0 trên Linux. Chưa đo lại FPS phần cứng.
