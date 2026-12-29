# R03 • Đường đi ở Veyr, Garden và Morthis

**Bản thiết kế, không phải biên bản PASS.** Đối chiếu 15 góc [concept R02](../r02/concept/) với [15 ảnh chơi thật](../r02/gameplay/) và layout của [Veyr](../../../../game/campaign/veyr/terrain/layout.gd), [Garden](../../../../game/campaign/garden/terrain/layout.gd), [Morthis](../../../../game/campaign/morthis/terrain/layout.gd). Nền đối chứng: `2e91e88`; mốc nhận bàn giao: `de1e37d`. Hình khối phải đọc được từ chân Kane, không phải nhờ đổi góc máy, thêm đá vụn hay vẽ vạch chỉ đường.

## Quy ước

- Đơn vị mét, tọa độ local `(x,y,z)`; đi về bắc là −Z. Máy quay nhìn từ +X/+Z, vì thế ưu tiên đặt công trình cao ở bờ xa; phía gần để lộ mặt cắt và khoảng trống. Giữ camera thật: yaw 45°, pitch 52°, zoom mặc định 16,5, dải 5–24; không đổi tracking, FOV hay tỉ lệ nhân vật.
- Các khoảng dưới đây là **kích thước chủ đích để blockout**, không phải số đo runtime hay yêu cầu làm lại một bộ asset. Có thể nắn từng tiết diện để vừa hitbox và dấu hiệu chiến đấu. Không thu hẹp khẩu độ cổng; giữ phần phẳng cho nhóm quái. Tăng/giảm độ cao ở **đoạn nối đi được**, không nâng một mesh trang trí khỏi collider.
- Một mép là một sự thật: mesh mặt sàn, mặt đỡ, rail/fence, giới hạn AI, trigger, spawn, chốt tời, điểm hồi sinh và waypoint phải cùng theo vị trí sau nắn. Vùng lõm phải không còn sàn đỡ ở cao độ đường. Không để hộp sàn R02 hoặc thanh cản ở vị trí cũ; không đặt vách vô hình giữa đường. Không bắt nhảy. Giữ các ID, quyền mở cửa, save, thứ tự kích hoạt, AI và luật chiến đấu.

## Veyr • bãi tro bị xẻ → hai bờ đập → sân đúc

| Chặng | Hình sàn đề xuất | Mốc cần bảo toàn |
|---|---|---|
| CP0–01a/01b–02b | Đường tro võng qua trái rồi bẻ phải vòng chân tháp đổ; dịch tim đường khoảng 2–3 m mỗi bên trong hai khúc cua, hạ một vai 1–1,5 m. Vết sạt ăn vào một bên nền, bờ đối diện mở thành túi đủ né quanh xe. Cổng phải hiện ra sau khúc cua chứ không đứng cuối một ống thẳng. | CP0/CPR, dấu chân, xe, cover, cửa vào/đường ngược. Không đổi mô hình Blender chỉ để uốn sàn; [nguồn module và vai trò blockout](../../../../game/campaign/veyr/terrain/README.md). |
| CPR–A1…A4 | Nhánh A tụt xuống kênh, men theo bờ cong. V2 cần một mũi đất và một hõm nước ăn vào khoảng 2–3 m ở phía ống xả; nhường bề rộng ở bờ đối diện để vẫn đấu được quanh trụ. Đáy nước thấp hơn mép, **không** có nền vô hình qua hõm. Nắn tuyến trở lại trước lối rẽ ngang A3 lên bánh xe. | Trụ che đạn A1/A4, T01, A3→T04/bánh xe đi và về; miệng vào sân 6,4 m. |
| CPR–B1…B4 | B leo qua vai đập thứ nhất, đổi hướng trên chiếu nghỉ rồi mới nhập cây cầu gãy. Hai bờ không song song cả chiều dài; đường tới tời và đường sau cầu lệch trục 2–4 m. Giữ một đoạn **thẳng, phẳng, kín hai mép** tại cổng cầu 4,6 m; khoảng trống/thác thật bên nhịp. | T02, hai tời theo chiều tiếp cận, cửa B, cửa shortcut 4,6 m, return và CP1. Không bắc lối tắt mới qua hai nhánh. |
| Xưởng 05a…05e | Đầu xưởng mở thành sân chữ S nông: một vai lui ra quanh bánh xe/búa, vai kia khoét xuống sát rãnh kim loại. Cho tim 05b lệch tim 05a khoảng 2–3 m, rồi trở lại trước nhánh vault. Một cạnh mẻ dài hoặc cong bao quanh lò, không rải mười cục đá lên nền chữ nhật. | CPX, lò, tời, cửa vault 5,6 m, CP2; mẻ nóng ngoài đường, không thêm sát thương. |
| Red ramp–06 | Dốc vào sân lệch trục trước khi mở ra đài Varkhan; cắt chéo hai góc khác nhau hoặc thêm một thềm bất đối xứng. Giữ giữa sân phẳng và một khoảng né rộng quanh boss; chân cờ phải đi tới được. | Cổ cửa đỏ 6 m, boss/né vòng, cờ và lượt đi ngược. Không đặt trụ mới vào đường đòn. |

## Garden • một rễ cao, một chuỗi bậc nước thấp

| Chặng | Hình sàn đề xuất | Mốc cần bảo toàn |
|---|---|---|
| 07f–07g/cổng rễ | Kéo một vạt đất về phía cổng, bờ đối diện khoét thành vũng. Đổi hướng nhẹ quanh gốc lớn, thay mặt sân chữ nhật bằng hình nêm mở dần. Rễ đứng ở phía xa; silhouette của Kane không bị cành che. | 07g, sân xe/trình tự mũi tên, cổng và M3_07G; đường nhánh N1/T05 không biến mất. |
| M4_FORK–U–pool | Rễ là **mặt cầu chơi được**. Hai đầu thấp hơn bụng rễ, với một eo ở đoạn nối và bụng rộng ở U2. Uốn một cung khỏi trục cũ khoảng 3 m; chênh giữa hai bờ rễ phải thấy được nhờ khoảng không chứ không nhờ màu tím. Giữ ~11 m tại nhóm đông/miệng U; cổ nối khoảng 7–8 m nếu không đặt combat/cửa ở đó. | U1 có hai trụ che; U1/U2/U3 có lõi phẳng. Từ đầu vào +3, lên tầng khoảng +7, trở về cửa hồ +4. Có thể lên thêm nhẹ giữa hai phòng, không làm quái trượt trên dốc. |
| M4_FORK–D–pool | D không phải bản sao U nhuộm xanh. Lòng đường thấp men theo hai bậc nước uốn trái–phải; khoét hai vỏ sò lệch pha, nới một túi đánh ở D2. Một chênh thấp khoảng 0,8–1,2 m giữa **các** bậc, nối bằng dốc đi bộ; nước thấp hơn bờ thật. Giữ cửa D rộng 9 m và túi T06. | U/D không xuyên tầng hay tấn công qua khoảng trống; không giảm bề rộng tại điểm spawn, không rơi khỏi bậc khi dash. |
| M4_POOL–08c | Hai tuyến và shortcut nhập ở thềm hồ +4. Kéo mép hồ thành một bầu và một đoạn thắt ở đối diện, nhưng giữ một lối khô giữa chốt hồ và 08d. Bệ bồn nước, vật cản, phản chiếu và đường viền phải nằm đúng cùng chân; không vẽ một mép nước có thể đi xuyên. | M4_POOL/T06, tời sáng dễ đọc, cửa shortcut cả hai đầu (4 m). Không biến hồ 08c thành giao chiến Kagari. |
| M4_STEPS–09 | Dốc nông chia thành hai nhịp, mở ra nền phẳng quanh Kagari. Mép ngoài như 3–4 cánh sen **lồi/lõm thật** có độ rộng khác nhau, không làm một vòng tròn trang trí trên sàn vuông. Thềm/hoa nước nằm ngoài lõi di chuyển; đường tới cửa bắc rõ. | 09, fountain/spire, map_exit, hai hướng né ngang/dọc và cảnh báo Still. Giữ chiều cao nước/đá của đài khớp vật cản. |

## Morthis • phố ôm tượng → hốc giếng → sân treo

| Chặng | Hình sàn đề xuất | Mốc cần bảo toàn |
|---|---|---|
| FarGate–10b–10c | Từ cửa +6, thang xuống phố. Ở 10b, mép đường ôm má của đầu tượng; 10c mở rộng thành vai đường dưới bàn tay. Đổi hướng tim ít nhất một lần thay vì xếp cả đầu và tay cạnh một hành lang thẳng. Hai cung lệch khoảng 2–4 m; một góc cạnh còn lộ vực. Đặt tượng ở bờ xa; ngõ đối diện vừa đủ cơ động. | 10b/10c, plate_688, small_bell, khoảng trống giữa người kéo dây và quái. Không nhân bản tượng/đèn để giả tăng chi tiết. |
| M5_WELL–W | Tạo **nhánh phụ đi xuống** vào hốc giếng bằng một vai đường xiên; đáy đề xuất thấp hơn đường chính 1–1,5 m. Cho nhìn thấy thành giếng từ ngã rẽ nhưng phải đi vòng vách vào. Chừa lối quay đầu trên đáy và một điểm ngắm hai nhân vật; không dùng hố chết hay buộc nhảy. | Giếng, vật cản miệng, `W`, `two_at_well`, checkpoint và rejoin cùng một hệ tọa độ; không mở lối tắt ra phía 10d. |
| 10d–10e–10f | Nhịp cầu ra khỏi landing bẻ về sườn tháp; dốc ôm móng chuông đổ, chuyển cao độ khoảng 1,5–2 m qua đoạn nối rồi hạ lại trước sân. Vùng đánh 10e/10f có lõi tương đối bằng, vùng dốc nằm giữa các nhóm. Bên vực mẻ thành từng mảng lớn, không thành lan can ống thẳng dài. | So riêng 10d/e/f khi có AI thật, plate_702, chốt vào sân. Không chuyển giá shader từ đài chuông sang lòng đường để giấu chi phí. |
| M5_COURT–10z | Đầu đường thắt rồi dãn thành một **sân nhô ra** trên vực; một cạnh vát dài và một vết sứt nông, mặt cắt sườn lộ ở camera mặc định. Neo xích ở rìa, đi **xuống/rời** khỏi mặt sàn; chừa lõi phẳng quanh 10z_center và đường né ra cả hai bên. | 4 điểm dây, khoảng chạy né của Finger Lines/Toll, last_plate, boss và seal. Không thu nhỏ vùng chiến đấu để chụp toàn bộ đài hoặc mở thủng chỗ boss giữ người. |

## 15 điểm chụp đối chứng

Mọi điểm dưới đây là **chân trên sàn, không phải transform của máy quay**. Nguồn tọa độ: [`fast.gd::VIEWS`](../r02/probes/fast.gd). Trong probe cũ, điểm gọi theo tên có thêm 0,5 m về bắc; bảng đã cộng. Cột C là vị trí **cùng tình huống**: dùng điểm đã nắn + độ lệch bên/dọc tương đương, lấy Y trên mặt đi mới. Nếu cả mép và landmark dời, dùng vị trí tương đối trên tiết diện (trái/phải theo đường); ghi **tọa độ số cuối cùng của cả A/B/C** khi chụp. Không teleport Kane lên sàn cũ bỏ đi, không dời landmark để lấy khung đẹp. V4/V5 bị đảo **caption** ở HTML R02, không đảo tệp hoặc cột số đo.

| Ảnh | R02: (x,y,z) | Điểm đặt C và dấu hiệu cần nhìn trong cùng khung |
|---|---|---|
| V1 | (3.5,0,−3) | Cạnh mốc Veyr.01a.01, 1,5 m về đông; thấy chạc cong và vai sạt, không cần nhìn toàn cổng. |
| V2 | (−16,−2,−51) | Cách A1_reverse 2 m về nam, ở tuyến chiến đấu; hõm kênh, mũi bờ và trụ cùng đọc được. |
| V3 | (16,8,−73.5) | Cổng bridge_gate, 0,5 m về bắc; thấy chỗ đổi hướng, tời/bộ cổng và thác dưới nhịp. |
| V4 | (0,12,−94) | Trước Veyr.06.01 2 m về nam; đây là **sân Varkhan**. Mép sân lệch, vùng né, bối cảnh cờ. |
| V5 | (0,8,−13) | Từ 05b đi 1 m về bắc; đây là **xưởng đúc**. Đường lệch một bên, mẻ lò/bánh xe không nuốt caster. |
| G1 | (−1,0,−112) | Ngang Garden.07g.04, lệch 3 m về tây; thử đọc lối xuyên cổng rễ và bờ thềm. |
| G2 | (−11,7,−51) | U2, 0,5 m về bắc; thấy bụng/eo rễ đang đỡ Kane với khoảng không bên dưới. |
| G3 | (10,0,−51) | D2, 0,5 m về bắc; thấy bậc nước thấp, bờ cắt khác hẳn G2 và lối tiếp sang bậc sau. |
| G4 | (0,5,−140) | Garden.09.01, 0,5 m về bắc; **đài 09** với cánh sàn, đài nước, đủ nền sạch cho cảnh báo Kagari. |
| G5 | (−3,4,−97) | Từ Garden.08c.01 lệch 3 m tây + 2 m nam; **hồ 08c** thấy chân bồn và đường vòng, không phải sân 09. |
| M1 | (−1,3.5,−20) | Từ plate_688 lệch 3,9 m đông + 0,5 m nam; đầu tượng ăn vào đường và đường vòng nhìn được. |
| M2 | (−10,2.5,−46) | Từ `well` lệch 3,3 m đông + 0,5 m bắc; ở hốc, có chân giếng **và** lối dốc trở ra. |
| M3 | (6,1,−71) | Ngang Morthis.10e.01, lệch 3 m tây; nền dốc ôm tháp chuông và khoảng đọc địch. |
| M4 | (−1.8,0,−100) | Cách 10z_center 3,8 m tây; sân treo, dấu hiệu đòn và ít nhất một mép nhô trên vực. |
| M5 | (−2,3.5,−31) | Từ 10c lệch 2 m tây + 2,5 m bắc; phố sát tay tượng nhìn ra vực. Đây không phải 10e hay lượt đánh thứ 5. |

## Cổng nghiệm thu

1. **Hình học, không chỉ lớp áo.** Ở mặc định, đối chiếu năm cặp A/C mỗi vùng; thêm ảnh blockout hoặc chế độ bỏ trang trí ở V2/V3, G2/G3 và M2/M4. Trên mỗi tuyến phải chỉ được một chỗ phải bẻ hướng, một mép rỗng thật và một chuyển cao độ đi qua được. Ở góc cận 5 / xa 24 không che thân Kane, nguồn đòn hay đường thoát liên quan; không gỡ nguyên cụm kiến trúc để lấy số nhanh hơn.
2. **Va chạm, AI, cổng.** Ray xuống tại mặt đi và ngay bên ngoài đáy hõm phải cho hai kết quả khác nhau ở cao độ sàn. Đi và dash hai chiều qua chân/đỉnh dốc, chỗ nối và mép trong cong; không kẹt, không lọt mép, không vít camera. Đi đủ Veyr A/B/shortcut/T04/vault, Garden U/D/shortcut/T06, Morthis đi giếng và trở lại; kiểm tra gate đóng không thể vòng, mở không còn cản vô hình, checkpoint/retry vẫn trả người về mặt đi. Không chỉ cho bot teleport từ nhóm này sang nhóm kia để tính pass đi bộ.
3. **Đấu thật.** So vị trí đứng/sinh, giới hạn rút lui và tầm đòn; AABB bao ngoài vùng lõm **không** được thành vùng giao chiến trên vực. Bảo toàn chỗ che đạn A1/U1, mục tiêu đứng hai tầng không đánh xuyên nhau, khu né Varkhan/Kagari/Morthis và cả bốn điểm dây. Chụp thêm ít nhất một tell thật ở sân boss; ảnh tĩnh đặt sẵn không chứng minh chiến đấu.
4. **Đo và báo đúng.** A=R02, B=chỉ tối ưu Morthis, C=R03 tích hợp. So đúng nhãn/hành động & trạng thái: M1–M5 là tên ảnh, 10d/e/f/z là nhóm combat. Không trộn combat với 30 khung hình tĩnh; ghi seed, viewport thật, preset, camera, frame times, SHA, tọa độ, A/B/B/A và A/C/C/A. Chỉ gọi thiết bị Linux đã đo; kết quả phần mềm/GPU khác nhau. [Bàn giao và điều kiện chi tiết](../DOT_R03_HANDOFF.md).
5. **Phân biệt kết luận.** Cổng kỹ thuật dùng kết quả của checkout đã tích hợp; việc chủ dự án chấp nhận hình cần gallery gameplay thật. Không dùng tấm concept hoặc bản wireframe thay gallery. Chưa đo/không chạy được ghi NOT_RUN hoặc BLOCKED.
