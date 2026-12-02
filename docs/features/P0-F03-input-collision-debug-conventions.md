# P0-F03 — Input, collision, debug, and reference conventions

- **Phase:** P0
- **Status:** PASS
- **Builder:** P0-F03 implementation team, Luna 6 High for the modified-release repair
- **Reviewer:** Codex for implementation closure. The original readiness review used the documented self-review fallback.
- **Dependencies:** P0-F02 — PASS (P0-F01 also PASS)
- **Referenced ADRs:** ADR-0001, ADR-0002, ADR-0003, ADR-0004, ADR-0006
- **Gate evidence:** `docs/evidence/P0-F03/gate.json`
- **Created:** 2026-12-02
- **Last updated:** 2026-12-02
- **Planning baseline:** `7febc75f177ad7ee7e1bb98219625064c8e6a6c2`

## 1. Outcome and purpose

Lock an observable, documented Godot convention set before P0-F04 and the P1 spikes consume it. An agent must be able to launch a bounded validation command, inspect the exact action names, physical keyboard bindings, collision names/bits, debug policy, display/reference environment and seed policy, and observe the expected actions on a real keyboard without any player, combat or camera implementation.

Acceptance: the exact contract below is reflected in the project settings and narrow diagnostics, all required tests and real keyboard smoke pass, the reference environment is recorded, and later consumers need not rename gameplay intent to add gamepad bindings. Nothing moves, attacks, guards, selects targets, absorbs souls, or restarts an encounter in response to these bindings yet.

ADR-0006 changes P0 proof sequencing only: keyboard is the P0 physical baseline; gamepad mappings, parity and physical hardware smoke are deferred to the first production input/controller feature (P2-F01). No physical gamepad is required for this feature, and no gamepad support claim is permitted. P1-F02 retains its own existing comparison requirements; resolve its actual input proof in its own readiness packet, without reinterpreting ADR-0006 as an authorization to weaken P1 or the v1 charter.

## 2. Definition of Ready

- [x] P0-F02 and upstream P0-F01 are PASS at the planning baseline.
- [x] Outcome, catalog acceptance, scope, paths, architecture and non-goals specified.
- [x] Stable test IDs, manual smoke, evidence, performance, provenance and rollback specified.
- [x] Exact conventions selected; unresolved later gameplay choices explicitly remain with their owning features.
- [x] Readiness review completed using the repository-permitted SELF-REVIEW fallback in `docs/REVIEW_PROTOCOL.md` §2; all findings R03–R07 are resolved and zero open BLOCKER/MAJOR remain.
- [x] `gate.json` readiness verdict, feature spec and project status all say READY with empty blockers.

**Readiness disposition at the start of implementation:** READY for implementation planning only. This does not claim implementation, keyboard smoke, reference-hardware capture, gamepad support, or feature PASS. The final PR head must still pass range-based Governance CI before merge; any CI failure invalidates this readiness delivery. On a later owner implementation signal, §5.5 fail-fast preflight verifies the locked toolchain and a physical Windows keyboard environment before the first implementation edit; if unavailable, return to BLOCKED with the concrete missing prerequisite.

## 3. Catalog contract

Source: P0-F03 in docs/FEATURE_CATALOG.md and P0 exit gate in docs/ROADMAP.md, as authorized by ADR-0006.

- Deliverables: stable device-neutral action names with keyboard bindings; deadzone policy for later analog bindings; collision-layer table; debug-build flags; reference resolution and actual test-machine record; deterministic seed convention.
- Mandatory proof: automated keyboard input-map presence/binding test, collision-layer validation, physical keyboard operational smoke, documentation review.
- PASS when later features can refer to named actions/layers without redefining them and gamepad bindings can later reuse those action semantics.
- Deferred proof: gamepad implementation, parity and physical hardware smoke belong to P2-F01, not P0-F03.

## 4. Scope Contract

### In-scope behavior and deliverables (implementation only after READY and owner signal)

1. Add only the exact project-owned action map and 3D layer name settings to project.godot. Preserve P0-F02 engine/renderer/physics/window/startup/export baseline.
2. Lock the conventions in §5 as the canonical feature-local contract. Record the actual reference machine/session in evidence, not guessed specifications.
3. Add one bounded standalone headless validator and one test-only non-headless keyboard log probe. The probe maps real physical press/release events to the declared names, logs them only when explicitly enabled in a debug build, and resets its transient diagnostic observations on focus loss/exit. It never invokes gameplay.
4. Produce the feature-local readiness, test, reference environment, operational smoke and implementation review evidence, with synchronized status/gate/handoff.

### Allowed paths

**This readiness delivery:** only these four exact files:
- `docs/features/P0-F03-input-collision-debug-conventions.md`
- `docs/evidence/P0-F03/gate.json`
- `docs/evidence/P0-F03/readiness-review.md`
- `docs/PROJECT_STATUS.json` — P0-F03 entry and last_updated only

**Later P0-F03 implementation (not authorized now):**
- `project.godot` — add [input] entries and [layer_names] 3D physics names only; no other settings edits
- `tests/p0_f03/validate_conventions.gd` — one feature-local SceneTree validation script; no reusable harness
- `tests/p0_f03/keyboard_probe.gd` and `tests/p0_f03/keyboard_probe.tscn` — one Node-only diagnostic scene, opt-in and log-only
- this spec, gate and review, P0-F03 status entry and last_updated
- `docs/evidence/P0-F03/test-report.md`, `operational-smoke-report.md`, `reference-environment.md`, `review-report.md` (all under the P0-F03 evidence directory)

### Conditional paths

| Path | Allowed reason | Required evidence |
|---|---|---|
| tests/p0_f03/validate_conventions.gd.uid | Generated by locked Godot for that exact script, if needed | Work log and scope audit identify generated UID |
| tests/p0_f03/keyboard_probe.gd.uid | Generated by locked Godot for that exact script, if needed | Same |
| docs/features/P0-F04-test-harness.md | **Closure-only, at P0-F03 PASS delivery:** create the minimum truthful P0-F04 planning stub if no other already-valid active feature exists, so PROJECT_STATUS can hand off from a PASS feature without violating active-feature validation | Scope audit must show documentation/metadata only; P0-F04 status is BLOCKED with an explicit readiness-packet blocker; no P0-F04 gate, harness, code, tests, CI, or implementation |

No other conditional path is authorized. The P0-F04 closure stub exists only to satisfy the validator's requirement that `active_feature` remain a non-PASS active state after P0-F03 closes; it must not contain implementation decisions beyond its catalog contract, and creating it does not authorize P0-F04 implementation. Any other path expansion must be classified under FEATURE_WORKFLOW before edits; material changes require a prior owner-accepted ADR. Untracked local logs, .godot cache and build outputs are not deliverables.

### Forbidden paths/subsystems and non-goals

All paths not explicitly allowed/conditional above, especially bootstrap/, export_presets.cfg, game/, spikes/, addons/, third_party/, debug/ production code, .github/, .githooks/, scripts/, other feature packets/evidence, canonical protected docs, templates, accepted ADRs, asset/provenance policy files, and generated binaries/cache. No edits to P0-F02 baseline, no new assets or imported code, no plugin, autoload, global input service, generic input framework, production input buffer/collector, input rebinding UI, player motor, movement, camera/target policy, hitbox/hurtbox components, enemy, combat, animation, UI, audio, style, soul, arena or encounter logic. No gamepad implementation, virtual-controller hardware proof, or support/parity claims. No separate Issen button: gameplay contract derives True/Deflect/Chain Issen from later legal inputs/windows, not P0 bindings.

### Change budget

One project settings file (two new sections only); one headless script, one disposable log-only probe scene and script, two optional engine-generated UIDs, feature-local docs/evidence. Zero external dependencies, assets, plugins, autoloads, production scene changes, per-frame world searches/physics queries, generalized harness or public input API. P0-F04 owns reusable harness; P0-F06 owns permanent CI. P1/P2 own the actual control/combat/camera decisions and production implementations.

### Architecture touch points

| Component | Responsibility | Boundary |
|---|---|---|
| Godot ProjectSettings/InputMap | Single source of physical binding and layer configuration | Does not own action execution, buffering, movement or target selection |
| Feature spec | Normative action intent, reserved roles, debug, display, seed conventions | Does not set future gameplay rules |
| Feature-local headless validator | Read settings and assert exact contract, isolated RNG and debug gate predicate | No generalized runner, no production dependency |
| Test-only keyboard probe | Observe events, print action/down/up and focus reset; dispose observations on exit | No state authority, no input consumption or dispatch to gameplay |
| Reference-environment evidence | Record actual test setup and reproducibility | No assumption that hosted CI is physical hardware |

## 5. Design, state and data contracts

### 5.1 Exact action map

The following are the only project-owned custom InputMap actions introduced in P0-F03. Names are lower snake case and device-neutral. All events are Godot InputEventKey using physical_keycode KEY_<letter> (US-QWERTY physical positions; alternate layout labels may differ), logical keycode/unicode unset, no modifier, one event per action, location unspecified, no mouse/joypad event. Distinct physical keys; leave built-in ui_* actions unchanged. Movement action deadzone = 0.20, all other actions = 0.50; keyboard input is digital 0/1. Intent reservations do not define behavior, final key ergonomics or target selection.

| Action | Physical key | Intent / owning-feature boundary |
|---|---|---|
| move_up | W | Screen-up directional intent; no world vector or motor policy |
| move_down | S | Screen-down directional intent |
| move_left | A | Screen-left directional intent |
| move_right | D | Screen-right directional intent |
| attack | J | Primary attack intent; later ground/air and eligible Issen interpretation remains with action rules |
| heavy_attack | K | Reserved explicit heavy-branch intent; delayed branch may instead use attack, per P3-F02 decision |
| dodge | F | Dodge/dash movement intent, not a dash-attack or invulnerability rule |
| guard | L | Guard intent; Perfect Guard derives from timing, not a separate input |
| launcher | U | Launcher intent only |
| slam | I | Ground-slam intent only |
| absorb_souls | C | Deliberate manual absorption intent only |
| target_lock | Q | Optional lock/unlock intent for P1-F02 comparison; does not commit to hard lock |
| target_switch | E | Target-change intent for P1-F02; no direction, ordering, or eligibility policy |
| restart | R | Restart request; no reset logic or in-combat restart rule |

Directional axes later read left/right and up/down as intent, not as world axes; P1/P2 determine camera-relative projection. No dodge attacks, automatic Issen, special Issen bindings, hard-lock behavior, movement, jumps, or input queues are introduced. Later production gamepad maps bind to the same action names; any new intent outside this set must go through its owning feature scope/review. Any proposal to rename or repurpose a locked action must assess all consumers and follow the scope-change policy rather than silently changing it.

### 5.2 Analog deadzone policy — future use only

- Movement uses a circular/radial deadzone of exactly 0.20 on normalized two-axis input, not independent per-axis deadzones. Opposed directions cancel. Clamp raw magnitude r to [0,1]; r <= 0.20 produces (0,0); above that threshold preserve direction and rescale magnitude to (r - 0.20)/0.80, capped at 1. No drift compensation, calibration UI or gamepad mapping in P0-F03.
- Examples for future validation: r=0.19 and 0.20 -> 0; r=0.21 -> 0.0125; r=0.60 -> 0.50; r=1 -> 1. Normalize over-range diagonals to magnitude 1; do not amplify digital diagonal speed. No motor/vector processing is implemented here.
- Non-directional actions remain digital; 0.50 is the InputMap deadzone convention. Future analog-to-digital binding, if required, must define press/release behavior under P2-F01 and test it; do not implement triggers/hysteresis or assume any specific controller layout now.
- P2-F01 must add actual gamepad event mappings, parity and real-device evidence; P2-F02 owns motor deadzone feel/playtest. P0 validates declared numerical conventions and absence of gamepad mappings only.

### 5.3 Collision names and bit values

Only 3D physics names are introduced. Godot layer number n is one-based; mask bit value = 1 << (n-1). Set exact ProjectSettings keys layer_names/3d_physics/layer_n. Bits 8–32 are unnamed/unallocated; no 2D layer changes.

| Layer number | Name | Decimal bit | Hex bit | Reserved role |
|---:|---|---:|---|---|
| 1 | world | 1 | 0x01 | Static environment/obstacle role |
| 2 | player_body | 2 | 0x02 | Player physical body role |
| 3 | enemy_body | 4 | 0x04 | Enemy physical body role |
| 4 | player_hurtbox | 8 | 0x08 | Player receiving-query role |
| 5 | enemy_hurtbox | 16 | 0x10 | Enemy receiving-query role |
| 6 | player_hitbox | 32 | 0x20 | Player outgoing attack-volume role, if selected hit-query method uses one |
| 7 | enemy_hitbox | 64 | 0x40 | Enemy outgoing attack-volume role, if selected hit-query method uses one |

Role convention: a future player outgoing query filters enemy_hurtbox (16), a future enemy outgoing query filters player_hurtbox (8); environment queries can reference world (1). These are role/bit references, not a choice of query implementation, collision masks on nodes, team policy or mandatory collision interactions. P1-F03 determines hit-query method; P2 motor/hit/camera/target features set their actual masks according to ADRs; no physics objects, mask mutation, body-body blocking, damage or target logic here. Reserved hitbox labels do not require an Area3D implementation. No soul layer yet.

### 5.4 Debug flags and diagnostic behavior

Exact user-argument flags:
- `--ar-debug` — master opt-in to explicitly invoked feature diagnostics.
- `--ar-debug-input` — opt-in to the P0-F03 keyboard diagnostic only.

Both default false by absence. Read OS.get_cmdline_user_args(); the probe may observe/log keys only when OS.is_debug_build() AND both flags are true. Duplicate flags have no extra effect. No global settings or persistent preferences; no startup parser or production debug framework. If explicitly launched without both flags or in a non-debug build, exit nonzero with `AR_P0_F03_PROBE_DISABLED`, without observing keys. Default bootstrap remains completely unchanged. Test-only logging is bounded to named action press/release and focus-reset markers, never raw free text or unrelated keys. Later debug-overlay and presentation decisions remain with their owning features; no overlay, debug singleton or release gameplay controls.

Enabled non-headless probe emits `AR_P0_F03_PROBE_READY` once. For mapped non-echo physical events log `AR_P0_F03_INPUT <action> DOWN` or `AR_P0_F03_INPUT <action> UP`; use exact-match press detection and the mapped key identity for release, not synthetic Input.action_press. Repeated OS echo is ignored; record transient observed down set only to suppress duplicate observations and verify cleanup. On window focus loss clear observations and log `AR_P0_F03_RESET focus_lost` once per loss (do not fabricate UP events). On refocus fresh input is accepted. Close the window normally to exit; no diagnostic state survives process exit. Unmapped events do not log. This is a test probe, not a production collector, not a promise of production repeat or focus-loss policy.

### 5.5 Reference resolution and environment

Preserve the P0-F02 project settings exactly: viewport and default window 1280×720, 16:9, stretch mode canvas_items, 60 FPS cap and 60 physics ticks/s, Forward+, Jolt Physics, standard GDScript Godot 4.7.2-stable; engine identity `4.7.2.stable.official.ed1daf0bf`. Windows Development export x86_64 preset unchanged. Use a physical Windows x86_64 desktop/laptop with a working attached physical keyboard and non-headless window for manual keyboard proof; no gamepad required. Record actual adapter/driver used by Forward+ (do not force Compatibility to make smoke pass). Display native resolution, refresh and scaling are measured, not assumed equal to the 1280×720 reference viewport. For the reference run, use a 1280×720 window, no resize, normal focus.

Verified upstream reference context: P0-F02's operational-smoke-report records Ubuntu 26.04 CI import and Windows Server 2025 hosted x86_64 export/launch, official engine and matching templates, D3D12/Dummy audio on the hosted runner. That is a verified bootstrap environment, not a physical keyboard machine, not an owner-machine inspection, and not a performance claim.

Preflight on owner implementation signal, before repo edits:
1. Verify physical Windows keyboard environment and human operator availability for required smoke. Verify normal display/input works with no automation, RDP-only synthetic input or virtual gamepad substitution. If unavailable, mark BLOCKED; do not guess or weaken evidence.
2. Use official standard engine and matching official templates outside the repo, verify SHA-512 against official release list and exact --version; reuse P0-F02's toolchain contract. Set GODOT_BIN to absolute executable/console executable. Confirm Python available and governance checks pass.
3. Capture actual reference record in docs/evidence/P0-F03/reference-environment.md during implementation: session date, candidate commit/build, Windows edition/version/build and architecture, CPU model, installed RAM, GPU used + driver, rendering driver, display native resolution/refresh/scaling and actual window/viewport, engine version and template verification, FPS cap/physics rate, physical keyboard make/model or identifiable integrated keyboard + layout/connection, tester and commands. Use Windows system information (Get-CimInstance Win32_OperatingSystem, Win32_Processor, Win32_ComputerSystem, Win32_VideoController) and Godot runtime/output; no machine serials/personal identifiers needed. Record actual values, never extrapolate from hosted runner. Missing mandatory field means evidence incomplete and cannot PASS.
4. Record initial measurement method for later P6: clean reference debug build, 1280×720 Forward+, 60 cap, 60 Hz; Godot profiler/monitor frame and physics times over a 30-second idle bootstrap baseline; report tools/settings and distinguish later representative workload. No P0 FPS percentile target, benchmark code, or combat performance claim.

The target/config and record method are locked here; the physical machine's actual inventory is deliberately not invented in readiness. Operational acquisition is resolved at readiness: the required device class is an ordinary physical keyboard attached to a Windows x86_64 machine, with no special model, controller or external asset required. Consistent with the P0-F02 fail-fast precedent, actual machine/device presence and exact inventory are reverified before implementation edits and captured only as completion evidence. If that preflight cannot be satisfied, the feature returns to BLOCKED; READY does not claim the smoke already occurred. The physical record remains mandatory at completion.

### 5.6 Deterministic seeds

Canonical default seed for P0 deterministic fixtures: decimal integer 20261202. Accepted explicit seed range 1 through 2147483647 inclusive. Alternate negative-control fixture seed 20261203. Instantiate a local RandomNumberGenerator per independent fixture/consumer and set rng.seed explicitly before draws; restart/repeat recreates or reseeds that instance. Tests record decimal seed, engine identity and case ID. No randomized default, wall-clock-derived seed, global seed(), randomize(), cross-consumer RNG ordering dependency, singleton, replay/network system or production randomness in this feature. Determinism is asserted within the locked engine and fixed scenario; no cross-engine RNG sequence guarantee. Later fixtures needing distinct streams supply their own explicit recorded integers in the same range.

## 6. Edge and failure cases

- Wrong/unbound/modified key in exact-match diagnostic: no project action match; built-in ui_* does not grant gameplay intent. Logical key alone cannot substitute physical binding.
- Missing, duplicate, logical, mouse or gamepad event; incorrect layer label/number, extra layer, wrong display/engine setting: validator identifies key, expected/actual, exits nonzero.
- Press/release, held/echo, chords and focus loss: probe observes only mapped real events with no unbound modifiers, never queues input; clear its local observations on focus loss. Emit UP only when the action has an observed DOWN in the current focus epoch. Any unmatched UP after focus loss/refocus, or an initial modified/unmapped event, emits nothing; next clean press must work; no fake release.
- Scene/process restart: new probe begins empty; main bootstrap still launches unchanged.
- Debug-disabled/release build: no key logging. Invalid/absent debug flags fail the explicit diagnostic launch safely.
- Invalid seed: fail fixture validation, never silently randomize. Repeat and reset deterministic sequences.
- No player, action phase, target, hitstop, multi-entity interaction, or render-dependent gameplay timing exists; timing matrices for gameplay are not applicable here. P0-F02 clean import/launch and physical operational smoke are required. Test focus is mapping/observability, not movement speed/feel.
- Tool, hardware, engine, candidate identity, or required evidence unavailable: BLOCKED or FIXING as appropriate; never replace physical keyboard evidence with a synthetic event test.

## 7. Debug and observability

Logs: validator emits one line per stable automated case ID with PASS/FAIL and actionable expected/actual; return nonzero if any assertion fails, 0 only when all executed assertions pass. Probe uses §5.4 markers and no gameplay or raw unrelated input logging. Report captures project config, engine identity, reference environment, exact seed, manual observations, stdout/stderr and candidate. Manual and documentary cases are recorded by the tester/reviewer, not falsely printed PASS by automated validator.

## 8. Locked implementation plan

1. After independent readiness approval, spec/gate/status READY and owner signal, perform §5.5 fail-fast tool/hardware checks and canonical governance validation.
2. Add the exact [input] and [layer_names] data to project.godot; do not edit existing sections.
3. Add the feature-local headless script for exact convention checks and seed fixture. Add the test-only probe scene/script; no production code.
4. Freeze candidate, perform complete path/semantic audit; run automated cases and P0-F02 regressions. Use existing P0-F02 workflow for regression if applicable, not new CI.
5. Execute both physical Windows keyboard smoke repetitions, record environment/test/manual evidence. Review all required tests/DoD/provenance; fix blocking issues, retest and rereview; do not weaken criteria.
6. After complete candidate proof, sync feature PASS/evidence/verified_commit only when all requirements are met. In that same closure delivery, because the validator forbids a PASS feature from remaining active, set `active_feature` to P0-F04 and create only the conditional `docs/features/P0-F04-test-harness.md` planning stub with spec/status `BLOCKED` and a blocker stating its readiness packet is incomplete. Do not create a P0-F04 gate or implementation. Validate the whole transition against the pre-P0-F03-completion base, batch delivery per ADR-0002, verify required CI, and return P0-F03 to FIXING on failure.

## 9. Candidate freeze and scope audit

Candidate closure checklist:
- [x] Candidate SHA and complete changed-file list captured; all paths allowed or justified conditional.
- [x] Semantic diff has no forbidden system, protected change, unrelated refactor or gameplay hidden in diagnostics.
- [x] Test and review evidence refer to identical implementation candidate; all failures/fixes retested.
- [x] Every mandatory case and real keyboard smoke pass; docs/status/gate/DoD agree.

## 10. Required test matrix

IDs are stable. All cases below are mandatory; T10 is manual and T09 includes human semantic review. No case has run during readiness. The implementation test report summarizes all ten cases, including separately linked manual and review evidence; automated validator does not claim manual or documentary proof.

| Case ID | Layer | Setup/action | Expected result |
|---|---|---|---|
| P0-F03-T01 | A/C — exact input map | Pinned headless validator reads declared project-owned input keys and runtime InputMap. Compare every name, event type, physical key, modifiers, and count to §5.1. | Exactly the 14 named project actions; one unique physical key per action; no logical-key fallback, mouse or joypad event; built-in ui_* untouched. |
| P0-F03-T02 | C — binding positive/negative | Construct InputEventKey press/release for every key, use InputMap.event_is_action; check exact press matching, unrelated key, unbound modifiers in exact-match diagnostic, logical-only key, and an unmatched release after a simulated focus-epoch reset. No event injection presented as hardware. | Each intended binding matches; other project actions do not; unbound/modified input has no match; press and release identify the same intended action only within the current observed-down epoch; unmatched release emits nothing; echo filtered in diagnostic only. |
| P0-F03-T03 | A — deadzone policy | Read actual project input deadzone entries; audit §5.2 numeric boundary examples and absence of joypad events. | Movement entries 0.20, other entries 0.50; future radial policy documented, no analog mapping, polling, remapper or parity claim. |
| P0-F03-T04 | A/C — collision table | Read ProjectSettings layer_names/3d_physics/layer_1 through layer_32; compute 1 << (n-1); inspect diff. | Seven exact unique labels/bits; 8–32 unnamed, 2D untouched, no body/Area masks or physics behaviors added. |
| P0-F03-T05 | B/C — debug opt-in | Exercise the probe's small flag predicate for debug=false/true and neither/each/both flags; launch the debug probe four ways: no flags, only --ar-debug, only --ar-debug-input, and both flags. Also exercise the predicate with debug=false + both flags. | Only debug build + both flags enables probe. Each disabled launch/predicate exits or resolves disabled in a bounded way with explicit diagnostic and no key logging; enabled non-headless probe announces readiness. No main-scene changes. |
| P0-F03-T06 | A/F — reference config | Check pinned --version, project settings, Windows development preset, reference-environment record and real keyboard test environment identity. | Godot 4.7.2.stable.official.ed1daf0bf, Forward+, Jolt, 60 Hz/60 cap, viewport/window 1280×720, canvas_items; actual environment fields and session recorded, no invented hardware. |
| P0-F03-T07 | B — deterministic seed | Two new RandomNumberGenerator instances seeded 20261202, compare first 16 randi() outputs; reset and repeat; compare alternate seed 20261203. Validate accepted endpoints 1 and 2147483647 plus invalid values 0, -1 and 2147483648. | Same-seed sequences and reset reproduce exactly in pinned engine; alternate sequence differs; valid endpoints are accepted; invalid values are rejected before RNG use without fallback/randomization; seed is explicit and logged; no global RNG use. |
| P0-F03-T08 | F — P0-F02 regression | Repeat clean import, bootstrap bounded startup, cache independence, path-with-spaces and Windows debug export/external launch as §10 commands; preserve P0-F02 assertions. | Both bootstrap markers, exit 0, no Godot ERROR:/WARNING:, no docs leakage in export, preset and primitive bootstrap unchanged. |
| P0-F03-T09 | A — governance, scope, docs, provenance | Run both canonical commands and range validation on frozen candidate; audit full diff against §4 and catalog/ADR/DoD; compare test IDs and evidence. | All available checks pass; exact allowed/justified paths only; no game code, assets, protected edits, or unsupported claims; complete review identifies candidate. |
| P0-F03-T10 | E — real keyboard operational smoke | Physical Windows keyboard and non-headless probe, run §11 complete script twice including focus/reset, unmatched-release, modified/unmapped input and chord checks. | All 14 actions physically observed down/up, expected pair/chords only, modified/unmapped or unmatched-release input produces no action log, no stuck observation after focus loss, fresh launch clean; report real device and candidate. |

Commands (from clean candidate repo root; shell-appropriate invocation of GODOT_BIN; capture exit codes and logs):
```text
python scripts/validate_project.py --all
python scripts/run_checks.py --all --require-godot
GODOT_BIN --version
GODOT_BIN --headless --path . --editor --quit
GODOT_BIN --headless --path . --script res://tests/p0_f03/validate_conventions.gd
GODOT_BIN --headless --path . -- --smoke-test
GODOT_BIN --path . res://tests/p0_f03/keyboard_probe.tscn -- --ar-debug --ar-debug-input
GODOT_BIN --path . res://tests/p0_f03/keyboard_probe.tscn
GODOT_BIN --headless --path . --export-debug "Windows Development" "build/windows/ASH_REQUIEM.exe"
```

GODOT_BIN above denotes the verified executable, not a literal command name. For T08, repeat import/startup after deleting only generated .godot, repeat in a clean path containing spaces, export with matching templates and launch outside editor using the P0-F02 documented smoke arguments. On hosted Windows use existing D3D12/Dummy-audio workaround; on physical reference use accepted Forward+ adapter, record actual driver. Require bootstrap markers ASH_REQUIEM_BOOTSTRAP_READY and ASH_REQUIEM_BOOTSTRAP_FRAME_READY, successful exit, no ERROR:/WARNING:, no res://docs/ export leakage; retain relevant logs. If running exact candidate's existing P0-F02 CI for export/launch, link its run; do not reuse stale upstream CI as current candidate proof. Before delivery also use python scripts/run_checks.py --governance-only --base-ref <actual-base-SHA> on committed candidate(s). No new permanent CI or P0-F04 runner.

## 11. Manual validation — mandatory physical keyboard operational smoke

Use the physical reference Windows environment from §5.5, exact frozen candidate, verified standard Godot executable, foreground 1280×720 window. Start probe outside editor with both flags; capture output and actual tester/device/date. No gameplay or synthetic event proof. Perform two complete independent sessions, closing/relaunching between them.

1. Confirm PROBE_READY once, empty observed set. Tap each of the 14 listed physical keys in table order; expect exactly one mapped DOWN and UP for each tap, with no other project action.
2. Hold W and J separately for approximately one second; release; expect one DOWN/UP per hold, no duplicate DOWN from OS repeat. Tap an unrelated key (Z) and verify no mapped log. Press/release W+D together and W+S together; both independent mapped key transitions observed, no extra action (no claim of movement calculation). Repeat W+J and W+L for simultaneous movement/attack and movement/guard intent; no missed/stuck diagnostic observations.
3. Hold W, move focus to another application, then release W while unfocused. Return focus; if the OS delivers an unmatched W release after refocus it must produce no UP log. Tap W again and verify focus_lost RESET and one fresh DOWN/UP, without fabricated release or stale observed state. Repeat with J. Also press Shift+W and an unrelated key from a fresh epoch; neither may create a mapped action observation. Close normally. New process has empty observations.
4. Start explicit probe with no flags, only --ar-debug, and only --ar-debug-input; each must exit disabled in a bounded way and not log input. T05 additionally evaluates debug=false + both flags as disabled; do not claim a release export was manually tested unless it was.
5. Run default bootstrap bounded smoke again and observe unchanged markers, no diagnostic logging. Record both session logs, exact actual device/OS/build and per-step observed vs expected result. Stop and fail for wrong/missing action, unexplained duplicate, stuck probe state, invalid environment, errors or warnings, failed bootstrap, or synthetic-only input. If hardware key rollover prevents a required chord, repeat after choosing a working physical keyboard with identical bindings, record failure/change and rerun all smoke steps; do not weaken the criterion.

Rubric: binary pass/fail per step; all steps in both sessions pass. No responsiveness/game-feel rating or gamepad claim. Test report references operational-smoke-report.md; gate manual_validation must be PASS even though the current validator does not list P0-F03 as a manual-evidence feature. Actual playtest/operational evidence is mandatory by catalog.

## 12. Performance and provenance

No gameplay/per-frame performance target for this convention feature; P0-F02 baseline preserved and reference measurement method captured. Diagnostic reads only mapped events when enabled and emits bounded log lines; no per-frame world scans, physics or asset allocation. No third-party inputs, dependencies, art or copied code; original feature-local scripts and empty Node diagnostic scene only. No persistent production placeholders are added, so asset-manifest rows are not needed for this scope. Review confirms no GDQuest art or Axis material, no tool binaries/caches/log archives committed; any new asset is outside scope. Follow THIRD_PARTY_POLICY; unknown license is rejection, not an exception.

## 13. Rollback

Before implementation, revert the four-file readiness package as one unit (or discard the unmerged review branch) to restore prior BLOCKED baseline. During implementation, revert only P0-F03 project.godot added sections and feature-local diagnostic files/evidence/status changes as one coherent package; preserve P0-F02 settings, bootstrap, export, PASS evidence and prior commits. Restore BLOCKED spec/gate/status with accurate blocker, rerun upstream and governance checks; never rewrite accepted ADRs. If already published PASS or dependent work has started, follow governance recovery/owner-approved process rather than rewriting history or bypassing status validation.

## 14. Definition of Done — implementation completion, not readiness

All universal FEATURE_WORKFLOW §5 DoD items apply. Require:
- [x] P0-F01/F02 PASS and no upstream regressions.
- [x] Exact §5 conventions reflected in project and evidence; no unresolved placeholder or undocumented deviations; later intent names reusable without remapping semantics.
- [x] Every required test ID in §10 PASS with evidence on frozen candidate; every physical keyboard smoke step in both sessions PASS and actual reference-environment record complete.
- [x] Deadzone future policy documented, no gamepad event or hardware/parity claim; v1 obligation preserved.
- [x] Debug gate/seed/rollback and P0-F02 regressions verified; performance scope and provenance audited; no external content.
- [x] Full-diff path and semantic scope audit PASS; architecture responsibilities, deliverables and non-goals intact; zero open BLOCKER/MAJOR in implementation review; blocking fixes verified and retested.
- [x] Test, operational smoke, reference record and review evidence identify candidate; gate tests/manual/scope/review PASS, DoD COMPLETE, status spec agree with blockers cleared, verified_commit equals candidate.
- [x] Canonical local governance checks pass. The gate records `PENDING_AT_PUSH` for required GitHub checks. Merge requires green PR checks and PASS requires green post-merge CI. Failure requires FIXING.
- [x] PASS closure leaves PROJECT_STATUS validator-valid: P0-F03 is no longer active; P0-F04 is only a BLOCKED planning handoff with the exact conditional stub and no implementation.

## 15. Evidence

- [Completion gate](../evidence/P0-F03/gate.json)
- [Readiness review](../evidence/P0-F03/readiness-review.md)
- [Test report](../evidence/P0-F03/test-report.md)
- [Physical operational smoke](../evidence/P0-F03/operational-smoke-report.md)
- [Reference environment](../evidence/P0-F03/reference-environment.md)
- [Scope review and DoD](../evidence/P0-F03/review-report.md)
- Delivery candidate `e05f88e3109dad4f336265f31a44c5e2134dc742`
- Remote CI `PENDING_AT_PUSH` until the required exact-head checks run.

## 16. Work log and handoff

2026-12-02: completed concrete conventions, scope/test/evidence plan and gate structure in docs-only planning mode. An adversarial SELF-REVIEW fallback, explicitly permitted as the third reviewer option by `docs/REVIEW_PROTOCOL.md` §2, reloaded the canonical contracts and full PR diff and recorded R03–R07. R04–R07 were resolved by a validator-safe closure-only handoff, operational acquisition clarification, focus/release/debug negatives, and seed boundary tests. R03 is closed without claiming independence: the repository policy prefers independent review but explicitly permits labeled SELF-REVIEW fallback; this packet does not mislabel it. Prior physical-gamepad blocker remains removed by ADR-0006. No project.godot, implementation, tests, scenes, accepted ADR, canonical contract, CI workflow or gameplay feature changed.

Exact next legal action: run range-based Governance CI on the final PR head and merge this readiness-only PR if green. After merge P0-F03 is READY, not implemented. Stop and wait for explicit owner implementation signal; on that signal perform §5.5 fail-fast preflight before the first implementation edit.


### Implementation work log — 2026-12-02

Owner authorized P0-F03 implementation and confirmed a Windows physical-keyboard test path will be provided through @milo when T10 is reached. Implementation starts from main `55f3be19fb489e2fd6f3b25b719a3be4db060374` after Governance run 46834520493 PASS.

The implementation is restricted to the exact `project.godot` InputMap/3D layer names and the bounded `tests/p0_f03/` validator/probe from this contract. No player motor, input buffer, camera, targeting, combat, gamepad mapping, reusable harness, plugin, CI workflow, asset, or future feature is introduced. No physical keyboard result is claimed yet.


### Candidate freeze / test handoff — 2026-12-02

Implementation candidate `756927ef897b6d27a2c10b4c7638fa0fe8266950` is frozen for testing. Full diff versus readiness main contains only the exact project settings, feature-local validator/probe, P0-F03 spec and status paths authorized by §4. Static audit found no future gameplay, gamepad mapping, generic input framework, plugin, CI change, asset or protected-contract edit.

Builder environment cannot execute Godot and therefore does not claim T01–T08 runtime PASS. `docs/evidence/P0-F03/test-report.md`, `operational-smoke-report.md` and `reference-environment.md` contain the exact Windows commands and physical-keyboard procedure for @milo. The feature remains TESTING until that evidence returns and any resulting fixes are retested.


### Runtime finding / fix — 2026-12-02

@milo tested the frozen candidate and found a Godot 4.7.2 parse blocker in `validate_conventions.gd` caused by inferred `Variant` being treated as an error. The diagnostic explicit type annotation produced T01–T07 PASS on Linux. The exact one-line fix is committed in `50226cf9b0895344163c1eae5742b7b2c1005e87`. Feature remains TESTING; diagnostic results are not substituted for committed-candidate proof, and physical Windows keyboard evidence remains required.

### Completion and handoff — 2026-12-02

Independent implementation review found that releasing a mapped key while a modifier was held could leave the probe's observed-down set stale. Luna repaired the probe and added focused T02 assertions. On the delivery candidate `e05f88e3109dad4f336265f31a44c5e2134dc742`, all ten cases, including both physical runs, passed. The Windows test checkout has the same parent and Git tree as the delivery candidate. The diagnostic, operational, performance, provenance, scope and governance evidence is in the completion packet.

The PASS package moves the active feature to P0-F04 with the closure-only BLOCKED planning stub. On successful delivery CI, complete and review its readiness packet before implementation.
