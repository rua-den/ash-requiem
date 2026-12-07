# ADR-0029 — Scope the queued action runner correction

- **Status:** ACCEPTED
- **Decision:** ACCEPTED
- **Accepted by:** Repository owner `rua-den`, in the ASH REQUIEM Codex chat
- **Date:** 2026-12-07 ICT
- **Authorization kind:** feature
- **Authorized feature:** P3-F01
- **Authorized paths:** `game/combat/action_runner.gd`
- **Planning base:** `1fd5f058bbbb2ebf173c5be144da9a65cce7d22b`
- **Owner reference:** The owner selected “Chấp thuận ADR phạm vi hẹp” on the proposal to change only `game/combat/action_runner.gd` so the existing two-start guard applies only in the same simulation tick, with timing, input and the 30/60/120 replay criteria preserved.

## Context

The P3-F01 grounded chain exposed an inherited runner defect. The opener queues the follow-up at tick 49 and the runner starts instance 2 at tick 57. At tick 76, elapsed 0.267 s, the finisher press is inside the authored queue interval. It is consumed as `one_start_per_tick` because `ActionRunner.step()` uses persistent `last_decision.reason` to infer whether a queued transition started during this call. Two hits land and dummy 101 ends at 78 health. The diagnostic product commit is `dd23127e143d1efebf99464147b3389072977e12`. Independent review traced the defect to unchanged runner blob `7633143268b58f64db00f14a4236b09c8d738112`.

## Decision

Authorize P3-F01 to change the runner only so the existing guard receives whether a queued start occurred during the current simulation step. Keep the persistent published decision available to presentation and telemetry. Keep same-tick handling of multiple owned edges, input consumption, queue eligibility and timing, authored attacks, simulation clock, local hitstop, state ownership and inheritance. Add regression coverage inside the existing P3-F01 probe scope for a later in-window continuation and suppression of an extra press on a true queued-start tick. Re-run all previously required tests and attain the existing 30/60/120 native render targets on the exact candidate. Preserve the approved W/J inputs and independent visual review.

## Delivery and rollback

Publish this ADR by itself and verify exact main Governance and Windows CI. Then update the P3-F01 scope, test contract and independent Stage A review before editing the runner. Complete the normal candidate review, gate, PR and exact main CI. Reverting the correction restores the inherited defect, so an uncorrected build cannot satisfy P3-F01. This decision grants no access to other paths and does not change any PASS criterion.
