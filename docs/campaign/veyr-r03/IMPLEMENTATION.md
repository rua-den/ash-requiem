# Phiếu triển khai và nghiệm thu Veyr R03

## M0 · Xác lập mốc

1. Đọc [README](README.md), hướng dẫn repo và quy trình ash-dev nếu có. Ghi SHA cha, trạng thái worktree, phiên bản Godot 4.8 và kết quả ban đầu. Kiểm tra thay đổi chưa commit của người khác. Không reset hoặc ghi đè.
2. Chạy từ gốc repo bằng Python 3 với GODOT_BIN trỏ đến Godot 4.8.

```sh
python docs/campaign/veyr-r03/check_r03.py
python scripts/validate_project.py
python scripts/run_smokes.py campaign causeway veyr varkhan
```

3. Đọc game/campaign/maps/{map_one,map_two}.tscn, hai resource *_encounter.tres, causeway_fork.gd, campaign_map_route.gd, map_two_boss.*, game/playtest/{playtest_arena,arena_waves}.gd, game/enemy/grunt_director.gd. Tìm VeyrChapter, hệ spawn, ghi save, reset pool, cách test được đăng ký. Tại SHA gốc, cổng tự qua sau 3 kills và nhóm Map II gọi Boss tự động. Đây là hành vi cần thay có chủ đích.
4. Codex dùng [CODEX_PROMPT.md](CODEX_PROMPT.md) và xử lý D1–D4 theo từng phần. Khi Dot tiếp quản, áp dụng [DOT_PROMPT.md](DOT_PROMPT.md). OC tích hợp liên tục. D1 làm địa hình, D2 điều phối nhóm, D3 combat, D4 lưu và phần thưởng. QA kiểm tra độc lập khi có slot và SHA chơi được. Chỉ một người sửa điều phối chung. Mỗi nhóm làm trên worktree riêng khi có nhiều agent. Giao nhau qua ID trong JSON, thống nhất đường dẫn và chủ file trước khi sửa. Gom vào một nhánh test, không tự đẩy main.

## M1 · Dựng địa hình thử và hai tuyến

- Giữ hai scene chính. V01–V04 thuộc Map I, V05–V06 thuộc Map II. Dựng hình khối từ V02 qua A/B tới V04 trước. Đặt mốc an toàn trên nền từng khu. Kiểm tra bán kính arena 11 m, spawn 9,5 m, giới hạn di chuyển, va chạm, camera, hồi rơi và tọa độ spawn Boss thực tế trong code. Không tăng hằng số toàn Lab. Đưa quái rơi về nền hợp lệ của nhóm hiện tại, giữ máu, không phát kill, Soul hay clear.
- UV trong JSON là điểm minh họa trên khung SVG 1500×2040 tính từ góc trái trên, u sang đông, v sang nam. Dùng Marker3D theo ID, chiều cao lấy từ sàn. Tự đặt lưới theo tỉ lệ Kane. Không đổi pixel thành mét bằng một hệ số toàn cảnh. Bắt đầu với lối đi khoảng 4 m, sân thường 14–18 m, sân Boss khoảng 24 m ngang. Đây là thông số thử. Điều chỉnh nếu dash, đòn trên không hoặc camera vướng.
- A có trụ chắn đạn thật, khe lách và bờ nước thấp. B nhìn xuống A, có hai mố cầu và bục xoay khiên. Không kéo aggro, auto-target hay đạn qua sàn, lan can đặc hoặc sang nhóm chưa mở. Lối tắt giữa V04 và V02 đóng từ phía cổng. Sau khi mở chốt tại sân, lưu vĩnh viễn cho lượt đó và đi hai chiều.
- Đầu ra M1 gồm video hoặc ảnh từ camera game ở ngã rẽ, hai nhánh, sân, ghi đường đi thuận và ngược. Kiểm tra tám hướng né, mép cầu, nhảy sát cột, tầm nhìn Kane và địch. Không đưa vật liệu hoàn chỉnh vào trước khi kiểm tra đường đi.

## M2 · Hệ thống nhóm và điều kiện qua cửa

- Tái sử dụng combat, pool, bộ điều phối, HP và tín hiệu chết hiện có. Tách điều kiện tiến độ Campaign khỏi tổng kills và trạng thái còn bao nhiêu quái toàn scene. Dùng ID cố định ví dụ Veyr.A2.01, ánh xạ đến thực thể sống khi spawn, không lưu instance ID của Godot. Kiểm tra đủ marker, loại hợp lệ, ID duy nhất. Loại chưa có phải báo lỗi, không thay bằng Grunt rồi tính pass.
- Trạng thái nhóm đề xuất locked → ready → active → cleared. Chỉ kích hoạt khi bước vào đúng vùng từ hướng được phép, sau khi nhóm trước hoàn tất. Đứng yên, đọc bia hay giết lính đầu không tự chọn đường. Một nhóm tham chiến tại một thời điểm. Chỉ clear sau khi tất cả ID dự kiến chết hợp lệ, kể cả lượt spawn trễ. Không clear do bỏ xa, rơi, unload hay pool despawn.
- Sau 02b, chọn nhánh bằng bước qua ngưỡng A1 hoặc B1. Nếu rút lui giữa nhánh, giữ các nhóm đã xong. Reset nhóm dang dở khi rời vùng sau cảnh báo, thu hồi đạn và token. Có thể chọn nhánh còn lại. Không nhập sân cho tới khi đủ A1–4 hoặc B1–4. Qua sân, dùng chung đúng một bộ 04a–c. Nếu trở lại nhánh chưa đi từ V04, mở chốt cầu từ trên và chơi theo thứ tự 4→1, bỏ qua nhóm đã clear, xoay hướng báo động. Chừa đường lùi. Bảo đảm đòn đầu Caster và Shield có tín hiệu dạy kể cả đi ngược.
- Sau 04c có thể mở chốt, quay lại, hoặc chủ động bước qua vòm sang Map II. Vào lại Map I không reset tiến độ. Dùng mốc an toàn hai bên cửa và chặn tái kích hoạt đến khi rời trigger. Nếu chưa có Hub, cung cấp đường về Map I ngoài giao tranh qua vòm này. Sau 05d, K không nằm trong điều kiện 05e. Vào kho mới kích K, ra khỏi kho thì tách giao tranh. CP2 sau 05e. Chỉ mở cửa đỏ bằng hành động của người chơi.
- Test nhánh thiếu một nhóm, clear nhánh đối diện, mở chốt từ hai phía, chạy qua lại cửa, retry giữa spawn, và tổng kills lớn khi mục tiêu bắt buộc chưa xong. Không trả Results sau 04c hoặc 05e.

### Quy tắc bổ sung sau review

- Điều kiện duy nhất để vào sân là hoàn tất 02b và đủ bốn nhóm của A hoặc đủ bốn nhóm của B. Nhóm đã clear phải tạo chuỗi hợp lệ từ 01a. Nếu bỏ dở A sau A1 rồi đi trọn B, vẫn mở sân. Không gate theo tổng 34/37/42/45. Khi đi ngược, bắt đầu từ nhóm chưa xong gần nhất sau 04c. Thử riêng trường hợp B3 chưa mở cầu, dùng chốt phía sân để tránh khóa đường.
- Ở main 9525fc5, causeway_fork.gd tính gợi ý NORTH PASSAGE từ _clear_kills trừ kills. Thay cùng lúc với logic cổng. Hiển thị mục tiêu nhánh còn thiếu, tời, Heavy hay lời mời đi qua theo trạng thái. Kiểm tra lại sau khi quay từ Map II, không hiện số âm hoặc yêu cầu dọn nhánh phụ.
- Lưu gắn với lần thử. Chết giữa A2 sau khi nhận Soul từ một G rồi quay lại có thể tái tạo nhóm A2, nhưng không cấp Soul cho cùng ID lần hai. Sự kiện từ lượt cũ sau despawn phải bị bỏ qua. Khi mở CP2 và trở về Map I, retry dùng mốc an toàn Map I, quay lại Map II vẫn giữ CP2. Vào K và rút khỏi kho không được mất quyền đánh 05e.

## M3 · Quái và độ khó

| Loại | Thực thi và tín hiệu | Test phản ứng |
|---|---|---|
| G | Dùng Grunt hiện có. Đổi lượt tiếp cận, nhường lối khi đồng đội chuẩn bị đòn. | Có lối thoát khỏi cặp hai lính. |
| C | Dùng Caster hiện có. Phát dạy đầu tiên tại A1 và 05a nhắm vào trụ an toàn, sau đó ngắm Kane. | Đạn trúng trụ thì dừng, rời nhóm thì dọn đạn. |
| S | Kiểm tra roster trước khi thêm. Khiên hướng trước, chuẩn bị húc có tín hiệu, khóa hướng khi lao, hạ khiên lúc hồi. | Đánh lưng hoặc chờ hạ khiên đều hiệu quả. Không xoay tức thì theo Kane. |
| H | Một lính búa 04c. Bổ hình quạt, ghim búa, lộ khóa ngực. | Né thường tới khe, có đủ thời gian phản công. Không được quyền trao ấn. |
| V | Giữ scene và định danh Varkhan, giữ đòn lao và biên quét chuông hiện có. Thêm nhịp B01B nếu thiếu. | Cú bổ đầu có khe trái theo camera, lần sau báo hướng. Không yêu cầu Issen hoàn hảo, đầy Thịnh Nộ hay rương ẩn. |

Tối đa ba địch trong nhóm. Bài dạy áp một nguy cơ, bài phối hợp tối đa hai, tính cả đạn còn bay, đòn húc và sàn nóng. Kiểm tra set_wave và token hiện có, tránh để số thứ tự nhóm tự quyết độ khó. 05b chạy mẫu trước khi sinh hai lính. Khi nền nóng, chỉ một lính được đánh, giữ ít nhất một đường né. Có tín hiệu hình dạng và âm thanh. Không tăng HP để đạt thời lượng.

## M4 · Lưu, rương và hồi sinh

Dùng cơ chế lưu an toàn của repo nếu có, tách namespace Campaign khỏi Lab. Phiên bản hóa schema. Lưu ít nhất run_id, revision, map, checkpoint, nhóm đã clear, chốt/cầu/máy, ID thưởng đã cấp, rương, ấn, trạng thái phim và kết chương. Ghi trạng thái liên quan cùng giao dịch. Nếu ghi lỗi, giữ bản tốt trước và cho phép thử lại. Thử thoát giữa lúc ghi. Không ghi mạng, frame combat hay node vào save.

- CP0 sau phim, CPR sau 02b, CP1 sau 04c, CPX sau 05b và tắt máy, CP2 sau 05e. Mốc đã mở không tự hạ khi quay lại. Nếu quay vùng cũ dùng điểm an toàn hợp lệ của vùng hiện tại, giữ tiến độ xa nhất. Retry hồi đầy HP, reset nhóm chưa xong, không tái tạo nhóm đã hoàn tất. Dọn trạng thái đòn, đạn, timer và token. Chỉ tính credit thưởng một lần theo run và actor ID.
- T01 mảnh rèn Vesper, T02 Chuông Nứt thêm âm xác nhận khi đỡ chuẩn, T03 Soul sau K, T04 ký ức khi đã có Kagari sau R05 và đã cài chốt guồng. Thiếu nền kinh tế thì tạm lưu quyền nhận bằng ID duy nhất và hiển thị rõ, chưa tự gán chỉ số giá trị hoặc sửa ví Lab. Báo riêng các phần chưa tiêu được. Không ghi rương đã mở nếu mất thưởng.
- T04 thấy từ A, khóa thật cho người chơi chưa có đồng hành. Nếu R05 chưa triển khai, thử trạng thái hợp lệ bằng fixture riêng trong test, không để phím mở khóa ở bản chơi. Replay tách lượt mới khỏi retry, không nhân thưởng giữ lâu dài. Dùng một bộ ID ấn duy nhất.

## M5 · Kết truyện và hình ảnh

Varkhan bị khuất phục phải khớp đúng Boss đang hoạt động. Bắt sự kiện trước khi xóa hình để hắn còn sống, quỳ hạ cờ, trao ấn đồng, tro ngừng cạnh hoa đỏ. Ghi thắng, ấn I và quyền mở hai lối trước khi phát cảnh. Skip chỉ bỏ trình chiếu. Nếu chưa có cảnh, dùng chuyển cảnh tạm có dấu hiệu hạ cờ và báo là placeholder. Nếu Trạm hoặc Vườn chưa tồn tại, dùng kết chương và Results hợp lệ, không nạp scene thiếu hoặc tuyên bố đã chơi được vùng tiếp theo.

Blender làm bộ vòm, cầu, trụ, song sắt, guồng, tời, khuôn chuông, cờ. Godot ráp scene, collision, camera, vật cản, điểm cứu rơi, tín hiệu nguy hiểm. Tái dùng asset hợp lệ trước. Giữ vòm gãy bên trái, tháp phía phải, đường giữa cho cáng thương theo L04/E02. Dùng một vạch cho A, hai vạch cho B. Xác minh xuất xứ và giấy phép. Không đưa file thiết kế docs vào export.

## M6 · Nghiệm thu trên Linux

| Phép thử | Kết quả bắt buộc |
|---|---|
| A, B, A→B, B→A, mỗi tuyến có và không K | 34/37/42/45 đúng tuyến gồm Boss. Không spawn chéo, không duplicate. |
| Chết từng CP, giữa nhóm, trước và sau mở rương, đóng game lúc qua cổng | Tiếp tục an toàn, giữ thưởng và chốt đúng một lần. |
| Bỏ bia, skip từng phim, hạ H, đưa V rơi khỏi sân, retry Boss, skip B01C | Chỉ khuất phục V thật mới nhận ấn. Retry từ CP2. |
| Bắt đầu ở Lab với fighter khác, vào Campaign, quay lại Lab | Giữ fighter, loadout, tiền và records. Campaign luôn Kane và Vesper. |
| Camera ở 720p và 1080p, nhảy và dash trên hai cầu | Có ảnh/video, không che nhân vật, không kẹt collider. Đo frame time, thời gian đi, đánh và retry riêng. |

Bổ sung regression tự động trong suite chuẩn. Cập nhật các assert cũ đòi ba kills tự qua cổng theo luật mới, vẫn giữ kiểm tra cách ly Lab, phim, Echo, Boss. Không bỏ test chỉ để xanh. Chạy lại validator, smoke theo nhóm sau mỗi mốc và toàn bộ trước bàn giao.

```sh
python scripts/validate_project.py
python scripts/run_smokes.py
```

Linux PASS trên SHA cuối là đủ để kết thúc M6. Báo riêng kết quả headless và kiểm tra đồ họa Linux. Chủ dự án tự kiểm tra Windows. Không yêu cầu export, template hay kết quả Windows cho đợt này, kể cả khi AGENTS.md có bước build mặc định. Sau từng mốc và mỗi 30 phút khi làm việc, báo giờ VN, SHA, phần hoàn thành, lệnh và kết quả thật, ảnh hoặc clip, lỗi và bước tiếp. Cuối đợt giao một nhánh tích hợp đã review với danh sách placeholder và giới hạn còn lại.
