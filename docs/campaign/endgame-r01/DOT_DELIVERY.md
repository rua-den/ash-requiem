# Part I: phạm vi đã chơi và phạm vi phát hành

**Ảnh chụp trạng thái, 26/12/2026 13:23 ICT.** Đây là bản bàn giao Dot. Không thay cấu hình Codex. Không suy ra trạng thái main hiện nay từ thời điểm của báo cáo: xem các pull request.

| Mốc | Main khi ghi | Ứng viên đầy đủ, Linux |
|---|---|---|
| Tám ấn riêng biệt | 5/8: Veyr, Garden, Morthis, Bragor, Nerissa | **8/8**, từ menu F5 với hồ sơ trống |
| Đấu Malachar | 0/1 | 1/1; nhận vương miện chưa kết thúc chiến tranh |
| Kane tự ra lệnh rút | 0/1 | 1/1; xác nhận mới sau khi quay đúng hướng, không tự kích hoạt |
| Hậu truyện, mở lại game | 0/1 | 1/1; xem cả năm cảnh, hai quả táo im lặng 4,5 giây, mở lạnh vẫn báo Part I complete |
| Hợp nhất mốc Dot IV → kết | 2/6 | 6/6 mốc chơi được; **chưa phải 6/6 được phát hành hay đạt chất lượng hình ảnh** |

[IV #103](https://github.com/rua-den/ash-requiem/pull/103) và [V #104](https://github.com/rua-den/ash-requiem/pull/104) đã merge. Main sau V: `1a4c18a390583b29147fab239ac117cbf885052f`, [211/211 kiểm thử Linux](https://github.com/rua-den/ash-requiem/actions/runs/51905612737). [VI #105](https://github.com/rua-den/ash-requiem/pull/105) vẫn là draft. VII, VIII và trận cuối là ứng viên nội bộ ở thời điểm ghi. Không có bản xuất Windows hoặc tag phát hành.

## Cách kiểm tra lời khẳng định “đã tới endgame”

[Hồ sơ chạy duy nhất và 15 biên bản](../../../tests/tools/part1_journey/evidence/FROZEN_LINUX.md) của commit `b0627d161400df6bf6d115f18e50a4742c6ac797`, tree `2a2fa3d230a1c838f2de90a4094998d53d752055`. Một lần import Godot 4.8 Linux; 34 ảnh campaign nhập được; một hồ sơ trống xuyên suốt; 15 tiến trình phím giả lập/đọc lạnh, không nhập bản save mẫu, không dịch chuyển, không bơm damage hay phát ấn từ script. SHA-256 biên bản `24c5e83d16f0a47f03ebd0ec6bf1c08dc8d21f74385a5a88aae8fa596bc071bc`. Đây là đường chơi thật bằng phím trên Linux, không phải người kiểm thử bằng tay, không phải thời lượng hoàn thành của người chơi. [Hướng dẫn tái hiện trên commit đang kiểm](../../../tests/tools/part1_journey/README.md).

* Morthis → Bragor: giữ ấn III/kết đã xem qua Replay và khởi động lại. [Ảnh khớp nối và búa thật](evidence/bragor/README.md).
* Nerissa: đòn sai không mở vòng; cửa đúng và roi thật dẫn tới cơ thể có thể đánh. [So sánh áo choàng trước/sau](evidence/nerissa/readability-pass/README.md).
* Gharoth: hai lính gác, ba nguồn tiếp tế, tên trên cao phải bay tới mục tiêu; sai nhịp chỉ làm hỏng nỗ lực cứu xe. [Cùng góc máy, gia đình và chiếc bát](evidence/gharoth/README.md). Hình người và bát đã được xác nhận; nền lốm đốm che Kane, mép sàn trống và hình lính còn thô. **Giữ HOLD chất lượng hình ảnh tổng thể VI.** Không đổi save/cân bằng để bù.
* Nocthar: đọc gót chân của cơ thể thật; hạ tướng chưa phát ấn, phải kiểm tra thư bị ghim. [Đèn cửa chớp, hộp thư và ba dấu sáp](evidence/nocthar/archive-pass/README.md).
* Azrakar: tướng hàng chưa phát ấn; chính Kane phải giữ chắn đến khi một người lính khác đi khỏi vùng nguy hiểm. [Bàn tay tượng ở cùng thời điểm](evidence/azrakar-anatomy/README.md).
* Malachar: pha người → cánh đá 64 HP thật. Khởi động lại từ checkpoint cũng là 64. Chọn đúng vùng Kagari bảo vệ để tự đánh gục; thắng chưa tự ra lệnh. Sau lệnh là cả hai phía rút người bị thương, Nôi mở từ bên trong, hai quả táo. [Ảnh 720/1080: thành phố, vương miện, người đưa lệnh và hậu truyện](evidence/throne/README.md). Không có ấn IX.

Scored Combat Lab: 20/20 trường ổn định trùng mốc gốc; 9.122 tick, 40 mạng quái, 1.147,2 điểm, 51 cinders. [Bản đối chiếu độc lập](evidence/throne/independent-final-lab-proof.zip). Kiểm thử gameplay, nhận xét ảnh camera và quyết định phát hành là ba việc riêng. Windows, tay cầm vật lý, FPS máy thật, âm thanh và sự đồng ý thẩm mỹ của Huy: **NOT_RUN / chưa kết luận**.

## Việc còn lại

1. Không merge VI chỉ vì đường chơi đã hoàn tất: xử lý quyết định riêng về nền VI và xem ảnh cùng camera sau thay đổi nếu được cấp phép.
2. Với từng mốc: xác thực SHA/CI thật, review độc lập đúng phạm vi, chỉ mở một nhánh kế tiếp, không force và không sửa prompt/team Codex.
3. Giữ rõ nợ hình ảnh: một số mép sân, nhắc phím ngắn sau lệnh/kiểm thư, silhouette tối và bóng tay dạng hình học. Đừng gắn nhãn “đồ họa hoàn thiện” cho bản kiểm chứng gameplay.

**Bổ sung 13:58 ICT:** trên checkout riêng của đúng `b0627d161400df6bf6d115f18e50a4742c6ac797` (không phải CI GitHub của PR VI), `python3 scripts/validate_project.py` OK, `GODOT_BIN=godot python3 scripts/run_smokes.py --jobs 1` **231/231 PASS**, exit 0, mọi script có 0 lỗi, 2.380 giây. [Bảng kết quả nguyên bản](../../../tests/tools/part1_journey/evidence/canonical-b062-linux.txt). PR VI #105 ở `7ccfb2cf` [216/216 CI Linux](https://github.com/rua-den/ash-requiem/actions/runs/51907493631) nhưng vẫn draft vì đánh giá hình ảnh tổng thể. Đây không phải phê duyệt tự động để merge.
