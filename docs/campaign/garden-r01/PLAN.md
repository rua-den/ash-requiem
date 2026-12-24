# Khu vườn tĩnh lặng · Garden R01

**Chủ dự án chốt 23/12/2026:** làm tiếp map mới từ cuối Veyr cho tới hết màn Kagari, có gì hỏng cứ sửa. Quyết định này thay câu "chưa mở nội dung mới trước P7" cho riêng phần này ([ADR-0028](../../adr/0028-campaign-to-the-kagari-stage.md)). Bốn advisor (màn chơi, boss và truyện, hình ảnh, kỹ thuật) đã mổ xẻ bản nháp; các chỗ lệch nhau do điều phối chốt.

**Trong phạm vi:** hai map mới, trận Kagari, ấn II, cảnh hồi sinh R01-R04 bỏ qua được.
**Ngoài phạm vi:** Kagari đi theo hỗ trợ (R05), Morthis trở đi, Hub, kinh tế, lồng tiếng, phim mới. T04 ở map 1 vẫn khóa. Veyr, trận 3-WAVE CHALLENGE và roster 45 quái của Veyr không đổi.

Mọi con số là điểm bắt đầu, phải đo. Cốt truyện: [story](../../story/README.md). Mẫu làm việc: [Veyr R03](../veyr-r03/README.md).

## Quyết định chung
| Chỗ lệch | Chốt |
|---|---|
| Ba map hay hai | **Hai scene.** Đài phun nước là phòng cuối của map 4, có file layout riêng để lane boss làm độc lập |
| Vùng thời gian có chạm Kane không | **Không bao giờ.** Vùng chỉ giữ đạn ở rìa và làm chậm quái thường 50%. Dạy ở map 4 và dùng ở boss phải cùng một luật, cùng một file |
| Mở rộng save Veyr hay tách | **Tách.** `garden_r01.cfg` riêng; `veyr_r03.cfg` giữ schema 1, không đổi một byte |
| Hình làm sau cùng hay trước | Thử màu sàn và dáng Kagari **trước** khi chỉnh boss; trang trí map thì sau |
| Đổi 4 quái ở map 1, 2 | **Bỏ.** Lính giáo ra mắt ở 07a, quái nổ ở 07c, từng con một |

**Đồng hồ.** Issen đặt `Engine.time_scale` 0,25: tick vật lý vẫn chạy đủ, chỉ `delta` nhỏ lại. Vùng, tên treo và boss đếm bằng `delta × 60`, không đếm tick thô. Pause dừng tất cả. Chỉ `player.gd` được ghi `time_scale`.

## Ba luật của Khu vườn
| Luật | Cơ chế | Lờ đi thì |
|---|---|---|
| **Vệt cung** | Quét thấp hình quạt trên đất. **Bước vào trong**, nhảy, né hay đỡ đều được; lùi và bước ngang vẫn trúng. Vùng trúng và hình vẽ dùng chung một hình | trúng một đòn, đỡ được |
| **Tên treo** | Đạn chạm rìa vùng thì dừng, giữ hướng và tuổi thọ. Lúc treo vô hại. Nháy 45 tick rồi bay tiếp. Không bao giờ ngắm lại | trúng trên đường bay |
| **Vùng tĩnh** | Bán kính 5 m. Rìa hiện 45-48 tick trước, chạy 180 tick, rạn 45 tick. Đòn giao rìa tính bằng quét, đạn nhanh không được xuyên qua trong một tick | đứng trên đường bay lúc rạn thì trúng, tối đa hai phát với quái thường |

Màu: **đỏ đặc là sát thương; viền đỏ mảnh, mép trong sáng là rìa thời gian, khe vàng là lối ra.** Cánh hoa và dây leo màu rượu tối, không nằm trên sàn đánh.

Quái mới duy nhất: **Chainbearer (R)**, xương cầm xích, quét cung 1,8-3,8 m. Đây là con duy nhất dạy người chơi áp sát.

**Độ cao thật.** Độ cao ở hai mục dưới là số tương đối. Khi dựng phải nâng cả map 3 thêm 4 m và cả map 4 thêm 3 m, vì `playtest_arena.gd` coi mọi thứ dưới `KILL_Y` (−3 m) là đã rơi. Không sàn nào thấp hơn −2 m.

## Map 3 · Đường tro (khoảng 120 m, 0 đến −4 m)
Đi thẳng về −Z, bắt đầu ngay ngoài sân Varkhan. Gờ đông +1,5 m là đường phụ, có N1 và rương T05. Checkpoint: lối vào, sau 07c, sau 07g. "/" là đợt sau.

G lính, C pháp sư, A sát thủ, S khiên, P lính giáo, X quái nổ, R Chainbearer. ID dạng `Garden.07a.01`.

| Nhóm | Địa hình | Quái | Dạy |
|---|---|---|---|
| 07a | đường 10 m | P | bước ngang, một mình |
| 07b | xe đổ | G P / G | bước ngang khi bị ép |
| 07c | đường trũng −2 m | X / G | bỏ chạy hoặc hất; 1 lượt đánh |
| 07d | bãi xe 14 m | A G / X | canh sườn và ngòi |
| N1 | gờ đông, tùy chọn | C P | dùng vật chắn |
| 07e | dây leo đầu tiên −4 m | R | bước vào trong cung |
| 07f | vòm gãy | R G / G | cung giữa đám đông |
| 07g | cổng vườn, sân 16 m | P R / G X | bài kiểm tra |

Trước 07e có một mũi tên treo vô hại. Sau 07f nó bay vào xe trống.

## Map 4 · Bậc thang và Đài phun nước (khoảng 130 m, −3 đến +4 m)
Sau 08b rẽ hai: hàng cột trên (+4 m, tầm nhìn) hoặc kênh cạn (−3 m, sát người). Hai đường gặp ở sân bể nước; tời ở đó mở lối tắt giữa về ngã rẽ. Đường còn lại đi từ đầu, không có trận ngược chiều. Rương T06 ở kênh. Checkpoint: lối vào, ngã rẽ, bể nước, bậc đài phun.

| Nhóm | Địa hình | Quái | Dạy |
|---|---|---|---|
| 08a | sân cổng | C | xem vùng tĩnh trước, rồi đánh; 1 lượt đánh |
| 08b | sân rẽ | C G / G | đánh ngoài đường đạn |
| U1, U2, U3 | hàng cột | C R · P C / G · A G / C | áp sát có che; làn giáo và tên treo; canh sườn khi có vùng |
| D1, D2, D3 | kênh 9 m | G / R · X G / G · R A / G | cung chỗ hẹp; dụ quái vào vùng; cung và sườn |
| 08c | bể nước 18 m | R C / G | cả ba luật |
| 08d | trước đài phun | P R / C G | bài cuối |
| 09 | đài phun, khoảng 24 m | Kagari | boss |

Vùng tĩnh chạy ở 08a, 08b, U2, U3, D2, 08c, 08d, mỗi lúc một vùng. Quái nổ chỉ chung với vùng ở D2.

**Luật dựng màn:** sàn đánh rộng ít nhất 8,6 m; quái ra trong 11 m từ vạch vào; đồ cao chỉ ở phía bắc và tây, mép nam và đông dưới 1,2 m; mọi mép rơi được có tường vô hình chỉ chặn người chơi; không đánh trên dốc.

## Trận Kagari
600 máu, chốt ở 400 và 200, một thân, một lượt đánh. Đích: người chơi lần đầu 75-120 giây. Dài nhờ luật từng phase, không nhờ máu.

| Đòn | Báo trước (tick) | Nguy hiểm | Trả lời đúng | Hở (tick) |
|---|---|---|---|---|
| P1 cung thấp | 48 | 150°, 1,4-4,8 m, 16 | ra hẳn hoặc vào trong, né, đỡ; True Issen trong 3,5 m | 60 |
| P1 cung về, từ lần hai | 48 rồi 30 | cung đảo chiều | như trên, ở trong | 75 |
| P2 tên treo | kéo 54, treo 60 | 3 làn 12 m, thả cách 18, mỗi tên 12 | bước ngang, né, đỡ, Perfect Guard rồi Deflect Issen | 66 |
| P3 vùng tĩnh | 48 | 5 tên dừng ở rìa rồi bay tiếp | ra theo khe vàng, đứng giữa các làn, hoặc tới đánh cô | 90 |

- Phase sau giữ đòn phase trước. Cung và tên cách nhau ít nhất 30 tick. Một lần Deflect xóa cả loạt tên.
- **Chốt máu:** dừng ở 400 và 200, bỏ sát thương dư. `AshElite._on_hit` trừ thẳng `receiver.health` khi mục tiêu vỡ thế, nên phải chặn cả ở đó. Tại chốt: hủy đòn, xóa tên, xóa thế, miễn sát thương 75 tick có vòng báo, rồi ra đòn đặc trưng của phase. Kane tự do. Không hất được cô.
- **Dáng quỷ:** R34 mũ đỏ, thêm hai sừng, mắt đỏ, vải tối, không sửa vật liệu dùng chung. Thử cỡ 1,0 / 1,25 / 1,4. Hình người trở lại 1,0, không sừng.
- Không dùng `KagariKit`, `BowShooter` hay controller người chơi.
- **Cắt theo thứ tự nếu quá sức:** cung về, khe di chuyển, dựng hồi sinh trong engine, lính đóng băng. **Không cắt:** vùng tĩnh, cảnh cô tự nắm tay, lưu trạng thái chờ.

## Truyện (chữ trên màn hình bằng tiếng Anh)
| Lúc | Chữ |
|---|---|
| Vào, tên dừng trước mặt Kane | KAGARI: "You can still move in my time?" |
| P2 · P3 | "Then read the arrow." · "Stay. Nothing falls here." |
| Gục | nước và cánh hoa rơi; không ghi "killed" |
| R01 | SEAL II / The garden moves again |
| R02 | KAGARI: "If I let go, they fall." |
| R03 | KANE: "Do you want to live?" Tay Kane đợi ít nhất 1 giây, **cô tự vươn tay nắm** |
| R04, hai nhịp tim | KAGARI: "Will it always do this?" |

Dùng ảnh R01-R04 có sẵn trong `image/frames/rebirth`, chép nguyên byte vào `game/campaign/plates/`, ghi SHA-256 và nguồn. Ảnh vẽ Kane đội mũ chùm lông và cầm đại kiếm, khác Kane trong game; phim mở đầu cũng vậy. Phải cho chủ dự án xem.

## Save và menu
- `game/campaign/garden/logic/` có run và kho riêng, file `garden_r01.cfg`. Mở Vườn khi save Veyr có quyền `Veyr.Seal.I` (ấn còn qua Replay), không dựa vào `outro_seen`.
- Chưa có ấn I, hoặc cờ Vườn còn tắt: menu y như hôm nay. Có rồi: màn chọn chương, Veyr và Garden, mỗi chương có Continue và Replay riêng. Mở màn chọn không xóa gì.
- Results của Veyr thêm "Continue to the Garden". **Replay chỉ đụng chương đang chơi** (`playtest_arena.gd` hiện luôn reset Veyr).
- Boss gục: một lần ghi gồm Seal II, `chapter_complete`, `rebirth_pending`. Xem xong hoặc bỏ qua: một lần ghi xóa chờ, đặt `kagari_reborn` và `companion_pending`. Tắt game ở giữa thì chỉ phát lại cảnh hồi sinh. Ghi lỗi thì ở lại và cho thử lại.
- Quái tự nổ trong Vườn: tính là đã hạ để mở nhóm, không tiêu quyền nhận soul.

## Lane
Tất cả nằm sau `CampaignBook.GARDEN_OPEN`, bật ở G10 (`ea710335`, 24/12). Mỗi lần merge game vẫn chơi được.

| Lane | Việc | Sở hữu | Cần | Xong khi | Trạng thái |
|---|---|---|---|---|---|
| G1 thử nghiệm | Kagari quỷ chạy dưới AI: thân, roi, cung; vệt cung, tên treo, vùng tĩnh trong một phòng thử | `garden/boss/`, `garden/rules/` | | ba luật có smoke; ảnh dáng và màu | xong |
| G2 save | run, kho, dữ liệu nhóm của Vườn | `garden/logic/` | | tắt và mở lại ở mọi mốc; ghi lỗi thì lùi nguyên vẹn; save Veyr không đổi byte | xong |
| G3 khớp nối | sổ chương, menu, Results, loading, log, lớp gốc của route | `campaign_book.gd`, `playtest_arena.gd`, menu, Results | | smoke Veyr xanh, không sửa; bot tính điểm y hệt; cờ tắt thì như hôm nay | xong |
| G4 khối thô | hai map và đài phun, đi được hết | `garden/terrain/` | | bot đi hết mọi đường, 0 lần rơi | xong |
| G5 route | cửa, checkpoint, nhóm quái, boss giả | `garden/route/` | G2 G3 G4 | bot tới cuối, save Veyr không đổi | xong |
| G6 quái | Chainbearer và các nhóm | `game/enemy/chainbearer/`, dữ liệu nhóm | G1 G5 | tối đa 5 quái, 2 lượt đánh; bot đánh thật 5 seed mỗi nhánh | xong; U3, D1 và 07c chưa cho thấy đòn cần dạy |
| G7 boss | ba phase, chốt máu | `garden/boss/` | G1 G4 | mỗi đòn có ca đi, né, đỡ; 9.999 sát thương vẫn dừng ở chốt | xong |
| G8 hình | sàn, vườn, nước và hoa đứng yên | `garden/art/` | G4, ảnh thử | số lệnh vẽ không quá map Veyr nặng nhất 10% | xong |
| G9 hồi sinh | R01-R04, save hai bước | `garden/rebirth/` | G2 G7 | xem, bỏ qua, mở lại cho cùng kết quả | xong |
| G10 mở | bật cờ, bot chơi từ cửa đỏ tới hết hồi sinh, bộ test, review | | tất cả | 3 seed đánh thật, không dịch chuyển | cờ đã bật `ea710335`; bot 3 seed đạt; smoke Vườn còn quá 120 giây |

G3 chạy trước "Endless theo hồi" (lane 5a trong [ENEMY_VARIETY_PLAN](../../ENEMY_VARIETY_PLAN.md)) vì cùng sửa `playtest_arena.gd`.

**Bẫy đã biết:** `encounter_field.gd:83-87` tính mọi đạn đang bay là một lượt đánh, tên đang treo phải được trừ ra. `encounter_field.gd` và `run.gd` viết cứng theo ID Veyr, nên Vườn dùng bản riêng chạy bằng dữ liệu. `map_one_art.gd`, `map_two_art.gd` không còn ai dùng. Blender 4.0.2 có sẵn trong container.

**Từ G1, cho lane sau:** điều phối tạm chọn Kagari quỷ cỡ 1,25. Sàn sáng làm nhạt vệt cung và làn tên, nên G8 giữ sàn tối vừa. G5 phải đặt `zone.enemy_provider` thì vùng mới làm chậm quái, và trừ tên treo bằng `AshGardenStillZone.is_held()`. Chưa làm: giáo của lính giáo khi gặp vùng. Smoke của Vườn đang dùng khoảng 77 trên 120 giây.

**Từ G4, cho lane sau:** chưa có cổng chắn; G5 phải chặn lối tắt tới khi dùng tời và chặn đầu ra của nhánh không chọn. Kích hoạt nhóm theo vùng chứ không chỉ theo z, vì gờ N1 trùng z với 07e và 07f, U1 trùng D1. Mọi quái cần meta `veyr_ground` bằng độ cao chỗ xuất hiện, kể cả Kagari (5,0). Smoke của Vườn hiện khoảng 105-110 trên 120 giây; G10 đo lại và cắt bớt, không tự nâng trần.

**Sửa U3 và D1 (24/12, số bot, chưa phải người chơi):** trước đó sát thủ U3 và Chainbearer D1 chết trước khi ra đòn ở cả 10/10 lượt đo. Chỉ đổi đợt và chỗ đứng: U3 là sát thủ (góc trong cùng phía tây) và lính (gần vạch vào, phía đông) cách nhau hơn 8 m, pháp sư ra đợt sau; D1 là lính trước, Chainbearer một mình đợt sau, chỗ đứng lùi sâu hơn. Đo lại: cả hai ra đòn 10/10. 07c giữ nguyên: bot hạ quái nổ khi ngòi mới cháy khoảng một nửa (0,62 trên 1,2 giây), đó là một cách trả lời đúng.

**Kiểm đòn dạy (24/12, `garden_teach_smoke`, không phải người chơi):** trong phòng thật, Kane đứng yên bị trúng ở cả 07a, 07c, U3, D1; lùi lại cũng trúng ở 07a và D1; bước ngang (07a) và bước vào trong (D1) thì thoát. Smoke Vườn cộng lại khoảng 50 giây trên Linux.

**Từ G6a:** Chainbearer báo trước 36 tick, vì ở 48 tick đi lùi cũng thoát. Bot ở 250-350 ms: bước vào, nhảy, đỡ đều thoát; đi lùi và bước ngang trúng; né lùi thoát, né ngang trúng. G5 phải nối loại `R`, tạo sẵn trong pool và đưa nó vào `enemy_provider` của vùng.

**Từ G3:** route của Vườn là `garden/route/garden_route.gd`, kế thừa `campaign_route.gd`; map là `map_three.tscn`, `map_four.tscn` cùng thư mục. G9 đặt `GardenChapter.rebirth_scene` và gọi `run.finish_rebirth()`. Smoke mở cờ bằng `CampaignBook.test_garden_open`, bản phát hành không dùng được cờ này.

**Từ G7:** boss phát `subdued` đúng một lần, không còn `died`. Bot chỉ đánh, không né không đỡ, vẫn thắng 10/10 trong khoảng 25 giây, vì đứng cách cô dưới 1,4 m thì cung và tên đều không tới. Điều phối thêm một đòn **ngoài plan, chủ dự án chưa duyệt**: Kane ở trong vòng đó lúc cô chọn đòn thì cô nổ quanh người (báo trước 48 tick, bán kính 2 m, 16 sát thương), lùi ra 3 m rồi mới đánh. Tắt bằng `burst_enabled = false` trong `boss/kagari_tuning.tres`. Bot không phòng thủ giờ mất 37% máu (katana) và 53% (găng), vẫn thắng hết; mốc đặt ra là 50% nên katana chưa đạt, và không tăng số chỉ để bot đạt. "Bước vào trong" sau khi thấy báo đòn vẫn phải là câu trả lời đúng.

## Ảnh cho chủ dự án duyệt, theo thứ tự
1. Một góc đài phun với ba độ sáng sàn, có Kane, xương và ba màu báo đòn.
2. Kagari quỷ ba cỡ, cùng cung, tên treo và rìa vùng; cạnh hình người.
3. Lính đóng băng đứng cạnh lính sống.
4. Hai map khối thô với màu và ánh sáng cuối.
5. Map đã trang trí.

Trong lúc chờ duyệt, lane khác vẫn chạy với phương án điều phối chọn.

## Dừng và báo khi
Phải sửa một smoke Veyr mới xanh; save Veyr đổi vì thao tác ở Vườn; bot tính điểm đổi số; boss trượt bài kiểm tra né được hai lần. Nếu phase 3 không đạt thì giữ cờ tắt, không phát bản dở.
