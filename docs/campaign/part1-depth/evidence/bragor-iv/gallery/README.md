# Bragor IV · Gameplay gallery — candidate review

**Source final candidate:** `cb789b08f7fa69d34921c545eeef84629ebc7389` · **baseline** `9ccb46b48646e0e007daab5f3df659ab7c595056` (R09C). **Owner visual/taste GO (18:14:11 ICT, 30/12/2026):** “hình ok đó” sau khi xem bộ 24 ảnh và cặp Low ở snapshot `83b9a503e4584025902d6863cf1ac8bd0285fb33`. E/W, neutral control, stock-top sweep, cold/replay và UX native đã qua; **Technical PASS:** hosted canonical exact equivalent 256/256, all exit0/script_errors0; [execution receipt](../IV_PILOT_EXECUTION.md). Human timing vẫn NOT_RUN. Đây là ảnh gameplay thật từ profile QA earned I–III, không phải concept, mockup hoặc hình gen. Cặp trước/sau mốc gameplay, camera yaw45°/pitch−52°/ortho16.5, Linux llvmpipe. Không suy thành Windows/FPS/3–5h.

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

[Trước 720p](frames/baseline-e-tray-prompt-720.jpg) · [Sau 720p](frames/final-e-tray-prompt-720.jpg). Hai câu thoại cũ và tray optional giữ nguyên; không thêm Light3D/loot/read gate. **Render disclosure:** final 720 first-smith-pinned và re-seat scale1.00; pressure-swap và two-plates-open-seam scale0.70; E-interrupt, tray, anvil, Results scale0.85. Framebuffer vẫn 1280×720; baseline capture không log internal scale. Không claim so sánh pixel cùng chất lượng/hardware speed. Tất cả JPEG từ PNG gameplay thật Q92 nguyên kích thước, không crop/recolor.

## 4. Actual pressure, mandatory mark và boss

[W búa ghim](frames/final-w-first-smith-pinned-720.jpg) · [W→E đổi vai khi địch đang sống](frames/final-w-west-east-pressure-swap-720.jpg) · [E lần sửa kịp — control thật](frames/final-e-control-actual-reseat-720.jpg). Không chấm nhát đánh/đọc đúng giả lập; tối ưu tác dụng trong cùng luật cũ.

| Baseline | Final candidate |
|---|---|
| [![Trước anvil](frames/baseline-e-mandatory-anvil-720.jpg)](frames/baseline-e-mandatory-anvil-720.jpg) | [![Sau anvil](frames/final-e-mandatory-anvil-720.jpg)](frames/final-e-mandatory-anvil-720.jpg) |
| [![Trước seam](frames/baseline-e-two-plates-open-seam-720.jpg)](frames/baseline-e-two-plates-open-seam-720.jpg) | [![Sau seam](frames/final-e-two-plates-open-seam-720.jpg)](frames/final-e-two-plates-open-seam-720.jpg) |
| [![Trước Results](frames/baseline-e-earned-results-720.jpg)](frames/baseline-e-earned-results-720.jpg) | [![Sau Results](frames/final-e-earned-results-720.jpg)](frames/final-e-earned-results-720.jpg) |

E và W actual native đều qua IV→V, cả hai no U, genuine ordered plates3→2→1→0, HP subdual và 7 ending beats, actual Results. E t2022 và W t2240 simulated ticks, không phải human playtime. E có một lần re-seat trước khi ngắt thật; W actual pin trước tình huống đánh địch đầu. Không claim W damage target đầu là Hammer. Các ảnh này chỉ là evidence đối chiếu. Stock-top sweep, neutral/cold/UX đã được kiểm riêng bằng native traces; canonical full equivalent PASS 256/256; xem execution receipt.

## 5. Bổ sung — cùng Low FX, mute, internal scale100%

Actual baseline/candidate same camera, same world position, tick475/478; both runtime settings FX0/audio0/scale1.0.

| Baseline Low 100% | Candidate Low 100% |
|---|---|
| [![Baseline 720](low/baseline-cp1-low-fixed100-720.jpg)](low/baseline-cp1-low-fixed100-720.jpg) | [![Final 720](low/final-cp1-low-fixed100-720.jpg)](low/final-cp1-low-fixed100-720.jpg) |
| [Baseline 1080p](low/baseline-cp1-low-fixed100-1080.jpg) | [Final 1080p](low/final-cp1-low-fixed100-1080.jpg) |

[Low comparator HTML](low/index.html) · [exact source receipt](low/receipt.json). Frame pairs only; không FPS. Owner duyệt hình cho gallery và cặp Low như ghi trên.

## 6. Pending
- Candidate runtime source detached QA vẫn là `cb789b08f7fa69d34921c545eeef84629ebc7389`. Tài liệu/ảnh trên nhánh không đổi product code. Main chưa phát hành IV runtime.
- Owner đã duyệt hình theo đúng candidate và snapshot evidence nêu trên; không thay cho technical gate. Canonical full đã PASS; runtime release căn cứ main ref + exact evidence. Human first-clear 3–5h, thiết bị thật/performance/export NOT_RUN.
