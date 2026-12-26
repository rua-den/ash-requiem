# V · Nerissa, biển lãng quên • Thiết kế để chơi thử

**Bàn giao cho mốc sau Bragor, không phải thông báo chương đã mở.** IV kết thúc trên mặt thép có bóng vòm Veyr vẫn đứng. V bắt đầu ở một mặt nước cũng giữ lại hình sai. Người chơi phải tự rời vòng ký ức về phía Kagari; không ai điều khiển thay Kane. Mục tiêu của Nerissa không phải giả làm thần hay phản bội Kane ở Veyr lần thứ hai. Cô muốn giữ đúng giây **trước khi** người ta mất nhau. Trước lúc rời biển, anh nhận ra người thật ở ngay bên đang cần được đỡ.

**Nguồn:** *World Bible R01* §V; *Map Encounter Plan R02* §V, §05; [SHOTS, B05A–C](../../../image/SHOTS.md); [chuỗi tới ngai](STORY_AND_ENCOUNTERS.md). Giữ nguyên Kane sau IV và thanh kiếm trong slot Campaign. Thanh kiếm lính trong bóng chỉ là hình ảnh sai của ký ức, **không trang bị nó**, không hồi sinh người chết, không xóa diễn biến Veyr. Thoại đề xuất được đặt trong [dữ liệu của V](../../../game/campaign/nerissa/story/nerissa_story.gd), tách khỏi luật chạy map.

## Ba chặng ngắn, ba việc khác nhau

| Vùng | Thử bằng tay và nhìn được điều gì? | Nếu làm sai |
|---|---|---|
| 5.1 **Bờ đen** | Ở bậc xuống nước, giơ/đổi hướng kiếm: phản ảnh cầm kiếm lính không đổi cùng lúc. Khi chém một lần, thấy phản ảnh nhắc lại đúng **một đòn vừa đánh** chậm một nhịp. Lần xuất hiện đầu chỉ là bóng, không gây sát thương. Nước gợn theo chân thật về lối đi. | Đứng ở bờ để nhìn, không bị trừ máu hay buộc biểu diễn chuỗi đòn. Đường thật đọc được ở Low qua sóng có hình và bờ khô; không cần phản chiếu GPU. |
| 5.2 **Tháp chìm** | Một ảnh vọng và một cung thủ dùng tên treo. Ảnh vọng trả lại một vệt đòn đã báo; người chơi tự bỏ vị trí cũ và để ít nhất một lối thoát khỏi mũi tên. Theo gợn nước tới cầu nổi; mở đường về Bờ đen/điểm lưu. Nhánh dưới tháp có thể kể ký ức một người sống sót, không phải vật thu thập bắt buộc. | Sai ở đây có thể bị **đòn thật** của cuộc chạm trán. Không cho ảnh vọng/cung thủ cùng chặn toàn bộ đường đi. Chết theo luật checkpoint; không bắt xem lại phim Veyr. |
| 5.3 **Mặt gương** | Vòng thánh quang ký ức khép quanh Kane. Hình anh trong đó vẫn đứng theo lệnh. Bên ngoài **Kagari người** giữ một khe bằng vùng cô, tay kia đưa roi vào. Kane phải tự bước vào khe, chạm đường roi; chỉ sau đó cô kéo anh ra. Đòn do Kane thực sự đánh vào thân/mặt nạ Nerissa đã hiện mới kết thúc trận. | Nếu chém hình cũ, lao vào phần vòng còn kín hoặc đứng yên: để nhịp này trôi rồi trả **đúng điểm thử của vòng hiện tại**. Không hoàn lại HP boss, trừ mạng, diệt thêm dân, tính style/soul hay khóa cuộc chơi. Bấm U hoặc Skip khi Kane còn trong vòng không tự giải. |

Đừng biến hai nửa boss thành “Varkhan đổi màu”: cùng một người xuất hiện dưới hai hình. Khi ánh tháp ở trong gương, Nerissa nằm ngoài tầm đánh; mỗi vệt chém giả bắt đầu ở **vị trí đã in dấu**, không đuổi lại Kane. Khi anh thoát cùng Kagari, mặt nạ nứt thẳng đứng xuất hiện trên bờ thật, có bàn chân và mặt nước bị phá. Đây là cửa đánh ngắn của Kane, không phải sát thương miễn phí do roi. Nếu cần nhiều cửa, lần sau cửa đổi phía có báo rõ; không gieo lại phía mù theo từng frame. Việc Nerissa buông mặt nạ không xác nhận cô chết.

## Đặc tả khe để code và QA cùng thử

**Gợi ý đo đầu tiên, chưa cân bằng / chưa phải thông số chủ dự án duyệt.** Tại vòng, làn thử bắt đầu ở mặt phẳng nền khô cách điểm bắt roi tối đa **3,8 m**; khoảng hở đi lại tối thiểu **2,0 m**. Giữ khe ít nhất **120 tick** mô phỏng (60 Hz); [Kane nền](../../../game/characters/data/ronin.tres) là 4,6 m/s trước gia tốc. Phải đo **từ lúc nhận ra dấu** bằng di chuyển thường. Nếu thời gian tiếp cận thực + biên phản ứng vượt cửa, chỉnh đường/giờ trước khi tăng sức nhân vật. Điểm khởi đầu mà route thực rải xa hơn phải được đo riêng. Không dùng giới hạn này để tự đánh dấu PASS.

1. Hai tín hiệu cùng lúc: **một cung vòng bị khuyết hẳn** (người có đường xuyên) và **đường roi căng có tay người ở cuối**. Có vệt gợn cắt ngang giúp đọc hướng trong camera isometric. Lối giả là cung khép kín cổ tay cầm kiếm lính; không chỉ đỏ so với xanh. Khi mở cửa ở phía kia, cả khe, roi và Kagari phải cùng phía. Chụp được cả đầu lẫn đích, không bắt đọc chữ “đi trái/phải”.
2. Sự kiện thoát phát từ việc Kane đi từ trong ra qua phần khe **và** đi vào vùng bắt roi, cả hai do hình học thực; không chấp nhận một nút thoại từ xa hay chỉ hết timer. Dùng đoạn di chuyển giữa hai tick khi thử với dash để không xuyên qua hai mặt phẳng. Di chuyển hơn một tick quanh đường vòng vẫn hợp lệ. Khi đã bắt roi thì không nhận thêm một lần thoát vì còn đứng trong cùng vùng.
3. Nhịp thử hỏng phục hồi vị trí **cục bộ/sân an toàn**, xóa vệt/tên của nhịp cũ, không rút ngắn cửa sau hoặc quay về intro. Pause dừng nhịp, Continue không cần giữ nút đang bấm ở phiên trước. Không đổi `Engine.time_scale`, không thêm action hay skill điểm, không sử dụng lại lệnh Pull-damage lên boss.
4. Nếu dựng ảnh vọng theo ý định đòn của Kane, nhớ tối đa **một** đòn hợp lệ kèm vị trí/hướng vào lúc đánh; không ghi mọi input rác. Telegraph → phát lại một lần → hết. Đòn sau nhận nhịp sau theo luật ổn định. Không gọi lại Player/action runner thật, không sinh một nhân vật có túi đồ, máu, thưởng hoặc ghi điểm của Kane. Việc đúng/sai về chỗ đứng phải còn nhìn được cả khi tắt SFX.

## Lời và điều kiện phát

API `Story.lines(beat: StringName) -> Array[Dictionary]`, mỗi hàng có `speaker` + `text`; ID lạ trả rỗng. Dùng [AshCampaignSubtitles](../../../game/campaign/subtitles.gd); nếu còn telegraph, chờ kết thúc rồi mới bắt đầu câu, không để hai người cùng nói.

| beat | Sự kiện gameplay/presentation |
|---|---|
| `shore` | Khi có thể nhìn tay thật và bóng: Kagari chỉ hai thanh khác nhau; Kane nói thanh kiếm lính cũ đã gãy ở Veyr nhưng trong nước nó còn nguyên mũi. Không khẳng định người chơi đã xoay/chém nếu họ vẫn đứng yên. |
| `tower` | Trước nhịp Veyr đầu tiên, Nerissa đề nghị ở lại khi chưa ai ngã xuống. Khoảng yên này không khóa điều khiển. |
| `wrong_step` | Nhịp hỏng lần đầu: **Nerissa**, không phải HUD hay Kagari, gọi anh trở về hàng. Không lặp thoại qua mỗi lần thử hỏng. |
| `true_step` | Khi Kane **đã tiếp cận đầu roi**: lần đầu Kagari mời anh tự nắm tay, không lôi anh khỏi nơi an toàn bất kể input. |
| `boss_open` | Ra được bờ thật, mặt nạ có thể bị đánh. Không phát do Enter hoặc đồng hồ. Có thể trì hoãn câu dưới đòn boss. |
| `yield` | Sau khuất phục thật: Nerissa nhắc ngôi nhà dưới tháp chìm; cô nhớ chính xác bậu cửa cao tới đâu. Đây là nét đời sống mới, không xác nhận ai chết ở ngôi nhà. |
| `ending` | Mặt nạ nằm cạnh ấn V. Kagari mỏi rời, Kane kéo **tay còn lại của cô** lên vai mình, đảo vai so với ở trong vòng. |
| `root_hook` | Nước gợn ngược độ dốc về rễ đen; chỉ hướng VI, chưa mở VI khi chương còn chưa qua gate. |

## Lưu, đề phòng đếm sai và chi phí hình

- **Hợp đồng, không ấn định định dạng save:** V hiện cho lưu IV hợp lệ được kế thừa sau bàn giao/ending. Lúc đi qua bờ và mở cầu có mốc khôi phục; đang trong vòng mà thoát bằng menu, tiếp tục tại mốc cục bộ đã lưu, **không tự thoát vòng**. Thử lại không ghi lại kẻ đã hạ ở bờ/tháp, không thu thêm vật phẩm. Chỉ tín hiệu khuất phục Nerissa sau hành động hợp lệ của Kane mới ghi `V + ending pending`; xem/skip chỉ xác nhận ending. Ghi thất bại phải giữ trạng thái cũ hoặc chờ ghi lại, không báo đã có V. Không sửa ngược save III/IV hay Lab. Phân biệt dấu “đã qua màn trong lượt này” với entitlement bền.
- **Nguồn có sẵn:** [B05A](../../../image/frames/b05/AR1_B05A_r01.webp) bờ, kiếm sai; [B05B](../../../image/frames/b05/AR1_B05B_r01.webp) khe và roi; [B05C](../../../image/frames/b05/AR1_B05C_r01.webp) Kane đỡ Kagari, mặt nạ và ấn. Cả ba là bản r01 trong manifest và đã khớp SHA nguồn. Chỉ chép vào runtime những ảnh thật sự dùng; plate minh họa không được thay hành động đi tới tay Kagari. Không yêu cầu dựng phim, giọng hay nhạc mới cho phép thử.

## Gate chơi từ menu (chưa chạy ở commit thiết kế)

| Phép thử | Quan sát bắt buộc |
|---|---|
| Save sạch hoặc chỉ có III; IV đã bỏ dở; IV thực sự được hoàn tất | V không tự hiện vì số boss trong túi hoặc mở thẳng scene. Sau IV đi được qua **cả Campaign menu và Results**, giữ kit Kane. |
| Seed A: đứng trong vòng, đánh hình sai hai nhịp, rồi **đi bộ** tìm tay Kagari; Seed B: cửa ở phía đối diện | Hai lần hỏng chỉ lặp nhịp, không ghi V hoặc đánh tụt máu boss qua bóng. Ghi tick mở, bắt roi, khoảng cách, bên khe và số vòng. Cả hai phía đi bộ được; xác nhận khi chọn sai hướng trên cùng seed. |
| Sau khi ra được, bỏ lỡ/đánh hụt một cửa, sau đó thắng do đòn trúng thật | Còn nhịp để thử, không credit do timeout/Skip. Một ấn V qua retry và replay; trước/giữa/sau ending có ba kết quả Continue đúng. |
| F5 → menu → combat tới khuất phục, quay lại từ tiến trình mới; ít nhất ba seed gate, không dịch chuyển, không gán HP/ấn | Lưu seed, input bot, win/loss, thời gian, bản Low/High, SHA; tách số đo chương khỏi giờ đi lại trước chương. Ảnh 720p/1080p từ camera người chơi thấy **vũ khí sai, khe, tay/roi và mặt nạ dựa vào hình**, chứ không chỉ câu thoại. So save trước và Lab; human/tay cầm thật chưa thử thì ghi NOT_RUN. |
