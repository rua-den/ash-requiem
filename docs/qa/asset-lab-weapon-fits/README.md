# Nghiệm thu tay cầm: Kane và Kagari

Hai bảng dưới dùng ảnh chụp từ **Godot đang chạy**: cùng scene người chơi, skeleton, animation và hệ thống trang bị với game. Ánh sáng studio dùng để nhìn rõ ngón tay, không phải ánh sáng của đấu trường. Bấm từng link bên dưới để xem ảnh toàn khung 1280×720, không crop, không mất chi tiết do nén.

![Kane R4 JawPinned với năm vũ khí](kane-overview.jpg)

![Kagari R34 với năm vũ khí](kagari-overview.jpg)

| Vũ khí | Kane R4 | Kagari R34 |
|---|---|---|
| Vesper | [Toàn thân](frames/kane-katana.webp) · [tay](frames/kane-katana-grip.webp) | [Toàn thân](frames/kagari-katana.webp) · [tay](frames/kagari-katana-grip.webp) |
| MOON | [Toàn thân](frames/kane-gauntlets.webp) · [tay phải](frames/kane-gauntlets-grip.webp) · [tay trái](frames/kane-gauntlets-left-grip.webp) | [Toàn thân](frames/kagari-gauntlets.webp) · [tay phải](frames/kagari-gauntlets-grip.webp) · [tay trái](frames/kagari-gauntlets-left-grip.webp) |
| Ember & Rime V5/E | [Toàn thân](frames/kane-twin_blades.webp) · [tay phải](frames/kane-twin_blades-grip.webp) · [tay trái](frames/kane-twin_blades-left-grip.webp) | [Toàn thân](frames/kagari-twin_blades.webp) · [tay phải](frames/kagari-twin_blades-grip.webp) · [tay trái](frames/kagari-twin_blades-left-grip.webp) |
| Jupiter R4 | [Đứng](frames/kane-bow.webp) · [tay cầm](frames/kane-bow-grip.webp) · [kéo cung](frames/kane-bow-draw.webp) · [tay khi kéo](frames/kane-bow-draw-grip.webp) | [Đứng](frames/kagari-bow.webp) · [tay cầm](frames/kagari-bow-grip.webp) · [kéo cung](frames/kagari-bow-draw.webp) · [tay khi kéo](frames/kagari-bow-draw-grip.webp) |
| Mars R5 | [Toàn thân](frames/kane-chain_whip.webp) · [tay](frames/kane-chain_whip-grip.webp) | [Toàn thân](frames/kagari-chain_whip.webp) · [tay](frames/kagari-chain_whip-grip.webp) |

## Trong game thật

Luồng kiểm tra bấm qua các màn hình thật: **Menu → Combat Lab → chọn nhân vật → chọn trang bị → Enter Battle**. Hai ảnh trong đấu trường giữ nguyên góc camera và HUD của game.

| | Chọn trang bị | Vào đấu trường |
|---|---|---|
| Kane / Ember & Rime | [Loadout](arena/kane-picker.webp) | [Combat Lab](arena/kane-combat-lab.webp) |
| Kagari / Jupiter | [Loadout](arena/kagari-picker.webp) | [Combat Lab](arena/kagari-combat-lab.webp) |

[Kết quả kiểm thử và giới hạn](QA.md).

## Phạm vi

- Vesper và cả hai thanh Ember & Rime hướng **lên** ở tư thế sẵn sàng; hai cạnh sáng của song kiếm quay ra ngoài. Khi nhân vật tấn công, kiếm vẫn đi theo chuyển động của đòn, không bị khóa theo trục thế giới. Trong mẫu idle được kiểm tra, thành phần Y của hướng chuôi → mũi Vesper đổi từ −0,399 thành khoảng +0,81 trên cả hai skin.
- Jupiter: tay trái nắm thân cung, tay phải kéo dây. Hình nghiêng phân biệt **tay cầm**, **dây** và **tay kéo**. Mars giữ cán theo tay còn các mắt roi chuyển động riêng. Xem ảnh cận thay vì chỉ nhìn ảnh tổng.
- Jupiter và Mars thuộc thiết kế của Kagari; ảnh Kane là thử độ tương thích, không phải thay đổi điều kiện mở khóa. Lần tích hợp mỹ thuật này không thay đổi luật mở khóa, damage, hitbox, thời gian đòn hay save.
- [Nguồn mesh đã duyệt trong Asset Lab](https://github.com/rua-den/ash-asset-lab/tree/b0c1383cfba357326387a35b7c2e729ccc8824b5/input/weapons/goal-95-review). Các mesh được trang bị trong game, không phải ảnh phẳng đặt lên tay.
- Godot 4.8.0 stable (6b1d9928d), Linux/X11, GL Compatibility, Mesa llvmpipe. Đây là bằng chứng hình dáng và tư thế tại các khung hình đã chụp, **không** phải benchmark GPU hay chứng nhận cho mọi animation. Máy Windows/Android thật: **NOT_RUN**.

## Chụp lại

Sau khi import project, chạy lệnh bên dưới trong session có màn hình thật hoặc X11 có GLX; không dùng `--headless`. Mỗi ảnh được lấy trực tiếp từ framebuffer sau `frame_post_draw`. [Script chụp](../../../tests/tools/capture/lab_fit_capture.gd) chụp cả hai skin; có thể thêm ID vũ khí sau thư mục đích để chỉ chụp một món.

```sh
godot --path . --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --resolution 1280x720 --script res://tests/tools/capture/lab_fit_capture.gd -- /absolute/output
```

Hai bảng tổng được dàn trang từ ảnh chụp; 28 ảnh WebP trong `frames/` được nén lossless và đối chiếu từng pixel RGB với PNG gốc.
