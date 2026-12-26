# VI · Gharoth • Chiếc xe chở bữa ăn ngày mai

**Hợp đồng để dựng từng chặng; không chứng nhận đã có Gharoth trong game.** Bắt đầu sau V và ending đã xác nhận. Nước ở bờ của Nerissa chảy ngược về những rễ đen. Đi theo nước, Kane gặp người đẩy xe thay vì một đội địch. Anh đề nghị bỏ xe để cứu họ. Người đánh xe hỏi: “And what do we eat tomorrow?” Vì thế người chơi cần nhìn cả đường vận lương **và** đường nuôi quái trước khi vung kiếm.

Nguồn: *ASH World Bible R01* §VI, *Map Encounter Plan R02* §VI và §05; [B06A–C](../../../image/SHOTS.md), [đường đến lệnh cuối](STORY_AND_ENCOUNTERS.md), [lời dùng cho runtime](../../../game/campaign/gharoth/story/gharoth_story.gd). Trên ảnh: Gharoth bốn chân, vỏ cây hóa đá; một miệng tròn nhiều phiến. Dân quỷ tay trống, đứa nhỏ có bát gỗ. Cung của Kagari cắt một nút ở xa, **Kane** cắt mạch ở xe. Sau khi ngừng nuôi quái, hốc vỏ lộ ấn hình hạt. Không tự thêm số người chết, thoại giải thích cho Gharoth hoặc màn hành quyết.

## Đường đi

| Chặng | Tình huống dạy/áp dụng | Quan sát đủ để người chơi tự sửa |
|---|---|---|
| **Xe đổ** | **Trước khi dân xuất hiện**, cho hai nhánh hút luân phiên trên một đoạn đường trống: nhìn bên nào phồng rồi xẹp. Kế đó mới cho thấy bánh bị rễ níu và dây thường giữ bao gạo, không phải mục tiêu. Kane tới **đúng nút thấp**, chém bằng kiếm đầu game. | Khi mạch nuôi chạy, gai nổi lần lượt từ bánh về con vật. Khi đứt, bánh tự lăn trở lại. Chém nhầm dây xe không giết dân hoặc phát loot; mất nhịp, người đánh xe chỉ xuống dưới bánh **một lần**. Lỡ giới hạn cứu ở đây chỉ đặt lại **xe và lượt cứu**, không quay về V. |
| **Bãi rễ** | Theo R02: một cụm rễ + hai lính thường. Xe bị kéo; mỗi lần cắt đúng làm xe ngừng bị kéo. Xe chạm vạch cuối thì **retry tại xe**, không có cảnh người dân bị thương hoặc bị nuốt. Từ một vị trí, nhìn được nút ở bánh và gờ cao. Dòng tiếp tế quỷ định cấp cho đạo quân nay hút cả phần của dân. Kane giữ nút gần trong tầm, người chơi chỉ nút **ở xa** cho Kagari. | Cho thử lệnh khi chưa có tầm/đường ngắm: không bắn hộ, không tiêu mất lệnh. Mũi tên đi tới nút; **lúc trúng đúng nút** mới tắt dòng, mạng/soul/HP boss không đổi. Sửa con đường xe là **tùy chọn**, mở lối tắt trạm cứu hộ và checkpoint trước hốc; không sửa vẫn có đường tiếp tục, không mất VI. Có lối tới gờ chỉ huy, không bắt đủ đồ hay parry. Cắt đường rễ không phải kéo người hay kéo boss. |
| **Hốc vỏ** | Nếu đã sửa đường, checkpoint trạm cho đường tiếp cận ngắn hơn. Ba nguồn nuôi còn có thể nhận ra riêng. **Ưu tiên mạch đang kéo xe** rồi xử hai mạch kia như R02. Chỉ cho phép cắt mạch sườn trước nếu xe còn đủ khoảng an toàn; nếu không, ưu tiên sai là thất bại cục bộ hợp lệ. Khi xe qua thì thấy người vẫn phải đẩy, không phải đồ tự xuất hiện sau khi diệt boss. | Mỗi nguồn ngừng làm thay đổi một phần cơ thể hoặc đường tiến. Khi cả ba đã im, Gharoth lộ chỗ đánh; chỉ đòn thật của Kane mới khuất phục. Vỏ rỗng để lộ ấn hạt. Người lớn trả bát cho trẻ nhận ra ngay vết mẻ; rồi chính họ chỉ lối xuống hầm. Nếu bỏ qua thoại, hình ảnh vẫn kể được việc này. |

### Ba nguồn, không đếm ba lần cùng một nguồn

Tên nội bộ dưới đây là **đề xuất**, không đặt điều kiện thứ tự để khớp một test cố định:

- `wheel`: nút thấp dưới bánh. Nguồn phình lên ngay trước khi kéo xe. Dính **đòn cắt hợp lệ của Kane** thì xe được thêm một nhịp lăn. Chém vào hông đang được che của Gharoth, vào bao lương hay vào người đẩy xe **không** có tác dụng tương đương.
- `high`: khối neo cao, ngoài tầm đoản chiến. Người chơi đứng vào vị trí có đường bắn, ra lệnh Kagari bắn đứt nút. Nếu dùng [cung hiện có](../../../game/campaign/morthis/companion/companion.gd), bắt `arrow_landed(at)` cho đúng **ID và thế hệ lượt thử**; giữ nguyên luật cô không nhận mạng/gây HP. Một cung hoạt họa tự bắn sau timer không đạt.
- `flank`: mạch từ đường vận quân tới **sườn thấy rõ** của Gharoth. Dòng gỉ phồng tiến tới sườn, cho biết nên áp sát cắt sau đợt đi qua hoặc đi theo sườn tránh miệng. Nó có thể là mạch kết thúc nhưng không buộc phải cuối. Mỗi nút có một dấu hình học riêng (móc bánh, vòng treo, sẹo vỏ) + hướng gợn, không chỉ ba sắc đỏ.

`near/far` là quan hệ **Kane–nút**, không là phím chọn đáp án. Trạng thái gợi ý: ba ID đã đứt trong **cùng lượt encounter** + vị trí/trạng thái xe an toàn + boss chưa/đã khuất phục. Tại retry, bỏ mọi mũi tên đang bay/ID đòn của lượt trước; không phát hai lần do cùng collider. Phân biệt hai nhánh dạy ở bãi với ba nguồn thật ở boss, đừng cộng tutorial hit vào số nguồn của boss. Dừng mạch sai có thể làm lỡ nhịp cứu nhưng không cho player đánh hỏng xe/bao gạo để vượt màn nhanh hơn. Không EXP cho rễ, đạn đồng minh, dân hoặc xe; dân không phải combat target.

## Lời thoại và chứng minh

API `lines(beat: StringName) -> Array[Dictionary]`: mỗi sự kiện đưa `speaker` và `text` cho subtitle, không có quyền ghi save. Chỉ dùng nhãn `CARTER` và `CHILD` cho người đang ở trong khung; không cần tạo bộ giọng/portrait mới. `cart` khi thấy xe; `wrong_root` sau lần nhầm đầu tiên; `cart_free` sau khi bánh thực sự nhích qua; `grove` khi nhìn thấy hướng dòng; `far_knot` khi có vị trí bắn (không thay lệnh); `shell` khi ba dòng im và xe còn; `yield` sau khuất phục; `ending` khi trả bát; `tunnel_hook` chỉ đường. Nếu hỏng, đừng chạy lại tất cả chín cue. Không báo đã được ấn chỉ vì có chữ “seed”.

| Tình huống | Dấu đạt / trường hợp phản ví dụ |
|---|---|
| V hoàn tất, save chỉ tới IV, V chưa xem xong | Xác nhận V đã được kiếm đúng luật rồi mới vào VI từ cả menu lẫn Results. Không suy từ số boss/tồn tại của file. Giữ nguyên save/kit cũ. |
| Chờ quá nhịp ở xe, chọn nhầm dây, sau đó dùng kiếm đầu game | Chỉ thử lại tại xe. Bánh/bao lương/đứa trẻ có vị trí hợp lệ, không có lính/tiền/soul sinh đôi. Không tăng số nút boss. |
| Hai seed chạy **wheel trước** và **flank trước**; bỏ lệnh ở high rồi thử lại khi có đường bắn | Đo tick bánh qua, tick từng mạch tắt, tick sườn lộ và số mũi đã trúng. Khác biệt phải nằm ở thời gian/đường đi thực chứ không chỉ câu thoại. Nhánh cứu bằng mạch bánh trước phải qua với bộ có sẵn; nhánh sườn trước chỉ là đường hợp lệ nếu đo được dư thời gian, còn khi quá vạch phải thấy thất bại cục bộ đúng luật. Thử riêng bỏ/sửa đường để kiểm lối tắt cứu hộ, không khóa ấn. Thiếu một ID, đánh một nút nhiều lần hoặc spam lệnh không được nhận ấn. |
| Tắt game khi cung đang bay; retry một lần ở hốc; xong trận đóng trước/giữa/sau ending | Hủy cung cũ, không có lượt bắn ma. Phục hồi đúng checkpoint/chặng đã thực sự xong, không dựng ba nguồn giả đã đứt. Khuất phục thật + cứu xe + đủ ba ID thì ghi **VI + pending** một lần; watch/skip không tạo ấn, thất bại ghi phải báo và còn cách thử. |
| Camera F5, không văn bản/Low; thử thật từ menu (ít nhất ba seed) | Ít nhất một khung phân biệt bánh và rễ, một khung thấy đồng thời gờ cao và quỹ đạo cung, một khung thấy sườn ngừng phồng và đoàn đi qua. Báo cả lần thua; xác nhận save chương trước/Lab không đổi. Chưa có kiểm tra này ở commit chỉ chứa story data. |

**Ảnh nguồn:** [B06A r01](../../../image/frames/b06/AR1_B06A_r01.webp), [B06B **r02**](../../../image/frames/b06/AR1_B06B_r02.webp), [B06C r01](../../../image/frames/b06/AR1_B06C_r01.webp), khớp phiên bản active trong manifest. Không dùng B06B r01 cũ; không nhét video hoặc nhạc mới vào bước nghiệm thu cơ chế. Ảnh nguồn không chứng minh có đạn đi tới mục tiêu, có xe chuyển động hay đã tích hợp vào game.
