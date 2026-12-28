# Sprint 5–8 · Đồ họa toàn game

OC và Advisor chốt phạm vi từ `32e0a730`. Ưu tiên đọc được nhân vật, đòn sắp tới và đường đi trên camera thật. Giữ khả năng đổi cấu hình, không thay đổi chiến đấu, thời gian mô phỏng, dữ liệu lưu, vị trí camera hay cổng va chạm. Mục tiêu của vòng này là nâng chất lượng cảnh đang chơi trên toàn game, chưa thay mới mọi mô hình và phim.

| Sprint | Phạm vi | Cách kiểm |
| --- | --- | --- |
| 5 | Khử răng cưa theo renderer và mức cấu hình cho Lab và toàn bộ Campaign. Hoàn thiện bờ xa Aqueduct. | Kiểm tra cả đường vào chương muộn, ngân sách Low và High, xem A1 mặc định và A4 zoom 24. Cột đỡ đạn cùng tick. |
| 6 | Ánh sáng và vật liệu theo địa điểm từ I đến VIII và Throne. | So ảnh cùng camera trước và sau. Giữ màu nhận diện từng vùng, tương phản giữa nền và nhân vật, đòn báo nguy và vật thể tương tác. |
| 7 | Tập trung Combat Lab và các màn xem trước nhân vật, vũ khí. | Bớt họa tiết cạnh tranh với đòn đánh. Kiểm tra bóng, đường viền, độ rõ của vũ khí và chữ ở màn hình thực. |
| 8 | Chốt bản tích hợp và kiểm thử hồi quy. | QA độc lập, validator, toàn bộ smoke, bot Part I và Lab, ảnh so sánh, chạy gói Windows và kiểm tra nguồn tài sản. |

Ảnh kiểm chứng lưu trong `.agent-work/previews/s5-8/`. Các lượt chụp dựng cảnh để so sánh mỹ thuật được tách riêng khỏi lượt bot tự đi qua Campaign. Đo thời gian mô phỏng riêng với tốc độ hiển thị thật.

## Sprint 5 · Bờ đá và khử răng cưa

Đã tích hợp bờ đá Veyr ở `5f4ae174` và cấu hình AA ở `750a6518`, bổ sung kiểm tra cờ hiệu ứng ở `5e6d173b`. Với Compatibility, Low tắt AA, Normal dùng MSAA 2×, High 4×. Forward+ giữ cấu hình cũ. Tất cả chương áp dụng cấu hình khi mở bản đồ, kể cả vào thẳng từ chương muộn. Smoke kiểm cả ba mức và thay đổi trực tiếp.

Đối chiếu bốn lượt bot tại `.agent-work/previews/s5-8/veyr/` trên `5e6d173b` với mốc Sprint 2. Lệnh bắt buộc để tái lập có `--fixed-fps 60 --single-threaded-scene`, seed 1, Compatibility. Ở 720p và 1080p, hai chiều, toàn bộ 89 dòng log ảnh, bắn, va chạm và kết quả đều khớp. Lượt riêng của Designer từng lệch mốc va chạm A4. Khi chạy lại trên main với cùng tham số, cột chắn ở tick 2145 và 7141, ra khỏi chỗ nấp vẫn trúng ở 7397. Mép tím sau guồng nước đã được che bằng bờ đá, không thêm vật cản.

## Sprint 6 · Ánh sáng từng vùng

Tích hợp `206bdc31` và công cụ ảnh `8576ab7a`, main `c5f2fc81`. Điều chỉnh màu nguồn sáng riêng cho I–VIII và Throne. Đèn bổ sung quanh nhân vật không đổ bóng và tắt ở Low. Giữ bộ đèn sẵn có của Garden, Morthis và Nerissa. Ba smoke ánh sáng, chuyển cấu hình và bờ kênh đều đạt.

Hai thư mục `.agent-work/previews/s5-8/chapters-before/` và `chapters-after/` dùng `tests/tools/capture/campaign_gallery.gd` để dựng cùng 11 cảnh với camera game, 1280×720, Normal, Compatibility. Các dòng ghi vị trí nhân vật trên màn hình, số địch trong danh sách theo dõi và AA đều khớp. Cả 11 ảnh thay đổi màu. Đây là các tình huống dựng sẵn, tách riêng khỏi lượt đi thật của bot. Nền tối ở Nerissa và Garden vẫn cần chú ý đến độ rõ của giáp đen.

## Sprint 7 · Combat Lab, Results, thẻ nhân vật và Armory

Mốc tích hợp `e3d9507cefedd58a008919559981d5a2a43a6255`. Phần sân chiến đấu giảm hạt nhỏ, đường nứt và phản xạ của vũng nước. Viền sân, vạch khắc và kiến trúc giữ nhiều chi tiết hơn ở giữa. Ảnh kiểm chứng ở 1600×900, Effects Normal, Compatibility. Kiểm tra thêm một lượt Lab trên Forward+ bằng Vulkan. Hai renderer có độ sáng khác nhau.

Để đo mức chi tiết nhỏ, dùng ảnh sân trống, chuyển sang độ sáng 8 bit và tính RMS của phần chênh với ảnh làm mờ Gaussian bán kính 2 px. Ở ba vùng hình chữ nhật có tọa độ góc trái trên và phải dưới (510,300)–(675,480), (910,320)–(1075,500) và (690,520)–(875,730), chỉ số giảm lần lượt từ 11,72 xuống 6,21, từ 12,93 xuống 6,09 và từ 14,92 xuống 5,54. Đây là chỉ số chi tiết nền trong khung mẫu, không phải phần trăm cải thiện hiệu năng hay khả năng chơi.

Đèn bù lạnh và viền ấm giúp tách hình người khỏi nền trong Results và thẻ nhân vật. Giảm độ chói bục vũ khí, giữ màu riêng của vũ khí. Ở màn Victory, vùng (245,280)–(485,810) chứa nhân vật có độ sáng trung bình 33,7 lên 43,2 trên thang 255. Trong cả bốn ảnh Armory so sánh vũ khí trên tay và trên bục, thay đổi chỉ nằm trong ô xem trước. Các ảnh dựng cảnh có điểm số và hiệu ứng minh họa riêng.

## Sprint 8 · Kiểm tra bản tích hợp

QA độc lập đọc toàn bộ diff từ `32e0a730` đến `e3d9507c` và duyệt kỹ thuật. Lưu ý nhỏ ở `campaign_gallery.gd` là đường dẫn cha quá rộng có thể cho phép ghi log và tệp thử tạm vào nơi người chơi dùng. Luôn tạo thư mục trống mới cho từng lượt và trỏ cả ASH_GALLERY_PROFILE, APPDATA và XDG_DATA_HOME đến đúng thư mục đó. Các lượt trong báo cáo đều dùng hồ sơ riêng. Khi cải tiến công cụ, thêm tệp đánh dấu và so khớp đường dẫn hồ sơ chính xác.

Trên bản tích hợp, chạy lại 15 bước Part I từ hồ sơ trắng theo cách [Sprint 4](SPRINT_2_4.md). Đủ tám ấn, duy nhất một lệnh rút, đủ năm cảnh kết. Cả chín tệp giữ nguyên khi mở lại. Hash cuối Throne trùng Sprint 4. Đã kiểm log, cờ, JSON và hash đầu vào qua từng bước ở `.agent-work/s8-chain/`. Bot Lab katana varied seed 1 vẫn thắng ba đợt sau 152 giây mô phỏng, chịu bốn đòn và kết thúc hạng S.

Bản Windows 0.8.6 tại `build/AshRequiem-0.8.6-win64.zip`, SHA-256 `20e5cbee28ae09d4f39e97bb6ea4320a8c9bf5a0f6810864cd54a1ef7696efce`. ZIP hợp lệ, đủ 217/217 hồ sơ và hai tệp thông báo giấy phép trùng checkout. `.agent-work/Sprint5-8-Previews.zip` có 26 cặp ảnh trước và sau cùng một ảnh Lab Forward+.

Validator đạt. Bộ `python scripts/run_smokes.py --jobs 2` đạt 251/251 trong 1.166 giây, toàn bộ exit 0 và không lỗi script. Chạy tài nguyên đóng gói với `scripts/run_soak.py --pack` trong 120 giây cho mỗi chế độ. Lab qua 4 lượt, 12 lần khởi động lại và 2 lần về menu. Endless đạt 1.161 giây mô phỏng. Cả hai không có dòng lỗi. Chạy trực tiếp EXE ở chế độ headless thành công 20/20 lần. Phiên đứng yên sống sau 122 giây, bộ nhớ thường trú từ 386,9 đến 387,0 MB sau giây 30. Log tại `.agent-work/s8-pack.log`, `.agent-work/s8-exe.log`, `.agent-work/s8-smokes.log`.

Chưa đo tốc độ khung hình trên một lượt chơi thật, chưa thử máy sạch hoặc tay cầm vật lý. Đây là vòng nâng cấp đồ họa đầu tiên trên toàn game. Chưa nghiệm thu toàn bộ mỹ thuật, chưa thay toàn bộ vật liệu và mô hình, chưa phát hành.
