# Kagari R34 · Vesper: chém xuống từ Asset Lab

**Cây mã game:** [5179395](https://github.com/rua-den/ash-requiem/commit/5179395dd895f6b456c7f67e04da912642776610) trên `art/lab-weapon-integration`. Baseline `fd69bd9`. Không merge game main.

- **Nhát 1 / 2 / O:** các clip Lab chém chéo LR/RL và hất từ dưới lên đã được dùng trước đó. Bản này giữ các clip đó và sửa trục cầm Vesper của Kagari về đúng **+X local của bàn tay**, theo preview Lab, thay vì trục cầm chung vốn làm blade quay khác.
- **Nhát 3 / J:** từ clip gốc **`KGR_Slash_TwoHand_Chain_V1`**, lấy nhát chéo đi xuống thứ hai, **frame 19–36 ở 30 fps**. Đây là **hai tay trên một kiếm**. Vào **tick active 14** hiện có, clip lấy đúng frame gốc **27**. Giữ đoạn hất lên và các cửa sổ input/hit hiện hành, không biến nhát này thành nguyên bài ba đòn.
- **Nguồn:** [Lab R34 Motion v1](https://github.com/rua-den/ash-asset-lab/blob/b0c1383cfba357326387a35b7c2e729ccc8824b5/docs/KAGARI_R34_MOTION.md). Dựng lại chính xác GLB nguồn SHA-256 `0c07428c82648e6fa5b2177da16c06bed9ad05f1e9f8db625602e55422ba4aa9` từ các phần đã có, không nhập bản trùng. Runtime giữ 209 track xương/vải và không đổi animation nguồn.
- **Không áp cho Kane hoặc Ember & Rime.** Kane JawPinned Lab/game cùng 45 clip; bộ kiếm chỉ có idle, generic Sword_Attack và biến thể root motion, không có bài tương ứng để bê nguyên. [Ember & Rime V5/E](https://github.com/rua-den/ash-asset-lab/blob/b0c1383cfba357326387a35b7c2e729ccc8824b5/input/weapons/goal-95-review/Ember-Rime/REVIEW.md) chỉ là ướm tĩnh; GLB không chứa skeleton/animation. Không gán bài một kiếm hai tay cho song kiếm.

## Kiểm tra độc lập

- [Cùng nguồn + chơi thật](lab-source-and-route.txt): **20/20**, 14.421 lần lấy mẫu trên **209 track, trong đó 14 track vải** tại 120 Hz. R34 động tác thực chạy từ input J; ngăn áp nhầm vào song kiếm hoặc Kane.
- [Kiểm tay cầm](grip.txt): **56/56**. **880/880** mẫu mô phỏng có cùng action, phase, tick, trạng thái và vị trí motor như baseline.
- [Đánh Grunt thật](actual-hit-parity.txt): bốn mẫu có tick chạm, tick đòn, sát thương và đối tượng giống nhau. Giữ nguyên hitbox và timing.
- Pose xương/vải đúng nguồn không đồng nghĩa toàn màn hình y hệt Lab: game vẫn có camera, chuyển động lướt và lớp chân hiện có; giữ bước chân của game để tránh trượt khi motor đi tới. Cận cảnh cực chậm vẫn có thể thấy hở nhẹ giữa chuôi và tay ở một số khung rất nhanh. Không quảng cáo đã bỏ hết mọi sai khác render.
- [Audit nguồn đầy đủ](source-audit.md) và [video trace](frame-parity.json): **143/143** tick trong lần quay trước/sau trùng input, bộ motor và tiến trình đòn. Video gửi riêng: clip nguồn Lab (kiếm mẫu) rồi game trước/sau với cùng camera và input ở 0,25×.
- Sau khi chạy suite, rig vũ khí tự khai báo có cần điểm cầm Studio; model không tham chiếu trực tiếp loại kiếm. Không đổi hình/liên kết tay của video. [Rerun containment, gear, grip](containment-recheck.txt) PASS. Smoke R34 đếm đúng 55 clip nguồn + 3 clip dẫn xuất; không nới ngưỡng.
