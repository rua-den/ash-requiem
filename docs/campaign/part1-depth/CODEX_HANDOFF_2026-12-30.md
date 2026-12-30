# ASH REQUIEM · Codex handoff — Part I Depth, 30/12/2026 20:16 ICT

**Delegated GO · 2026-12-30 21:14 ICT** — OC and Advisor accepted the bounded VII pilot with Designer GO and independent QA SHIP on `2eb57180`. The owner delegated this decision and has no recorded personal image review. Earlier pending notices below describe the handoff snapshot. [Release receipt](evidence/nocthar-vii/VII_PILOT_EXECUTION.md).

**Stop state:** Dot OC/Advisor/Dev/Designer/QA hoàn thành, mọi lane và Godot job đã dừng; report định kỳ tạm dừng. Không cần khởi động lại Dot. Owner yêu cầu chuyển Codex; **không đồng nghĩa với duyệt visual VII hoặc cho phép merge VII ngay**.

## 1. Checkout đúng trước khi làm

Repo `rua-den/ash-requiem`, nhánh **`work/part1-nocthar-vii-pilot`**, [draft PR #108](https://github.com/rua-den/ash-requiem/pull/108). Snapshot đã kiểm tra lúc handoff:

| Ref / evidence | Exact SHA và trạng thái |
|---|---|
| Released IV | `d1fe12c89091fe64c0073d658bf593a8076bda28` — owner visual GO + native QA + exact equivalent hosted canonical **256/256**; PR107 merged. [IV receipt](evidence/bragor-iv/IV_PILOT_EXECUTION.md). |
| Current main | `afd72847a6acb917d6d1601e660dafa52bb6e8b8` — IV runtime + VII post-IV scope/dispatch docs; main CI [52745177383](https://github.com/rua-den/ash-requiem/actions/runs/52745177383) success. **Chưa có VII runtime.** |
| VII exact tested product | `a1bbbceb3242907f7ad9ff2d1e4fb119df0250fc`, tree `edb0ae16a3d622e21aa5bd2a25747495b9e06d13` — technical **PASS**; actual hosted synthetic checkout `db64a8321c500d4bdfa9fb3b3b05daa2c9e3803e` same tree. |
| VII work evidence before this handoff | `ca3e42d8e46e2194bea5602a5fedff245c0e1833` — 41 docs/evidence-only paths after a1bbbce; exact product/test/runner unchanged. Branch/PR still unmerged. CI [52749563656](https://github.com/rua-den/ash-requiem/actions/runs/52749563656) success. |

Codex bắt đầu bằng `git fetch origin`, kiểm tra HEAD, `git status`, current main/PR/work branch, ancestry/diff và không có writer song song; preserve mọi commit/local work của người dùng. Handoff commit sau ca3e42d là docs-only; nếu ref thay đổi, đối chiếu trước khi dùng receipt. Không force push/reset/cherry-pick đè thay đổi khác.

## 2. VII đã xong gì / còn thiếu gì

- [VII exact technical execution receipt](evidence/nocthar-vii/VII_PILOT_EXECUTION.md) · [QA proof](evidence/nocthar-vii/README.md) · [hosted canonical log](evidence/nocthar-vii/hosted-canonical-proof.log). Official [PR108 CI run 52745463160](https://github.com/rua-den/ash-requiem/actions/runs/52745463160): **258/258**, mọi job exit0/script_errors0, validator OK, Linux Godot 4.8, exact checkout/tree đã đối chiếu; không cần chạy lại cả suite chỉ vì docs-only handoff.
- Independent native PASS: năm actual VII→VIII routes, sáu predecessor save byte-stable; same balcony flag docket/decline byte-identical, cuff flag giữ đúng khác biệt cũ; same-serial multi-shape chỉ trừ HP một lần; cold/replay/pending ending/actual UI/resize/pointer/simulated pad. West supplemental proof chỉ qua gallery→CP2 (không phải lần full VIII thứ sáu). Cột cản physical eye→sole G ray giữa→đi vòng đọc được cùng cycle, **camera vẫn thấy hai thân**; direct đánh thật không cần optional G/U, mandatory Lamp và Case fresh G vẫn nguyên. Cold CP1 Kagari float đến leash là inherited cả base/candidate, không sửa shared movement. 
- Chỉ thay `vault_floor.gd`, `archive_kit.gd`, `petition_counter.gd` + hai smoke/UID (7 paths). Dời **một cột hiện hữu** trong gallery an toàn, giữ 10 collider/CP/gate; chỉnh casing đèn, hai nét mực docket và ba sáp thư cũ; giữ Watch/Run/route/boss/HP/timing/save/shared combat, lore, camera, ánh sáng, không asset/hint/quest/reward mới.
- **OWNER VISUAL VII PENDING**. Duyệt [gallery thực Low 26 ảnh + Normal 4 ảnh](evidence/nocthar-vii/gallery/README.md) ([snapshot Low immutable](https://github.com/rua-den/ash-requiem/blob/6556db8af6a6c4f8473ed71d78e218b76addc14e/docs/campaign/part1-depth/evidence/nocthar-vii/gallery/README.md), [Normal 1080p candidate](https://github.com/rua-den/ash-requiem/blob/9646a1fe558a6300c13a592259210f7339b79a71/docs/campaign/part1-depth/evidence/nocthar-vii/gallery/normal/candidate-normal-center-1080.jpg)). Designer/OC reviewed art within scope, not owner taste. Linux llvmpipe screenshots thật, camera yaw45/pitch−52/ortho16.5. Human blind recognition/playtime, Windows/phone/physical controller/GPU FPS/export **NOT_RUN**. Automated clocks chưa chứng minh tăng thời lượng. Không nói Part I đạt 3–5h.
- IV/VII optional 3C exact dialogue vẫn OPEN, cả hai **omitted**; đừng tự thêm câu. R06 Corruption deferred; Part II excluded.

## 3. Codex làm tiếp (chỉ phần được duyệt)

1. Đọc [AGENTS.md](../../../AGENTS.md), [Design Lock](../../ASH_REQUIEM_DESIGN_LOCK.md), [Stage A audit & delivery gates](../PART_I_CONTENT_DEPTH_AUDIT_AND_DELIVERY.md), [VII packet](NOCTHAR_VII_PILOT_PACKET.md), [VII implementation plan](../../superpowers/plans/2026-12-30-nocthar-vii-pilot.md), [exact receipt](evidence/nocthar-vii/VII_PILOT_EXECUTION.md). Không quay lại handoff R03/R06/PR106 cũ. Không hỏi lại lựa chọn IV/VII đã LOCKED.
2. **Ưu tiên owner visual VII.** Nếu owner chưa duyệt, cho xem gallery + hỏi GO/HOLD; không merge VII. Nếu GO rõ ràng đúng gallery/candidate, ghi exact verdict/time, update execution/packet/handoff status. Advisor read-only xác minh main là ancestor, exact 7 source/test blobs và hậu kỳ docs-only, CI/review receipts. Merge normal FF/PR phù hợp (không force, giữ branch); chỉ push nếu owner cho phép theo AGENTS, nếu không commit/local merge và báo owner push. Xác minh main/PR state và CI thật. Nếu owner HOLD/chỉnh, chỉ sửa scope cụ thể đã duyệt + rerun affected native/visual/test và exact final canonical; đừng bỏ gate.
3. Sau VII release, **review bài học IV/VII + đo** human first-clear/recognition nếu có người thật. Dùng Stage A matrix để đề xuất vùng kế tiếp bằng packet/plan giới hạn, owner duyệt trước code mới; không kéo dài bằng HP/spam/wait. Chưa có chapter thứ ba được owner duyệt; không tự triển khai R06/Part II/NG+ control mới. Giữ NG+ unlock/replay từ đầu theo design lock, exact mode chưa chốt.

## 4. Team Codex / tiết kiệm quota

Main session chính là OC `gpt-6.3-astra / medium` (không spawn OC thứ hai). Theo cột Codex trong AGENTS: Advisor read-only `gpt-6.2-sol / high`, Designer `gpt-6.2-sol / medium` (covers UI/visual), Developer `gpt-6.2-sol / high`, independent QA `gpt-6.2-sol / medium`. Chỉ dùng role cần thiết, max 2 active children (consult Advisor rồi rotate), max 2 Godot-heavy jobs; không silent fallback. Hiện chỉ cần OC+Advisor cho final evidence/owner gate, **không spawn Dev/QA nếu product unchanged**. Nếu code mới được duyệt, disjoint worktree/TDD, independent native actual + complete canonical exact once + owner gallery. Report Vietnamese mỗi30m khi thực sự chạy (goal/count, SHA, lane/model, tests/NOT_RUN, next/need); xem quota thật. Codex 5h còn ≤3% thì dừng mở việc mới, commit handoff cho Dot; 3–5% chuẩn bị handoff, không bắt job dài.

## 5. One-line prompt (copy vào Codex)

```text
Tiếp quản rua-den/ash-requiem trên work/part1-nocthar-vii-pilot, đọc docs/campaign/part1-depth/CODEX_HANDOFF_2026-12-30.md + AGENTS.md; Codex session này là OC, giữ team Codex; xác minh exact VII QA PASS 258/258 & visual owner PENDING, chỉ merge sau tao duyệt hình, rồi review IV/VII và đề xuất pilot kế tiếp để tao duyệt, không tự code R06/Part II.
```
