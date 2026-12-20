# ASH REQUIEM • Từ Combat Lab đến Vương miện tro tàn

**Bản đối chiếu 01 · 21/12/2026 · Có tiết lộ kết thúc.** [Mở bản HTML sau khi tải repo](index.html) · [Dot bắt đầu ở đây](../../image/README.md) · [Dựng intro](../../image/INTRO.md)

**Quyết định quan trọng nhất** là giữ Combat Lab làm nơi thử nhân vật và dành một đường vào riêng cho truyện. Người chơi chỉ điều khiển Kane. Kagari phải cho người chơi nếm trải sức mạnh của cô trước khi họ có thể trông cậy vào nó.

Đối chiếu [main v0.8.3 · 1da1aa3](https://github.com/rua-den/ash-requiem/tree/1da1aa3d4bc49f9320dd92d114df20474c33eed7) với bản truyện Kane đã sửa. “Hiện có” chỉ nói về code, dữ liệu và hình menu ở mốc này. Máy Windows của chủ dự án có thể đang chạy build khác. Không suy từ tên branch, model trong Asset Lab hay ảnh ý tưởng ra tính năng đã phát hành. Tài liệu này không thay charter, không bật Story và không gắn phim vào game.

## 01 · Những điều phải giữ

- **Chủ dự án đã chốt** — Kane chính là kẻ vô danh. Tur là quỷ cứu anh, trao kiếm có thể giết thần lẫn quỷ, sức bền, Ma Nhãn và tuyệt kỹ. Kane đánh bại Kagari quỷ rồi hồi sinh cô thành người. Cô đồng hành, dùng roi, cung và ngưng đọng một vùng thời gian. Tám Đại Quỷ Vương đứng trước Chúa Quỷ. Kane giành ngai để chấm dứt chiến tranh.
- **Bản dựng đề xuất** — Kagari giữ ấn II, Malachar là trận thứ chín. R34 là mẫu người cho điện ảnh. Veyr là cửa ngõ kinh thành cháy để tận dụng cảnh Lab. Tên, ngoại hình Boss mới, mã K-ANE-0731, lời thoại, thông số và kết cục của Tur còn có thể duyệt lại. Ashcroft chỉ tồn tại trong tên kỹ thuật của skin.
- **Điểm kết phần I** — đóng đường đưa quân lên mặt đất, tháo lệnh chiến đấu tại Nôi, cho cả hai bên rút người bị thương. Không tuyên bố đã tiêu diệt Thiên Giới. Việc Trời phản sau vài năm để riêng cho ý tưởng phần II, không có cảnh sau credit trong đợt này.

## 02 · Đối chiếu từng hệ thống

| Ưu tiên / bằng chứng trong repo | Hiện có | Nếu bê nguyên vào truyện | Thay đổi và tiêu chí đạt |
|---|---|---|---|
| P0 · [menu](../../game/ui/main_menu.gd#L148) và [khởi tạo](../../game/playtest/playtest_arena.gd#L164) | Lab chọn fighter, nạp loadout đã lưu và nhân vật được chọn | Có thể cho Kagari cầm cung gặp chính mình ở Vườn | Tạo ngữ cảnh Story trước khi spawn. Ép Kane và kiếm theo chương trong bộ nhớ. Từ Lab đang chọn Kagari, vào Story rồi về Lab phải còn đúng skin và hai slot cũ. |
| P0 · [Kane](../../game/characters/data/ronin.tres) và [registry](../../game/characters/character_registry.gd) | ID ronin, ashcroft_plate, hiệp sĩ rời kinh thành, 120 HP, ba né, Stilled Breath, active trống | Lời thề với vương miện khiến người xem nghĩ Kane từng là hiệp sĩ hoàng gia | Giữ ID. Viết mô tả riêng theo tiến độ, mở đầu chỉ thấy mã số, cận giáp giống quân đoàn. Sau Veyr để anh tự chọn tên. Kiểm tra tên UI, phụ đề và save cũ. |
| P0 · [Kagari](../../game/characters/data/kagari.tres) | Học việc đào huyệt, 80 HP, playable sẵn, mặc định Silver Hood | Sai xuất thân và lộ hình người trước trận II | Ghi rõ tiểu sử Lab là biến thể thử. Truyện dùng ba trạng thái chưa gặp, đối địch, đồng hành và một mốc tái sinh. Không dùng unlocked_by_default cho đồng minh. |
| P0 · [vũ khí](../../game/weapons/framework/weapon_registry.gd) | Katana, găng, song đao, roi xích, cung. Mặc định katana và găng | Một cú đổi slot có thể làm biến mất Requiem. Đổi mesh đại kiếm trên hitbox katana dễ chém hụt giả | Cho kiếm lính gãy ở I07. Requiem chỉ sang tay ở I10. Trước khi khóa tầm đánh, so vệt chém và điểm trúng ở 8 hướng, trên đất và trên không. Giữ đổi vũ khí tự do cho Lab. |
| P0 · [coach và kết trận](../../game/playtest/playtest_arena.gd#L210) | intro_seen phục vụ hướng dẫn, thắng/thua dẫn tới kết quả | Bỏ qua hướng dẫn có thể vô tình mất phim hoặc xem lại được thưởng lần hai | Tách cờ xem phim, mốc hoàn thành trận và checkpoint. Skip chỉ kết thúc trình chiếu. Replay, retry, thoát giữa cảnh đều phải khôi phục cùng trạng thái chơi. |
| P1 · [ba wave](../../game/playtest/encounter/combat_lab.tres) và [spawn](../../game/playtest/arena_waves.gd#L52) | 3 lính, 4 lính + 2 pháp sư, 1 elite + 2 lính theo dữ liệu gốc. Loại lạ có đường rơi về grunt | Thắng elite bị hiểu nhầm thành thắng Varkhan | Dùng wave làm tiền đồn. Boss có ID, phase và tín hiệu kết thúc riêng. ID sai phải báo lỗi khi kiểm dữ liệu. Không phát ấn nếu dọn sạch lính hoặc rơi khỏi sàn. |
| P1 · [kinh tế lượt chơi](../../game/playtest/arena_run_settlement.gd) | Có điểm phong cách, Vow, hồ sơ, Cinders và Mastery theo cờ | Hút soul, thua hoặc bỏ Endless có thể bị hiểu là tiến truyện | Ma Ấn là tập ID duy nhất, độc lập tiền và điểm. Tắt ghi hồ sơ Lab từ Story. Chỉ mở ngai khi đủ đúng tám ID. |
| P1 · [kit Kane](../../game/characters/kits/ronin_kit.gd) | Issen kéo dài slow-motion toàn cảnh ở 0,25× trong 0,75 giây thực | Dễ lẫn sức bền Tur với ngưng giờ Kagari | Giữ phản đòn là kỹ năng Kane. Khi Tur cứu mạng, phát một nhịp tim riêng. Kiểm tra chết, pause, retry giữa Issen đều trả tốc độ đúng. |
| P1 · [kit Kagari](../../game/characters/kits/kagari_kit.gd) và [status](../../game/combat/status/enemy_status.gd) | Ward 3,2 m, 6 s, hồi 9 s, giảm tốc 50%, parry hồi 10 HP và kéo dài 1,5 s. Code gọi set_external_slow, có sàn 0,15 | Đặt slow bằng 0 vẫn có chuyển động. Mũi tên ngoài hệ status có thể tiếp tục bay | Dùng ranh giới Ward để thử. Thêm trạng thái đóng băng cục bộ với luật đạn riêng. Không sửa sàn slow chung. Test bảng 04. |
| P1 · [roi](../../game/weapons/chain_whip/chain_whip.tres) và [cung](../../game/weapons/bow/bow_shooter.gd) | Có tài nguyên và đường tấn công cho người chơi | Copy controller sẽ tranh input, mục tiêu, credit và camera với Kane | Tái sử dụng action, rig, đầu đạn. AI chỉ chọn ý định. Thử 60 giây không input, Kagari hỗ trợ nhưng không tự kết liễu Boss theo kịch bản. |
| P2 · [đấu trường](../../game/env/arena_environment.gd) | Sàn 24 × 24, đá lạnh, vòm gãy, cờ rách, lò than, trăng lửa. Trang trí ngoài sàn | Vẽ tám map cầu kỳ ngay khiến cảnh phim hứa nhiều hơn gameplay | Thử một cổng, một vòng sàn, một hướng sáng ở cuối phim và đầu combat. Khi thu nhỏ vẫn thấy kiếm, hướng nguy hiểm và mép vùng thời gian. |

## 03 · Cách kể qua điều người chơi làm

**Veyr.** Gương mặt Kane lẫn trong hàng giáp giống nhau. Mệnh lệnh giữ tuyến vẫn vang khi vòng thánh quang khép quanh cả hai phe. Cú đánh hủy diệt nên ở phim để tránh bắt người chơi thua một trận tưởng là có thể thắng. Bản intro thử đã kể cả Veyr. Nếu sau này Veyr chơi được, tách sau I02 và trước I05, thay I03–04 bằng tutorial. Không kể trận phản bội hai lần.

**Sau nhịp tim.** Ma Nhãn làm hiện dấu chân quỷ trên nền tro và một ký ức lính ở cổng. Sức bền cứu một lần tại mốc đã ghi, có dấu tiêu hao rõ. Tích Thịnh Nộ bằng phản đòn và hút hồn có rủi ro. Cho Varkhan mở giáp sau cú bổ để người chơi chủ động chọn lúc xả. Đo riêng số lần người thử tìm thấy đường, nhận ra lần cứu và dùng tuyệt kỹ đúng cửa sổ. Không phát cả ba hướng dẫn cùng một lúc.

**Tại Vườn.** Lần một, roi báo tầm bằng vệt cong dưới chân. Lần hai, tên đứng yên nhưng đầu tên vẫn chỉ hướng nguy hiểm. Lần ba, Ma Nhãn hiện đường biên trước khi thời gian dừng. Sau hồi sinh, để cùng loại mũi tên sắp trúng Kane dừng lại ở rìa vùng của Kagari. Người chơi nhận ra đồng minh từ chính quy luật đã học khi đấu cô.

**Hồi sinh.** Tách cái chết thể xác, nhận ấn, nhìn ký ức và lựa chọn của Kagari. Requiem lưu linh hồn trước khi hủy vĩnh viễn. Tur chia sức sống cho Kane một lần, Kane trao một phần ấy cho cô. Chính Kagari nắm tay, không có lời thề cưỡng phục. Đây là sự kiện duy nhất theo kịch bản. Không hiện menu ba phán quyết nếu chưa hỗ trợ các nhánh. Dùng tiếng tim I12 lặp lại ở R04.

**Ngai vàng.** Lúc đầu người chơi nghe “Giữ vị trí”. Cuối game hãy để họ tự kích hoạt lệnh “Rút quân” sau khi thắng Malachar. Cắt về đúng góc Veyr, lần này hai phía khiêng người bị thương. Nôi mở khóa từ bên trong. Cảnh quả táo chứng minh cả hai đã có một ngày không cần chiến đấu.

## 04 · Quy tắc dễ gây lỗi khi chuyển sang Story

Đây là thiết kế thử nghiệm. Giữ [hợp đồng combat](../GAMEPLAY_CONTRACT.md) và [kiến trúc](../ARCHITECTURE.md) của Lab. Simulation quyết định trúng, chết và trạng thái. Phim, tiếng nói và hiệu ứng chỉ đọc kết quả.

| Trường hợp | Cách thử và kết quả bắt buộc |
|---|---|
| Hai đồng hồ | Thử vùng 5 m, 180 tick ở 60 Hz, hồi 1.500 tick. Issen giữa vùng có thể kéo dài giây thực nhưng không thay số tick. Pause dừng cả hạn và hồi. Chỉ hệ Issen quản lý tốc độ toàn cảnh. |
| Kháng và ranh giới | Quái thường khóa di chuyển, windup và active mới. Elite còn 20% tốc, Boss còn 60% ở phase cho phép. Kẻ ngoài vòng vẫn chạy. Hai nguồn slow cùng lúc, xóa một nguồn phải giữ nguồn kia. Reset pool không còn hiệu ứng cũ. |
| Đạn và sát thương | Đạn địch cắt rìa dừng tại giao điểm, giữ vận tốc và TTL. Đạn Kagari đi qua khi hỗ trợ. Thử phát nhanh xuyên cả đường kính trong một tick. Bản thử tính HP ngay, dồn hiệu ứng vỡ khi hết vùng. Nếu muốn dồn cả HP, phải thêm hàng đợi theo attack ID trước khi quảng bá. |
| AI đồng hành | Ưu tiên lệnh vùng, kế đó kéo lính sắp đánh Kane, còn lại bắn từ cánh xa. Không kéo Boss, không hất mục tiêu khỏi combo trên không. Cùng spawn và lệnh phải ra cùng target. Không khóa camera vào bạn. |
| Chuyển phe | Sau đánh bại ghi ấn II và trạng thái chờ hồi sinh cùng giao dịch. Khi tiếp tục từ đây phát lại R01–04 hoặc skip. Ghi đồng hành đúng một lần trước khi trả điều khiển. Thử đóng game ở mỗi mốc, không có hai Kagari hoặc mất ấn. |
| Cửa cuối | Giảm HP Malachar tới mốc cuối chỉ mở cửa sổ kết hợp. Người chơi vẫn thực hiện nhát kết. Thử trượt, retry và bỏ phim. Lệnh rút quân chỉ phát sau chiến thắng hợp lệ, không gắn vào sự kiện hết video. |

## 05 · Chương, phần thưởng và nhịp chuyển

| Mốc | Câu hỏi hoặc hành động | Hình ảnh đưa sang mốc kế |
|---|---|---|
| I01–12, P01–02 · Veyr | Ai đã giết quân đoàn? Tur trao Requiem. Kane tự chọn tên, biết cần tám ấn. | Vòng khóa thành đường nét Ma Nhãn ở cổng. |
| B01 · Varkhan | Đọc cú bổ và phá thế. Hắn hạ cờ trao ấn I. | Tro bay dừng giữa không trung. |
| B02, R01–05 · Kagari | Né roi, đọc tên treo, vượt vùng. Ấn II và một sinh mệnh mới. | Nhịp tim, rồi sợi roi cứu Kane. |
| B03 · Morthis | Cắt sợi điều khiển xác lính hai phe. Lấy ấn III. | Xích rơi vào lò. |
| B04 · Bragor | Phá từng mảng giáp. Vết khắc trong kiếm nối về Nôi. Ấn IV. | Thép nguội phản chiếu Veyr. |
| B05 · Nerissa | Kagari kéo Kane khỏi vòng lặp ký ức. Ấn V. | Rễ nổi dưới nước đen. |
| B06 · Gharoth | Cắt đường tiếp tế trước khi nó nuốt cả dân quỷ. Ấn VI. | Người sống chỉ đường qua bóng tối. |
| B07 · Nocthar | Ma Nhãn tìm bản thể và dấu tích sứ giả đình chiến. Ấn VII. | Vết nứt mở xuống vực. |
| B08 · Azrakar | Biết quá khứ đẫm máu của Tur. Chọn cứu kẻ đã buông vũ khí. Ấn VIII. | Tám rãnh mở, không có ấn IX. |
| F01–06, E01–05 · Malachar | Thắng người giữ kết giới, kế vị để giữ khiên cho dân khi rút quân. | Tur từ biệt. Kagari mang hai quả táo. |

## 06 · Thứ tự đáng đầu tư

1. **Ngay bây giờ** — đọc bản đối chiếu, tạo ảnh khóa ngoại hình, dựng thử I01–12 có lồng tiếng ngoài game. Cho người chưa biết truyện xem một lần. Họ cần nói được ai ra lệnh, ai cứu Kane và vì sao anh cầm kiếm.
2. **Lát cắt Veyr → ấn I** — thử vào Story từ save Lab khác nhau, checkpoint, một kỹ năng Tur mỗi nhịp, Varkhan có đòn riêng. Nếu người thử tưởng đó là elite đổi tên, sửa nhịp phá thế trước khi làm tầng sau.
3. **Vườn → trận đầu cùng Kagari** — dùng cùng màu rìa, âm roi và hướng tên ở cả hai phe. Đo người chơi có chủ động bước vào vùng của đồng minh không. Đây là mốc chứng minh game kể được câu chuyện.
4. **Chỉ khi hai mốc trên hoạt động** — áp dụng mẫu chuyển màn cho III–VIII và kết. Giữ cảnh ngắn có thể bỏ qua, cho xem lại ngoài combat. Không tăng số nhân vật điều khiển.

**Bộ kiểm tra hiện có cần giữ xanh** — playtest_ux_flow, kane_character, character, skin, weapon_switch, arena_look và arena_integration trong tests/playtest. Các bài này kiểm Lab. Những tình huống Story ở bảng 04 cần test mới khi thực thi.
