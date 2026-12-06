# P1-F02 targeting decision brief

- **Trial product:** `18490208e8866e058bb6bd9dfd0fd031ebe239c9`
- **Trial tree:** `0da7a57a54e537abf1c40d2dc6e40f029d173bcb`
- **Published authority:** [ADR-0022](../../decisions/ADR-0022-p1-f02-targeting-spike-authorization.md) on `f91c373bb61d04d9c8a32b124726b2ea21e09347`
- **Independent reviewer:** `/root/p1f02_product_review`

## Native intent comparison

The Windows Godot 4.7.2 Forward+ capture at 1280×720 contains 9,945 frames at 60 FPS. It matches 72 steady rows and 36 predeclared direction rows across keyboard and scripted joypad input in both comparison orders. Four F3 repetitions show A through five challenger ticks, cancellation to A with zero streak, and B after six consecutive new lead ticks. Eight one-second visual holds display the states observed at the fifth tick and after interruption. The isolated capture completed with exit 0 and zero unplanned focus losses.

| Situation | Manual | Soft | Explicit hard lock |
| --- | --- | --- | --- |
| F5 front, side and rear | Preserved each raw direction and selected no dummy | Chose A, B and C respectively. Side input corrected by 15° toward B | Acquired A, B and C on request. Side input resolved to B at about 20° from raw direction |
| F3 clustered switch | Preserved the declared raw aim | Held A through a five-tick lead. The interruption reset the streak. B won after six new ticks | Held an eligible locked ID until explicit cycle/release or invalidation |
| Wall, off-screen and disabled | Raw aim remained available | LOS blocked an otherwise eligible dummy. A legal alternate can replace an invalid incumbent on the same tick | Off-screen B and disabled C cleared current and locked IDs. The HUD showed the specific loss reason. Reopening required fresh acquisition |
| Opposed input | Preserved raw aim | An incumbent outside the intent cone became ineligible | The rule probe retained front A with rear input and resolved to the A bearing, which is a 180° explicit-mode correction |

The recommendation is soft assistance as the normal aiming policy, with manual aim available and hard lock explicitly engaged. Soft’s 15° cap limits the effect of assistance in the side-intent comparison. The observed data supports these starting values within the tested layouts. Physical controller ergonomics and production camera/motor/attack integration remain separate feature work.

## Independent visual observations

- Frame 1999 and joypad frame 9415 show distinct yellow raw aim and green soft correction toward B. Manual frames 1792 and 9622 show equality and an empty selection.
- Frames 1723, 1999 and 2281 identify the selected state consistently across Manual, Soft and Lock, with the joypad counterparts at 9691, 9415 and 9206.
- Frames 2354 and 2399 hold A at tick 2284 with B’s five-tick streak. Frames 2415 and 2460 hold A at tick 2285 with the streak cleared. The synchronized log records the switch at tick 2291, six ticks after the interruption. Frame 2502 shows the resulting B selection with `PERSIST_SWITCH` and latency 6 later in the hold.
- Frames 1555 and 1636 show an empty lock and `LOCK_INVALIDATED`, with `B: OFF_SCREEN` and `C: DISABLED` respectively. B’s height rejection in F6 remains distinct from C’s disable.

The independent reviewer passed all four T09 rubric dimensions with zero open BLOCKER/MAJOR. The report used real movie frames and synchronized runtime traces. No physical-device preference was inferred.

## Artifact identity and remaining gates

Raw artifacts are under `D:/temp/ash-p1-f02-qa/1849020`. `playtest.avi` SHA-256 is `df1d5a697ca6885ec5cac52411c95cf6ac094dac015f4a869de6be846695f80f`. `playtest.log` SHA-256 is `a19e8daa23c0dbb482b146bfca439cb4cba86fa8028ae89aefa246e6ebc1ad69`. `playtest-receipt.json` binds both to the trial and lists the contact sheets and frame index manifest.

Headless Godot and the independent exact-product static fix review passed. WSL governance passed 114/114. Earlier real-time render attempts measured while the Windows renderer was still starting and remain retained as failed attempts. The probe-only follow-up preserves the runtime and comparison path and measures each matrix after startup stabilization. On `407ea972dacadf6b7db1454aef499a36967fe8ce` it passed at 29.360, 59.061 and 117.742 FPS with exactly 100 matching relative-tick sample rows across the three rates. The targeting policy decision is based on the matched native intent and visual comparison. The delivery candidate must satisfy T08 within the original ±10% tolerance plus all other T01–T10 proof, independent review, PR CI and integrated main CI after the accepted decision is separately published.
