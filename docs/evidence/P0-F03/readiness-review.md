# P0-F03 Readiness Review — keyboard-first conventions

- **Feature:** P0-F03 — Input, collision, debug, and reference conventions
- **Review stage:** READINESS
- **Date:** 2026-12-02
- **Method:** SELF-REVIEW fallback permitted by `docs/REVIEW_PROTOCOL.md` §2; same agent, explicitly not independent. The pass reloaded the canonical repository contracts and full PR diff and treated prior builder commentary as non-authoritative.
- **Reviewed source baseline:** `7febc75f177ad7ee7e1bb98219625064c8e6a6c2`
- **Dependency:** P0-F02 PASS; P0-F01 PASS
- **PR:** #1, readiness-only
- **Verdict:** READY

## Readiness question

Can implementation later begin from a locked, dependency-safe P0-F03 contract without inventing gameplay behavior, importing future scope, weakening ADR-0006, or claiming unsupported device proof?

## Contract audit

| Area | Review result |
|---|---|
| Dependency/order | PASS. P0-F01/F02 remain PASS; P0-F03 is the only active feature. |
| Outcome | PASS. The observable result is conventions plus narrow diagnostics/evidence, not gameplay. |
| ADR-0006 | PASS. Keyboard is the P0 physical baseline. No P0-F03 gamepad mapping, parity or hardware claim. The v1 gamepad obligation and P1/P2 responsibilities remain. |
| Input contract | PASS. Four movement intents plus attack/heavy/dodge/guard/launcher/slam/absorb/target-lock/target-switch/restart use unique physical keyboard positions and device-neutral names. No Issen button or action execution is introduced. |
| Analog policy | PASS. Future-only radial movement deadzone 0.20 is exact; other action convention is 0.50; no gamepad processing is implemented. |
| Collision contract | PASS. Seven unique 3D layer names map to bits 1,2,4,8,16,32,64; no masks, physics behavior or 2D changes are authorized. |
| Debug/observability | PASS. Probe is test-only, opt-in, debug-gated, bounded, and has explicit focus epoch/unmatched-release behavior. No singleton/overlay/framework. |
| Reference environment | PASS for readiness. Existing 1280x720/Forward+/Jolt/60 Hz/Godot 4.7.2 baseline is preserved. A physical Windows x86_64 keyboard environment is a fail-fast implementation prerequisite and actual inventory/smoke remain completion evidence; READY does not claim they ran. |
| Determinism | PASS. Seed convention and valid/invalid boundaries are explicit; no global or time-derived RNG. |
| Tests | PASS for readiness. Ten stable IDs cover exact settings, negatives, debug gate, environment, seed, upstream regression, governance/scope and physical keyboard smoke. No implementation test is pre-marked passed. |
| Scope/architecture | PASS. Current diff is docs-only. Later allowed implementation is project settings + feature-local validator/probe/evidence only. P0-F04 receives only a closure-time BLOCKED planning stub if needed for active-feature validity. |
| Performance/provenance | PASS. No external dependencies/assets, no performance claim, and reference measurement method is defined. |
| Rollback/DoD | PASS. Rollback is bounded and completion DoD includes evidence identity, physical smoke, full-diff audit, CI and validator-safe closure handoff. |

## Finding verification

### P0-F03-R03 — reviewer independence
- **Original severity:** BLOCKER
- **Resolution:** VERIFIED
- **Evidence:** `docs/REVIEW_PROTOCOL.md` §2 explicitly permits same-agent review as the fallback reviewer option when labeled `SELF-REVIEW`. This review uses that fallback and does not claim independence. The stronger draft-only requirement for an independent reviewer was not a protected product decision and has been aligned to the canonical protocol.
- **Open blocking impact:** none.

### P0-F03-R04 — validator-safe PASS handoff
- **Original severity:** MAJOR
- **Resolution:** VERIFIED
- **Evidence:** spec §4 conditional paths, §8 and §14 now define the closure-only handoff: P0-F03 PASS cannot remain active; P0-F04 becomes only a BLOCKED planning stub/active feature in the completion delivery, with no gate or implementation. This matches the validator's active-feature rule and PLANNED→BLOCKED transition.
- **Open blocking impact:** none.

### P0-F03-R05 — physical Windows keyboard availability
- **Original severity:** MAJOR
- **Resolution:** VERIFIED for readiness
- **Evidence:** the required device class and acquisition contract are fully specified; no special hardware/model or gamepad is required. Following the P0-F02 fail-fast precedent, exact machine availability is reverified before implementation edits and actual machine/device data plus smoke are completion evidence. Failure at preflight returns the feature to BLOCKED. No hardware smoke is claimed by READY.
- **Open blocking impact:** none.

### P0-F03-R06 — focus/release/debug edge cases
- **Original severity:** MINOR
- **Resolution:** VERIFIED
- **Evidence:** unmatched UP is ignored unless the action had DOWN in the current focus epoch; modified/unmapped initial input logs nothing. T02/T10 cover this; T05 explicitly covers no flag, each single flag, both flags, and debug=false.
- **Open blocking impact:** none.

### P0-F03-R07 — seed invalid boundaries
- **Original severity:** MINOR
- **Resolution:** VERIFIED
- **Evidence:** T07 covers valid endpoints 1 and 2147483647 and rejects 0, -1, 2147483648 without random fallback.
- **Open blocking impact:** none.

## Full-diff readiness scope audit

Expected final PR paths:
- `docs/features/P0-F03-input-collision-debug-conventions.md` — ALLOWED
- `docs/evidence/P0-F03/gate.json` — ALLOWED
- `docs/evidence/P0-F03/readiness-review.md` — ALLOWED
- `docs/PROJECT_STATUS.json` — ALLOWED, P0-F03 readiness + last_updated only

No `project.godot`, bootstrap, scripts, CI, hooks, canonical protected contracts, accepted ADRs, assets, gameplay paths, P0-F04 files, or implementation evidence belong in this readiness PR.

## Evidence integrity

- Previous draft Governance run 46832681359 passed range validation from `7febc75f177ad7ee7e1bb98219625064c8e6a6c2` and all 25 governance regression tests, but the feature was BLOCKED then and therefore that run is not used as final READY proof.
- The final rewritten PR head must receive its own range-based Governance PASS before merge. A failure invalidates this readiness verdict until fixed.
- No P0-F03 automated implementation test, physical keyboard smoke, reference-machine inventory, candidate implementation SHA, completion review or DoD PASS is claimed here.

## Finding counts

- Open BLOCKER: 0
- Open MAJOR: 0
- Open MINOR: 0
- Verified/closed: R03, R04, R05, R06, R07

**Readiness verdict:** READY

## Exact next action

Run required Governance CI on the final readiness PR head. If green, merge PR #1 into `main`. Stop there: P0-F03 is READY but implementation has not started. Wait for explicit owner implementation signal; then run the fail-fast tool/hardware preflight before any implementation edit.
