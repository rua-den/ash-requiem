# Veyr R03 · Đối chiếu main và cách chia việc

Mốc đọc mã [8a8771a](https://github.com/rua-den/ash-requiem/tree/8a8771a07285e36753b42a83fd9d9f23909a4570) sau PR #92, gói thiết kế [178487e](https://github.com/rua-den/ash-requiem/tree/178487e460e7ea790c2c9d6311384c084eb283c2). Từ tổ tiên chung 9525fc5, main thêm 26 commit, nhánh kế hoạch thêm 8 commit. Không trùng đường dẫn giữa 133 file thay đổi phía main và 12 file phía kế hoạch. Lần merge này chỉ đưa tài liệu, sơ đồ, dữ liệu tham chiếu và trình kiểm tra vào docs. Không thay đổi hành vi game.

## Quyết định cho lần triển khai kế tiếp

| Phần | Giữ | Thay trong nhánh tích hợp và cách chứng minh |
|---|---|---|
| [Campaign](../../../game/campaign/README.md) | Menu riêng, hai phim có skip, Kane R4 và Vesper, Veyr Echo, không ghi hồ sơ Lab | Đi từ Lab có fighter và loadout khác vào Campaign, thoát, xác minh lựa chọn và thành tích cũ còn nguyên. |
| [Map I](../../../game/campaign/maps/map_one.tscn) và [Map II](../../../game/campaign/maps/map_two.tscn) | Hai scene chính, combat chung. Sáu khu là scene con hoặc vùng kích hoạt | [Arena](../../../game/playtest/playtest_arena.gd) hiện dùng bán kính 11 và spawn 9,5. Tạo cấu hình theo khu, marker địa phương, camera, collision, cứu rơi theo nền hợp lệ. Không mở rộng toàn Lab hoặc mặc định tạo thêm stage. |
| [Ngã rẽ](../../../game/campaign/maps/causeway_fork.gd) và [route](../../../game/campaign/maps/campaign_map_route.gd) | Hai bia cùng tín hiệu hình dạng, gợi ý Boss và cổng bắc | Bỏ tự chọn B khi hạ sentry, gợi ý đếm kills và tự chuyển sau 3 lính. Đủ một nhánh sau 02b mới vào sân. Qua 04c, mở chốt và tự bước qua vòm. Thử bỏ A sau A1 rồi đi B, quay ngược và kiểm tra gợi ý. |
| [Spawn](../../../game/playtest/arena_waves.gd) và [director](../../../game/enemy/grunt_director.gd) | Dùng lại pool và token tấn công | scene_for có fallback Grunt. Kiểm tra bắt buộc loại S/H/V ở Campaign trước khi spawn. Thiếu scene phải hiện lỗi. Giới hạn lượt theo wave hiện tại chưa chứng minh trần hai nguy cơ khi cộng đạn và sàn. Thử đạn còn bay khi bật búa. |
| [Varkhan](../../../game/campaign/maps/map_two_boss.tscn) | Scene riêng kế thừa Elite, định danh Boss, lao và quét chuông. Giữ chống thắng do rơi | Thay điều kiện Boss chết cộng ít nhất 4 kills bằng hoàn thành đúng 06. 05e mở CP2, cửa đỏ chủ động. Kiểm tra hạ cờ, skip và nạp lại chỉ trao ấn một lần. Heavy không trao ấn. |
| [Test hành trình](../../../tests/playtest/veyr_campaign_smoke.gd) và [fork](../../../tests/playtest/causeway_fork_smoke.gd) | Giữ test cũ xanh trên baseline và giữ kiểm tra phim, hướng dẫn khi bỏ bia, hồ sơ và cứu rơi | Chỉ thay kỳ vọng 7 kills, trực tiếp vào B, retry toàn map và câu chữ UI trong cùng thay đổi triển khai luật mới. Thêm tám tuyến 34/37/42/45 đối thủ, checkpoint, kho K, nhánh dở và lỗi ghi. Đếm ID để kiểm thử, không dùng số đó làm khóa cửa. |
| [Chuyển động và rig](../../qa/asset-lab-motion/README.md) | Dùng asset, grip và motion hiện tại của Kane, Kagari và vũ khí. Giữ Ember & Rime mới ở Lab | Không chép đè rig từ snapshot cũ. Kiểm tra Vesper ở mép dốc, đòn trên không, đổi hướng và hit timing. Nếu chạm code dùng chung, chạy lại cả smoke Lab về twin blades và Kagari. |

**Hoãn** — Hub hoàn chỉnh, kinh tế và cây nâng cấp đầy đủ, AI đồng hành Kagari, Region II, Windows. Vẫn ghi quyền thưởng và ấn I, lưu đường mở, giữ T04 khóa cho đến R05. Chỉ test mở T04 bằng fixture nếu chưa có đồng hành thật. Báo rõ placeholder và phạm vi đã chơi thật.

## Đề xuất tổ chức để chủ dự án duyệt tại §0A

Đây là trình tự công việc. Không tự thêm agent, đổi model hoặc tăng số slot. Mặc định vẫn theo [Codex](CODEX_PROMPT.md) hoặc [Dot](DOT_PROMPT.md). Trước khi chạy, OC báo người thực, phần còn thiếu, mục tiêu gần nhất và chờ duyệt.

1. **Thiết kế màn và hình ảnh đi trước một khu.** OC phụ trách quyết định thiết kế. D1 hoặc Designer Codex dựng V02–V04 bằng khối đơn giản. Bàn giao mặt bằng, cao độ thử, kích thước theo Kane, đường đi hai chiều, ID marker, lối thoát, điểm chắn đạn, ảnh camera và danh sách asset có sẵn/cần làm. Không coi tọa độ SVG là mét.
2. **Gameplay bắt đầu khi có ID và mặt bằng thử.** D2 nối nhóm và cổng, D3 kiểm tra khiên, đường đạn và búa, D4 làm checkpoint, rương và chống nhận trùng. Các module không phụ thuộc hình học có thể bắt đầu sau khi chốt hợp đồng ID. OC giữ scene cha và tích hợp thay đổi nhỏ. Chưa cần texture cuối để thử trận.
3. **Asset hoàn thiện sau khi đường đi đạt.** D1 thay khối thử bằng module Blender theo cùng gốc, đơn vị, footprint và điểm nối. Ghi nguồn, collision, vật liệu, ảnh trước/sau. Tách mesh hiển thị khỏi trigger và marker. Chạy lại đường đi khi thay asset, nhất là tầm nhìn, bề rộng lách và che đạn. Chỉ làm thêm asset đã xác định thiếu.
4. **QA theo từng phần và cuối đợt.** Dev tự smoke từng thay đổi. QA độc lập nhận SHA có thể chạy, thử đường thuận/ngược, checkpoint và các lỗi hồi quy. OC ghép, sửa với đúng người, xác nhận lại SHA cuối trên Linux. M6 theo [IMPLEMENTATION](IMPLEMENTATION.md).

**Codex đã chốt** — OC Astra 6.3 Medium điều phối và tích hợp. Designer Sol 6.2 Medium làm địa hình và asset song song với Dev Sol 6.2 High làm gameplay. QA độc lập Sol 6.2 Medium luân phiên vào slot trống sau khi một người bàn giao. Tối đa hai agent con hoạt động cùng lúc. Chỉ triển khai sau khi duyệt bản trình tại §0A.

**Dot sau bàn giao** — OC Astra 6.2 ultra, bốn dev Astra 6.2 high gồm D1 Atlas phụ trách không gian và asset, D2 Relay, D3 Forge, D4 Vault. QA Scout Astra 6.2 ultra dùng slot trống đầu tiên khi có SHA kiểm thử. Nếu muốn thêm artist riêng, trình lại §0A và phân bổ lại slot trước.

### Short goal đề xuất

V02 → A hoặc B → V04 → mở chốt → về V02. Đủ điều kiện khi Kane đi cả hai chiều, camera không mất nhân vật, trụ A chắn đạn, địch không tràn giữa tầng, chốt chỉ mở từ sân, nhóm đã xong không spawn lại. Bàn giao SHA, ảnh hai tuyến và log smoke. Nếu mới có khối thử và marker, chỉ báo đạt phần địa hình, chưa báo đạt gameplay.

### M0 khi bắt đầu từ main

Đọc prompt tại HEAD main, ghi SHA. Giữ nguyên nhánh tích hợp nếu đã có. Chỉ đưa thay đổi mới từ main vào sau audit, kiểm tra diff và xác nhận quyền ghi. Với lượt mới dùng main hiện hành làm gốc. Không merge lại nhánh kế hoạch cũ. Tài liệu nằm trong docs, không nạp HTML hoặc JSON trực tiếp ở runtime.

```sh
python docs/campaign/veyr-r03/check_r03.py
python scripts/validate_project.py
python scripts/run_smokes.py campaign causeway veyr varkhan kane_blade_native sword_grip kagari
```

Trình kiểm tra tĩnh không thay thế test Godot. Ở M6 chạy đầy đủ suite và kiểm tra hình ảnh trên Linux. Chỉ chủ dự án kiểm tra Windows.
