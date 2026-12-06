# P1-F02 Review Report

- **Feature:** P1-F02
- **Review stage:** IMPLEMENTATION
- **Review type:** INDEPENDENT
- **Reviewed candidate/commit:** `51c0b85661a9bcf432f22a3870e23d17520f5593`
- **Date/time:** 2026-12-06 ICT
- **Reviewer:** Independent Advisor `/root/p1f02_product_review`
- **Referenced ADRs:** [ADR-0022](../../decisions/ADR-0022-p1-f02-targeting-spike-authorization.md) and [ADR-0023](../../decisions/ADR-0023-p1-f02-targeting-policy.md)

## 1. Review scope

The reviewer inspected `6ff292a74583e489fbed151cf905fbc57c4ea98b..51c0b85661a9bcf432f22a3870e23d17520f5593` and pinned the candidate tree `8f64d18ce109ae9a606ada133ad612578aeaaff3`. The READY parent `39f9eb0378dd74dd0bcb9a07ec036c7197758fc9` records the prior independent readiness. P1-F01 remains PASS. The accepted ADR-0023 is present in the published base as a standalone change and both required baseline workflows passed.

## 3. Acceptance reproduction

The reviewer independently reconciled exact native logs, product identities, rule assertions, timing and video frame evidence. WSL governance passed 114/114. Rule/headless and prior probes pass. Windows export and external launch passed with both required markers. The reviewer reproduced normalized cadence equality and all four visual observations. See the [test report](test-report.md), [playtest report](playtest-report.md) and retained [trial verification](trial-verification.md).

## 4. Full-diff scope audit

| Changed path | Classification | Feature-spec basis |
| --- | --- | --- |
| `spikes/targeting/targeting_spike.tscn` | ALLOWED | One disposable fixed-camera scene |
| `spikes/targeting/targeting_spike.gd` | ALLOWED | Input, fixtures, bounded world LOS and presentation adapter |
| `spikes/targeting/targeting_rules.gd` | ALLOWED | Local deterministic selector and correction |
| `spikes/targeting/targeting_probe.gd` | ALLOWED | Headless, real-time cadence and rendered input evidence |
| `spikes/targeting/README.md` | ALLOWED | Spike controls and replay commands |
| `docs/asset_manifest.csv` | CONDITIONAL_JUSTIFIED | Four original records permitted by ADR-0022 |
| `docs/PROJECT_STATUS.json`, feature spec, gate and readiness review | ALLOWED | READY parent records the locked feature packet |

The selector owns authoritative targeting state. The scene handoff uses fixed simulation ticks and read-only presentation. There is one stationary player, one fixed camera, no more than three dummies and at most three world rays per tick. No production path depends on the spike. The diff has no external source or assets, unrelated refactor, movement, attacks, damage, project setting or future feature implementation.

## 6. Definition of Done audit

- Dependency, readiness, outcome, bounded scope and spike isolation verified.
- T01–T10, native playtest, affected regressions, provenance and Windows launch verified on the exact candidate.
- Prior blocking findings verified on the candidate. Test, playtest, provenance and independent reports all bind the product SHA.
- Status/evidence closure and the P1-F05 BLOCKED planning handoff are part of the batched delivery. Required PR and exact integrated-main CI remain release gates, recorded as pending at push.

## 7. Findings

### P1-F02-R01 — Invalidation feedback

- **Severity:** MAJOR
- **Status:** VERIFIED

Hard lock distinguishes explicit release from invalidation. Soft reports same-tick legal reacquisition and the cause of incumbent loss. Native LOS, off-screen and disabled scenarios passed.

### P1-F02-R02 — Matched visible targeting intent

- **Severity:** MAJOR
- **Status:** VERIFIED

F5 contains front, side and rear across both input routes/orders. Four F3 repetitions and eight frozen native viewing holds verify switch, interruption and reset.

### P1-F02-R03 — Left-stick input isolation

- **Severity:** MAJOR
- **Status:** VERIFIED

Right-stick motion is ignored and the native edge probe compares raw aim before and after the right-stick event.

### P1-F02-R04 — Reset and focus cleanup

- **Severity:** MAJOR
- **Status:** VERIFIED

Queued fixture, mode and reset edges are discarded on focus loss. A held one-shot re-arms only after release. The isolated replay produced only its intentional focus event.

### P1-F02-R05 — Disable diagnostics

- **Severity:** MAJOR
- **Status:** VERIFIED

F6 C is reported as DISABLED and releases lock. F6 B remains a distinct out-of-height rejection. The HUD and raw log agree.

### P1-F02-R06 — Deterministic coverage and cadence

- **Severity:** MAJOR
- **Status:** VERIFIED

Actual eligible 25° corrects exactly 15°, invalid angles remain raw, ties and boundaries pass, and a six-tick switch plus matching 30/60/120 trace are verified on the candidate.

### P1-F02-R07 — Trial capture and evidence integrity

- **Severity:** NOTE
- **Status:** VERIFIED

The failed initial capture remains in its own trial artifact folder. Rows report observations, and final aggregate verdict and process exit control success. The isolated delivery capture matched all declared results.

## 10. Verdict

- **Open BLOCKER count:** 0
- **Open MAJOR count:** 0
- **Open MINOR count:** 0
- **Scope-audit verdict:** PASS
- **DoD verdict:** COMPLETE
- **Overall verdict:** PASS

This is the exact implementation and local completion review. The delivery-head audit and required PR and integrated-main checks follow under the release gate.
