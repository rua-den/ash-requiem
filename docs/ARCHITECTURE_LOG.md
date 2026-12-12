# Architecture decision log

Historical, dated entries. Newest plans go in `docs/ARCHITECTURE_CONTAINMENT_PLAN.md`.

## 2026-12-11 — Architecture Hardening V2 (formerly `ARCHITECTURE_HARDENING_V2_PLAN.md`)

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

### Stage 3 audit and proposal (audit only, 2026-12-12; no enemy code changed)

Measured on the merged tree: `grunt.gd` 911 lines, `elite.gd` 563 (extends `AshGrunt`), `caster/caster.gd` 663 (extends `AshTargetCandidate`, not the grunt), `enemy_pool.gd` 65, `grunt_director.gd` 94, models (`enemy_model.gd`, `enemy_animator.gd`) already presentation-only.

What each file mixes today:
- Presentation inside the enemy scripts: material conversion (`_collect_materials`, `_convert_part`), the tint/glow/squash uniform push with its change-detection key (`_apply_visuals`, `_vis_key`, `_vis_status_prev`), the hit flash, punch and armor flash timers, STAGGER and ARMOR labels, HP/posture bar, telegraph show/hide and progress, hit spark and damage number spawns in `_on_hit`, `_on_armored_hit`, `_on_status_damage`, the death dissolve and body sag in `_tick_death`, the ground marker. Roughly 40 percent of `grunt.gd` and about the same share of `caster.gd`.
- Decision, motor and attack: the state machine (`State` enum and the `match` in `_physics_process`), locomotion (`_locomotion`, separation, arena clamp, yank), attack start and windup lengths (string/punish selection reads player state), the strike (`_strike`, `receive_enemy_attack` payload), and token use (`request_token` in `_locomotion`, `release_token` in `_end_attack`).
- Hit reaction and status: `_on_hit` mixes four things in one function (armor check, flash and fx, hitstun and knockback numbers, juggle routing via `_air_hit`), plus `receive_issen`, `grapple_response`, `stagger`, launch and get-up (`_air_hit`, `_tick_air`, `air` body).
- Pool lifecycle: `park`, `unpark`, `reset_for_reuse` (about 60 lines in grunt, 50 in caster), and the `recycler` callable.

Genuinely shared today (byte-identical between grunt and caster): `setup`, `_die`, `stagger`, `park`, `unpark`, `is_airborne`, `_update_hp_bar`, `_player_position`. Near-identical with different constants: `_face`, `_separation`, `_move_clamped`, `_tick_death`, `_tick_air`, `_air_hit`, `_update_ground_marker`, `_on_status_damage`, `grapple_response`, the `reset_for_reuse` visual reset, and the `_physics_process` prologue (death tick, hit-count edge to `_on_hit`, hitstop hold, status speed scale, airborne branch). Elite already reuses the grunt through inheritance and overrides 16 methods; it duplicates the `_physics_process` prologue instead of calling it.

Proposed boundaries (composition, no new base class, no autoload; enemy scripts stay the composition roots and keep every public name, signal, `State` enum value and pooled-reset contract):
1. `EnemyBodyPresenter` (RefCounted, owned by the enemy): material list, flash/punch/armor-flash timers, `apply(state_look)` with the existing change-detection key, labels, bar update, dissolve and sag, `reset()`. Input is a small look struct that the enemy fills from its state (tint, weight, glow, energy); it never writes combat state. Risk: low to medium. The look values must be moved verbatim; the replay-safe check is a per-tick material uniform trace on both trees.
2. `EnemyAirborne` is already extracted (`AshAirborneBody`); fold `_air_hit`, `_tick_air` and the ground marker call into one helper used by grunt and caster. Risk: low.
3. `EnemyPoolLifecycle`: shared `park`, `unpark`, reset helpers for the common fields. Each enemy keeps its own `reset_for_reuse` order and calls the helper. Risk: medium, because a missed field only shows on the second life.
4. Decision and attack (`_physics_process` state machine, `_strike`, token handling) stay in the enemy classes. Grunt, elite and caster state machines differ in enums, timers and attack shapes; a shared decision layer would be speculative. The only shared piece worth lifting is a `step_prologue(delta)` returning "handled" for dead, hitstop and airborne so elite stops duplicating it. Risk: medium (tick order).
5. Typed tuning resources (caster already has `AshCasterTuning`): move grunt and elite constants only after the presenter and prologue are in, and only where the values and semantics are unchanged. Risk: low but touches many numbers, so do it last and diff the constants.

Constraints that must hold in every step:
- Pooling reset: `reset_for_reuse` must restore every field that `_ready` or a life could change, in the same order; `park` must keep `process_mode`, visibility and hurtbox layer handling. `AshEnemyPool.acquire` also clears the `chain_pulled` and `issen_kill` meta flags before reset, so presenter state must not hide such flags.
- Attack token: the grunt holds `_has_token` from `request_token` (in `_locomotion` and the elite `_approach`) until `_end_attack`, which every exit path calls (hit, stagger, grapple, launch, death, player dead, close timeout). `_die` calls `_end_attack` before `unregister`. Existing gap to keep in mind: `despawn_enemy` and `_remove_fallen` in the arena recycle an enemy without calling `_end_attack` or `unregister`, so a token holder removed that way leaves a stale holder in the director until `reset`. This predates the refactor; a refactor must not change it silently, and fixing it is a behaviour change that needs its own decision. Casters do not use tokens.
- Tick order: the hit-count edge check runs before the hitstop hold, status `speed_scale` multiplies delta before timers, and `_apply_visuals` runs at the end of the tick and on the hitstop and airborne early returns. Tests poke `state` directly (`anim_polish_smoke`, `audio_smoke`, `enemy_model_smoke`), so `state` stays a public field.
- Public names read from outside: `state`, `State`, `presentation_info()`, `get_state_label()`, `get_threat()`, `receive_issen()`, `grapple_response()`, `stagger()`, `recycler`, `speed_mult`, `died`, `hit_taken`, `attack_telegraphed`, `add_posture`, `is_broken`, `last_*` counters, `stable_id`, `alive`.
- Evidence needed before any code: an enemy parity trace like `refactor_parity_trace.gd` (seeded player stub driving grunt, elite and caster through approach, windup, active, hitstun, stagger, launch, grapple, death, pooled second life; per-tick state, position, timer, token holder count, uniform values) run on main and on the candidate, plus `enemy_grunt_smoke`, `elite_smoke`, `caster_smoke`, `enemy_model_smoke`, `perf_enemy_pool_smoke`, `grapple` and `aerial` smokes.

Risk estimate: presenter extraction (1) and airborne helper (2) are medium-low and independent; pool lifecycle (3) and prologue (4) are medium and must follow a trace; decision-layer unification is rejected as high risk with no current second caller. Estimated effort: 4 to 6 slices, one commit each, about the size of the weapon controller work per slice. Net line effect: grunt about 911 to 650, caster about 663 to 480, elite unchanged except the prologue.

### Stage 3 slice 1 — EnemyBodyPresenter (implemented)

New `game/enemy/enemy_body_presenter.gd` (`AshEnemyBodyPresenter`, RefCounted, one per enemy as `_look`). It owns the material lists, the flash, punch and armor-flash timers with the squash, the change-detection key, the STAGGER/ARMOR labels, the bar handle, the dissolve and the primitive-body sag, and the visual part of the pooled reset. The enemy still decides the look from its state (the per-archetype `match` stays in `_apply_visuals`) and hands `tint, weight, glow, energy` plus two label booleans to `apply`; the presenter never reads combat state. Look values were moved verbatim.
- Kept names: `_mats`, `_all_mats`, `_body_rest_scale` and `_armor_flash` stay readable on the enemy as read-only properties (tests read the first three, the audio director reads `_armor_flash`); `ARMOR_COLOR`, `HIT_FLASH_SECONDS` and `PUNCH_SECONDS` stay on the grunt and caster as aliases of the presenter constants, so there is one source. Removed as dead: `_base_color`.
- Ordering: grunt `_ready` still collects materials, attaches status, builds the bar, hides the telegraph, then builds the labels. `reset_for_reuse` now calls `_look.reset()` where the inline visual reset was; the independent status and model resets follow it.
- Evidence against baseline `f1d9128` (parity trace script, 6 seeds, four segments each: script, fuzz, despawn, arena): all 24 segment hashes and the full trace files identical; `replay_trace_run.gd` (off and empty), the 14 test-runner probes and the enemy, elite, caster, pool, encounter, arena, tutorial, aerial, status, target-lock, audio and anim smokes unchanged.
- Line counts: `grunt.gd` 911 to 760, `caster.gd` 663 to 605, `elite.gd` 563 to 564 (label, bar and material references only), new presenter 196.

### Stage 3 slice 2 — airborne helper (implemented)

New `game/enemy/enemy_airborne.gd` (`AshEnemyAirborne`, RefCounted, one per enemy as `_airborne`, wrapping the enemy's existing `air` body, which stays a public field). It owns the horizontal air knock, `apply_hit` (the juggle routing and the launch and juggle knock numbers), `fly` (arc, knock decay, clamped move through the enemy's `_move_clamped`, ground marker, landing spark) and `update_marker`. Grunt and caster keep a thin `_air_hit` (end attack, enter AIRBORNE, zero the timer) and `_tick_air` (enter GETUP on landing, run the class-specific get-up exit); elite inherits the grunt's and still overrides `_can_be_launched` and `_air_exit`. `_air_knock` and `_update_ground_marker` are gone from the enemies (no outside readers). Only ordering change: the landing spark is spawned before the state moves to GETUP; the spark does not read state.
- Evidence against the baseline: parity trace 6 seeds all four segments and the full trace files identical (the script, fuzz and arena segments cover launcher, juggle, spike, landing, get-up and death in the air for all three archetypes), replay trace, test runner and the enemy, aerial, elite, caster and pool smokes unchanged.

### Stage 3 slice 3 — pool lifecycle helper (implemented)

New `game/enemy/enemy_lifecycle.gd` (`AshEnemyLifecycle`, static functions): `park` (hide, disable processing, hurtbox off with the same direct `monitorable = false`), `unpark`, `disable_hurtbox_for_death` (the deferred `monitorable` change `_die` used) and `reset_shared` (rotation, receiver health, a hittable hurtbox on its authored layer, hidden telegraph; returns whether a receiver was reset so the enemy zeroes `_seen_hits`). Grunt and caster call it from `park`, `unpark`, `_die` and `reset_for_reuse`; each keeps its own state, `alive` and timer assignments and its own reset order (the shared call sits where the inline block was). Elite inherits the grunt's and adds its own fields after `super.reset_for_reuse()` as before. `process_mode`, visibility and the hurtbox layer handling are exactly the previous operations. The attack-token behaviour of `park` is deliberately untouched here (see the final behaviour-change commit).
- Evidence: the second-life case is covered by the parity trace in all four segments (pool acquire of the same node after death, in the scripted run for each archetype and many times in the fuzz and arena runs); 6 seeds identical, replay trace, test runner and the pool, enemy, elite, caster smokes unchanged.

### Stage 3 slice 4 — shared step prologue for grunt and elite (implemented)

`AshGrunt._step_prologue(raw_delta)` now holds the head of the tick once: death tick, hit-count edge, hitstop hold, chill scale, look timers, airborne timers and the airborne tick. It returns the status-scaled delta, or -1.0 when the tick was already handled; `_physics_process` is `delta = _step_prologue(delta)` and an early return on a negative value. Elite stopped duplicating it and overrides two small hooks instead: `_look_decay_delta` (the elite counts its flash and punch on real time, the grunt on chill-scaled time) and `_present_tick` (the elite also refreshes its posture bar on the early returns). Tick order is unchanged for both: edge check before hitstop, scale before timers, visuals at the end of the tick and on the hitstop and airborne early returns. The elite no longer decays an armor flash separately; its armor flash is provably always zero because `_in_armor()` is false for it, so `_on_armored_hit` is unreachable. The caster does not extend the grunt, interleaves its cooldown timer in the middle of this sequence and keeps its own prologue (no second caller for a shared object).
- Evidence: parity trace 6 seeds identical in all four segments (chill and hitstop on all archetypes, elite break and launch, death in every phase), replay trace, test runner and enemy, elite, aerial, status and pool smokes unchanged.

### Stage 3 slice 5 — typed tuning resources (not done, stopped on purpose)

Grunt and elite numbers are `const`s that are read by name from outside the enemy folder (`AshGrunt.ATTACK_DAMAGE`, `ATTACK_RANGE`, `CUE_SECONDS`, `WINDUP_SECONDS`, `YANK_DISTANCE`, `AshElite.MAX_POSTURE` and the static `posture_for_style` in the tutorial director, the Armory stats and five smokes) and are inherited by name from grunt to elite, so a resource would either duplicate those values (two sources of truth) or force edits in `game/tutorial` and the tests, which this lane does not own. The caster already has `AshCasterTuning`. Moving the rest is a values-only change that the parity trace could verify, but it touches roughly 60 numbers for no boundary benefit and no second caller, so it is left as its own issue if the owner wants it (start from `AshCasterTuning` and keep the public consts as aliases of the resource defaults).

### Stage 3 behaviour change — parked token holder (implemented, separate commit)

Not a refactor. `AshGrunt.park()` now ends the attack (which releases the director token) and unregisters the enemy from the director before it goes dormant, so `despawn_enemy` and `_remove_fallen` (the arena hands a living enemy to its `recycler`) no longer leave a stale holder in `AshGruntDirector._holders`. Before, with `max_attackers = 1` no other enemy could attack until `director.reset()`. Elite inherits the fix; the caster never takes tokens and is unchanged. The call is idempotent after a normal death (`_die` already ended the attack and unregistered) and a no-op during pool prewarm (no director yet); a freed director is guarded with `is_instance_valid`.
- Test: new `tests/playtest/enemy_token_park_smoke.gd` (grunt and elite holders recycled, the other enemy takes a token afterwards, and the real arena `despawn_enemy` leaves zero holders). It fails on the tree before this commit (5 checks) and passes after.
- Traces that legitimately differ from the refactor baseline: only the `despawn` segment of the enemy parity trace (the only segment that recycles a living holder; its hash and the post-despawn rows change). The script, fuzz and arena segments, the replay trace, the test runner and every other smoke are identical. The tutorial smoke passes unchanged.

## Stage 4 — arena composition
Extract encounter/spawn orchestration and session/presentation wiring where existing components do not already own them. Reuse encounter runner and enemy pool. Keep playtest arena as composition root; preserve training, endless, intro, restart, results, logger and style behavior.

### Stage 4 needs (audit only)

`playtest_arena.gd` is 623 lines and owns: scene loading and optional-scene fallbacks (`_ready`), world and boundary building, the wave loop and encounter runner glue (`_start_next_wave`, `_on_runner_wave_started`, `_spawn_vow_elite`, `_scene_for`), spawning and pool use (`_spawn_grunt`, `spawn_enemy`, `despawn_enemy`, `_remove_fallen`, `_on_grunt_died`, `_refresh_candidates`), player wiring (about 15 signal connections for HUD, logger, souls, rumble, afterimage, style meter), run end and economy settle (`_finish`, `_note_vows`, `_settle_economy`), fall and bounds recovery (`_enforce_bounds`, `recover_player`), restart and menu, tutorial and intro hooks, and style meter binding (`_style_*`, 6 handlers).
Proposed seams, each keeping the arena as composition root and every public method (`spawn_enemy`, `despawn_enemy`, `restart`, `recover_player`, `is_intro_open`, `grunts`, `wave`, `kills`, `stats`, `results`, `style_meter`):
- Run-end settlement (`_finish`, `_note_vows`, `_settle_economy`) into one `RefCounted` that takes the summary inputs; low risk, covered by `skill_tree_economy_smoke`, `skill_tree_vow_smoke`, `encounter_smoke`.
- Style wiring (`_style_*`) into a small binder; low risk, covered by `style_meter` and arena smokes.
- Enemy roster and spawn (`_spawn_grunt`, `_remove_fallen`, `_on_grunt_died`, candidate refresh, pool acquire) into an `ArenaRoster`; medium risk because the player's candidate array is shared by reference (`configure_targeting(selector, camera_rig, grunts)`), the spawn RNG order matters for seeded runs (`_rng` use order in `_spawn_grunt`), and the token constraint above applies to despawn.
- Wave director (`_start_next_wave`, runner glue, vow elite); medium risk, because Training, endless, authored encounter and tutorial branch inside `_physics_process` and `_wave_timer`.
Prerequisites: the arena smokes (`arena_integration`, `arena_bounds`, `encounter`, `intro_gate`, `perf_enemy_pool`, `target_lock`, `tutorial`, `shell`) as the guard; a seeded arena replay (`PlaytestSession.fixed_seed`) that records spawn order, ids and positions for several waves on both trees; and a decision on the stale token holder on despawn. Main-side work currently avoids this file, so the lane is free, but it should start only after Stage 3 settles the enemy contracts it calls (`setup`, `unpark`, `recycler`, `died`).

### Stage 4 progress (branch refactor/arena-composition)
Guard: `tests/tools/diagnostics/arena_parity_trace.gd` (seeded, public API only; 6 seeds x 9 scenarios: training, endless, encounter victory and defeat, intro gate, tutorial entry, restart, skill-tree flag ON with and without Vows). Per tick it records wave, kills, clock, each enemy (id, type, position, state, token), director attackers, style meter, HUD text and widget state, spawn events and the run-end settlement dictionary. Every slice must reproduce the baseline hashes byte for byte; the trace picks the Warden because Ronin's passive slow-motion runs on the wall clock.
1. HUD feed (done): `_process` gathers the HUD inputs into one small array and calls `set_stats` / `set_style` only when it changed (the clock keys on whole seconds, the style readout on rank, whole points and combo, the weapon-switch key text on `InputSettings.revision`). On-screen results are identical (HUD text and widget state sampled every tick in the trace).
2. Run-end settlement (done): `game/playtest/arena_run_settlement.gd` (RefCounted, `summarize(outcome, elapsed, player, souls, enemies_alive)`) owns the stats fold, vow lines and flag-gated economy settle. The arena keeps `_finish`, `finished`, `_last_summary` and `results`. Summary dictionaries, economy report and saved profile are byte-identical in the trace (flag OFF, flag ON, flag ON with Vows).
3. Style wiring (done): `game/playtest/arena_style_wiring.gd` (RefCounted) holds the read-only listeners (`bind_player`, `bind_enemy`, six handlers) feeding StyleMeter, run stats and mastery. Connect order is unchanged (player binding at the old spot in `_ready`, enemy binding right after the arena's own `died` connection). The arena keeps the public `style_meter`, `stats` and `mastery`.
4. Enemy roster and spawn (done): `game/playtest/arena_roster.gd` (RefCounted) owns the spawn ring maths, pool acquire, placement, `setup`, the stable id counter and `recycle`. It holds the arena's own seeded `RandomNumberGenerator`; the draw order (a `randf` only when the player is near the centre, then one `randf_range`, drawn even for an explicit position) is unchanged and pinned by `tests/playtest/arena_roster_smoke.gd` plus the trace. The `grunts` array stays on the arena (shared by reference with the player), as do the `died` connection, kill bookkeeping, `_remove_fallen` and `despawn_enemy`. The stale token holder on despawn/fall is deliberately NOT fixed here (still needs its own decision): `recycle` does not call `_end_attack` or `unregister`.
5. Wave director (done): `game/playtest/arena_waves.gd` (RefCounted, holds the arena) owns `advance` (runner spawns or the Training/endless wave timer), `start_next_wave`, the runner wave-start glue, the Early Elite Vow spawn and `scene_for`. State (`wave`, `_wave_timer`, `runner`, scenes) and the tutorial early-return stay on the arena, which keeps `_start_next_wave` as a one-line delegator for tests. `MAX_ENEMIES` and `ELITE_EVERY` remain readable on the arena. Stale token holder on despawn: still undecided, untouched.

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
