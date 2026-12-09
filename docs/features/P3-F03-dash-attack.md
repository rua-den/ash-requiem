# P3-F03 — Dash attack

- **Phase:** P3
- **Status:** PLANNED
- **Dependencies:** P2-F02, P2-F04, P3-F01 — PASS at `c5ec0e20908efb1fa71c75dd23f3841d8c496dd2`.
- **Planning baseline:** `c5ec0e20908efb1fa71c75dd23f3841d8c496dd2`; required main CI [Governance](https://github.com/rua-den/ash-requiem/actions/runs/48275406825) and [Runtime/Windows](https://github.com/rua-den/ash-requiem/actions/runs/48275406990) PASS.
- **Decision context:** ADR-0032 lane policy, ADR-0041 sections 3–4, ADR-0018 combat timing, ADR-0025 collector, P2-F02 motor, P2-F04 selector, P2-F06 runner, P2-F08 hits, P2-F09 hitstop, P3-F01 light chain.
- **Owner direction:** 2026-12-09 ICT, owner instructed "ok vậy start parallel" after the Heavy/Dash/Dodge three-lane plan. This records the actual batch-start intent, not a fabricated completed readiness review or final gate/start record.
- **Review route:** STRICT pending confirmation of a narrower existing-contract-only design. The current production runner handles only attack/heavy and the player does not supply action motion requests; changing their arbitration and integration cannot be assumed to be an ordinary presentation/data change.

## 1. Outcome and catalog contract

One grounded approach attack closes a reasonable gap toward an eligible enemy, uses bounded correction and collision-safe displacement, hits through the existing authoritative combat query, recovers on whiff and permits only an authored follow-up. [Catalog](../FEATURE_CATALOG.md#p3-f03--dash-attack). No teleportation, target switch during a committed approach, automatic damage from movement, or bypass of recovery.

## 2. Proposed design for readiness review

The input map has fourteen existing actions and **no dash_attack action**. Do not add a binding or borrow the future Dodge action. Proposed lab-only activation: from grounded neutral, a fresh existing J/attack edge while intentional camera-relative movement has been held for six consecutive simulation ticks (normalized magnitude >=0.8) selects the opt-in dash opener. Otherwise use the normal light opener. Do not consume a second edge or reinterpret an active chain. The original P3-F01 and P3-F02 lab wiring stays unchanged. Review whether this input distinction preserves existing keyboard/controller and moving-attack contracts; if it does not, obtain an explicit design decision before READY.

Proposed initial tuning, not yet accepted: six startup ticks, six active ticks, eighteen recovery ticks at 60 Hz; a bounded 0.8 m forward approach over six startup steps (8 m/s maximum, within the existing motor request limit); no vertical motion or transform teleport. Hit window [6,12) local ticks, one accepted contact per instance, 10 damage and 50 ms existing local hitstop. One optional J reservation during recovery [21,27) local ticks goes to the existing light opener at natural end only when grounded and eligible. Whiff has the same full recovery. Exact sampled start/move/hit order and native timing must be ratified before READY, not inferred from render frames.

Use existing selector roster, eligibility/LOS and stable-ID scoring without modifying weights. Select once at commitment from the actual registered live roster, retain the direction through the move and bound correction to the established <=15 degrees; never snap position to a target. If no eligible target, use the latched intent direction and allow a whiff. If the target dies or is removed, preserve commitment but do not retarget or apply a stale hit. Use existing hit registry, collision solver and local hitstop. No new target or physics authority.

## 3. Scope and proposed lane allocation

Planning PR changes only this document and the companion Dodge planning spec. No production file is authorized yet.

| Proposed owned path | Purpose |
| --- | --- |
| game/combat/dash_attack/dash_attack.tres | One original authored action |
| game/combat/dash_attack/dash_attack_animation.tres | One original clip |
| game/combat/dash_attack/dash_motion.gd | Small pure per-action motion/direction helper; no raw input, damage, independent clock or physics-body writes |
| tests/integration/p3_f03_dash_attack_probe.gd | Dedicated integration fixture |
| tests/scenarios/p3_f03_dash_attack_lab.gd | Opt-in native lab and replay |
| tests/scenarios/p3_f03_dash_attack_lab.tscn | Two or more primitive targets and obstacle fixtures |

Proposed **first integration hub claims**: `game/player/player.gd`, `game/combat/action_runner.gd`. Only after explicit reviewed scope/start record. Player supplies the existing motor motion request, and the runner remains sole action arbitration/timing authority. Existing player currently configures a one-element candidate roster: review a bounded opt-in composition change that supports a registered multi-target fixture while retaining all old one-target defaults. Do not modify selector scoring, motor limits, collector, hit geometry, original chain resources, protected files, bindings or existing scenarios. No project.godot change. The existing Heavy lane holds `tests/test_runner.gd`; no registration edit until Heavy explicitly releases it and a fresh owner hub claim is recorded. Generated UID sidecars only for new scripts. Shared ledgers/evidence follow ADR-0032.

Dodge owns no Dash paths and must not touch the two action/player hubs during this allocation. Its independent fixture/data preparation can proceed after its own READY/start record, then the hubs transfer serially after Dash integration or an explicit release. Do not modify another lane's gate or files in this delivery.

Budget: one action/clip/helper, one probe and one lab; reuse existing bounded queries, motor one-step request (max 8 m/s), fixed-step action timing and registered selector. No new plugin, generic movement/targeting framework, weapon, enemy AI, guard, Issen, aerial attack, style or external assets.

## 4. Required test matrix (proposed)

| Case ID | Acceptance | Layer | Setup/action | Expected | Evidence |
| --- | --- | --- | --- | --- | --- |
| P3-F03-T01 | Intent, startup and bounds | B/C | Neutral J, intentional moving J, near/far and left/right target angles, held/echo/mash | Exactly one legal opener; correction <=15 degrees, approach <=0.8 m in open space, existing light route unchanged | Input/action/motor trace |
| P3-F03-T02 | Obstacles and displacement | C | Wall, corner, blocked LOS and slope; approach along/into obstruction | Single collision-safe motor step per tick; no penetration, teleport or excessive request | Collision/position trace |
| P3-F03-T03 | Target eligibility | C/D | Multiple live targets, invalid/dead/removed target before and after start, ties | Existing selector stable ID/LOS behavior; no stale damage, no mid-dash reacquire | Roster/selection/hit trace |
| P3-F03-T04 | Hit, whiff and follow-up | B/C | In-range hit, out-of-range whiff, queued early/inside/late follow-up, local hitstop, reset/focus interruption | Authored timing and damage, one hit per instance; full whiff recovery, legal follow-up only, no stale queue or motion | Tick/health/queue trace |
| P3-F03-T05 | Native deterministic regression | D/F | Exact Windows export, standalone bootstrap, opt-in lab, 480 physics rows each at achieved 30/60/120 render caps; existing light and heavy controls | Identical authoritative rows across caps, preserve prior accepted gameplay outcomes, mean and five one-second bins within 10%, full required suite PASS | Raw traces, comparison, build hash, CI |
| P3-F03-T06 | Manual approach feel | E | Exact Windows build, near/far/oblique and obstacle approach, with/without valid target, overlay on/off | Independent human assesses intentional engagement, bounded motion, readable whiff and recovery, no uncontrolled teleport | Playtest report, footage and matched input/tick trace |

## 5. Observability, manual proof and rollback

Expose existing input sequence, action ID/instance/phase/local ticks, intent and committed aim, selected stable ID, requested versus actual displacement, collision/whiff reason, damage/queue/recovery. Use the existing renderer/locked Godot and no new final art. Repeat each manual variant at least three times, record actual input type and limitations; do not equate injected input with physical feel. Retain raw artifacts under an exact candidate tree/build digest and record the existing full wrapper, native logs, independent Stage B, scope and DoD. Manifest persistent original assets. Rollback by disabling the opt-in lab and reverting only this feature's scoped delta; preserve prior PASS evidence.

## 6. Readiness handoff

Dependencies and main CI checked, no open quarantine returned by issue search. **Not READY yet:** confirm the proposed input distinction, action timing/motion ordering, multi-candidate binding and authoritative scope with clean-context Stage A; establish exact hub claims and owner start records for all active lanes (Heavy gate currently lacks a start record), run project validation on the candidate, then integrate a planning-only READY packet and gate/status change before runtime edits. Do not mark PASS until every T01–T06, native manual evidence, independent implementation/DoD review and actual required CI are complete. No new runtime work has been performed in this planning revision.
