# VIII · Azrakar • Một người khác ở dưới bàn tay

**Mốc thiết kế để triển khai.** Từ khe nứt dưới hộp thư của Nocthar, Kane xuống vực cùng Kagari. Việc thấy những lá thư hòa hoãn bị bỏ lại ở VII không cho Kane biết Tur vô tội hay có tội. Anh phải nhìn thấy ký ức, hỏi và nghe chính Tur trả lời. Sau đó hãy để **người chơi** quyết định bước khỏi lối thoát an toàn cho mình; đừng làm thay bằng cutscene “Kane dũng cảm”.

Nguồn: *World Bible R01*, *Map Encounter Plan R02* §VIII; [B08A–C](../../../image/SHOTS.md), [script thoại](../../../game/campaign/azrakar/story/azrakar_story.gd), [đường đến ngai](STORY_AND_ENCOUNTERS.md). Đã chốt Tur từng cứu Kane và muốn dừng chiến tranh. Câu “Mine” là **lời mới đề xuất** nhận trách nhiệm cho **mệnh lệnh thấy trên phiến đá**; nó không gán cho Tur lệnh phản bội toàn bộ trận Veyr, không thay nguồn gốc thanh kiếm và không buộc Kane tha thứ.

| Chặng | Qua bằng hành động nào? | Khi thất bại |
|---|---|---|
| **Cột hóa thạch** | Nhìn bụi bay ngược và bóng tiếp đất; theo cột xuống. Tạo sáu tay theo **ba cặp**, một cặp sắp chạm/đang chạm thì cặp khác chỉ đổi thế. Cho thử tránh một cặp trước khi có hai áp lực. | Mỗi đòn phải có đường đi/né/đỡ đọc được từ camera chơi, không nhét người chơi vào giao điểm vô phương. Có thang về điểm nghỉ, không tăng đòn đánh Kane để “cân” sáu tay. |
| **Phiến ký ức** | Hai bàn tay mở ra mới nhìn thấy phiến. Tương tác hoặc bước vào khoảng giữa để nhìn **hàng khiên giống của Kane** dưới chân Tur lúc còn nguyên sừng. Đợi anh hỏi trực tiếp ngay tại vật chứng. | Không dùng cutscene chiếu lại toàn bộ Veyr, không biến Tur thành vai chơi. Skip hoặc tắt phụ đề vẫn thấy sừng nguyên/khiên trong ký ức phân biệt rõ Tur hiện tại. Phiến kỹ thuật số không phải vé/tiền mở ngai. |
| **Cổng tám ổ** | Đánh tới ngưỡng khuất phục, **Azrakar** thả binh khí. Một bàn tay thản ra rơi hướng tới **người lính quỷ khác** đã bỏ vũ khí. Lối né ra ngoài còn nguyên. Để cứu người, bước vào hành lang giữa tay và lính, giữ vị trí khi bàn tay được chống; Kagari che phía sau. | **Rút ra giữ mình:** lính vẫn trong vùng không an toàn, không ấn, không hình ảnh hành quyết. Trả lại ngay khoảnh khắc **sau đầu hàng**, không phải đánh lại toàn bộ boss. Đánh người lính/đánh lại sinh vật đã buông vũ khí không trao mạng hay mở ấn. Không buộc timing Perfect Guard; dùng thế đứng/đỡ thường hoặc tương tác tại vị trí nếu route cần, không phải chọn nút đạo đức từ xa. |

## Dựng cảnh từ các mốc sàn có thật

[Abyss plan](../../../game/campaign/azrakar/logic/abyss_plan.gd) chỉ chia sẻ dữ liệu vị trí cho route, hình và kiểm nghiệm. Đường giữa đi qua chân cột `z=−6`, phiến `−19`, cột lưu trước cổng `−31`, sàn đầu hàng `−42`; thang trở về nằm lệch phải ở `(5,−23)`. Cổng tám ổ ở cuối tầm nhìn `z=−52`. Đặt đá hóa thạch và tay nghỉ **ngoài** đường chính; mặt phiến phải nhìn thấy qua khoảng giữa đôi tay, không đặt marker tương tác sau lưng một trụ đặc.

Tại sàn cuối, `YIELDING_BOSS` ở `(0,−47)` và hạ binh khí **tại chỗ**. Một người lính riêng nằm gần camera hơn. Các giá trị X dưới đây nhân với cùng `side` (−1 hoặc +1), Z giữ nguyên:

| Mốc và ý nghĩa | X, Z (m) |
|---|---|
| `impact_point`: gót bàn tay đá chạm đất trước | 2.35, −43.3 |
| `cover_point`: chỗ Kane đứng đỡ giữa lòng bàn tay | 3.475, −41.8 |
| `soldier_point`: người lính không cầm vũ khí dưới ngón tay | 4.6, −40.3 |
| `escape_point`: lối Kane có thể tự thoát | **−**3.7, −40.8 |

Lòng tay hướng **từ gót đến lính**: dài 3,75 m qua khoảng che, nên bóng phải phủ tới ngón, không dùng một vòng tròn nhỏ ở gót. Kane đứng giữa, cách lính 1,875 m: không cần va/đánh NPC. Từ mốc giữa đến chỗ che khoảng 3,48 m. Đó **chưa phải thời gian người chơi thực sự có để ra tay**: test bằng đi thường từ nơi combat thực sự trả quyền, hai phía, có thời gian nhận ra người cần giúp. Nếu chậm thì kéo dài cảnh báo, không tự kéo Kane vào chỗ. Phải thấy cùng khung *người lính*, bàn tay và lối trống trong lượt chơi, không chỉ ở ảnh B08C. Không dùng các mốc này làm điều kiện nhận ấn từ xa.

## Hai trạng thái hay bị nhập làm một

**`surrendered` không phải `protected`.** Chỉ tự giảm HP tới mốc, một soul, hoạt ảnh thả vũ khí hoặc bấm Skip không thể chuyển sang cứu người. Khi bước tới đúng đường che, ghi một tín hiệu quan tâm nhất: vị trí thân Kane chặn khoảng từ vùng tiếp đất tới người lính ở nhịp va chạm. Đảm bảo có điểm xuyên hành lang bằng đi bộ, không gắn vào một tọa độ global; nếu đáp án trái/phải đổi, di chuyển người lính, bóng tay và khoảng đứng che **cùng nhau**. Người lính không có hurtbox, không làm khóa mục tiêu đang dùng; bóng phải còn khi Low, không chỉ tiếng nền. Cho thấy lối thoát bên ngoài đủ rộng để hành động che thực sự khác một lần né.

Chỉ sau khi **đã khuất phục + đã che được lính** mới hạ tay, mở ấn VIII trong bàn tay còn lại. Cửa mở sau lưng, không xin thêm một mạng. Vị trí, lối thoát và hai nhân vật phải thấy chung một khung. Kane và Kagari không rao giảng: khi người lính hỏi vì sao anh không chạy, anh bảo người kia không có đường chạy như mình. Đến cổng, tâm cổng trống; đây không phải chỗ đi tìm ấn số chín.

## Cửa ngai đọc tám danh tính

Dùng adapter đọc entitlement theo **hằng của chính chủ sở hữu từng chương**, không suy từ cấp/thứ tự scene. Trên nền đầu: `Veyr.Seal.I`, `Garden.Seal.II`, `Morthis.Seal.III`; mốc IV đề xuất `Bragor.Seal.IV`. V–VIII mỗi chương dùng hằng thực sự của mình, gồm Nerissa, Gharoth, Nocthar, Azrakar. `required ⊆ true earned seals`, **không** `total_items == 8`: nhiều loại vật/điểm lưu/ending hợp lệ vẫn có thể cùng tồn tại.

- 7 đúng + 1 vật lạ hoặc 8 bản sao → **đóng**. Bỏ lần lượt từng danh tính trong tám loại → đóng cả 8 trường hợp. Tám cờ từ dữ liệu hỏng/không đọc được không chứng minh đã kiếm.
- Tám đúng + rương hoặc cờ ending hợp lệ → **mở**. Đọc UI menu và vết tại cổng không được ghi lại save I–VIII, không tự tạo các ID thiếu.
- Nếu save dừng ở lúc đã khuất phục, chưa đỡ lính → Continue tại lần che; chưa có VIII. Nếu đã cứu và ghi được VIII nhưng chưa xác nhận ending → tiếp tục kết cục mà không cấp lại. Ghi lỗi giữ trạng thái trước hoặc cho thử lại, không báo đã nhận. Mở được ngai không tự thắng trận sau.

## Thoại, nguồn hình và bộ thử

`pillars` → `paired_hands` khi dạy bóng; `slab` → `tur_truth` chỉ sau khi nắm được bằng chứng của phiến; `yield` khi binh khí rời tay; `missed` một lần khi Kane chỉ chạy thoát; `cover` lúc Kane thực sự che đúng; `eighth` sau cứu; `sockets` tại cửa tám ổ. Chỉ lấy lời qua `lines(beat)`; không buộc hàm phát thoại ghi `protected`.

**Gate:** (1) hai seed đổi bên lính; lần một bỏ chạy, lần hai cứu ngay cùng trạng thái HP boss; (2) thử đánh người đầu hàng, để tự trôi timer, skip, quit trong lúc tay rơi, cold restart đã khuất phục; (3) đủ/thiếu tám danh tính như ma trận trên; (4) ít nhất ba seed F5/menu đến cuối không teleport, so save/menu khác và camera thực 720/1080. Ghi số lần khuất phục, lần che thật, lần lui, checkpoint trước/sau và số lần trao VIII. Số lần khuất phục không thể được báo thành số lần cứu. Không có native input proof ở commit chỉ chứa lời thoại này.

**Ảnh nguồn hiện có:** [B08A r01](../../../image/frames/b08/AR1_B08A_r01.webp), [B08B r02](../../../image/frames/b08/AR1_B08B_r02.webp) (duy nhất trong quá khứ mới đổi sừng), [B08C r02](../../../image/frames/b08/AR1_B08C_r02.webp) (phân biệt tay buông vũ khí, người lính và Kane che). Cần đọc rõ chiều cao bàn tay/bóng ở cỡ camera thực; đừng dùng ảnh B08C làm thay động tác cứu.
