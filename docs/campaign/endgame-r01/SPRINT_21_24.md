# Sprint 21–24 · Các cảnh còn thiếu chiều sâu

OC và Advisor đã đối chiếu ảnh bản 0.8.8 ở `.agent-work/previews/s17-20/s19-720/`. Tiếp tục yêu cầu nâng đồ họa toàn game và kể chuyện qua hành động. Giữ các quan hệ, mốc hồi sinh và quyền ra đòn của người chơi trong Phần I.

| Sprint | Cảnh cần thay đổi | Đối chiếu trong trận |
| --- | --- | --- |
| 21 · Veyr Bellfoundry | Khuôn chuông, máng đúc, vết công việc bị bỏ dở bên xưởng. Dẫn mắt về trụ đầu tiên. | Ảnh 02 và lúc núp trụ 05a, lúc búa báo đòn 05b. Không đổi vật chắn hay thời điểm né. |
| 22 · Garden Ash Road | Bờ vườn bị phủ tro, vết kéo lê dẫn đường. Giảm cạnh tranh của song chắn với lính giáo. | Ảnh 03 và cú giáo đầu. Bot bước ngang, phản công. Đọc được mũi giáo với hiệu ứng thấp. |
| 23 · Garden Terraces | Bồn cạn nhiều tầng, cánh hoa bất động ở rìa báo trước điều Kagari đang giữ. | Ảnh 04, vòng tĩnh, đầu tên treo và khe thoát khi áp sát. Kagari vẫn là đối thủ cho tới khi tự nguyện hồi sinh. |
| 24 · Nerissa | Cửa sổ chìm ở bờ khô, vạch đo chiều cao từ ký ức. Giữ chỗ cho phụ đề và thẻ Still. | Ảnh 07, tương tác ký ức, tự bước qua khe tới roi, thử lại. Người chơi điều khiển Kane kết thúc trận. |

Chụp ảnh trước và sau ở cùng camera 720p và 1080p, kiểm sau resize, chuột, phím, tay cầm mô phỏng, focus, Back, modal, phụ đề, input lọt vào trận. Ghi lại lỗi và sửa lỗi tái hiện được trong từng sprint. Chạy bot ở mode thật. Sau khi ghép, chạy lại toàn bộ hành trình đến kết thúc, QA độc lập đúng mã nguồn, validator, smoke và gói Windows mới. Giữ bản 0.8.8. Merge local từng phần, owner tự push.

## Kết quả 0.8.9

Bản tích hợp `9c7eb91e0b446d336dd4db11b7444d4ce533704b`, nền `22b7f727`. QA độc lập đọc diff và đối chiếu ảnh, không phát hiện lỗi chặn. Các thay đổi kể chuyện qua cảnh vật. Giữ nguyên thoại, va chạm, thời điểm đòn và quyền điều khiển.

- **S21 · `4ac9a3b5`.** Khuôn chuông, máng đúc nguội và dụng cụ bỏ dở. Kiểm tra 05a sau trụ, 05b lúc báo đòn và va đập ở 720p và 1080p. Kiểm tra tập trung 8/8. Bot đi hai bản đồ Veyr trong 11258 tick, không chết.
- **S22 · `181e3df8`.** Vệt kéo trong tro và song chắn dịu hơn ở 07a. Kiểm tra 6/6. Quan sát đòn giáo thật ở mức hiệu ứng thấp. Bài kiểm tra bước ngang và lượt bot thực chiến là hai phép kiểm riêng. Bot từ 07a sang 07b còn 120 HP.
- **S23 · `3b37ac21`.** Bồn cạn và cánh hoa đứng yên ở rìa sân. Kiểm tra 13/13. Đạn pháp sư thật dừng tại vòng tĩnh. Ảnh riêng mũi tên dùng đạn dàn sẵn để kiểm độ rõ. Bot thắng Garden sau 259,8 giây mô phỏng, không chết.
- **S24 · `7b421d0c`.** Mặt tiền chìm, vệt thủy triều và dấu chiều cao. Phím G mở ký ức, khe đổi phía sau khi thử lại. Phụ đề không chạm thẻ Still khi thu từ 1920×1080 xuống 960×540 rồi mở rộng lại. Kiểm tra 7/7. Bot vào chương VI sau 1811 tick.

### Kiểm chứng bản ghép

- 253/253 smoke đạt trong 1005 giây với hai job. Kiểm tra chuột, bàn phím, pad mô phỏng, resize, Back, focus và input khi tạm dừng. So ảnh 12 màn hình mỗi cỡ. Lượt chụp nhánh S22 từng gặp lỗi tải ở chương IV sau khi dọn tệp import sớm. Lượt tích hợp đã chạy lại đủ 11 cảnh ở cả hai kích thước.
- `.agent-work/s24-chain/` có 15 mốc từ hồ sơ trắng tới hết Phần I. Đã đối chiếu driver, hash save, đủ tám ấn, tiếp tục từ vương miện, lệnh rút quân, năm cảnh kết và 4,5 giây hai quả táo. Mở lại giữ nguyên chín tệp. Bot Lab thắng sau 152 giây mô phỏng.
- `.agent-work/previews/s21-24/` có `changes-1080.png` và `changes-720.png` với 0.8.8 bên trái, 0.8.9 bên phải. Clip `Foundry-Nerissa.mp4` cắt từ hai lượt bot riêng, không có âm thanh. Khi dừng ghi AVI, Godot báo còn tài nguyên lúc thoát. Kiểm chứng hoàn thành dùng lượt độc lập.
- `build/AshRequiem-0.8.9-win64.zip` SHA-256 `8BD70785B4D5585BD92DFFE839D57107ACA61E8CCA548DACAB7370D432208208`. Kiểm ZIP đạt. EXE trùng bản xuất, cả hai trường phiên bản là 0.8.9. Có hồ sơ 217/217 tài sản và đủ hai tệp thông báo. Gói 0.8.8 giữ nguyên hash. Lab và Endless chạy 120 giây mỗi chế độ, EXE khởi động 20 lần không lỗi. Log `.agent-work/s24-{smokes,bot,build,pack,exe}.log`. Chưa thử pad vật lý, máy sạch hay người chơi chấm điểm.
