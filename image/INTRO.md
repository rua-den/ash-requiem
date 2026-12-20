# Dot · Dựng thử intro Veyr 72 giây

Gửi nguyên văn tài liệu này cho Dot sau khi có bộ ảnh I01–I12. Toàn bộ đường dẫn tính từ gốc repo. Đây là lệnh sản xuất, các giọng và file bên dưới là đầu ra cần tạo.

## Nhiệm vụ

Dot, hãy dựng và trả về MP4 xem ngay có thoại tiếng Việt, âm thanh hiện trường và phụ đề rời. Đọc [quy tắc ảnh](README.md), mở manifest được chỉ ở đó, lấy đúng đường dẫn và revision đang dùng của từng ID I01–I12. Ghi lại ID, revision, SHA-256 ảnh và commit nguồn trong sources.json. Chỉ dùng bộ ảnh nhất quán. Nếu thiếu ảnh, hoàn thành khóa giọng và dựng âm thanh trước, báo rõ ID thiếu, giữ bản nháp riêng. Tuyệt đối không ghép nhầm ảnh chỉ vì trùng tên.

Xuất vào `.agent-work/previews/ash-story/intro/` (ký hiệu OUT). Mọi lần dựng có thư mục riêng r01, r02… trong OUT. Giữ bản tốt gần nhất. Không sửa scene, autoload, menu, export, cờ intro_seen hoặc thêm phim vào bản game. Không đăng lên dịch vụ công cộng.

## Khóa giọng trước khi dựng

Tự chọn giọng tổng hợp gốc có quyền dùng cho game và trailer. Đọc `image/voices/lock.json` trước. Nếu đã có khóa hợp lệ, tái sử dụng. Nếu chưa có, thử ít nhất hai ứng viên mỗi chất giọng nền trên cùng câu, nghe và chấm độ rõ dấu tiếng Việt, diễn xuất, phát âm tên, tính ổn định khi đọc lại. Chọn bản tốt nhất và ghi khóa thật. Không nhái người nổi tiếng, không lưu token hoặc khóa API.

| ID cố định | Chỉ đạo diễn và âm sắc | Câu thử riêng |
|---|---|---|
| KANE | Nam trưởng thành, giọng trung trầm hơi xước, kìm đau, ngắt ngắn, vẫn nghe rõ phụ âm cuối. Càng yếu càng ít hơi, không thì thào toàn câu. | Ta muốn sống. Nhưng lần này, ta tự chọn. |
| KAGARI_D | Nữ trưởng thành, sắc lạnh, bình thản, nhấn nhẹ cuối câu. Giữ giọng khô ở giữa, thêm trễ 85 ms mức nhỏ và đuôi vang đá 1,4 giây trên đường hiệu ứng riêng. | Ngươi vẫn cử động được trong thời gian của ta sao? |
| KAGARI_H | Cùng người nói với KAGARI_D, gần micro, có hơi thở và khoảng ngạc nhiên. Bỏ vang siêu nhiên, giữ khẩu âm và cao độ tự nhiên. | Kane… tiếng đập này là tim ta sao? |
| TUR | Nam lớn tuổi, trầm dày, hiền và mệt, âm sắc gần tai, ít vang. Tránh gầm. | Ngươi có muốn sống không? |
| COMMAND | Giọng quân lệnh đều, vô cảm, băng tần radio hẹp, khác hẳn Tur. | Giữ vững vị trí. |

Hai dạng Kagari bắt buộc dùng chung model, phiên bản và speaker nền. Đọc thêm cùng câu “Kane, ngươi nghe thấy ta chứ?” ở hai dạng, đặt cạnh nhau trong voice_check.wav để kiểm tra nhận diện. Xuất riêng từng giọng khô và bản xử lý. **Không đưa lời, hình, bóng hay tiếng thở của Kagari vào intro.** Cô chỉ gặp Kane tại Khu vườn tĩnh lặng, sau Varkhan.

Nếu repo chưa có cách đọc được duyệt, dùng nhất quán Kane “Kâyn”, Kagari “Ka-ga-ri”, Tur “Tua”, Veyr “Vây”, Requiem “Ré-kwi-êm”. Phụ đề giữ tên gốc. Ghi từ điển phát âm vào khóa.

Lưu `image/voices/lock.json` theo UTF-8, có schema_version, revision, lexicon và voices keyed theo năm ID trên. Mỗi mục lưu provider, model và phiên bản chính xác, speaker_id thực, locale, seed nếu hỗ trợ, tham số diễn xuất, preset và chuỗi DSP theo thứ tự kèm giá trị, quyền sử dụng, câu test, URI bền vững cùng SHA-256 của mẫu chuẩn khô. Lưu mẫu chuẩn vào kho riêng của dự án theo quy tắc README, giữ bản nghe ở OUT. Đọc lại từ khóa trong phiên mới, đối chiếu với mẫu. Chỉ đánh dấu locked sau khi phát lại thành công. Nếu công cụ thiếu ID ổn định hoặc quyền lưu mẫu, ghi provisional cùng lý do, không tự gán ID giả. Khi đổi giọng phải tạo revision mới, giữ lịch sử và lý do. Chỉ đưa metadata an toàn vào Git, lưu thay đổi theo quy trình nhánh của README.

## Bản dựng chính xác 72 giây

Dựng 1920×1080, 16:9, 24 fps cố định. Mỗi hàng đúng 144 frame. Mốc cuối loại trừ, thời gian tính từ đầu phim. Giữ bố cục, chất liệu và màu của ảnh nguồn. Dựng theo lối truyện tranh điện ảnh, chuyển động nhỏ có chủ ý, ưu tiên cắt thẳng và nối âm. Không làm méo khuôn mặt hoặc nắn hình kiếm. Không đổi trục nhìn giữa Kane và Tur. Dùng khoảng im lặng để khán giả nghe chiến trường tắt đi.

| Ảnh | Giây | Dàn cảnh và nối cảnh | Thoại đúng nguyên văn, mốc giây tuyệt đối |
|---|---|---|---|
| I01 | 00–06 | Toàn Veyr, tiếng chân nặng chìm trong gió tro. Tiếng Tur hồi tưởng dẫn vào nhịp máy. | 01.0–05.2 · TUR · Ta đã thấy hàng vạn người như ngươi ở Veyr. |
| I02 | 06–12 | Hồi tưởng Nôi Khởi Nguyên, theo hàng buồng nuôi đồng dạng. Khớp tiếng khóa cơ khí với giáp binh sĩ. | 06.6–11.4 · TUR · Họ tạo ra các ngươi từng đợt, rồi đưa thẳng ra chiến trường. |
| I03 | 12–18 | Về lại phòng tuyến. Tìm Kane giữa những bộ giáp giống nhau. Kiếm lính tiêu chuẩn còn nguyên. | 12.6–15.3 · COMMAND · Giữ vững vị trí. Cấm rút lui. |
| I04 | 18–24 | Tín hiệu đến. Kane ngước lên, dừng âm binh khí một nhịp. | 18.5–21.2 · COMMAND · Tiếp viện đang trên đường đến. |
| I05 | 24–30 | Hé lộ thiên thần. Vòng khóa khép quanh cả hai phe, radio mất sóng. | 26.1–29.3 · KANE · Sao họ khóa cả quân mình? |
| I06 | 30–36 | Thánh quang quét qua một lần, không nhấp nháy. Cắt sạch âm chiến trường, để âm ù mảnh tan dần. | Im lặng, không VO. |
| I07 | 36–42 | Trở về tầm mắt Kane sát đất. Kiếm lính gãy, bàn tay tìm chuôi. Một hơi thở đứt. | 38.0–40.9 · KANE · Còn ai… nghe thấy tôi không? |
| I08 | 42–48 | Tiếng xích đến trước bóng Tur. Hai sừng gãy, kiếm đen còn ở tay Tur. | 43.5–46.8 · TUR · Vẫn còn một đứa sống sót à? |
| I09 | 48–54 | Giữ ánh mắt ngang nhau. Tur đợi câu trả lời giữa tiếng tro rơi. | 48.4–50.7 · TUR · Ngươi có muốn sống không? / 51.8–53.5 · KANE · Để làm gì? |
| I10 | 54–60 | Tur trao Requiem. Lưỡi đen bắt một đường sáng, Kane tự khép tay quanh chuôi. | 54.3–57.8 · TUR · Thanh kiếm này giết được cả thần lẫn quỷ. / 58.0–59.8 · TUR · Ngươi muốn gì? |
| I11 | 60–66 | Liên kết qua ngực bằng ánh sáng trong khe giáp. Thân thể Tur rã thành tro. Giọng Kane yếu nhưng dứt khoát. | 60.4–64.6 · KANE · Ta muốn cuộc chiến này kết thúc. |
| I12 | 66–72 | Tim đập ở 66.2 và 67.3. Mắt Kane mở. Cắt đen ở 69.0, hiện ASH REQUIEM đến cuối bằng chữ ghép khi dựng. | 67.4–68.8 · TUR · Vậy thì sống đi. |

Kết tại nhịp hồi sinh. Để mục tiêu tám Ma Ấn và ngai vàng cho cảnh tiếp theo. Tên phim dùng logo dự án nếu có quyền và đọc rõ, nếu không thì dùng chữ đơn sắc. Không thêm watermark, cảnh Kagari hoặc hé lộ kết thúc.

## Dựng âm, bàn giao và kiểm tra

1. Thu từng câu WAV 48 kHz 24-bit, giữ nhịp tự nhiên trong khung trên, diễn lại câu bị tràn. Lấy mốc phát âm thật để tạo SRT UTF-8, tối đa hai dòng mỗi cue. Tách hai người nói thành hai cue. Giữ phụ đề ngoài MP4 gốc.
2. Dựng stem riêng dialogue, ambience, sfx, music dài đúng 72 giây. Nhạc nền nguyên bản hoặc đã có quyền dùng, giảm 6–9 dB khi có thoại. Kiểm tra bằng loa nhỏ và tai nghe. Mix stereo khoảng −16 LUFS-I, true peak ≤ −1 dBTP. Không lấp tiếng tim bằng bass.
3. Xuất trong OUT/rNN/ với tên ash_intro_veyr_vi_rNN.mp4 (H.264 yuv420p, AAC 48 kHz stereo, faststart), cùng tên .srt, bản _sub.mp4 có phụ đề để xem nhanh, voice_check.wav, stems/, sources.json và qc.md. Ghi revision khóa giọng, nguồn âm thanh và quyền sử dụng, công cụ, tham số xuất và SHA-256 bản xem vào báo cáo.
4. Dùng ffprobe đếm frame giải mã, xác nhận 1.728 frame, đủ 72 giây, audio stereo và đúng độ phân giải. Giải mã thử toàn bộ, xem đầu/cuối mỗi cảnh, nghe lại 100% thoại. Kiểm tra không trùng hoặc thiếu ID, không có Kagari trong timeline, không có thoại cắt đầu đuôi, không lệch phụ đề. Ghi rõ PASS, FAIL hoặc chưa kiểm cho từng mục. Sửa và xuất lại nếu lỗi.
5. Trả trực tiếp bản _sub.mp4 phát được cho chủ dự án, kèm link bản sạch, SRT, voice_check.wav và tóm tắt vị trí khóa. Nếu thiếu TTS, bàn giao animatic ghi rõ thiếu VO cùng cue sheet và phần đã hoàn thành, không báo bản lồng tiếng đã xong. Nếu chỉ thiếu công cụ tạo video sinh động, dùng trình dựng timeline hoặc FFmpeg dựng từ 12 ảnh, vẫn lồng tiếng đầy đủ.
