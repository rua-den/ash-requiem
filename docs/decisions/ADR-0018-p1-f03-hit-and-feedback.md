# ADR-0018 — P1-F03 attack timing, swept hit queries and local hitstop

- **Status:** ACCEPTED
- **Date:** 2026-12-05
- **Owner/authority:** Repository owner
- **Feature/phase:** P1-F03 / P1
- **Supersedes:** none
- **Superseded by:** none

## Context and decision drivers

Combat Lab needs readable attack commitment, repeatable hit results and impact feedback that preserves combat authority. P1-F03 is a disposable one-attack spike. The decision below gives P1-F05 a design to carry into the production plan, subject to validation under the respective P2 features.

## Evidence

- **Tested candidate:** `ee28b2f3f9564ba621d24783cdb0f950f1a92309` (PR #16 local candidate).
- **Attack timing:** The spike has 100 ms of startup, 100 ms of activity, 200 ms of recovery and 0.90 m of displacement. A normal center hit occurred at 116.667 ms of simulation time. At 60 Hz physics the measured 30, 60 and 120 FPS runs produced the same phase transitions and hit event.
- **Hit queries and identity:** Endpoint overlap missed the locked 4 m crossing fixture. A sampled sweep hit the receiver once, using at most 17 sample points per step and at most 16 raw collider results per sample in the spike. The 100-attack probe verified unique attack IDs and at most one hit per receiver per instance. Multiple hurtboxes stayed deduplicated, and two distinct receivers could both be hit.
- **Feedback:** The scripted input fixture reproduced 20 hits with presentation on and 20 with it off. The authoritative hit event was stable. The 50 ms local hitstop paused the action for three physics steps with presentation on.
- **T10 feedback:** The owner described the feel as acceptable with a slight delay and asked whether weapon weight affected speed. The spike uses one fixed startup value. Carry the feel observation into later authored-action tuning. Human A/B evidence for completion is tracked in the playtest report.
- **Reports:** `docs/evidence/P1-F03/test-report.md` and `docs/evidence/P1-F03/playtest-report.md`.

## Decision

1. **Action timing.** The action runner owns startup, active and recovery windows on a fixed-step simulation clock. It controls when hit queries can run. Animation follows action state for presentation. Future authored action data owns phase durations and displacement. The spike timings and displacement remain experimental values.
2. **Hit queries.** Use bounded sampled sweeps over the previous and current active weapon path as the initial production approach. Choose spacing, collision filters, sample caps and result limits for the supported production envelope. Resolve hurtboxes to stable receiver IDs and apply hits in stable receiver order. Keep the crossing regression and measure coverage and cost against production geometry.
3. **Hit identity.** Use `(attack_instance_id, receiver_id)` as the single-hit deduplication key. Allocate a fresh positive instance ID for each accepted attack within the simulation session. Keep its bounded receiver registry for that instance and clear it on a new attack or a simulation reset. A future multi-hit action needs an explicit re-hit policy and its own tests.
4. **Hitstop.** Use an independent feedback clock to expire participant-local hitstop. Pause the affected attack and reaction clocks while it runs and leave the global engine time scale at its baseline. Optional feedback preserves hit legality and event payloads. Validate input buffering and transition timing under the affected P2 features.

## Alternatives and tradeoffs

- Endpoint overlap is cheaper per step. It missed the 4 m crossing, so the chosen query needs a defined sample budget and production coverage tests.
- Counting colliders directly is simpler. Multiple hurtboxes can represent one receiver, so the chosen registry resolves logical receiver identity and needs a stable order.
- Animation callbacks and global time scaling are convenient prototypes. They would tie action authority to presentation and pause unrelated systems, respectively. The chosen clock model needs explicit local ownership and integration tests for input, actions and reactions.

## Scope and validation

- Keep P1-F03 in `spikes/hitfeel/` with project-owned code and fixtures. The ADR records a direction for P1-F05 planning. Production implementation remains subject to each P2 feature’s readiness and scope.
- P2-F05 and P2-F06 validate authored data and authoritative phase transitions. P2-F08 tests query coverage, stable ordering, single-hit identity and query budgets. P2-F09 tests local hitstop, release from pause and clock interactions. Verify hit and input results with optional feedback toggled.

## Rollback or supersession

Revisit the decision before depending on it if a sweep misses supported geometry, hits the production query cap or exceeds the agreed budget, if receiver order or deduplication varies for identical input, or if optional feedback changes authoritative input or hit results. Retain the reproduced cases and supersede the accepted ADR before changing the affected design.

## Owner acceptance

- Decision: ACCEPTED
- Accepted/rejected by: Repository owner, `rua-den`
- Date: 2026-12-05 ICT
- Commit/reference: Owner reply in the PR #16 Codex task, “Tao duyệt ADR-0018.” Approved proposal SHA-256 `1ea102155cfff16088a2ac759a1a27863b4b9ef2e9762e04c897de3c88e0af95`. Product evidence candidate `ee28b2f3f9564ba621d24783cdb0f950f1a92309`.
- Notes: Acceptance covers the gameplay direction in this record. The owner separately reported the limit of their T10 recollection in the playtest report.
