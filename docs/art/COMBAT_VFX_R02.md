# Ash Requiem S2 · Visual Bible R02

**Prototype Issen và vùng tĩnh Kagari trước.** Sau phản hồi về PR #98, bỏ hướng phủ sáng và chồng nhiều lớp. Ở góc chơi thật, mắt phải đọc được ai vừa ra đòn, ai đang bị giữ và lúc nào có thể hành động. Dùng nền tro, đá xám và ánh ngà sẵn có của Lab, Garden và Morthis. Dành sắc đỏ đặc cho sát thương, vàng hổ phách cho Kagari đồng đội và một nét thép ngà cho Issen. Giữ HUD, dáng nhân vật và báo đòn địch nhìn rõ ngay cả khi tắt tiếng và giảm hiệu ứng.

## A. Issen · một nhát, một điểm chạm

| Nhịp | Thiết kế |
| --- | --- |
| Trước chạm | Giữ cue từ địch và tư thế lao của người chơi. True lướt xuyên mục tiêu, Deflect giữ nhịp Perfect Guard rồi mới trả đòn. Dùng cue Perfect Guard sẵn có. |
| Chạm | True có một nét chém thuôn hai đầu theo đường lướt, qua điểm chạm. Deflect có nét ngắn ở phía người chơi tiếp cận, với cụm tia nhỏ bật ra từ điểm chạm. Giữ khe sáng nhỏ ở tâm rồi nhường chỗ cho phản ứng của địch. Vesper là mẫu đầu. |
| Tan | Nét chính đạt đỉnh trong 1–2 frame và tắt trong 8 frame ở bản quay 60 fps. Tối đa 6 hạt dư mỗi hit, tan trong 12 frame. Chain lặp đúng nhịp từng hit, thay nét cũ khi chồng nhau. |

Đọc tín hiệu `issen_performed(kind, target)` sau khi đòn tới đích và `issen_chain(count, kind, target)` cho mắt xích, gom theo cùng đòn để chỉ phát một lần. Chốt vị trí ngay khi nhận tín hiệu, kiểm tra vòng đời của mục tiêu tái sử dụng và dọn FX khi đổi cảnh hoặc Retry. Hủy đường lướt, Deflect bị từ chối và Perfect Guard đứng riêng đều cho 0 nét Issen. Xem [player.gd](../../game/player/player.gd) và [chuỗi Deflect](../../tests/playtest/issen_deflect_sequence_smoke.gd).

Tận dụng flare `on_issen` của [Vesper](../../game/weapons/katana/katana_rig.gd), tiếng `issen_ring` và [xung camera hiện có](../../game/vfx/feedback/rumble_presenter.gd). Cắt bớt lớp trùng nếu cùng cạnh tranh với nét chính. Tránh xung camera thứ hai, flash toàn màn hình, đổi zoom và dư ảnh nối chuỗi. Chỉ đọc kết quả combat, dùng nhịp render cho vệt trang trí và giữ quyền điều khiển slow-mo hiện hành ở player.

## B. Kagari · thấy biên, thấy vật bị giữ, thấy lúc nhả

Dựng trên `AshGardenStillZone.phase_changed` và trạng thái giữ thật của đạn/thân. Bám đúng tâm và bán kính tài nguyên, giữ mặt sàn xuyên qua lớp nhuộm. **WARN** là biên nét đứt đang thành hình. **ACTIVE** là biên liền có đường ngà phía trong, mũi đạn treo giữ nguyên hướng, thân bị giữ có viền mảnh. **CRACK** tách biên thành mảnh tĩnh rồi tắt, giữ lời báo nhả tại từng vật. **DONE** dọn dấu ngay. Tránh vòm đặc, rung máy, đổi tông cả cảnh và đợt nhấp nháy mới. [StillZone](../../game/campaign/garden/rules/still_zone.gd)

| Cảnh thật | Cách đọc trạng thái |
| --- | --- |
| Garden, Kagari quỷ ở sân đài phun nước | Giữ viền đỏ mảnh với nét ngà phía trong, khe vàng 40° quét theo `gap_direction` và làn sát thương đỏ đặc. Vùng 5 m, WARN/ACTIVE/CRACK 48/180/45 tick logic. Đạn treo báo trước rồi bay tiếp khi hết CRACK. Kane vẫn di chuyển. [Tuning](../../game/campaign/garden/rules/still_zone_boss.tres) |
| Morthis, Kagari đồng đội tại 10c | Giữ hổ phách/ngà trên đá tro, biên kín. Vùng 5 m, 24/180/24 tick logic. Chỉ tô viền thân thực sự bị giữ, Elite vẫn đi ở 0,2×. Khi CRACK bắt đầu, thân được thả và đạn treo tắt tại chỗ. [Tuning](../../game/campaign/morthis/companion/companion_zone.tres) · [Look](../../game/campaign/morthis/companion/companion_look.tres) |
| Lab, Kagari chơi được | Sigil Ward là đối chứng. Địch trong 3,2 m chạy ở 0,5× trong 6 giây cơ bản. Dùng hình dấu ấn riêng, tránh nét giữ đạn và viền thân đứng yên. [KagariKit](../../game/characters/kits/kagari_kit.gd) |

## Capture và tiêu chí qua vòng

1. **A/B baseline main `310db25` và R02.** Cùng seed, input, vị trí, setting và profile cô lập. Vào Lab ở PLAY thật với `intro_seen = true`, Garden và Morthis qua Campaign. Bot kích hoạt từ input, ghi đòn và phase từ gameplay. Dùng `AshCombatCamera` trực giao, 1280×720, zoom mặc định 16,5 là khung chính và kiểm tra hai đầu 5/24. Ưu tiên Low + shake 0 và High + shake 100 cho cụm đông, mục tiêu mép màn hình và nền sáng/tối. [Camera](../../game/camera/combat_camera.gd)
2. **Bằng chứng theo nhịp.** Lưu PNG toàn khung và clip 60 fps có HUD tại `.agent-work/previews/combat-vfx-r02/`. Issen gồm True, Deflect, Chain ≥2, elite còn sống và một lần hủy, chụp trước chạm, frame đỉnh và hết vệt. Kagari gồm WARN, ACTIVE có đạn hoặc thân giữ, CRACK và DONE; một cảnh cùng Issen hoặc cùng báo đòn địch. Gửi chủ dự án cặp clip A/B và dải frame có ghi zoom, setting, event tick và frame.
3. **Đo và chặn lỗi.** Trong clip 60 fps, nét Issen khởi phát trong vòng một frame ở hit đã xác nhận, rộng 2–5 px tại zoom 16,5 và đạt ≥2 px ở zoom 24. Biên ACTIVE đạt ≥2 px ở phần không khuất tại zoom 24, tâm và mép vẽ khớp bán kính gameplay với sai số ≤0,1 m. Đo ảnh cùng frame và pose, lớp mới làm tăng độ sáng chuẩn hóa ≥0,20 trên tối đa 2% viewport mỗi frame. Ở Low, lối thoát vàng và làn sát thương vẫn phân biệt được khi xem xám nhờ khe, vị trí nét ngà và phần tô đặc. Log A/B khớp thứ tự, tick hit/phase, số hit, HP và kết quả thả đạn. Chạy ba lần cảnh đông cùng máy/renderer và ghi GPU p95, ngân sách tăng ≤0,5 ms so với baseline.
4. **Retest Linux.** Sau mỗi lần giảm lớp, độ sáng hoặc thời lượng, quay lại cùng ca khó và đo lại. Chạy `issen_real`, `issen_deflect_sequence`, `issen_chain_arena`, `issen_simulation_clock`, `garden_boss`, `campaign_screen`, `companion` và `morthis_real`. Thử pause, Retry, chết/đổi cảnh và mục tiêu tái sử dụng để bắt vệt sót. Dùng bot Lab/Garden/Morthis kiểm tra trong mode thật rồi chạy validate và toàn bộ smoke suite. Ghi riêng số liệu bot và duyệt hình của chủ dự án.

**Heavy slam boss để vòng sau.** Mở khi hai prototype qua đo và chủ dự án duyệt A/B. Khi đó đi từ pose lấy đà → tiếp đất → bụi mặt sàn bám vùng tác động; giữ biên nguy hiểm nhìn được suốt nhịp và ưu tiên tiếng trầm, bụi thấp cùng một xung camera vừa đủ.
