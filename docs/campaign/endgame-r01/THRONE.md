# Ngai tro tàn • Trận thứ chín, mệnh lệnh cuối, hai quả táo

**Mốc thiết kế; tự chạy smoke lời thoại không nghĩa là game đã đi tới đây.** Sau Azrakar, tám Đại Quỷ Vương đã trao tám ấn. Malachar là Chúa Quỷ, **không phải người trao ấn IX**. Nếu Kane chỉ đập gục ông, kết giới trên thành sẽ mất người giữ. Điều Kane cần thắng là quyền ra lệnh và trách nhiệm giữ những ô cửa còn sáng. Phần I khép lại ở một ngày không ai phải chiến đấu; không teaser Thiên Giới hay mở phần II.

Nguồn: *World Bible R01*, *Map Encounter Plan R02* §IX; [F01–06/E01–05](../../../image/SHOTS.md), [điểm kết Phần I](../../story/README.md), [tám danh tính](AZRAKAR.md), [thoại cho scene](../../../game/campaign/throne/story/throne_story.gd).

## Từ góc camera chơi tới lệnh rút quân

| Mốc | Người chơi phải làm gì? | Dấu thực tế nhìn thấy |
|---|---|---|
| **Bệ tám rãnh** | Đến bệ với I–VIII đúng danh tính hoặc Continue từ checkpoint hợp lệ. Đi vào điện, không chọn “xem credits” ở menu. | Từng rãnh có dấu riêng; đủ tám rãnh mở một lối đi, tâm không cần vật thứ chín. Qua cửa đã nhìn thấy thành còn điện đèn. Không thêm lính cản để kéo giờ. |
| **Điện kết giới, hình người** | Đọc tay kiếm và chọn đường chống/né/đánh trả như combat Kane hiện có; không phải phá nguồn sáng ở đằng sau. | Malachar mang vương miện gãy một chấu. Một tay cầm kiếm bạc, tay kia **không bỏ khiên thành**. Một ô cửa cố định còn sáng cả khi camera chuyển pha. |
| **Điện kết giới, chân thân** | Giáp thành hai cánh đá; các mảnh kiếm/đá rơi theo đường báo. Kagari chỉ giữ được **một khoảng cục bộ**. Di chuyển **vào và qua đúng khoảng**; lúc lộ mục tiêu, tự đánh chốt bằng Kane. | Phần ở ngoài vòm vẫn rơi. Bóng Tur đặt theo vai Kane chứ không có hai nhân vật và hai kiếm cùng đánh. Không input/đánh hụt → cửa lỡ, boss có lượt kế; đếm hết giây hoặc cinematic skip không khiến Malachar chịu thua. |
| **Trao ngôi** | Sau đòn thật, Malachar thôi đánh, trao vương miện; Kane tiếp lấy kết giới. Có khoảng yên để người chơi đi lại trước mệnh lệnh mới. | Kích thước boss trở về như người. Vai/tay mỏi được hạ; cùng một nhóm đèn thành còn nguyên trước và sau. Một mốc thắng riêng chứ không rơi ấn mới. |
| **Mệnh lệnh** | Đến trước người lính chờ. Phải có **một lần bấm mới sau khi đã nhả nút**, vào tương tác ghi rõ “Order the withdrawal”. Nếu chưa quyết, cứ đứng yên hoặc về menu. | Câu của Kane chỉ lúc giao dịch được nhận: **“Withdraw. Bring all the wounded home.”** (Rút quân. Mang cả người bị thương về.) Hạ vũ khí mở cả hai luồng, để cáng của hai bên qua giữa; không hiểu thành tiêu diệt Thiên Giới hay cưỡng ép quân người tuyên thệ. |
| **Veyr → Nôi** | Khi đã ra lệnh, đường tiếp quân mặt đất được đóng, mệnh lệnh chiến đấu tại Nôi được tháo. Điều này là thay đổi của **thế giới đã lưu**, không phải timeline phim cấp thưởng. | Dùng hướng nhìn Veyr cũ, dòng người đi **ngược** đường tiến quân ban đầu, tự nhường nhau lối giữa. Nôi: một người từ **bên trong tự đẩy nắp lên**, không phải ai đó mở khóa và gọi họ nhập ngũ. Đây là câu trả lời cho cái kẹp Bragor từng không cho mở từ bên trong. |
| **Bậc thềm** | Phần trình bày sau lệnh có thể bỏ qua, không cần nhấn năm nút xác nhận. | Tur từ biệt ở tầm mắt Kane, không quyết định kết cục mới về thân phận ông ngoài hình đã có. Vương miện nằm trên ngai trống. Kagari mang hai quả táo, mỗi người cầm một, quả của cô có vết cắn. **Bốn giây không thoại** nếu xem đầy đủ; vẫn skip được. Không combat và không trận kế tiếp. |

## Mặt bằng cho cửa, kết giới và người chờ lệnh

[Throne plan](../../../game/campaign/throne/logic/throne_plan.gd) đặt mốc dùng chung, **không đọc save và không chọn animation**. Z âm là đường đi vào; các tọa độ sau ghi X/Z nếu không nói rõ Y.

- Bệ ở `(0,−6)`. `groove_point(0..7)` đặt **tám** rãnh cách tâm khoảng 2,4 m. I gần cửa vào nhất; đi quanh và trở lại là VIII. Không đặt rãnh thứ chín ở tâm. Hình dạng rãnh lấy từ từng ấn riêng. Chỉ bộ đọc save có thẩm quyền quyết định mở cổng; không duyệt bằng cách đi qua cả tám tọa độ.
- Từ `PRE_THRONE_CP (0,−22)` đi thẳng tới điện `(0,−35)`, không có lính phụ cản. Cụm cửa sổ thành duy nhất nằm lệch sau Malachar tại `CITY_LANDMARK (−4,6; 2,8; −40,5)` (XYZ). Dùng đúng một cụm trong tất cả các pha; chọn khung hoạt động sao cho kiếm, tay giữ khiên, cửa sổ cùng xuất hiện. Cửa sổ không có collider hay thanh máu.
- Có ba **vị trí thay thế** cho **một vòm**: trái/phải `(±3.1,−32.6)` hoặc giữa `(0,−31.3)`. `ward_point` không quyết seed, không làm đóng băng khi bước đến; chỉ một vùng được Kagari giữ trong một đợt. Từ tâm vòm đến sàn trung tâm dài 3,7–3,93 m. `OUTSIDE_FALL (−5.7,−37.8)` cách mọi vị trí vòm ít nhất 5,81 m; đủ đặt một bóng/mảnh rơi ngoài vùng đứng yên mà không làm màn hình ngừng hẳn. Đo từ camera thật xem cả hai có đọc được **cùng một thời điểm**; nếu không, sửa bố cục/telegraph chứ đừng đổi thành đứng yên toàn màn hình.
- Chỗ nhận vương miện `(0,−36.7)` khác người lính chờ lệnh `(3.8,−31.4)`, cách nhau 6,52 m. Chỉ cho lính ra sau khi giao tranh đã dừng, **ở phía cửa vào** so với vương miện. Tương tác lệnh hướng về `+Z`, quay ra đường đoàn quân tới, không quay vào ghế ngai. Người giữ nút từ trận vừa xong hoặc chỉ đứng ở đó chưa ban lệnh. Bậc cuối yên tĩnh ở `(0,−49.5)`. Veyr/Nôi là kết quả ở những nơi khác sau lệnh; không gọi hai cụm hình trang trí trên mặt bằng này là hai bản đồ chơi lại.

## Chia đúng ranh giới tiến trình

1. **Cửa vào:** đọc theo chủ từng slot và hằng ID thực của nó. Yêu cầu I/Veyr, II/Garden, III/Morthis, IV/Bragor, V/Nerissa, VI/Gharoth, VII/Nocthar, VIII/Azrakar. Kiểm flag trao thật, không đếm `len` hoặc tám tên bất kỳ. Chiếc rương, cờ tái sinh hay ending **được phép cùng tồn tại** đặc quyền đã kiếm. Một file vắng, hỏng, kiểu sai hoặc không đọc được không được tạo thay bằng ending/slot sau; đừng dùng thưởng tập luyện (F6) làm bằng. Không sửa lịch sử I–VIII để mở cửa. Dùng chung một phép đọc cho menu, Results và việc bắt đầu chapter, tránh được qua cửa chỉ vì chọn một đường vào khác.
2. **Thắng nhưng chưa ra lệnh:** đòn đánh thật của Kane vào Malachar ở cửa cuối mới lưu mốc `crown_held / awaiting_order` (tên logic, không ép schema). **Không tự ban lệnh, không roll credits, không ấn.** Người chơi có thể ra menu, đóng hẳn game rồi Continue ngay tại người chờ lệnh; không đánh lại boss để tìm nút. Nút attack/accept còn đang giữ từ đòn cuối không được tính lần hai.
3. **Lệnh đã lưu:** input mới và điều kiện đúng mới ghi `withdrawal_ordered`. Ghi thất bại → chưa phát lệnh, vẫn ở nơi thử lại, không tự đổi hình/lịch sử cho tới khi lần ghi thành công. Hai lần bấm, bấm đồng thời với Skip, pause/resume, hay mở lại không tăng lượt rút quân. Tắt game chỗ này: không trở về trạng thái quân đang tiến, không lặp lệnh để cấp thưởng. Chuyển luồng khiêng người, tắt tuyến cấp quân ở Nôi phải có kết quả kiểm tra được sau khi khởi động lại, dù cắt phần trình chiếu.
4. **Hết phần I:** world/ending chờ xem và ending đã xác nhận là hai trạng thái khác nhau. Xem hết/Skip hội tụ một lần vào `part_i_complete`, menu còn đường tiếp tục hoặc xem lại đoạn xong nhưng không hủy kết quả. Nếu cho xem lại, không tái kích hoạt AI/chiến đấu, không ra lệnh lần nữa, không thay Lab/economy hay mở phần II.

### Hợp đồng đọc từng slot

Các biểu thức dưới là **contract của bộ đọc**, không phải một save tổng hay bản sao của tám file. Chi tiết I–IV đã đối chiếu ở phiên bản sửa tương thích IV `ffbeb46`; V–VIII là hợp đồng cho các chapter được dựng tiếp. API dùng hằng từ chính chapter thay chuỗi tự đoán:

| Kiểm từ chủ sở hữu | Khi nào slot đóng góp một ấn? |
|---|---|
| I · `v = VeyrChapter.Run.new(VeyrChapter.save_path)` | `v.load_save() == OK && v.has_entitlement(VeyrChapter.Run.SEAL_I)`. Không thêm điều kiện `outro_seen`: giá trị này reset khi Replay, còn lần kiếm ấn thì không. |
| II · `g = GardenChapter.peek()` | `g.save_error == OK && g.has_entitlement(GardenChapter.Run.SEAL_II) && g.kagari_reborn`. `rebirth_pending` có thể trở lại trong replay, lần tái sinh đã kiếm không bị hủy. |
| III · `m = MorthisChapter.peek()` | `m.save_error == OK && m.has_entitlement(MorthisChapter.Run.SEAL_III)` **và** `(m.has_entitlement(MorthisChapter.Run.ENDING_ACK) || (!m.ending_pending && !m.has_entitlement(MorthisChapter.Run.ENDING_DEFERRED)))`. Đây là tương thích legacy **riêng III**, không phải lý do bỏ ACK cho chương mới. Lần commit bình thường sau này có thể ghi bền ACK; đọc menu/gate không tự ghi. |
| IV · `b = BragorChapter.peek()` | `b.save_error == OK && b.has_entitlement(BragorChapter.Run.SEAL_IV) && b.has_entitlement(BragorChapter.Run.ENDING_ACK)`. |
| V · Nerissa, VI · Gharoth, VII · Nocthar, VIII · Azrakar | Với **từng** `<Chapter>.peek()`: `save_error == OK`, `has_entitlement(<Chapter>.Run.SEAL_V / VI / VII / VIII tương ứng)` và `has_entitlement(<Chapter>.Run.ENDING_ACK)`. ACK đã kiếm phải sống qua replay; chỉ VIII sau cứu người thật mới có quyền cấp VIII. Không xài `not ending_pending` đơn lẻ làm bằng chứng. |

Bộ đọc dùng đúng mỗi slot một lần mỗi lần kiểm tra, trả được **đã có / thiếu / lỗi đọc** để UI nói chính xác điều còn thiếu. Không tin danh sách do caller đưa vào, không gom mọi field từ ConfigFile, không rút tắt từ `Garden.Run.unlocked` hay “latest chapter selected”. Bản đọc có side effect làm đổi byte save là lỗi.

### Điều kiện PASS tại cửa

- Có đủ 8 **ID đúng từ slot tương ứng và tiến trình hợp lệ**, kể cả khi còn rương/cờ khác → cửa mở. Với từng ID, bỏ riêng ID đó rồi thêm duplicate/foreign → cửa vẫn đóng. Chỉ có file VIII hay file ngai, chỉ có `boss_defeated_count=8`, thay alias, bỏ dở ending đầu của VIII, hoặc dùng save giả của route khác **không chứng minh đủ**. Historical replay không được xóa lần xác nhận kết cục đã ghi bền. Dùng API đọc tương thích của chapter; không tự “sửa” save cũ từ UI.
- Từ màn title và sau VIII: F5 → Campaign → đủ tám → đánh Malachar. Ba seed bằng input thật; chạy một lượt đứng yên hoặc cố tình trượt cửa, một lượt né ngoài vòm rồi quay lại, một lượt đi vào & tự đánh. Ghi phase, tổn thương, cửa trúng/hụt và lúc đứng ở lệnh. Không set HP/sửa slot để chứng minh natural clear. Một test setup có thể chứng minh ma trận thiếu/corrupt nhưng phải ghi FIXTURE.
- Ba lần đóng tiến trình ở ranh giới trên: **trước lệnh** (người lính vẫn chờ), **sau lệnh/trước xác nhận** (hành lang đang rút, Nôi mở được bên trong), **sau xác nhận** (đã hoàn tất đúng một lần). Cả xem đủ và skip đều trả đúng menu. Kiểm hai input riêng: skip khi còn chờ lệnh không cấp lệnh, bấm giữ qua lúc combat cuối không tự submit. Kiểm vẫn có đúng 8 ấn sau mọi thao tác.
- Ảnh động từ camera game: chung khung tay kiếm và khiên thành; một mảnh đứng trong vòm và một mảnh **vẫn rơi ngoài**; Kane tiếp nhận tại ngai; hai đoàn nhường đường; bàn tay mở nắp từ bên trong; hai quả táo với giữ yên nếu không skip. Trình bày nguồn tĩnh và bằng chứng runtime phải ghi nhãn riêng, không đếm một bộ hình minh họa thành sáu native captures. Linux kỹ thuật khác nghiệm thu cảm xúc của người chơi.

## Tài sản và thoại

[Thư mục ngai](../../../image/frames/throne/) có F01 r02, F02 r01, F03 r02, F04–06 r01. [Thư mục kết](../../../image/frames/ending/) có E01–05 r01. Dùng plate khi cỡ camera không kể đủ hành động; chỉ import ảnh dùng, đối chiếu active sha trong manifest. Có thể làm một vòm cục bộ và vài mảnh hạt nhẹ trong runtime thay vì mua asset hay dựng phim, nhưng **không** dùng việc F05 phát xong để tự đánh đòn cuối. Tất cả các ô cửa tắt trong một cut hoặc tất cả đá trên màn hình đóng băng đều sai câu chuyện.

API `lines(beat)`: `grooves`, `shield`, `stone`, `ward`, `crown`, `await_order` (chỉ **người lính hỏi**), `withdrawal` (chỉ **Kane trả lời sau thao tác**), `cradle` (người mở khóa nói), `farewell` (Tur). Bậc thềm `apples` không có câu nào. `APPLE_HOLD_SECONDS = 4.0` chỉ điều khiển nhịp nếu người chơi xem hết, không phải timer thưởng. Text-only, không yêu cầu hay ngầm thêm nhạc/lồng tiếng.
