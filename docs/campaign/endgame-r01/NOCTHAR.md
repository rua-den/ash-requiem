# VII · Nocthar, vương quốc vĩnh dạ

**Mốc thiết kế + thoại, chưa phải đường chơi đã kiểm định.** Người đánh xe ở vùng Gharoth chỉ lối xuống hầm. Vừa qua ngọn đèn đầu tiên, Kane đếm được ba cái bóng cùng hướng về chân mình. Chương này không lặp bài của Nerissa: ở V người chơi tìm **lối ra cho chính Kane**; ở VII, cả ba đường đều đi được, điều cần biết là **ai đang thật sự đứng trước mình**.

Nguồn: *World Bible R01* và *Map Encounter Plan R02* §VII; [B07A–C](../../../image/SHOTS.md); [lời chạy](../../../game/campaign/nocthar/story/nocthar_story.gd). Ma Nhãn là sức Tur đã cho Kane. Không bắt mua skill, đổi vũ khí, nhặt đèn hoặc lấy một lá thư để mở nó.

| Chặng | Cách dạy | Kết quả có thể quan sát |
|---|---|---|
| **Hầm đèn** | Vòng sáng đứng yên dưới ngọn đèn; một dáng người bước qua bụi. Để người chơi thử Ma Nhãn/điểm quan sát bằng tương tác đang có của Campaign, trước khi có đòn trúng. | Dấu vô hình thành **dải gót chạm nền + bụi bị gạt**. Dải có điểm cuối nằm sát nền; hai hình giả không làm dịch chuyển bụi. Có thể đọc ảnh tĩnh xám/Low, không cần tiếng bước chân. |
| **Hành lang cột** | Dùng các cột làm mốc đứng yên. Dạy hai dáng giả/thật rồi mới đủ ba. Có nhánh ngắn lên ban công lấy một lá thư gấp vừa cổ tay, ra lại ở hành lang. | Trong cùng **một nhịp đã sáng**, dấu gót và người thật không đổi chỗ dưới mũi kiếm. Chỉ đổi ở nhịp tối→sáng đã báo. Đi thẳng, không lên ban công, vẫn thấy nhận định về thư sau boss. |
| **Trạm sứ giả** | Có điểm lưu trước cửa. Nocthar xuất hiện bằng ba dáng mặt nạ/áo có cổ nhọn. Khi ở xa, cung Kagari có thể chỉ đường vào sau khi người chơi đọc dấu; tự quyết mục tiêu và đánh bằng Kane mới làm trừ máu thật. | Chém hình giả cho một nhịp bụi trống, không trừ máu Nocthar, không rơi soul, không đổi target ngầm để biến cú đánh sai thành đúng. Khi khuất phục, hình giả biến. Giữa chúng còn **hộp sứ giả bị kiếm thánh ghim**; lấy ấn bán nguyệt trên hộp khác hẳn sáp niêm trên nhiều lá thư. |

## Tọa độ cho route và camera

[Vault plan](../../../game/campaign/nocthar/logic/vault_plan.gd) là **dữ liệu địa hình**, không chọn bóng thật hay chuyển save. Trục tiến là −Z, mặt đường `y=0`, bề ngang đi bộ `x ∈ [−8,8]`:

- `LAMP_HALL (0,−6)` → `COLUMNS (0,−19)` → `LAST_LIFT (0,−31)` → `STATION_CENTER (0,−41)` → `CASE_POINT (−1,5;−49)` (số đôi là X/Z). Lối chính ở giữa; không đặt bia hay cột vào đường thẳng giữa chân người chơi và trạm cuối. Cặp đèn và bệ cột đứng yên để thấy bóng di chuyển chứ không tưởng camera xoay.
- `BALCONY (+5,2;−22)` là nhánh ra mép ở **cùng độ cao sàn đi được**. Nhìn qua khe giữa hai cột ra lan can; tự quay lại được. Lá thư này không đặt trên đường thẳng và không dùng làm chìa. `LAST_LIFT` là sàn chờ/lưu trước trạm, không phải nút dịch chuyển thẳng qua boss. Hai lối dẫn về cùng một điểm cửa.
- Ba gót cố định, từ trái qua phải: `(-3.4,-42)`, `(0,-43.2)`, `(3.4,-42)`; **3,61 m** giữa cặp kề, **6,8 m** giữa hai đầu. Căn gót/vệt kéo bụi/tấm đá với **cùng điểm đặt chân**. Hai bản sao không in chân. Để cả ba lộ ra phía trước từ sàn chờ; QC ảnh camera 720p từ góc thực, không dùng zoom sát để kết luận. Hộp thư nằm **sau** cả ba (−49), không nhìn nhầm thành vật đánh/đăng ký target thứ tư.
- Mốc trên là vị trí vật lý đã có trong script; thang máy hoạt động, vệt gót khi mất màu, ảnh camera và checkpoint bền phải được chứng minh ở route tích hợp. Việc đi từ cột tới thư hoặc chạm đúng tọa độ gót **không phải** điều kiện tự trao ấn.

## Combat: kiểm tra chọn mục tiêu, không kiểm tra thuộc vị trí

- Với mỗi nhịp `cycle`, giữ một chỉ số `real` trong ba vị trí nhìn được; đặt **đau/HP trên một authority**. Gọi `activate/inspect` của Ma Nhãn chỉ làm dấu **đọc được**, không chọn và đánh hộ. Nếu giữ lock từ vòng trước, xét lại theo cơ thể đang ở đó; không có radar liệt kê “REAL” từ sau cột. Sự hiển thị tối giản bằng dấu gót/chân là bắt buộc; vệt vàng chỉ là phụ, không phải bằng chứng duy nhất.
- Chỉ hoán vị sau tắt đèn → bật lại đã báo trước. Ba bóng ở ba hướng có đường tiếp cận, chưa và sau đổi vị trí đều có ít nhất một đường tránh đòn. Không teleport cơ thể thật ngay giữa khoảng active/cửa phản công đã cam kết. Ngay cả nếu một vệt kiếm chạm hai dáng ở cùng một tick, mỗi attack instance chỉ tính đánh thân thật **một lần**. Ảnh giả không có hit credit hay hồ sơ riêng.
- Hai seed nên đổi vị trí thật **trong dữ liệu chơi**, không xoay camera để giả có bố cục mới. Thử chém lần lượt ba vị trí rồi chỉ đánh mục tiêu có dấu: sự khác nhau phải đo được qua số cửa đánh đúng, sát thương thật và đòn nhận. Không phạt lỡ một nhịp bằng reset toàn chương. Không bắt parry hoàn hảo.

## Hộp thư là bằng chứng, không phải câu đố sưu tầm

Đọc bằng lời **và** hình: nhiều bức cầu hòa đã từng được gửi; những lá trong **hộp này** vẫn còn nguyên sáp. Không suy rộng thành “toàn bộ Thiên Giới đã đọc và bác bỏ”, không xác nhận thủ phạm chỉ nhờ màu quân kỳ, không buộc Tur thú nhận thay cho câu hỏi ở VIII. Cho người chơi thấy lá trên ban công (tùy ý) **khác** hộp bắt buộc trên đường rời trận. Nắp hộp, dấu ghim và chìa/ấn thật nằm thành một điểm nhìn rõ. Sau khi mở, vết nứt trong đá lộ lối xuống vực; Tur chỉ xác nhận ông biết nơi ở dưới.

[Script thoại](../../../game/campaign/nocthar/story/nocthar_story.gd): `lamp` khi ngọn đèn đầu vào khung; `heel` lần đầu thấy gót thật; `balcony` chỉ khi khảo sát thư phụ; `columns` lúc Nocthar xuất hiện; `false_body` / `true_body` sau va chạm đã phân biệt đúng, không mỗi nhát; `case` lúc đọc hộp sau khuất phục; `ending` đặt sáp thư và Ma Ấn trong ngữ cảnh khác nhau; `rift_hook` trước vực. Dồn thoại dài ra ngoài lúc báo đòn. Tắt chữ thử riêng.

## Gate & việc còn thiếu

1. Đường vào từ kết quả VI và menu sau cold restart; với VI chưa thực sự hoàn tất, không dùng `stage >= n` để đi thẳng. Sang VII với đúng Kane/kit cũ, không ghi đè save VI.
2. Bỏ hẳn nhánh ban công. Xác nhận Ma Nhãn, trận, hộp sau boss và ấn **vẫn hoạt động**. Đồng thời làm một lượt đọc thư để chứng minh có **nội dung khác** nhưng không có buff tiến độ bắt buộc.
3. Đánh bản sao ba lần rồi đúng một lần trong **cùng nhịp sáng**. So HP boss/credits/registry trước và sau, sau đó thử một vệt chạm chồng nhiều hình. Để lỡ nhịp, đi lại bằng điều khiển thường; camera chụp dấu gót ở 720 và 1080; thử thêm ảnh mất màu/Low. Chỉ bật Ma Nhãn hoặc hết giờ không thể trao VII.
4. Điểm lưu trước cửa; lưu khuất phục riêng khỏi việc xem đoạn cuối. Nếu có trạng thái trung gian trước hộp thì Continue đưa về **trước chính hộp**, không cần đánh boss lại, không tự lấy thư phụ. Khi đã kiếm VII, cold reopen/replay/skip giữ **một** ấn VII; bằng chứng sáp không biến thành hai/ba vật phẩm cấp ấn. Không sửa save Lab hoặc ghi XP cho bóng.
5. Ba seed từ menu, không set vị trí/HP/ấn. Lưu tick chuyển tối-sáng, chỉ số thật, vị trí/hướng, HP áp dụng và lượt thua thật. Chấm riêng đường chơi/ảnh Low/đọc bằng mắt; bộ smoke thoại không chứng minh chiến đấu.

**Có thật từ kho ảnh:** [B07A r01](../../../image/frames/b07/AR1_B07A_r01.webp), [B07B **r03**](../../../image/frames/b07/AR1_B07B_r03.webp), [B07C r01](../../../image/frames/b07/AR1_B07C_r01.webp). Runtime còn phải dựng ba hình đồng thời, chân chạm/sai, dấu không phụ thuộc màu và nắp hộp; không dùng ảnh B07B làm lớp phủ chỉ thẳng đáp án trong mọi lần.
