# P3-F04 — Dodge

- **Phase:** P3
- **Status:** PLANNED
- **Dependencies:** P2-F02 and P2-F06 — PASS at `c5ec0e20908efb1fa71c75dd23f3841d8c496dd2`.
- **Planning baseline:** `c5ec0e20908efb1fa71c75dd23f3841d8c496dd2`; required main CI [Governance](https://github.com/rua-den/ash-requiem/actions/runs/48275406825) and [Runtime/Windows](https://github.com/rua-den/ash-requiem/actions/runs/48275406990) PASS.
- **Decision context:** ADR-0032 lane policy, ADR-0041 sections 3–4, gameplay defense contract, ADR-0018 combat timing, ADR-0025 collector, P2-F02 motor, P2-F06 runner, P2-F08 hit receiver, P2-F09 local hitstop.
- **Owner direction:** 2026-12-09 ICT, owner instructed "ok vậy start parallel" after the Heavy/Dash/Dodge three-lane plan. Actual batch-start intent is recorded here; it is not a completed gate/start record.
- **Review route:** STRICT pending confirmation of a narrower existing-contract-only design. Dodge changes authoritative incoming damage eligibility and action/cancel arbitration. No existing receiver invulnerability gate has been identified at this baseline.

## 1. Outcome and catalog contract

A fresh deliberate dodge moves the grounded player in a chosen direction with authored invulnerability and recovery, without erasing attack commitment. A correctly timed dodge avoids damage; early/late and badly directed dodges remain punishable. [Catalog](../FEATURE_CATALOG.md#p3-f04--dodge) and [Gameplay contract](../GAMEPLAY_CONTRACT.md#dodge). No guard, Perfect Guard, Issen, stamina framework, enemy AI or aerial dodge.

## 2. Proposed design for readiness review

Reuse existing F / mapped east-face-button `dodge` collector edge. Direction is the normalized nonzero camera-relative collector intent at acceptance, falling back to finite existing facing when neutral. Latch once, no steering or target magnetism. Consume each fresh eligible press once. Held/echo/expired edges and illegal presses do not trigger later. Initially allow grounded neutral only; no attack startup/active/recovery cancel. Reject same-step competing starts according to a reviewed one-start-per-tick rule that preserves light/heavy arbitration. A dodge must not require Dash to be PASS or assume Dash exists; prove on its own current dependencies.

Proposed tuning for independent review, not a locked product decision: 24 action ticks at 60 Hz, startup [0,3), movement [3,12), invulnerability [3,12), recovery [12,24). Use a bounded <=8 m/s request for the nine movement ticks (<=1.2 m in unobstructed motion). Neutral can accept a new fresh dodge at/after tick 30; the six-tick post-recovery lock is the proposed repeated-dodge cost, not a new resource system. No damage avoidance outside the exact half-open window; no disabling body/world collision. Define and verify one authoritative tick order for edge acceptance, motor request, eligibility snapshot and hit evaluation. Keep existing participant-local hitstop semantics; do not use wall/render time or global time scale. Exact window behavior during pause/hitstop, wall/ledge/ground loss, cancel arbitration and player receiver wiring require review before READY.

Damage acceptance remains with the receiver/combat path, not animation or overlay. Proposed opt-in player defensive eligibility is supplied by the single authoritative dodge/action state, with existing non-dodge receivers preserving original acceptance behavior. An invulnerable contact must not apply damage/reaction/hitstop or silently mark an accepted hit; inspect existing hit registry semantics before selecting the exact rejection path. No changes to attack payload or enemy receiver behavior outside this narrow new defense case. Reset/interruption/focus loss clears dodge phase, invulnerability, movement request, stale presses and cooldown according to the reviewed contract, preserving monotonic clocks and action IDs.

## 3. Scope and proposed lane allocation

Planning PR changes only this document and the companion Dash planning spec. No production file is authorized yet.

| Proposed owned path | Purpose |
| --- | --- |
| game/combat/dodge/dodge_state.gd | Small authored tick-window helper; no second action authority |
| game/combat/dodge/dodge_animation.tres | One original placeholder clip |
| tests/integration/p3_f04_dodge_probe.gd | Dedicated deterministic fixture and incoming-hit cases |
| tests/scenarios/p3_f04_dodge_lab.gd | Opt-in native lab and replay |
| tests/scenarios/p3_f04_dodge_lab.tscn | Primitive wall, corner and deterministic incoming-hit fixture |

**First work slice**: own only feature-local helper/data/fixtures after readiness; do not edit any shared hub. The proposed integration scope additionally needs `game/player/player.gd` and `game/combat/action_runner.gd` (exclusive later handoff from Dash), and may require `game/combat/hit_receiver.gd` for exact opt-in eligibility. If the accepted receiver/hit registry contract would need broader changes, obtain required scope/ADR review; it is not an open-ended permission to rewrite damage. No edits to `game/combat/melee_hitbox.gd`, motor, collector, project.godot or existing scenes under this draft. Heavy currently claims `tests/test_runner.gd`; acquire that hub separately after release. UID sidecars follow only new scripts. Before the integration slice, record exact approved claim/owned-path changes in the prior base; no same-commit self-authorization.

No overlap with Dash feature-local paths. Do not introduce a temporary second movement or input authority to avoid waiting for a hub. Heavy continues its own QA. Sequence hub integration: Dash first (unless owner/reviewer chooses another explicit handoff), then Dodge against rebased main. Both feature-local planning/test design streams can proceed without shared-file changes.

Budget: one dodge state/action representation, one clip, one probe/lab, one bounded motor request per fixed tick, no new query loop or dependency. Preserve all previous accepted action, hitbox, selector, input and motor behavior. All nonlisted paths and protected contracts forbidden.

## 4. Required test matrix (proposed)

| Case ID | Acceptance | Layer | Setup/action | Expected | Evidence |
| --- | --- | --- | --- | --- | --- |
| P3-F04-T01 | Direction and edge ownership | B/C | Neutral, cardinal/diagonal camera-relative intent, held/echo/repress, invalid input | Single accepted start, latched valid direction, no extra start or delayed stale edge | Collector/action/motor trace |
| P3-F04-T02 | Exact incoming-hit boundaries | C/D | Fresh deterministic hit attempt at each tick 2/3/11/12 and outside dodge, separate resets | Only [3,12) blocks accepted damage; outside receives normal payload; no ghost hitstop/reaction or duplicate registry acceptance | Receiver/action tick and health/event logs |
| P3-F04-T03 | Repeat and cooldown | B/C | Mash, press at tick 23/24/29/30, hold through lock expiry | Recovery/cooldown cannot be skipped; only a fresh eligible edge can start after lock; no permanent invulnerability | Tick/cooldown/edge trace |
| P3-F04-T04 | Wall, corner and floor | C | Move into wall/corner, along obstacle and off safe ground boundary | One motor step per tick, collision remains on, no penetration/teleport, no stale motion on rejection | Position/collision trace |
| P3-F04-T05 | Attack commitment and cleanup | C/D | F during every light/heavy attack phase, same-step competing edges, hitstop, focus loss and reset | Preserved action legality/priority, no unconditional cancel, no retained defensive window, normal fresh restart | Action/queue/receiver/reset trace |
| P3-F04-T06 | Native deterministic regression | D/F | Exact Windows build, bootstrap and dodge lab; 480 rows each at achieved 30/60/120 render caps and fixed 60 Hz | Identical authoritative outcomes across caps, mean and five one-second bins within 10%, unchanged existing action/hit/motor regression, all required suites PASS | Traces, comparison, build hash, CI |
| P3-F04-T07 | Manual timing and fairness | E | Exact Windows build, early/on-time/late dodge, repeat and obstacle cases, overlay on/off | Independent human assesses responsive movement, readable timing/recovery and punishable mistakes, no misleading invulnerability | Playtest report, footage, matched input/tick trace |

## 5. Observability, proof and rollback

Show accepted/rejected dodge edge and reason, chosen direction, action/instance/phase, local ticks, invulnerable boolean/window, cooldown remaining, motor accepted/rejected request and actual position, receiver accepted/rejected contact and health. Debug is a read-only projection; toggling it cannot change proof. Native manual attempts each repeated at least three times, include attacks that remain committed and deliberately mistimed hits. Use locked Godot/Windows export and existing collector. Record actual human versus software input, trace and build digest, raw logs, full regression, scope, independent Stage B and DoD. Only project-owned assets with manifest rows. Rollback by disabling the opt-in scenario and reverting scoped product changes, never by changing prior PASS evidence.

## 6. Readiness handoff

Dependencies/main CI checked; no open quarantine returned by issue search. **Not READY yet:** independently review the defense/timing contract, receiver rejection/registry semantics, action ownership and exact staged integration scope, establish owner start records and disjoint gate ownership for all active lanes, validate candidate. No gameplay implementation until valid READY. Once feature-local work is done, wait only for the relevant hub handoff, not for unrelated feature manual QA, subject to ADR-0032. Do not declare PASS before T01–T07, native manual evidence, independent implementation/DoD review and actual required CI. No production code has been changed in this planning revision.
