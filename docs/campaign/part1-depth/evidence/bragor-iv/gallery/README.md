# Bragor IV · Gameplay gallery (review sớm)

**Source final candidate:** `cb789b08f7fa69d34921c545eeef84629ebc7389` · **baseline** `9ccb46b48646e0e007daab5f3df659ab7c595056` (R09C). **HOLD:** full integrated QA/native controls, remaining boss/Results frame set, human timing, and owner visual approval. Đây là ảnh gameplay thật từ profile QA earned I–III, không phải concept, mockup hoặc hình gen. Cặp trước/sau mốc gameplay, camera yaw45°/pitch−52°/ortho16.5, Linux llvmpipe. Không suy thành Windows/FPS/3–5h.

[Gallery HTML (download alongside frames)](index.html) · [Capture receipt: source/tick/camera + original PNG and published JPEG SHA256](source-receipt.json).

## 1. CP1 — giá phôi sau polish

| Trước (R09C) | Candidate sau polish |
|---|---|
| [![R09C CP1](frames/baseline-e-cp1-fork-720.jpg)](frames/baseline-e-cp1-fork-720.jpg) | [![Final CP1](frames/final-e-cp1-fork-720.jpg)](frames/final-e-cp1-fork-720.jpg) |

[Trước 1080p](frames/baseline-e-cp1-fork-1080.jpg) · [Sau 1080p](frames/final-e-cp1-fork-1080.jpg). [Bản trước polish, chỉ tham khảo lịch sử](frames/history-e-cp1-fork-720.jpg), source `6b6eec7`, **không phải final**.

## 2. Hai lối trong cùng encounter

| Vai Đông (prioritize Riveter) | Vai Tây (chọn góc búa) |
|---|---|
| [![Final east](frames/final-e-east-live-720.jpg)](frames/final-e-east-live-720.jpg) | [![Final west](frames/final-w-west-live-720.jpg)](frames/final-w-west-live-720.jpg) |
| [Baseline east](frames/baseline-e-east-live-720.jpg) | [Baseline west](frames/baseline-w-west-live-720.jpg) |

| E — body hit thật cắt nhịp sửa | W — pin búa thật |
|---|---|
| [![E interrupt](frames/final-e-east-interrupted-body-720.jpg)](frames/final-e-east-interrupted-body-720.jpg) | [![W pin](frames/final-w-west-real-smith-pin-720.jpg)](frames/final-w-west-real-smith-pin-720.jpg) |

E: hit đầu tiên tại room1 vào Riveter; một lần sửa hoàn tất rồi một lần body interrupt thật HP48→36, repair count không đổi tại lần ngắt. W: hành động chiến thuật đầu là pin búa thật; damage đầu room1 tình cờ trúng Riveter khi hai địch chụm lại, **không** claim W luôn đánh Hammer-first, hoặc divider tạo ra các cơ chế vốn có. Hai cách vẫn đi chung hai phòng và bốn credit. Chưa claim tất cả người mới nhận ra fork.

## 3. Khay tôi — phôi tốt, phôi lỗi

| Trước (R09C) | Candidate sau polish |
|---|---|
| [![Before tray](frames/baseline-e-tray-prompt-1080.jpg)](frames/baseline-e-tray-prompt-1080.jpg) | [![After tray](frames/final-e-tray-prompt-1080.jpg)](frames/final-e-tray-prompt-1080.jpg) |

[Trước 720p](frames/baseline-e-tray-prompt-720.jpg) · [Sau 720p](frames/final-e-tray-prompt-720.jpg). Hai câu thoại cũ và tray optional giữ nguyên; không thêm Light3D/loot/read gate. **Render disclosure:** final E-interrupt 720 và final tray 720 có internal render scale 0.85; framebuffer vẫn 1280×720. Baseline capture không log internal scale. Không dùng để claim so sánh pixel cùng chất lượng/hardware speed. Tất cả JPEG từ PNG gameplay thật Q92, nguyên kích thước, không crop/recolor.

## 4. Pending

- Ảnh boss/Results candidate và actual neutral control sẽ bổ sung khi QA hoàn tất. [Anvil baseline](frames/baseline-e-mandatory-anvil-720.jpg) · [Seam baseline](frames/baseline-e-two-plates-open-seam-720.jpg) · [Results baseline](frames/baseline-e-earned-results-720.jpg) lưu để ghép, chưa có candidate pair trong batch sớm.
- Candidate runtime source detached QA vẫn là `cb789b08f7fa69d34921c545eeef84629ebc7389`. Tài liệu/ảnh trên nhánh không đổi product code. Main chưa phát hành IV runtime.
- Owner taste chưa duyệt; human first-clear 3–5h vẫn NOT_RUN. Bộ ảnh sớm chỉ phục vụ duyệt hình và hướng thiết kế.
