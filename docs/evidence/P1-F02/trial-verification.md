# P1-F02 trial verification receipt

- **Feature:** P1-F02
- **Trial product:** `18490208e8866e058bb6bd9dfd0fd031ebe239c9`
- **Trial tree:** `0da7a57a54e537abf1c40d2dc6e40f029d173bcb`
- **Trial base:** `f91c373bb61d04d9c8a32b124726b2ea21e09347`
- **Readiness:** READY under ADR-0022 and independent Stage A
- **Independent trial reviewer:** `/root/p1f02_product_review`

## Scope and findings

The product range from readiness commit `35a7449cdd579b087448c0fc99d3ff02a535827c` adds exactly the five specified `spikes/targeting/` files and manifest records AR-PO-0036 to AR-PO-0039. The full code diff contains original spike logic and built-in Godot primitives. Existing production, prior spikes, engine settings and CI files are outside the diff.

The independent review of `0f37c7c5a4f6c160ed546b507c2e9d9e8c90bdfe` returned CHANGES_REQUIRED. The trial was superseded after fixes to invalidation feedback, left-only input, pending-action cleanup, the disable diagnostic, native intent/persistence playtest and deterministic case assertions. The first movie failed two lock rows during a hold. Keep that failed media and its review in `D:/temp/ash-p1-f02-qa/0f37c7c`. The later isolated exact capture had zero unplanned focus losses. Independent static fix verification on the current trial returned zero open BLOCKER, MAJOR or MINOR findings.

## Candidate evidence

| Check | Result | Exact proof |
| --- | --- | --- |
| Governance and provenance | PASS | Ubuntu WSL full base range and 114/114 unit/regression tests, `governance-wsl.log` |
| Native Godot 4.7.2 | PASS | Fresh engine import and targeting probe aggregate PASS, 10 assertions groups |
| Prior runtime probes | PASS | Bootstrap, deterministic smoke, P0-F03 7/7, camera 56/56, hit-feel 8/8, Issen 7/7 |
| Windows development export | PASS | Exact export with no docs leak and D3D12 startup/frame-ready markers |
| Native 60 FPS recorded comparison | PASS | Independent T09, 72 steady rows, 36 matched direction rows, 4 persistence runs, 8 frozen holds, 9945 frames |
| Native real-time render cadence | PASS on probe-only follow-up | Three steady windows per cap, 29.360 / 59.061 / 117.742 measured FPS, 100 identical relative-tick samples and at most three rays per tick |

Raw evidence lives at `D:/temp/ash-p1-f02-qa/1849020`. Details and file identities appear in the [decision brief](decision-brief.md). Prior candidate logs are diagnostic only.

The cadence follow-up is `407ea972dacadf6b7db1454aef499a36967fe8ce`, tree `d213c76263158017b77ab59b9cd245f38a11cd63`, on local branch `codex/p1-f02-cadence`. It changes only the render-driver measurement in the probe and preserves exact runtime source, input sequence and the MovieMaker route. The matching real-time sample SHA-256 is `e1d4829e56f6f3dda27ee5e0976720f5210ad59e34ae287d922456a331e6c4c9`. Raw logs and `render-matrix.json` are under `D:/temp/ash-p1-f02-qa/407ea97`.

## Independent decision review

The independent Advisor confirmed T09 on the trial product and independently reproduced T08 log and trace comparison on the measurement-only child. The ADR-0023 owner proposal at `2ec0f300eafcda43e055a6b31cc148d30b1d60ef`, ADR blob `e6174a1e6b9212faf96c3cb66e22b2a421f98a3d`, was ready for owner decision with zero open BLOCKER/MAJOR.

## Next action

Submit the evidence-backed targeting choice for owner acceptance. Required delivery work remains the accepted ADR publication and main CI, a new exact delivery candidate on that base, all T01–T10 including T08, fresh independent review, and verified PR/integrated-main CI. The main feature status and the completion gate have not advanced to PASS.
