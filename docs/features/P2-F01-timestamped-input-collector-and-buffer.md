# P2-F01 — Timestamped input collector and buffer

- **Phase:** P2
- **Status:** PASS
- **Depends on:** P1-F05
- **Planning base:** `af25cb29b7155331c8c601a990d3492a9332e373`
- **Authority:** [ADR-0025](../decisions/ADR-0025-p2-f01-input-parity-and-delivery.md), accepted on `24809933817c76b328f48d04c0d23e4bc7c2fd57`
- **Gate:** [P2-F01 gate](../evidence/P2-F01/gate.json)

## 1. Outcome and readiness

A later action can query and consume fresh, ordered intent for one player from keyboard or a standard controller through the same API. A repeat press, stale entry, ambiguous device transition or focus loss cannot cause a surprise action. P1 and P1-F05 are PASS, with exact integration CI on the planning base and no open quarantine. See the [phase report](../evidence/P1/phase-gate-report.md), [production boundary](../evidence/P1-F05/production-boundary.md#4-production-ownership-and-proof) and [catalog](../FEATURE_CATALOG.md#p2-f01--timestamped-input-collector-and-buffer).

The definition of ready requires accepted standalone ADR-0025 on main, both required workflows PASS on its exact publication SHA, a separate Advisor READY review against that base and synchronized spec, status and gate. Confirm locked Windows Godot 4.7.2 and the canonical validation route. Independent Stage A confirmed READY on the published authority. The next action is the scoped input collector implementation.

## 2. Scope and paths

| Path | Class | Expected change |
| --- | --- | --- |
| `game/player/player_input.gd` | Allowed | One scene-composable production Node with Godot event intake, device-source/held state and finite timed edge storage |
| `project.godot` | Allowed | InputMap gamepad bindings only, preserving keyboard binding, action names and all deadzone/engine settings |
| `tests/integration/p2_f01_input_probe.gd`, `tests/test_runner.gd` | Allowed | Existing runner calls a candidate-bound deterministic integration fixture exercising the real collector |
| `tests/p0_f03/validate_conventions.gd` | Allowed | Preserve original physical keyboard binding, deadzone and behavior checks while allowing the approved gamepad additions |
| `docs/asset_manifest.csv` | Conditional on accepted ADR | Add required original project-owned GDScript rows for new source/test files |
| `docs/PROJECT_STATUS.json` | Conditional on accepted ADR | P2-F01 readiness and completion, P2 IN_PROGRESS, bounded P2-F02 BLOCKED planning handoff |
| `docs/evidence/P2-F01/{gate.json,readiness-review.md,test-report.md,review-report.md}` and this spec | Allowed | Candidate-bound readiness, testing, review, scope and DoD |
| `docs/features/P2-F02-camera-relative-player-motor.md` | Conditional on completion and accepted ADR | Matching BLOCKED planning stub that retains the physical controller proof |
| `docs/decisions/ADR-0025-p2-f01-input-parity-and-delivery.md` | Separate publication | Standalone owner-approved prior-base authority |

All other paths are outside scope. Exclude bootstrap changes, changes to existing exports, CI, accepted ADRs, protected contracts, dependencies and spike code. No movement, camera basis conversion, selection, action/state legality, attack, combat pause implementation, new global service, remapping UI, multiplayer input routing, telemetry UI or device-feedback systems. Budget one production Node, one fixture, minimal runner and convention-test integration. No assets or external code. The caller-owned component is tested with the normal Godot callback and can later be composed by the motor or action work.

## 3. Behavior and ownership

- **Recognized actions.** Preserve the fourteen Godot action names and existing physical keys. Standard mapped gamepads use left stick for four directional actions, south attack, west heavy, east dodge, left shoulder guard, north launcher, right shoulder slam, D-pad up absorb, right stick click target lock, D-pad right target switch, and start restart. Only controller-neutral Godot values are used. Input establishes intent and reports it. It does not select, execute or retain authorization to act.
- **Timeline.** Use integer 60 Hz collector ticks from a fixed-step counter independent of a participant's action clock. Accept events in callback order, stamped with the current collector tick and monotonically increasing sequence; all edges sharing a tick use sequence order. Clock advancement and scripted event ordering are independently controllable in the fixture without reaching through private state. Wall time, frame counters and animation callbacks never decide eligibility.
- **Held and direction.** Store the origin device kind and ID. Held state tracks contributing sources; an unmatched release or an echo does not create an edge, and a second mapped source does not create a duplicate action press while logically held. A last-source release creates the logical release. Record press/release separately and snapshot optional raw two-dimensional direction at the edge. Cardinal direction uses the latest relevant keyboard or stick interaction, never a combination of keyboard and stick vectors. Normalize keyboard diagonals and use one clamped radial stick deadzone of 0.20. Keep the selected device and direction deterministic from input order. Ignore analog jitter within the deadzone and preserve opposite-input cancellation. Mouse input follows existing mappings; pointer aim and motor/camera interpretation are outside scope.
- **Queue API.** Read current held/directional state, inspect ordered edges without consuming, and consume one eligible edge once by action and edge type using a caller-declared inclusive acceptance interval in collector ticks. The oldest matching eligible edge wins. Ignore out-of-window events and preserve unrelated entries. Bound storage to 32 entries, with a fixed eight-tick maximum retention for this feature. An edge stamped at `t` is live through `t+7` and expires at `t+8`. Evict the oldest entry on capacity overflow with a count visible to tests. A caller can narrow its interval. The input buffer bounds storage, not future gameplay queue tuning.
- **Lifecycle.** Explicit reset and focus loss clear held state, pending intent and direction without creating gameplay edges. A disconnect clears the affected controller's held contributions and queued edges without releasing other sources or synthesizing an action. Require fresh input before a cleared device can produce intent. Handle connection/disconnection via Godot's device signal. Participant pause/resume never flushes pending input. The consumer can use retained edges once and expired edges remain unavailable. Keep advancing input ticks during a fixture's simulated local pause; preserve age and expiry. Engine time scale and action clock ownership remain outside the collector.

## 4. Test plan

| Case ID | Layer | Scenario | Action | Expected result | Evidence |
| --- | --- | --- | --- | --- | --- |
| P2-F01-T01 | B | Keyboard and controller map | Inject all physical key and mapped gamepad events through Godot on the same project | Press/release parity on all fourteen actions, expected device type/ID, existing key and deadzone checks pass | Runner and conventions logs |
| P2-F01-T02 | B | Held versus fresh | Inject keyboard echo, repeated controller button down, held overlap and unmatched release | Exactly one logical down and last release, no repeat/echo duplicates, source and held state correct | Runner |
| P2-F01-T03 | B | Direction boundaries | Inject cardinal/diagonal/opposite and stick motion below/on/above deadzone, then change source | Correct vector, normalization, cancellation, source and recorded direction snapshot | Runner |
| P2-F01-T04 | B/D | Same tick, FIFO, action/type filtering | Inject interleaved edges before a clock advance, then peek and consume | Monotonic sequence, stable order, once-only consume, unrelated entries retained | Runner |
| P2-F01-T05 | D | Early/inside/late | Inject before, at both endpoints and after the caller interval with retained edges | Inclusive bounds, no out-of-window consumption, earliest matching edge wins | Runner |
| P2-F01-T06 | D | Expiry and capacity | Advance across eight-tick expiry and overflow to 33 entries | Last live tick retained, next tick expired, exactly oldest discarded at capacity, dropped count visible | Runner |
| P2-F01-T07 | B/D | Cleanup and recovery | Reset, send focus-loss notification, emit device disconnect after dual-source holds | No stale intent from cleared sources, unrelated held source survives disconnect, fresh input works | Runner |
| P2-F01-T08 | D | Participant local pause | Stall fixture action clock while collector continues and inject both sources | Captured intent retains correct ticks, live edge consumable once on resumption, stale edge expires, time scale unchanged | Runner |
| P2-F01-T09 | B/D | Repeatability and native Windows replay | Replay identical events/sim ticks twice and rerun on locked native Windows D3D12 | Identical normalized per-tick intent vectors and event payloads; both real callback routes work | Headless and native logs |
| P2-F01-T10 | A/F | Delivery and regression | Run exact candidate validation, all canonical tests, prior P0/P1 probes, clean Windows development export/standalone launch and independent scope review | Provenance and spike isolation clean, no regression, scope PASS and DoD complete. Required hosted PR and main CI follow as release gates | Test/review report and CI receipt |

## 5. Manual validation

- **Manual validation:** NOT_REQUIRED
- **Manual justification:** P2-F01 proves timestamp, buffering and logical keyboard/gamepad parity with injected Godot events through the normal production input route, including a native Windows replay. ADR-0025 assigns physical controller smoke and deadzone playtest to P2-F02 before its PASS.

Native scripted replay checks the real Windows runtime and event pipeline. Physical device feel and transport proof are recorded by P2-F02 under ADR-0025.

## 6. Evidence, review and rollback

Record deterministic flags, toolchain and platform, full candidate SHA and tree, per-case assertions, raw exit codes and logs, repeat traces and native export launch result. Check no unbounded input storage, allocation proportional to accepted events, bounded scanning and deterministic reset. The production component and fixture are project-owned. Track intentional local failures and fixes. Independent product review inspects all source, runner, convention and InputMap changes, checks device lifecycle, edge ordering and authority, and verifies the exact final evidence/status range. The builder is Luna medium after READY; Advisor and QA remain separate.

Before delivery discard or replace the isolated candidate. After delivery follow governance for narrowly authorized rollback of the feature paths and metadata, retaining original proof and blocking dependent release until validated. Finish only with the complete gate, tests, scope and review PASS, zero BLOCKER/MAJOR, DoD complete and exact required PR and integrated main CI. Hand P2-F02 a BLOCKED planning stub carrying the real-controller gate and separate readiness.

## 7. Completion and handoff

The exact product candidate `21738502229feb1611081b32de75217f8cc0deb5` passed T01–T10 and independent review. See the [test report](../evidence/P2-F01/test-report.md) and [independent review](../evidence/P2-F01/review-report.md). Required PR and integrated main CI govern delivery. [P2-F02](P2-F02-camera-relative-player-motor.md) is BLOCKED for its own readiness and retains the physical controller gate from ADR-0025.
