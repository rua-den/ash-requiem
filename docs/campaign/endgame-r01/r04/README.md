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
