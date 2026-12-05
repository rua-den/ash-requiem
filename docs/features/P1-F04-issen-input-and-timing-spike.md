# P1-F04 — Issen input and timing spike

- **Phase:** P1
- **Status:** PASS
- **Dependency:** P1-F03 PASS
- **Planning base:** `9e576e0aed1b0f05e0f213cd2255bf2d17f68b89`
- **References:** [Gameplay contract §5](../GAMEPLAY_CONTRACT.md#5-defensive-expression-contract), [catalog](../FEATURE_CATALOG.md#p1-f04--issen-input-and-timing-spike), [ADR-0018](../decisions/ADR-0018-p1-f03-hit-and-feedback.md), [ADR-0020](../decisions/ADR-0020-pr16-closure-handoff.md), [ADR-0021](../decisions/ADR-0021-p1-f04-issen-activation-and-timing.md)
- **Gate:** [P1-F04 gate](../evidence/P1-F04/gate.json)
- **Readiness review:** [P1-F04 readiness](../evidence/P1-F04/readiness-review.md)

## 1. Outcome and acceptance

Run one disposable enemy overhead in a small Godot scene. Demonstrate an intentional neutral attack that produces True Issen, a timed guard followed by a separate attack that produces Deflect Issen, and clear non-Issen outcomes at the boundaries. Compare three True Issen widths against identical input traces. Record an evidence-backed recommendation for activation states, timing, input discrimination, feedback and tuning. The owner decides the production direction at completion.

## 2. Definition of Ready

P1-F03 is PASS at the planning base with green main Governance and Linux/Windows workflows. P0 is PASS. The locked Windows Godot console executable and keyboard map are available. The spike uses project-owned primitives and fixtures. The readiness reviewer must confirm scope, playable outcome, deterministic rules, test coverage, capture procedure, provenance, rollback and DoD with zero open BLOCKER/MAJOR before implementation.

## 3. Scope contract

| Deliverable/path | Boundary |
| --- | --- |
| `spikes/issen/issen_spike.tscn` | One overhead, one fixed player, fixed camera, built-in primitives and a readable timing HUD. |
| `spikes/issen/issen_rules.gd` | Local, bounded rule state for one round. Fixed-step input and action clocks, guard/player commitment, one follow-up token and result markers. |
| `spikes/issen/issen_spike.gd` | Runtime input and presentation for this scene. Use the existing `attack` (J) and `guard` (L) bindings. |
| `spikes/issen/issen_probe.gd` | Deterministic rule assertions and rendered driver using real input events through the scene's normal route. |
| `spikes/issen/README.md` | Controls, exact commands, marker and capture explanation. |
| `docs/asset_manifest.csv` | Four original records, AR-PO-0032 scene, 0033 rules, 0034 controller, 0035 probe. |
| This spec, `docs/PROJECT_STATUS.json`, `docs/evidence/P1-F04/**` | Readiness, exact test/playtest/review, decision brief, gate and handoff. |

ADR-0021 records the accepted P1-F04 decision in the planning base. If completion requires an active successor, the conditional path `docs/features/P1-F02-manual-direction-soft-and-hard-targeting-spike.md` may hold only the matching BLOCKED readiness stub in the same package. P1-F02 is the next dependency-safe planning item before P1-F05 synthesis.

Relative to the earlier tested prototype `07b2f061d312b665eb264d840e3dace27c186f7f`, apply R01 only in `spikes/issen/issen_rules.gd` and `spikes/issen/issen_probe.gd`. The rules object owns one bounded eligibility flag with the current overhead. The probe verifies the changed behavior. The disposable real-input matrix and new rendered capture are external evidence.

The budget is one scene, three spike scripts, one local rules object, four manifest rows and the feature evidence. Keep all runtime logic under `spikes/issen/`. Production paths, engine settings, shared fixtures, old spikes, CI, hooks, canonical policy and accepted ADRs sit outside the scope. Exclude Chain Issen, aerial actions, movement, health or damage systems, enemy AI, progression, final art and production tuning. Use built-in shapes, colors and text only.

The local rules object is a disposable spike shortcut. It owns only this lab instance and is separate from later production input collection, action ownership and hit resolution.

## 4. Controls and observability

Use T to start one overhead from an idle/reset round, J to attack, L to guard, 1/2/3 to select 80/120/160 ms between rounds, X to invalidate the current target as a diagnostic, and R to reset. Show the enemy countdown, player state, selected timing, guard and hitstop/follow-up state, and resolved result. Use a readable wind-up silhouette and distinct results for True Issen, Perfect Guard, Deflect Issen, ordinary guard, received hit and invalidation. True Issen has a stronger visual response than Deflect Issen. A repeat hotkey or held key generates no new intentional edge. The scene needs no persisted data.

## 5. Simulation rules

- **Time:** Use 60 Hz physics. Use integer ticks for ordering and compare window widths as `ticks * 1000 <= milliseconds * 60`. The overhead makes contact at action tick 36 after T. On each physics step stamp input at the current tick and evaluate attack/guard edges before the contact resolution for that tick. All fresh decisions reference an unambiguous tick. The input clock advances during participant-local hitstop. The action clock pauses for the following three physics steps after a successful Perfect Guard, True Issen or Deflect Issen; the fixed stage and HUD keep rendering. Leave the engine time scale at 1.0.
- **True Issen:** A fresh attack press from idle/neutral, without guard held or a guard-down edge on that same tick, may intercept the one eligible overhead when `remaining = impact_tick - action_tick` is positive and within the selected width. Thus offsets 1–4, 1–7 and 1–9 ticks pass at 80/120/160 ms, respectively. Impact and post-impact presses fail the intercept. Require at least 12 input ticks since the previous attack down, or no previous attack down. Stamp all genuine down edges including rejected ones. A neutral ordinary attack outside eligibility starts an 18-action-tick commitment. During commitment, a rejected fresh attack makes the current active overhead ineligible for True Issen. Clear that eligibility flag when the overhead resolves, becomes invalid or resets. A quiet recovery after one ordinary attack preserves True eligibility. Held or echoed inputs do not change it. Keep ordinary recovery, guard and Deflect rules as authored. The lab records normal commitment without applying damage.
- **Perfect Guard:** A fresh guard press from neutral can arm the overhead only 1–6 ticks before contact, and the guard must remain held through contact. Resolve any guard-up before the contact decision. Held-but-untimed guard can give ordinary guard. Late press on the contact tick may ordinary-guard only. Guard and attack on the same simulation tick cannot produce True Issen. Guard input while in ordinary commitment cannot perfect-guard that contact.
- **Deflect Issen:** Grant a token for the defended overhead only on Perfect Guard. It opens after the contact input tick and lasts 12 advancing action ticks, including the first and last. A new attack can claim it with guard held or released. A press that predates or shares the Perfect Guard tick cannot claim it. During the three freeze steps, capture at most one fresh attack in the token, stamped on the input clock. Consume it on the first resumed action tick if valid. Invalidate the token on consumption, expiration, target invalidation or reset. A single overhead cannot emit two terminal outcomes or two counter rewards. Perfect Guard is a separate event from the final Deflect outcome.
- **Ordering and cooldown:** Sample guard state/edges before eligibility on each tick, then one new attack intention, then contact. Coalesce multiple fresh downs in a single tick to one press per action; preserve guard-up/cancel so a completed same-tick press/release cannot Perfect Guard. Require a valid target and an ongoing round for any award. Once True or Deflect resolves, no additional counter can resolve before a new round. Clear pending edges, token, local freeze, UI state and counters on R. No cross-round clock/eligibility carryover after explicit reset.

## 6. Test plan

| Case ID | Layer | Scenario | Action | Expected result | Evidence |
| --- | --- | --- | --- | --- | --- |
| P1-F04-T01 | A/B | Import, path scope and provenance | Governance per candidate and locked Godot import | Clean import, authorized paths and four original manifest records | Commands and diff |
| P1-F04-T02 | B/C | True Issen thresholds | Sweep immediately outside/inside early boundary, one tick before, contact and after | Intercept only with eligible fresh neutral press at each width | Assertions and event ticks |
| P1-F04-T03 | B/C | Perfect Guard admission | Fresh press at offsets 7/6/1/0; hold early, release early, guard in commitment, simultaneous input | Only offsets 1–6 from neutral with held guard at contact issue token | Assertions and guard events |
| P1-F04-T04 | B/C | Deflect admission and expiration | Same-tick attack; valid follow-up at first/last tick and one late; hold/release guard; hold J across contact | Separate fresh attack is required; expiry and single use enforced | Assertions and token events |
| P1-F04-T05 | C/D | Ordinary attack mash | Run a dense pattern and the same 200 ms cadence at start phases 0–11 modulo 12 ticks and all three widths. Check held/echo controls and one intentional follow-up after a single ordinary attack and quiet recovery | A rejected repeat prevents True on that overhead even after recovery. The quiet control can intercept. Deflect still needs a valid Perfect Guard token | Input stamps, commitment and results |
| P1-F04-T06 | C/D | Input during prototype hitstop | Script fresh attack during each PG freeze tick; try extras and stale held attack | Input clock advances; action clock pauses exactly three ticks; at most one deliberate Deflect at resume; global scale stays 1.0 | Clock and event trace |
| P1-F04-T07 | C/D | Target invalidation and reset | Invalidate in True window and after PG, reset during active/freeze, repeat rounds after a rejected attack | No stale reward. Registry, token, edge, freeze and rejected-repeat state clear. The next overhead accepts an otherwise eligible intentional press | Assertions and snapshots |
| P1-F04-T08 | B/D | Equal timing comparison | Sweep the same offsets 0–11 for 80/120/160 and run the same mash negative at each width | Coverage 4/7/9 eligible offsets with zero mash awards; report misses and candidate tradeoffs | Comparison table and machine trace |
| P1-F04-T09 | D/F | Render-rate independence | Three separate rendered processes, 30/60/120 FPS caps with VSync disabled; scripted physical controls on identical input ticks | Measured renderer cadence; same authoritative event payloads, tick order and outcomes | Rendered logs and comparison marker |
| P1-F04-T10 | E | Readable real-time overhead and defensive feedback | Script J/L controls through the runtime and capture at 60 FPS. Review actual moving output and matched log | Telegraph, attack commitment, Perfect Guard handoff, distinct True/Deflect/ordinary outcomes, visible timing miss and local freeze remain legible | Playtest report with sources |
| P1-F04-T11 | D/F | Affected regressions and audit | Canonical governance/Godot checks plus P0-F03 input and P1-F03 hit-feel regressions; independent full-diff review | No regression, drift or open BLOCKER/MAJOR | Test and review reports |

For T09, record observed FPS samples within 10% of each cap after startup. Compare normalized events in simulation order using scenario, input tick, action tick, event kind and outcome/identity fields. Exclude FPS, viewport, elapsed wall time and render-frame indices. Emit `AR_P1_F04_RENDER_MATRIX PASS caps=30,60,120` only after the external comparison sees complete, matching traces from all three separate rendered sessions.

## 7. Manual validation and capture

On the frozen product candidate use native Windows Godot `4.7.2.stable.official.ed1daf0bf`. Inject physical J/L/T/R and diagnostic inputs with `Input.parse_input_event` through the scene controller, with no direct control of the displayed result. Render matched sequences at each experimental width in alternating order. Show a normal miss/guard, neutral True, successful Perfect Guard with later Deflect, expired token, one mash sequence, input accepted during hitstop and stable reset. Hold terminal screens long enough to review and keep the actual capture, input log and hashes outside the product tree.

The manual report records actual observations from playback of the timed sequence. The rubric covers overhead telegraph clarity, distinction between True, Perfect Guard, Deflect and baseline guard/miss, visible reason for an early or late input, and readability across hitstop and reset. Record the independent visual reviewer, the capture and input log paths, and a concrete observation per dimension. Ask the owner to evaluate a playback only if human feel or tuning needs confirmation. Scripted controls remove the need for key presses by the owner. Keep machine hit counts and qualitative observations attributable to their sources.

## 8. Evidence, performance, rollback and completion

Record exact candidate identity, required and passed IDs, raw log and media hashes, engine version, observed cadence, findings and replay commands. Test/report paths are `test-report.md`, `playtest-report.md`, `review-report.md`, `decision-brief.md` and `gate.json` under `docs/evidence/P1-F04/`. A rules step is bounded to one player and one overhead, a single follow-up slot and a bounded diagnostic history. No engine time-scale writes, per-tick resource creation or unbounded scanning. Record unexpected timings and regressions.

Rollback by reverting the scoped feature delivery with follow-up status and dependency repair through governance. Once accepted, supersede the decision ADR explicitly. Before PASS require all T01–T11, exact independent review and scope/DoD PASS, valid manifest and checkout, recorded visual evidence and the owner-accepted decision ADR selecting eligibility, timing basis/range, feedback and integration limits. Required CI must be green. Implementation may proceed locally after the READY review, synchronized READY status/spec/gate, and validator pass.

## 9. Completion and handoff

The exact product candidate is `3b14a2e3216113d0081f9f4efa5b4949a867902f`. The regression blocked all 36 phase-shifted 5 Hz trials while preserving deliberate True after one ordinary attack. The [test report](../evidence/P1-F04/test-report.md), [playtest report](../evidence/P1-F04/playtest-report.md) and [independent review](../evidence/P1-F04/review-report.md) close T01–T11 and R01. The next planning step is the [P1-F02 readiness packet](P1-F02-manual-direction-soft-and-hard-targeting-spike.md) before P1-F05 synthesis.
