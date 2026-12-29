# R03 → Codex • 29/12/2026

**Départ / khởi điểm:** branch `handoff/r03-playable-terrain`. Không bắt đầu lại từ main; không merge main cho tới khi chủ dự án duyệt hình. Huy yêu cầu Dot bàn giao ngay khi có lại usage Codex. Dot không chạy song song sau bàn giao.

| Mốc | SHA / kết luận |
|---|---|
| R02 đối chứng | `2e91e88fc9940bcbdb52151be5ef3127f797f44e`; main handoff `de1e37d5a4ed56300f35075bf35485e8d0a0bd7b` có cùng game/tests |
| Nguồn tích hợp địa hình | `0955890b2c177fed19320c2c790c1e40a8ee9d96` · lần QA đầu **251/253**, hai fixture quá hạn |
| Ứng viên đã QA | **`473bc72620b5ff657f28b5a507a957c9e36dc664`**, game tree `e7b4e6ccae6aeaef5c8ecc66c962e5b53f4ccc92`, tests tree `ea9f482441732297792d6b16b65798e8adf9556f` |
| Kết luận | **Technical PASS Linux trên phạm vi bên dưới. Visual HOLD đợi Huy. Tăng tốc Morthis chưa chứng minh.** |
| Cấu hình | Godot 4.8.stable.official.6b1d9928d, OpenGL Compatibility, llvmpipe (4 worker); không gắn GPU thật. Không có Windows/A1000/iGPU FPS hoặc test tay. |

GitHub lưu snapshot sản phẩm + tài liệu; nếu SHA branch khác SHA local do cơ chế publish, đối chiếu ngay `git rev-parse HEAD:game HEAD:tests` với hai cây nêu trên. [Bundle](raw/codex/tested-history.bundle) giữ đủ lịch sử Git gốc, **bao gồm chính xác 473bc72** và các commit thử nghiệm đã revert. Từ clone có de1e37d: `git bundle verify docs/campaign/endgame-r01/r03/raw/codex/tested-history.bundle`; có thể trích lịch sử bằng `git fetch docs/campaign/endgame-r01/r03/raw/codex/tested-history.bundle refs/heads/handoff/r03-playable-terrain:refs/heads/r03-tested-history`. Không reset, không force.

## Đã thay đổi và xác minh

- **Veyr:** bờ kênh khoét sâu và thay bề rộng, bãi tro lệch, đập dốc gấp khúc tới cao độ 9,25, sân lò tới 9,3; giữ A/B, cửa/tời/đường tắt và chỗ né Varkhan. Grille trong suốt vẫn chặn người/đòn; chỉ miễn một RID khỏi tia camera để không ép boom từ ~26m xuống 0,45m. Không sửa yaw, pitch, zoom, FOV hoặc tracking. Hai nhánh: motor thật, encounter giải bằng fixture, 21 địch/nhánh, không ngã/ra khung; không phải human clear. 257 kiểm cổng, 147 kiểm charge/fall. Fixture độc lập mới kiểm đủ 5 kiểu đi/nhảy/dash trên 6 mép, lấy đúng bờ đổi theo Z, sàn ray thật và điểm cũ giờ là khoảng trống.
- **Garden:** rễ U cao 7,65; D thấp −1,0; vai trong hai dốc chỉnh sau kiểm dash, bờ ngoài còn cong. Chân hồ sen không tràn đường, vành sân dạng cánh hoa. 859 kiểm terrain, 22.000 lần di chuyển; bot đầu vào U/D seed 1 thắng, 0 chết/ngã, mở tời và Seal II. 42 lỗi hop cũ *đều* đặt Kagari ngoài vùng có sàn; thay bằng 1.379 cặp có sàn/đủ bề rộng thân, trong đó 181 sát mép, đủ 8 hướng và thêm 8 hop timed; smoke boss 167/167 (không thay runtime).
- **Morthis:** phố quanh đầu/bàn tay, giếng trũng thực 2,5m, tháp cao 5m, sân chuông cao 3m với lõi né 18×20m. Đã sửa normal đường nối, caster lọt mép chéo, Kagari lơ lửng/cửa đóng sớm. Bot vật lý 3 seed: giếng có/không/có; thời gian mô phỏng 176,4 / 252,1 / 170,4 giây; 0 / 2 / 0 chết; đều nhận Seal III. Cả năm lần vào sân đều tự đi, không gọi fallback; cố tình giữ Kagari ngoài cửa mới kích fallback, độc lập kiểm thêm 220 tick sau đó không lọt/không trượt sàn.
- **QA:** validator PASS; canonical `python scripts/run_smokes.py --jobs 2` **253/253, exit 0, 1.273s, không job nào có script error**. Lần đầu 251/253 lưu nguyên trong archive, không cộng bù. Cold save R02 qua hai OS process R03: M5_WELL 19/19, M5_COURT 25/25, Continue→Retry→menu→Continue, ba save giữ nguyên byte. Resize/focus 9/9, chuột/phím/pad mô phỏng; [ảnh selector](gallery/character-menu.png) dùng native render-loop thật (hai portrait khác nhau). `python scripts/build_windows.py` cross-export trên Linux: Win64 PE x8664, ZIP 259.222.217 bytes, CRC pass, SHA256 `37f315a5054933494f22752098ef8c2cb9b1d588fca42c7ba9d5230503b7e470`. **Chưa chạy trên Windows hoặc pad vật lý.**

## Hình thật để duyệt

[Gallery HTML offline](gallery/index.html) • ba trang xem ngay: [Veyr](gallery/Veyr-comparison.jpg), [Garden](gallery/Garden-comparison.jpg), [Morthis](gallery/Morthis-comparison.jpg) • [tắt trang trí, giữ sàn vật lý](gallery/physical-no-decoration.jpg) • [nguồn + SHA256 30 PNG gốc](gallery/manifest.csv). GitHub có thể hiển thị mã HTML: dùng ảnh JPG trực tiếp, hoặc clone branch rồi mở gallery/index.html. Camera yaw 45°, pitch 52°, mặc định 16,5 (giới hạn 5–24). 8 cặp A3/C1; 7 cặp từ gallery R02 đã xuất bản và native R03 597c9db (game tree khớp y hệt 0955890/473bc72). WebP là bản nén từ screenshot 1280×720, không có hình AI thay thế. Đây là cảnh dàn vị trí ở camera thật, **không** phải chuyến đi liên tục.

## Không đóng mục FPS

- [Số đo chi tiết](raw/codex/R03_MEASURED.md), [static CSV](raw/codex/static-all.csv), [cặp](raw/codex/paired.csv), [combat](raw/codex/live-all.csv), [raw source](raw/codex/raw-evidence.tar.gz). 720p High, 4×MSAA, 100% scale, seed 27, ≥10 warm + 30 đo/điểm; không tính 1% low từ 30 mẫu.
- **A/B/B/A đã hoàn tất.** B (texture tính trước 2e0f315) tại M4 +17,83%/+5,46% ms, M5 +10,46%/+10,34%; đối chứng Veyr/Garden có nhiễu đáng kể. Loại B. E (lưới shadow-only `a556322`, [patch để tái lập](raw/codex/shadow-alternate.patch.gz)) giảm đỉnh vị trí 322.067→86.984, không giảm số tam giác; M4 +6,52%/−5,55%, M5 −4,19%/+5,11%. Đảo chiều cả hai; loại E. Không hạ bóng hoặc xoá chi tiết để đổi lấy FPS.
- Tắt riêng bóng của directional trên bản R02 chẩn đoán giảm M4 384,679→324,128ms, M5 384,920→321,019ms. Xác nhận **shadow pass tốn thời gian**; không chứng minh đây là nguyên nhân trọn vẹn của regression R02 hay của A1000. Tắt bóng KHÔNG có trong sản phẩm.
- **A/C:** A3→C1 M4 402,664→395,289ms (−1,83%), M5 396,892→406,520ms (+2,43%). C2 M4 361,433ms/M5 396,718ms. Cả 3 map đều đổi nên V/G không còn là đối chứng đứng yên. Xem receipt cuối bên dưới để biết cửa sổ đảo đã kịp hoàn tất chưa; không báo lợi ích từ một lượt.
- A-live seed 1 qua giếng, 1 retry, VICTORY/Seal III, 1.667 khoảng khung; riêng 10z 916 mẫu, mean 2,067FPS, 1% low 1,371, p50/p95/p99 475,327/582,661/669,770ms. **E-live, C-live uncapped và C-live Auto chưa được chốt do Huy chuyển Codex.** Không dùng bot fixed-fps để thay ngụy số đo. Cận/xa, 1080p hoàn chỉnh và thiết bị thật chưa được chứng nhận. 6 warning texture nguồn Quaternius đã có từ R02 khi import, không phải regression mới.

## Codex làm tiếp theo đúng thứ tự

1. Đọc AGENTS.md và hai handoff (tài liệu này + ../DOT_R03_HANDOFF.md), .agents/skills/ash-{dev,review}; dùng **cột Codex**, không gọi lại team Dot. Tiếp tục branch đã push, không reset, không merge main vội. Không code lại 3 khu khi game/tests hash khớp.
2. Chỉ hoàn tất các ô còn thiếu: seed 27 720p 8 views A/C/C/A nếu cần; 1080p M4/M5; bot seed 1 720p High, 10d/e/f/z trên A/E/C, rồi Auto riêng. E là **phương án rejected**, không merge; tên E và B texture phải tách rõ. Không dùng 960×540. Nếu môi trường/ảnh/renders khác thì đo lại A trong chính môi trường đó. Cùng camera, 1 benchmark độc quyền, tối đa 2 job Godot nặng. [Harness](probes/) cần copy fast.gd/stats.gd vào .agent-work từng worktree và dùng clean isolated profile theo DOT_R03_HANDOFF; riêng C đặt ASH_R03_SHOTS trỏ tới probes/shots.json.
3. Nếu có A1000/Windows/iGPU, đo riêng trên phần cứng được ghi danh, mở native EXE, pad thật. Không trộn với llvmpipe. Không đo CPU lại để thay cho thiết bị.
4. Huy duyệt 15 cặp. Nếu cần vòng art, ưu tiên tương phản nhận diện Kane trên sân chuông, chiều sâu ở bồn sen; giữ đường chơi và telegraph. Không tự gọi visual PASS. Chỉ đưa main khi owner chốt.

**Prompt một câu:** “Tiếp quản ASH REQUIEM R03 trên `handoff/r03-playable-terrain`, đọc `docs/campaign/endgame-r01/r03/CODEX_HANDOFF.md`, gọi team theo cột Codex trong AGENTS.md, hoàn tất các phép đo Morthis còn thiếu, giữ camera và chờ tao duyệt gallery trước khi merge main.”

### Receipt cuối đợt
- Independent QA đã mở đủ 30/30 WebP đúng 1280×720, xem cả ba sheet. V3 nay thấy khoảng trống dưới cầu; G2 thắt/phình, G3 không còn dải thẳng; M2 là hốc giếng, M3 rẽ theo tháp. M4 vẫn là sân tối rộng, khác ít nhất. Visual của owner chưa duyệt.
- [Bốn khung combat/di chuyển native](gallery/morthis-input-bot.jpg) từ một lượt bot đi thật qua menu→giếng→boss, 176,4 giây mô phỏng, 0 chết. Gồm cú đánh đang báo đòn, không dùng ảnh staged thay thế; fixed-step ở đây KHÔNG phải FPS.
- Đủ loạt A3/C1/C2/A4 trước lúc chuyển. Lượt đảo ghi A4→C2:; M4 379.257→361.433ms (-4.70%); M5 399.872→396.718ms (-0.79%). Xem paired.csv cho 8 điểm. Chênh lệch chỉ đo trên llvmpipe và không thay thế combat C/Auto còn thiếu.
