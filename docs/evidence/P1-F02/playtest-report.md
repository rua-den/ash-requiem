# P1-F02 Playtest Report

- **Feature:** P1-F02
- **Tested commit/build:** `51c0b85661a9bcf432f22a3870e23d17520f5593`
- **Date/time:** 2026-12-06 ICT
- **Tester:** Codex native Godot input injection and independent visual reviewer `/root/p1f02_product_review`
- **Hardware/display:** Windows 11, Intel i7-12700H, NVIDIA RTX A1000 Laptop GPU, 1280×720
- **Input device:** Injected Godot keyboard, left-stick axes and joypad buttons
- **Engine/build configuration:** Godot 4.7.2 stable, Vulkan Forward+, 60 Hz physics, 60 FPS MovieMaker recording
- **Scenario/spec:** [P1-F02 manual validation](../../features/P1-F02-manual-direction-soft-and-hard-targeting-spike.md#6-manual-validation)

## Procedure and scope

Raw candidate-bound logs and media are in `D:/temp/ash-p1-f02-qa/51c0b85`. The product tree is `8f64d18ce109ae9a606ada133ad612578aeaaff3`, READY parent `39f9eb0378dd74dd0bcb9a07ec036c7197758fc9`, and accepted delivery base `6ff292a74583e489fbed151cf905fbc57c4ea98b`. The normal scene route received keyboard and joypad events through `Input.parse_input_event`. Each route used Manual → Soft → Lock and Lock → Soft → Manual, for the same initial and exceptional situations. Intent rows declare raw direction and desired ID before the sample. Steady and named-intent rows hold their resulting state at least 60 frames. Eight evidentiary holds pause only the already-observed F3 state for viewing, then the normal fixed-tick rules resume. The displayed ticks and ID/streak values remain frozen during the holds.

## Independent observations

- Raw and resolved aim are distinguishable. Keyboard frame 1999 and joypad frame 9415 show yellow raw aim and the green soft turn toward B. Manual frames 1792 and 9622 show equal aim vectors and empty selection.
- Selected markers are consistent. Frame 1723 shows no green selection in Manual, 1999 selects only B in Soft and 2281 selects only C in Lock. The opposite-order joypad frames 9691, 9415 and 9206 show the corresponding manual, soft and lock behavior.
- Persistence is readable at the intended input. Frames 2354 and 2399 both show A selected and B's streak at five on tick 2284. Frames 2415 and 2460 both hold A with streak zero on tick 2285. The log records the actual switch six ticks later at 2291. Frame 2502 shows the resulting B selection and `PERSIST_SWITCH`.
- Loss is explained. Frame 1555 shows empty lock, `LOCK_INVALIDATED` and `B: OFF_SCREEN`. Frame 1636 shows empty lock and `C: DISABLED`, with B's `OUT_OF_HEIGHT` rejection still distinct.

The matching telemetry has 72 steady results and 36 declared direction results. All four persistence repetitions keep A through five challenger ticks, interrupt with A and streak zero one tick later, and switch to B after six uninterrupted new ticks. The MovieMaker output contains 9945 frames at 60 FPS. There are zero unplanned focus losses.

## Artifact identity

- `playtest.avi` SHA-256 `df1d5a697ca6885ec5cac52411c95cf6ac094dac015f4a869de6be846695f80f`
- `playtest.log` SHA-256 `edb0d64dd7d87a5e27f87017af5d04464bac25eb75533cfb32ca0fcdd0beda18`
- `playtest-receipt.json` binds the logs, video, source-frame index and contact sheets.
- `review-frames.json` points from each caption in `review-intent.png` and `review-state.png` to native source frame indices.

## Required manual cases

| Case ID | Scenario | Observed | Result | Artifact/log |
| --- | --- | --- | --- | --- |
| P1-F02-T09 | Native player-intent comparison of manual, soft and explicit lock with both input routes and mode orders | Manual keeps raw aim. Soft visibly limits its side correction and holds then switches predictably. The selected ID, off-screen or disabled lock loss, height rejection and reset are legible in the capture and match the trace | PASS | `playtest.avi` |

## Decision

[ADR-0023](../../decisions/ADR-0023-p1-f02-targeting-policy.md) selects the initial bounded soft policy, manual reference/fallback and explicit lock. The scripted route supports the tested intent and UI claims. Physical controller ergonomics and production controls remain separate.

- **Verdict:** PASS
