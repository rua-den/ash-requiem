# Architecture Hardening V2

Status: IN PROGRESS. Baseline and code map are in place. The targeting, dodge charge, guard stance and Chain Issen bookkeeping extractions are implemented.
Scope: behavior-preserving maintainability and AI context improvements. No gameplay redesign, new content, engine migration or balance changes.

## Evidence and risks
Initial main-branch inspection (2026-12-11): player.gd 1602 lines, grunt.gd 883, playtest_arena.gd 530, action_runner.gd 325. These are sampled counts, not a full repository audit. Player owns defense, Issen, targeting, weapon switching, charge and aerial coordination; grunt mixes AI and presentation. README status and AGENTS push rules disagree; game directory map omits bow. Preserve existing CombatAction resources, ActionRunner, registries and test seams.

## Stage 0 — baseline and inventory (blocking)
- Baseline main is `e67f2a2fcf9edd88c13d3aedfd8d25b3262062ff`. The plan branch initially differs only by this document. Before changing gameplay, record Godot version, environment, full tracked source inventory, LOC by module, dependency edges (including scenes, signals, dynamic calls and resources), hub callers and shared state ownership.
- Run validate_project.py, run_smokes.py and existing replay/performance checks; archive baseline logs and hashes outside tracked source unless evidence policy requires otherwise.
- Record existing failures separately; do not silently change expectations. Capture representative ground/aerial, dodge/guard/Issen, weapon switch/charge/grapple, character kits, enemy pooling and encounter flows.
- Identify public methods, signals, scene node paths, serialized resources and tick ordering to preserve. Confirm extraction boundaries against actual source before coding.
- Use the Linux headless CI engine version for comparable baseline and candidate checks. The checked-in P2-F04 replay steps the selector directly; it does not exercise the production player’s targeting adapter. Capture and compare a production arena trace for the first extraction as well. Run headless pooling checks and reserve windowed FPS, Windows export and manual visual verification for an environment with the matching renderer, templates and hardware.

### Baseline evidence

- Godot 4.7.2 stable, Linux x86-64, Python 3.12.16. `python scripts/inspect_architecture.py --ref e67f2a2f --summary` reports 422 tracked source files, 61,867 physical lines and 1,236 static dependency pairs. Omit `--summary` for per-file edges and runtime call sites. The static graph does not resolve dynamic receivers or UID-only references.
- P2-F04 targeting and P3-F01 light chain each produced 480 consecutive physics ticks at 60 Hz in two headless runs. State and event records matched after excluding render records, timestamps, machine paths, rendered-frame counts, and the debug FPS counter and label.
- The production lock smoke captured 24 byte-identical checkpoints across three isolated user-data runs. To reproduce, run `ASH_TARGET_LOCK_TRACE=1 godot --headless --path . --script res://tests/playtest/target_lock_smoke.gd` and compare the complete lines beginning with `TARGET_LOCK_TRACE `. The baseline SHA-256 of those lines is `72e5a6b62268c98ec5b1793234c97fd23347749e4f722b8c95e1b08214ef6e9c`.
- The first full baseline test runner exposed a scheduling failure in `P2-F02-T09`. The motor fixture now flushes queued test input before checking the physics ticks. The fix preserves all 40 motor assertions. The corrected runner passed 14 probes and the baseline passed all 53 playtest smokes.

## Stage 1 — AI context and documentation
- Reconcile README with PROJECT_STATUS.json and actual build; clarify status is bookkeeping, not a gate.
- For this refactor branch, use local agent commits and owner-controlled publishing, consistent with the orchestration handoff in `AGENTS.md`.
- Extend game/README.md as canonical code map rather than duplicate it. Add module-local entry points, ownership, dependencies, extension recipes and targeted test commands only where useful.
- Generate compact source inventory/dependency report with reproducible script; exclude assets, generated caches and historical evidence from default AI context. Avoid duplicating gameplay contracts or ADRs.
- Acceptance: fresh agent can locate files and tests for adding a weapon, character, enemy or UI change without reading unrelated modules.

## Stage 2 — player extraction (serial, highest risk)
Keep player.gd as composition root and compatibility facade. Extract one cohesive responsibility at a time, preserving call order and state ownership.
1. Targeting/aim adapter: extract roster configuration, candidate lookup, selector snapshot and receiver validation in the first slice. Keep input edge consumption and synchronous lock event emission in the player at their original tick positions. Preserve the player façade used by the arena, bow, and lab scenes. Review facing and aim assist separately after the first slice passes.
2. Dodge/defense: start with the charge history, cooldown, lockout and refund. Keep the dodge motion, invulnerability, guard and damage transitions in Player while reviewing their shared tick order.
3. Issen: threat cues, eligibility, chain lifecycle.
4. Weapon controller: slots, switching, carry, charge and rig notifications; isolate presentation adapter where appropriate.
5. Aerial and ability coordination: only extract if baseline dependency audit confirms a clean seam.
Each extraction gets its own commit, focused tests and replay comparison. Do not split tightly coupled state merely to hit a line count. Avoid new autoloads, service locators, circular dependencies or duplicated mutable state. Retain public signals/methods and scene compatibility until callers are migrated deliberately.

### First targeting extraction

- `game/player/player_targeting.gd` owns roster configuration, candidate lookup, the selector snapshot and receiver validation. The player still consumes lock edges, publishes lock changes before receiver validation and owns combat facing, lunge, and the availability flag used by the current tick.
- `player.gd` decreased from 1,601 to 1,558 physical lines. The candidate passed 53 playtest smokes and 14 probes, including the existing bow, targeting and enemy-pool checks. Both 480-tick replays and all 24 production lock checkpoints match the baseline under the comparisons above. The pool smoke reports a 0.24 ms median against its existing 5 ms limit.
- The Windows release build succeeded on retry and produced a Win64 executable. The initial build reported identical renderer cleanup errors at exit on the pinned baseline and candidate. Interactive Windows play and windowed FPS remain Stage 5 checks.

### Attack-aim extraction

- The player targeting adapter owns the attack-facing calculations, including legacy soft correction, live hard-lock priority, nearest eligible melee selection and the proximity rule that blocks lunge. Player owns the action latch, motor writes, lunge distance and startup timing.
- `player.gd` is now 1,513 physical lines. The two 480-tick replays and the 24 production lock checkpoints match the pinned baseline. Three new production swing checkpoints match the pre-extraction player for soft aim with lunge, hard-lock priority and a nearby lunge blocker. Reproduce those checks with `ASH_TARGET_AIM_TRACE=1` on `target_lock_smoke.gd`.
- The parallel smoke matrix exposed two fixture timing assumptions. The audio check now steps the newly started duck tween before sampling volume. The light-chain probe delivers synthetic input before the scheduled physics step and still asserts contact at ticks 36, 63 and 90.
- Windows release export succeeded on retry.

### Dodge charge extraction

- `game/player/player_dodge_economy.gd` owns the charge history, cooldown, lockout and refunds. The player still controls input, movement, invulnerability, guard and damage. Existing Nokori accessors and per-character tuning are preserved.
- The 15 baseline checkpoints for charge boundaries, lockout, refund, resets and compatibility properties match the extracted version byte-for-byte. A separate 196-row gameplay trace matches the original for movement, invulnerability, charge recovery and the denied fourth press. Both 480-tick replays match.
- The focused mechanics, fighter and defense smokes passed. The Win64 export succeeded. Gameplay on Windows and windowed FPS remain Stage 5 checks.

### Guard stance extraction

- `game/player/player_guard.gd` owns the active stance, start tick, facing, perfect-guard window check and movement request. Player decides guard eligibility and continues to order incoming hit outcomes, chip damage, Deflect setup, runner resets and signals.
- Existing guard properties remain readable and writable, including guard cancellation from the aerial controller. Normal release clears facing, and full reset also clears the start tick.
- The 267-row guard replay and 26 direct-event checkpoints match baseline `d3732b7`. They cover guard movement, perfect-guard timing, chip damage down to 1 HP, unblockable strikes, invulnerability priority and synchronous damage/death callbacks. Both 480-tick lab replays also match. The Win64 export succeeded.

### Main sync and Chain Issen extraction

- Merged main `6aaccef` with Pyre and Vigil progression, the procedural longbow, armor readability and the lock-successor update. The lock smoke retains the trace and now expects lock-off on range loss, with a successor on target death. The merged tree is baseline `8793062` for this slice.
- `game/player/player_issen_chain.gd` owns the link count, inclusive deadline and used target instance IDs. Player keeps motion, eligibility, Vigil tuning lookup, hit application, kill metadata and signal order. The shared cap still governs continuation, and the runtime window still sets the deadline.
- The chain smoke checks an extension on the exact deadline and expiry on the following tick. The 42 Chain Issen and Vigil trace records, 26 lock and aim checkpoints, and both 480-tick lab replays match the merged baseline. Win64 export succeeded on retry.

### Main sync 2 and re-pinned baseline (2026-12-12)

- Merged local main `bfe38de` (skill tree, Vows, tutorial, animation, UI, hair, `move_blocked` diagnostics, Edge and Vigil hooks) into the lane branch `refactor/hardening-v2-lane`. The merge was textually clean, with no conflicts. Main is not changed by this work; the sync is one-directional (main to refactor).
- Baseline is main `bfe38de` WITHOUT the refactor, checked out in a second worktree. The candidate is the merged branch. Both ran with the same engine (Godot 4.7.2 Windows console, `--fixed-fps 60`) and a private `APPDATA`.
- New tool `tests/tools/diagnostics/refactor_parity_trace.gd`: seeded input fuzz (keys, switch, charge, guard, dodge, Issen cues, incoming attacks, repeated `set_loadout`) over four two-weapon loadouts, 1,500 ticks each, one row per tick plus every public signal. It only reads public APIs and runs on both trees. Run `--script res://tests/tools/diagnostics/refactor_parity_trace.gd -- ticks=1500 seed=7 trace=<file>` and compare the files byte for byte.
- Results, baseline vs candidate (all identical): parity fuzz seeds 7, 31 and 99 (about 6,300 rows each, byte-identical files; coverage includes 135 weapon switches, 20 perfect guards, 22 Issen, bow charge releases, grapple rows and 2 carry-cases); `target_lock_smoke.gd` with `ASH_TARGET_LOCK_TRACE=1 ASH_TARGET_AIM_TRACE=1` (26 trace lines, sha256 prefix `810b8e9f6ac343fc`); the P2-F04 targeting lab replay (487 rows) and P3-F01 light chain lab replay (482 rows) after dropping render records, timestamps and the debug FPS counter; `replay_trace_run.gd mode=off` (hash `9b373a3c...de064`, 1,320 ticks, four weapons, grunts); `tests/test_runner.gd` (14 passed, 0 failed) on both.
- No behaviour difference was found, so no fixes were needed. The baseline tree needed the lane's `target_lock_smoke.gd` copied in because the trace output lives in the lane branch; that file only prints.

### Weapon controller extraction (Stage 2.4)

Three slices, one commit each, all in `game/player/player_weapons.gd` (`PlayerWeapons`, a `RefCounted` that holds a back-reference to the player like the aerial controller does). Every slice was checked against the main `bfe38de` baseline with the parity fuzz (seeds 7, 31, 99; byte-identical), plus `weapon_switch_smoke`, `bow_smoke`, `weapon_smoke` and the new `player_weapons_smoke`.

- Slice 1, slots and rigs: the module owns the slot array, the active slot index, per-slot runner, tuned actions and rig construction and teardown, the offhand mount, the swap spark, the animation library swap, rig visibility and the `rig.on_*` forwarding. Player keeps the loadout resource, `set_loadout` order (teardown, loadout write, build, active index, runner reset, hit-instance reset, activate, signal, log), the `weapon_loadout`/`action_runner` fields and every signal. `_slots` and `_active_slot` stay readable and writable on the player as properties of the module. `player.gd` went from 1,552 to 1,389 lines.

- Slice 2, switching and carry: the module owns the switch buffer tick, cooldown tick, legality (recovery cancel rules), the switch itself (rig unequip, runner resets, loadout active index, swap spark) and the combo carry. Player still owns the signals' receivers, the hit/hitstun/dead/Issen/zip state that legality reads, `_can_interrupt_action`, and the call order inside `_decide_request` and the action step (pull buffer, Issen/zip/deflect, step switch, dodge; carry before the runner step). The module reaches player state through its back-reference only; the cooldown and carry constants moved with the code. `player.gd` is now 1,264 lines.

- Slice 3, charge: the module owns the hold flag, hold ticks and level, the level thresholds scan, `charge_changed` and rig `on_charge` emission, and the release (facing, `_dash_dir` write, follow-up start, `weapon_charge_release` log). Player keeps `_release_facing`, the aerial and defense readers of the hold flag, and the tick position of the step. `_charge_frozen`, `_charge_ticks` and `_charge_level` remain readable and writable on the player as properties of the module (the aerial controller, the flow sweep and the input fuzz read `_charge_frozen`).
- Evidence on the final slice state against baseline `bfe38de`: parity fuzz seeds 7, 31 and 99 byte-identical after each slice; the 26 lock and aim trace lines, the P2-F04 and P3-F01 lab replays (normalized), `replay_trace_run.gd` hash and the 14 test-runner probes identical. New `tests/playtest/player_weapons_smoke.gd` covers slot ownership and compat properties, switching with cooldown and buffer, and the charge hold and release.
- `player.gd`: 1,552 lines before this stage, 1,224 after; `player_weapons.gd` is a new file of about 420 lines. The module reads the player through a back-reference (`Object`) like the aerial controller; this is the main review item, because a typo in a player field name becomes a runtime error rather than a parse error (the smoke and parity fuzz exercise every path).
- Stage 2.5 (aerial and ability coordination) is skipped: `player_aerial.gd` is already a separate class, and what remains in `player.gd` (dodge, dash, Issen, guard transitions, zip, hit outcomes) is one tick-ordered state machine that shares `_dodge_left`, `_guarding`, `_issen_left`, `_hitstun_left` and the runner with the extracted pieces. There is no clean seam without moving the whole machine.

## Stage 3 — enemy boundaries
Audit grunt, elite and caster before choosing common seams. Separate presentation (materials, telegraphs, bars, death visuals) from decision/motor/attack and hit reactions. Share only proven common behavior, preserve pooling reset and attack-token release. Move tuning to typed resources only when values and semantics can be preserved. No speculative base-class hierarchy.

## Stage 4 — arena composition
Extract encounter/spawn orchestration and session/presentation wiring where existing components do not already own them. Reuse encounter runner and enemy pool. Keep playtest arena as composition root; preserve training, endless, intro, restart, results, logger and style behavior.

## Stage 5 — guardrails and final verification
- Add architecture checks for forbidden production-to-spike references, domain-to-UI dependencies and newly introduced cycles where detectable. Document dynamic-reference limitations.
- Report file sizes and fan-in/fan-out; >500 lines prompts responsibility review, >800 prompts extraction assessment, not automatic failure.
- Verify all existing resources/scenes load, public contracts remain compatible, full smokes and validator pass, baseline replay combat states/ticks/events match (normalize only explicitly non-authoritative fields), no timing/hitbox/balance changes.
- Run existing performance gates on comparable hardware/settings; do not invent new thresholds. Build Windows and manually verify menu, character selection and representative combat.
- Independent review: inspect diff, state ownership, regression evidence and remaining risks. Update code map and handoff.

## Execution / parallel lanes
Stage 0 first. Documentation can run independently of player extraction once baseline is pinned. Player extractions are serial; enemy and arena work may run in parallel only if file ownership and integration contracts are disjoint. Max four worktrees per AGENTS.md; orchestrator owns shared hub files and integration. Each lane declares allowed paths, forbidden paths, smoke command and rollback point. Merge baseline updates deliberately and rerun full suite after integration. Sync upstream changes from main into the refactor branch. Publish refactor work on that branch for review. Keep commits small and reversible.

## Definition of done
- Measured baseline and final inventory/dependency report.
- Reduced hub responsibility and explicit single ownership of mutable combat state; no arbitrary LOC target.
- Existing gameplay, timing, hitboxes, resources, public API and deterministic replay preserved.
- Full validator/smokes, relevant replay/performance gates and Windows build evidence attached.
- AI entry docs current, extension recipes tested, no conflicting instructions.
- No unrelated features, balance changes or generated artifacts committed.

## Decisions requiring owner review
- Confirm whether to include optional aerial/ability extraction after dependency audit.
- If baseline tests fail or replay fixtures are missing, agree on remediation before claiming behavior equivalence.

Rollback: revert the individual extraction commit if any regression cannot be explained and fixed without scope expansion. Keep main untouched until reviewed integration is approved.
