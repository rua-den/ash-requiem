# R05 · Chất liệu sàn ba khu

So sánh bản R04 `3725f5f1` với R05 ở [15 vị trí cố định](../r03/probes/shots.json). [Tranh goal R02](../r02/concept/) gồm bốn góc đầu ghép 2 × 2 và góc thứ năm tách riêng cho mỗi khu.

Các shader lấy vân từ [chín mẫu vật liệu](../../../../game/campaign/surfaces/PROVENANCE.md). Mẫu được đặt theo tọa độ thế giới, chồng và đảo hướng từng mảng để giảm lặp. Màu nền, mức nổi và độ bóng phụ thuộc vào từng khu. Mipmaps và viền an toàn hạn chế vân của ô bên cạnh lọt vào khi thu nhỏ. Chi tiết nổi do ánh sáng và pháp tuyến tạo ra. Hình học va chạm giữ nguyên.

## Cách đối chiếu

Dùng [lệnh chụp R04](../r04/README.md#chụp-lại-trên-linux) ở từng phiên bản trong hai thư mục đầu ra riêng. Kiểm tra `camera_xyz`, `camera_euler_degrees`, `camera_size`, `placement_xyz` và `hero_xyz` trong hai file `profile.json`. Đặt `before` và `after` trỏ tới hai thư mục vừa chụp rồi dùng Bash và ImageMagick từ gốc repo để tạo lại ba bảng so sánh.

```bash
set -eu
out="$(mktemp -d "$PWD/.agent-work/previews/r05-XXXXXX")"
goal=docs/campaign/endgame-r01/r02/concept
for zone in Veyr Garden Morthis; do
  convert "$goal/$zone-R02-01-04.png" -crop 2x2@ +repage "$out/$zone-%d.png"
  shots=()
  for n in 1 2 3 4 5; do
    key="${zone:0:1}$n"
    ref="$out/$zone-$((n-1)).png"
    if [ "$n" = 5 ]; then ref="$goal/$zone-R02-05.png"; fi
    shots+=("$ref" "$before/$key.png" "$after/$key.png")
  done
  montage "${shots[@]}" -tile 3x5 -background '#141316' -geometry 928x522+4+4 -quality 95 "$out/$zone.jpg"
done
```

Đọc từ trái sang phải theo thứ tự goal, R04, R05. Các cảnh dàn dựng cho phép so sánh mặt sàn ở camera chơi thật. Phép đo FPS cần một lượt chạy riêng không khóa bước thời gian.

## Bản tích hợp `743a9871`

Cả 15 điểm đặt, tọa độ nhân vật, vị trí và góc quay camera trùng R04. Góc Euler −52° / 45° / 0°, zoom 16,5. Godot 4.8 Compatibility trên Linux, High, seed 27, 1280 × 720. Đã xem lại V2, G2, M4 ở 1920 × 1080 xen kẽ V5, G4, M1 ở 1280 × 720. Bản HTML trong `.agent-work/previews/r05/` của máy chụp nhúng đủ 45 ảnh. Gói ZIP chứa 30 khung hình gốc trước và sau, 6 tệp goal, 6 bảng ảnh, thông số camera và bản HTML.

| Khu | Thay đổi dễ thấy | Điểm còn khác goal |
| --- | --- | --- |
| Veyr | Vụn đá trên đường tro, đá bazan ướt ở kênh, nền lò rèn lẫn màu gỉ | Vân đất xoáy ở V4, mép cầu V3 còn thẳng và sáng |
| Garden | Rễ có thớ gỗ, mặt đá vôi nứt mảnh và bờ khoáng phân tầng | Vệt nước chéo ở G4, bóng tán cây yếu hơn tranh |
| Morthis | Tro gió, đá ẩm quanh giếng và đá phiến ở sân chuông | Vết tách đá ở M2 còn đậm, dải tro M1 sáng hơn tranh |

Theo [phép đo màu gần nhân vật của R04](../r04/README.md), sai lệch RGB trung bình trên thang 0–255 của Garden giảm từ 4,6 xuống 0,5. Veyr tăng từ 7,6 lên 8,4 và Morthis tăng từ 3,7 lên 3,9. Ở V3 vùng đo chứa cầu và tời. Màu trung vị không mô tả kích thước vân, độ nhám, hình dáng mép đá hay mức độ khớp toàn cảnh.

## Kiểm tra Linux

- Veyr A/B và đường tắt đi bằng motor thật, fixture xử lý giao tranh. Không có khung hình nào nhân vật ra ngoài camera.
- Bot Garden seed 1 thắng nhánh U và D trong 262,9 và 258,1 giây mô phỏng. Bot Morthis qua giếng, thắng và nhận Seal III trong 176,4 giây. Cả ba lượt không chết, không rơi. 10 điểm ghi tọa độ Morthis và thời gian các pha boss trùng R04.
- Menu, Settings, Credits và chọn nhân vật đạt 9/9 với chuột, bàn phím, tay cầm mô phỏng và thay đổi kích thước cửa sổ. Chưa thử tay cầm vật lý. Không chạy Windows hay đo lại FPS phần cứng.
- QA độc lập duyệt `743a9871`. Validator đạt. Godot dùng llvmpipe trên Xvfb, vẫn có cảnh báo VSync và sương thể tích như R04.
- Sau khi import trên main, cả 253/253 smoke đạt trong 926 giây với hai tiến trình. Hai bài từng lỗi do thiếu dữ liệu import ảnh trong worktree phụ đều đạt, gồm `veyr_campaign` (12,3 giây) và `morthis_real` (9,0 giây).
