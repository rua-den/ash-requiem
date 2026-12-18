# ASH REQUIEM full codebase review

**2026-12-18** · `main` · reviewed commit `590816d0c590e4d9df6975ffd0bbb9bd885858b1`

**Godot 4.8.stable.official.6b1d9928d** · Linux x86-64 headless · 60 Hz simulation

**Full suite** — `python scripts/run_smokes.py --jobs 4` returned **101 passed, 3 failed, 104 total** in 494 s. The unit runner passed. All three failed jobs passed on later separate runs. The original suite remains red.

| Failed smoke | Four-worker result | Follow-up |
|---|---|---|
| `flow_sweep_smoke` | Script error passing an arena to the restart helper | Direct headless repeat passed 199 Ronin and 193 Kagari checks |
| `perf_enemy_pool_smoke` | Median 7.36 ms against a 5 ms spawn budget | 5.51 and 5.87 ms with other work active, then PASS in isolation |
| `show_fps_smoke` | Two samples 1 ms apart after a 950 ms stall | Repeated at 1 ms with other work active, then PASS in isolation |

**Fix first** — [ten priorities](#fix-first) start with lost combat events, the Issen wall crossing and wall-clipped launches. Distribution also requires provenance for the three skill atlases.

### Scope and checks

- This is a review of the complete pinned tree. The architecture inventory covered 542 tracked source, scene, resource, configuration and workflow files, 85,573 lines and 2,559 dynamic sites. `python scripts/inspect_architecture.py --summary` and `python scripts/validate_project.py` completed successfully. Static scans were combined with code-path inspection and targeted runtime probes. They cannot prove the absence of dead code.
- The full suite ran in a separate checkout. External probes used the same engine with `--headless --fixed-fps 60 --path .` unless a test explicitly measured wall time. Each scenario below names the fixture or code path and the observed values. No probe files belong in the project.
- Cold runs of `tests/playtest/support/replay_trace_run.gd` in both off and empty modes produced 1,320 ticks and SHA-256 `8273a9366b33504942f1e6d5fc6688ea7c394a8f4ce266b176002ec2e2a66ffc`. This covers the scripted inputs only. The historical hash in STATUS is not an acceptance baseline for this revision.
- `godot --headless --fixed-fps 60 --path . --script res://tests/tools/diagnostics/physics_tick_bench.gd -- 1800 - twin_blades,katana 5` reported physics median 2.01 ms, mean 4.07 ms, p90 10.18 ms, maximum 108.59 ms and zero additional spark pool misses. The suite was running concurrently. The benchmark's extra grunt positions use unseeded randomness, so maxima are not comparable across runs.
- At 15 overlapping unique hurtboxes the gauntlet sample accepted 15. At 16 it accepted zero with `query_saturated`, matching the explicit rejection test in `tests/integration/p2_f08_hit_probe.gd:64–68`. Registry overflow similarly rejects before applying damage at `game/combat/melee_hitbox.gd:189–192`. No ordinary five-enemy encounter was shown to reach these limits.
- The selector checks 15 m / 7 m hard and 8 m / 2 m soft bounds, duplicate IDs, viewport, sight, tick gaps and confirmed defeat before succession. The independent melee and Issen paths are covered separately below. Input checks included edge pruning, radial deadzone, trigger handling, rebinding, tutorial glyph lookup, pause and disconnect.
- Regenerated weapons in a disposable archive using `godot --headless --path . --script res://tests/tools/authoring/weapon_content_authoring.gd`. Comparing the entire weapons folder found eight byte differences. The chain whip and twin blades definitions and twin blades heavy orbit differed in property order. Five rig scenes differed in generated IDs, optional null shader parameters or transform rounding of roughly 0.00000002. No gameplay-value drift was identified. Regenerated gauntlet and weapon-content checks passed 3/3.
- Matched 51 non-import third-party files with CC0 manifest records and verified all 12 motion buffers against the recorded Kagari glTF. Regenerating audio with `game/audio/tools/generate_audio.py` reproduced all 47 WAV files byte for byte. The menu backdrop and loadout icons have project capture tools. The branding notice records provider terms, with incomplete generation history. The policy check concerns the records in this revision.

## Summary

| Lane | Area | BLOCKER | MAJOR | MINOR | RULE-VIOLATION | TEST-GAP | Total |
|---:|---|---:|---:|---:|---:|---:|---:|
| 1 | Combat core and determinism | 6 | 2 | 0 | 1 | 0 | 9 |
| 2 | Input and replay | 2 | 3 | 0 | 0 | 0 | 5 |
| 3 | Targeting | 2 | 1 | 0 | 0 | 0 | 3 |
| 4 | Resource lifetime and performance | 2 | 2 | 3 | 0 | 0 | 7 |
| 5 | Enemies, encounters and settlement | 5 | 3 | 0 | 2 | 0 | 10 |
| 6 | Weapons and generated content | 3 | 0 | 0 | 1 | 0 | 4 |
| 7 | Characters, skins and animation | 0 | 1 | 1 | 3 | 0 | 5 |
| 8 | UI, settings and persistence | 2 | 4 | 3 | 0 | 0 | 9 |
| 9 | Environment and rendering | 0 | 1 | 1 | 0 | 0 | 2 |
| 10 | Build, CI, tests and documentation | 3 | 0 | 1 | 0 | 4 | 8 |
| 11 | Third-party provenance | 1 | 0 | 0 | 0 | 1 | 2 |
| | **Total** | **26** | **17** | **9** | **7** | **5** | **64** |

Each fix lane names one lead folder. Assign one writer per shared file and serialize its changes, especially player.gd, the bow shooter, the logger and the settlement writers. Coordinate the proposed smoke edits with their owners. IDs stay fixed when priorities change.

## Findings

### 1. Combat core and determinism

#### ID: R-1-01

- Severity: BLOCKER
- Where: `game/combat/hit_receiver.gd:35–48` apply_damage, `game/enemy/grunt.gd:214–220` _step_prologue, `game/enemy/elite.gd:213–226` _on_hit
- Problem: Concurrent hits lose all but the last reaction. This changes actual HP on broken elites and can erase status, posture and combo events.
- Failing scenario: Break a 300 HP elite at (0,0,−4) with add_posture(100). After two ticks spawn three air_light_1 BowArrows from (0,1.2,−0.7), speed 24, yaw −2.25°, 0°, +2.25°, same instance, distinct arrow indices.
- Evidence: Probe at tick 5 gave hits=3 hp=285 reacted=0. Ticks 6–10 stayed at hp=280 reacted=1. Three 5-point hits with the 2× break bonus should leave 270. Two consecutive apply_damage calls with twin_blades_light_1_hit then light_opener_hit also produced only the latter reaction and no burn.
- Fix: Queue accepted events per receiver and consume each once in order in the grunt, elite and caster hit handlers. Handle synchronous Issen and nested status events without double consumption. Clear the queue on reuse. Add both cases to bow_smoke and status_effects_smoke.
- Fix lane: `game/combat/`
- Status: [ ] open

#### ID: R-1-02

- Severity: BLOCKER
- Where: `game/player/player.gd:1125–1146` _issen_candidate, 1175–1214 _start_issen and _issen_step
- Problem: True Issen can cross a wall and can move away from the victim in square arena corners. The chain uses the same path.
- Failing scenario: Use the issen_smoke floor and cue stub at (0,0,−2.5). Place a layer-1 static box sized (4,4,0.06) at (0,1,−1.3), tap Dodge during cue, wait 15 ticks.
- Evidence: Probe ended at (0,0.9,−4) with one receive_issen call. The path assigns global_position directly. With player XZ (10,9) and target (10,10), the radial clamp chose (7.218,8.301), behind the player.
- Fix: In player.gd validate sight and the swept body path before awarding a strike, bound the endpoint to the playable square with body clearance and stop at obstructions. Apply the same sweep to _zip_step at 1071. Extend chain_issen_smoke with wall and corner controls.
- Fix lane: `game/player/`
- Status: [ ] open

#### ID: R-1-03

- Severity: BLOCKER
- Where: `game/player/player.gd:1148–1173` _deflect_ready and _find_attacker, 1216–1241 _finish_issen, `game/enemy/caster/ash_bolt.gd:95–103` _physics_process
- Problem: Deflect can target a dead or recycled shooter and grant a chain link without a valid strike.
- Failing scenario: Kill a caster while its bolt is 1.7 m from a guarding player. Perfect-guard the bolt, then press Attack inside the follow-up window.
- Evidence: Arena probe gave dead=true, in_roster=false, result=perfect_guard, target_dead=true, ready=true. In a second probe a removed, disabled stub still got one deflect call and chain=1. An object can survive death in the pool. Link advancement precedes validation.
- Fix: In player.gd store and recheck the original stable ID, roster membership and live receiver at arm, start and impact. Never fall back by proximity for an explicit missing ID. Guard bolt stagger by the same identity in ash_bolt.gd. Test death, reuse and mid-dash invalidation in caster_smoke.
- Fix lane: `game/player/`
- Status: [ ] open

#### ID: R-1-04

- Severity: BLOCKER
- Where: `game/player/player.gd:921–923` _action_request, `game/combat/action_runner.gd:75–93` reset and _discard_owned_edges
- Problem: A legal follow-up press disappears when movement starts on the same late recovery tick.
- Failing scenario: On a flat floor with no nearby enemy, tap the default light attack, wait 28 physics frames until light_opener elapsed_ticks=27, then press Move Up and Light together.
- Evidence: Probe without movement started light_follow. With movement the next state was neutral, reason=move_cancel. The runner buffer is checked before the fresh edge is moved into it, then reset drains that edge. Tick 28/60 is inside the 0.47 s window.
- Fix: In player.gd give pending fresh attack and heavy edges priority over movement cancellation, or buffer them before evaluating the move cancel. Add the paired tick-27 cases to player_mechanics_smoke.
- Fix lane: `game/player/`
- Status: [ ] open

#### ID: R-1-05

- Severity: BLOCKER
- Where: `game/combat/action_runner.gd:219–260` _fire_buffered and _after_window_start
- Problem: Buffered light and heavy transitions stay legal past the end of their authored windows.
- Failing scenario: Equip gauntlets, force_start gauntlets_light_2, set elapsed_ticks=17, inject Light and call step grounded with the production 18-tick buffer.
- Evidence: Probe started gauntlets_light_3 at 18/60 = 0.30 s. The window ends at 0.28 s in game/weapons/gauntlets/actions/gauntlets_light_2.tres:13. Both buffered branches check the lower bound alone, unlike _in_window at 308.
- Fix: In action_runner.gd enforce half-open ends using the existing window helper, retaining early inputs until eligible and respecting neutral fallback. Test just before, at and after both upper bounds in gauntlet_chain_smoke with buffering enabled.
- Fix lane: `game/combat/`
- Status: [ ] open

#### ID: R-1-06

- Severity: BLOCKER
- Where: `game/combat/local_hitstop.gd:9–28` request and is_held, `game/combat/melee_hitbox.gd:207–209` step_hit
- Problem: Pause consumes local hitstop while the participants’ simulation remains frozen.
- Failing scenario: Call request_feedback(0.1, Engine.get_physics_frames()) on a receiver, advance one tick, pause for nine engine physics frames and resume.
- Evidence: Probe gave held=true at frame 6 and held=false at frame 15 with reaction_tick=3 on both sides. The six-tick deadline uses the engine counter even while scene processing is suspended.
- Fix: In local_hitstop.gd use a pausable shared combat tick or advance remaining ticks only on participant simulation steps. Update receiver and hitbox callers together. Extend p2_f09_hitstop_probe with pause at the first held tick and compare remaining duration on resume.
- Fix lane: `game/combat/`
- Status: [ ] open

#### ID: R-1-07

- Severity: MAJOR
- Where: `game/player/player.gd:379–391` _notification, 580–585 receive_enemy_attack, 618–641 _clear_combat_state
- Problem: Losing focus cancels hitstun and refills dodge charges. Ordinary damage also clears the spent-charge history and lockout.
- Failing scenario: Exhaust charges, finish a dodge and receive a nonlethal hit during lockout. Send application focus-out immediately.
- Evidence: Injected exhausted economy produced charges=0 before hit, charges=3 and stun=15 after hit, then stun=0 after focus-out. Both paths use the same full reset as respawn.
- Fix: Separate input interruption, hit reaction and respawn cleanup in player.gd. Preserve spent charges through a hit and preserve stun and cooldowns across focus changes. Test damage, focus and explicit reset separately in defense_timing_smoke.
- Fix lane: `game/player/`
- Status: [ ] open

#### ID: R-1-08

- Severity: MAJOR
- Where: `game/player/player.gd:1259–1274` _start_slowmo, `game/characters/kits/ronin_kit.gd:13–31` _on_issen_performed and _process
- Problem: Issen slow motion expires against process or wall time while actions count physics ticks. Pause or different render pacing can change how many scaled motor updates a move receives.
- Failing scenario: Start slow motion, pause immediately for 20 engine frames at fixed 60, resume. Separately call reset_player on a Ronin immediately after the Issen signal.
- Evidence: First probe observed time_scale=1 while still paused. In the second it was 1 after reset and 0.25 two process frames later. The kit reasserts the scale until its own millisecond deadline. Motor acceleration uses scaled delta at game/player/player_motor.gd:106. Cross-rate divergence remains unverified.
- Fix: Give player.gd one pausable simulation deadline including kit extensions, clear it on reset and exit, and remove the independent writer in ronin_kit.gd. In character_smoke compare pause and reset at 30/60/120 render FPS. Preserve separate local impact hitstop.
- Fix lane: `game/player/`
- Status: [ ] open

#### ID: R-1-09

- Severity: RULE-VIOLATION
- Where: `game/player/player.gd:29–76` combat constants and REACH_PROFILES, 280–299 _tune_actions
- Problem: Per-move combat tuning in the player hub can override authored reach, knockback and stun during production setup.
- Failing scenario: Change the opener’s authored knockback and run with combat_extras and no weapon profile override.
- Evidence: The fallback profile for light_opener supplies 0.6 m/s at index 5 and _tune_actions assigns that number to a duplicate. The authored payload alone is insufficient to predict the result.
- Fix: Move the overrides into the owning move or weapon resources and leave only generic application in player.gd. Compare effective reach and payload in player_weapons_smoke before retiring the table.
- Fix lane: `game/player/`
- Status: [ ] open

### 2. Input and replay

#### ID: R-2-01

- Severity: BLOCKER
- Where: `game/player/player.gd:421–435` _step_optional_targeting, `game/player/player_input.gd:82–115` resync_from_devices and 316–336 _on_joy_connection_changed
- Problem: Hard lock survives removal of its final held source if no release edge reaches the selector.
- Failing scenario: In the target_lock_smoke arena hold Lock on a grunt 3 m ahead, open Pause, release while paused and resume with no device held.
- Evidence: The pause menu calls resync_from_devices at game/ui/pause_menu.gd:213. Probe went from lock=201 held=true to lock=201 held=false after four ticks. Resync clears edges and disconnect filters them out. The player only sends release inside the edge loop.
- Fix: In player.gd reconcile an existing lock with aggregate held state each tick, preserving another still-held source. Add pause-release, disconnect and two-source tests to target_lock_smoke.
- Fix lane: `game/player/`
- Status: [ ] open

#### ID: R-2-02

- Severity: BLOCKER
- Where: `game/player/player_input.gd:161–179` _handle_key and 202–219 _handle_motion
- Problem: Releasing a movement key can stop a player whose stick is still deflected.
- Failing scenario: Hold left-stick X at +0.9, tap Move Up on the keyboard and keep the stick still.
- Evidence: Injected motion gave (0.875,0). After key release direction was (0,0) with move_right still held. The keyboard branch overwrites the vector and identical stick samples return early.
- Fix: Call _set_fallback_direction in player_input.gd when the final keyboard movement source releases. Keep opposing keys distinct from no keys. Cover unchanged stick, neutral return and disconnect in input_chord_smoke.
- Fix lane: `game/player/`
- Status: [ ] open

#### ID: R-2-03

- Severity: MAJOR
- Where: `game/characters/character_kit.gd:54–63` _physics_process
- Problem: Collector-only replay misses character abilities even when both input edges are present.
- Failing scenario: Give Kagari a ready ward, send an ability tap via collector.accept_input_event as in character_smoke, then step four ticks.
- Evidence: Probe observed character_ability pressed and released, uses=0. Direct trigger_ability succeeded. The kit polls global Input.is_action_just_pressed and the shared trace has no ability segment.
- Fix: In character_kit.gd consume one fresh collector edge subject to gating and cooldown. Exercise injected and normal input, asserting one activation each in character_smoke.
- Fix lane: `game/characters/`
- Status: [ ] open

#### ID: R-2-04

- Severity: MAJOR
- Where: `game/settings/input_settings.gd:205–226` apply_saved and 156–165 _set_pad_event
- Problem: Saved overrides bypass the UI’s fixed-axis and button validation. Distinct strings can resolve to the same physical button.
- Failing scenario: Use a syntactically valid pad section with guard set to b00 while attack retains b0. Alternatively supply a nonnumeric key value such as an array.
- Evidence: The saved-config probe produced identical attack and guard buttons and an empty conflicts list. _resolve_saved compares strings before int(id.substr(1)) canonicalizes both spellings. The key loader also casts before type checking.
- Fix: Validate positive key codes and canonical in-range button IDs before resolving conflicts in input_settings.gd. Reject pad overrides for fixed axes. Extend input_conflict_smoke with malformed types, aliases and trigger overrides.
- Fix lane: `game/settings/`
- Status: [ ] open

#### ID: R-2-05

- Severity: MAJOR
- Where: `game/playtest/playtest_arena.gd:519–525` _unhandled_input, `game/ui/pause_menu.gd:127–137` _input
- Problem: A saved gamepad Restart remap cannot restart a dead Training run. Moving Start to another action also leaves it bound to Pause.
- Failing scenario: In Controls move Restart from Start to a free pad button, die in Training and press the new button.
- Evidence: The keyboard branch respects the restart action. The pad branch compares only JOY_BUTTON_START even though game/settings/input_settings.gd:138–141 exposes button remapping. The pause handler independently reserves Start while alive.
- Fix: Use the restart action for dead Training pad events in playtest_arena.gd. Reserve Start for Pause when resolving other assignments. Exercise a remapped pad and the original default in pad_pause_smoke.
- Fix lane: `game/playtest/`
- Status: [ ] open

### 3. Targeting

#### ID: R-3-01

- Severity: BLOCKER
- Where: `game/targeting/target_selector.gd:269–279` _best_lock
- Problem: Two nearly equidistant candidates outside the soft cone give different hard locks when the roster order changes.
- Failing scenario: Call _best_lock with two globally eligible, soft-ineligible rows. ID 1 is 10.00001 m away and ID 2 is 10.0 m away. Reverse the array.
- Evidence: Probe returned 2 then 1. A strictly nearer candidate wins in one order, but a slightly farther lower ID also wins via is_equal_approx in the other.
- Fix: In target_selector.gd compute the minimum first and pick the lowest stable ID within a single tolerance of that minimum. Test permutations on acquisition and successor_after_death in target_lock_smoke.
- Fix lane: `game/targeting/`
- Status: [ ] open

#### ID: R-3-02

- Severity: BLOCKER
- Where: `game/player/player_targeting.gd:137–167` melee_aim, `game/player/player.gd:464–480` _combat_aim_and_lunge
- Problem: Production melee assistance turns toward enemies rejected by the selector. Equal distances also inherit roster order.
- Failing scenario: Stand at the origin facing forward with a live target at (1,4,−2), no lock. Compare the selector snapshot to the melee facing used for a light opener.
- Evidence: Real arena probe gave selected_id=0 and height_out_of_range, yet melee_aim returned has_target=true, facing=(0.447214,0,−0.894427). The second scan flattens Y and skips sight, screen and duplicate-ID checks.
- Fix: In player_targeting.gd reuse the selector’s eligibility observations before applying the melee-specific range and cone. Resolve equal distances by stable ID, preserve the 7 m hard-lock exception, and test vertically stacked, occluded and duplicate candidates in target_lock_smoke.
- Fix lane: `game/player/`
- Status: [ ] open

#### ID: R-3-03

- Severity: MAJOR
- Where: `game/player/player.gd:1125–1146` _issen_candidate
- Problem: Equal-time threats resolve by insertion order, and the Issen path bypasses on-screen eligibility.
- Failing scenario: Place two equally timed eligible cue stubs on opposite sides inside 3.5 m. Reverse their order before tapping Dodge. Repeat with one off screen.
- Evidence: Only a strictly smaller seconds_to_strike replaces the first candidate. _valid_candidates checks object validity, not camera status. No subsequent eligibility check occurs before _start_issen.
- Fix: In player.gd require valid visible candidates when an arena camera is bound and rank equal cue times by stable ID. Add permutation and off-screen fixtures to chain_issen_smoke alongside R-1-02.
- Fix lane: `game/player/`
- Status: [ ] open

### 4. Resource lifetime and performance

#### ID: R-4-01

- Severity: BLOCKER
- Where: `game/audio/audio_director.gd:364–372` play_sting and 439–451 _update_music_mode
- Problem: The autoload playback log grows for the life of the application with repeated wave clears.
- Failing scenario: Fill play_log to 96, set non-Training combat with scene time 2 s and alternate one enemy and none ten times. Play an ordinary UI sound and leave the scene.
- Evidence: Probe saw 106 entries after ten clears, still 106 after the sound and after scene change. play at 184–186 removes only one item after appending. Stings bypass the limit entirely.
- Fix: Route both appends through a single capped helper in audio_director.gd. Assert the 96-entry bound and newest event through repeated clears, death and menu return in audio_smoke.
- Fix lane: `game/audio/`
- Status: [ ] open

#### ID: R-4-02

- Severity: BLOCKER
- Where: `game/ui/loading_screen.gd:50–60` cover_until_freed and 129–135 _process_cover, `game/vfx/vfx_warmup.gd:149–156` _process
- Problem: Pause during shader warmup hides the pause controls and stops the only node that can dismiss the loading cover.
- Failing scenario: In Training, press Escape on the second rendered frame under the cover. Wait 25 frames.
- Evidence: Headless normally skips the cover. Reconstructing its layer and watch fields on the real arena yielded paused=true, warm_frames=1, progress=0.125, done=false, cover=100, menu=20. A second blind Escape allowed completion.
- Fix: In loading_screen.gd consume Pause and Start while covering the arena, or let the warmup complete while paused. Exercise the covering path explicitly in loading_screen_smoke with a bounded completion check.
- Fix lane: `game/ui/`
- Status: [ ] open

#### ID: R-4-03

- Severity: MAJOR
- Where: `game/ui/loading_screen.gd:138–144` _load_next and `game/playtest/playtest_arena.gd:95–115` _ready
- Problem: The progress bar advances without retaining the scene resources the arena needs. A cold transition can pay the same load twice.
- Failing scenario: On a cold loading screen invoke _load_next for each pending path and check ResourceLoader.has_cached on the following frame.
- Evidence: Probe found false before and after each of eight loads, including the player, grunt and arena. Line 140 discards the result, the arena subsequently loads the paths synchronously.
- Fix: In loading_screen.gd keep strong references until the destination is ready, pass the packed arena to change_scene_to_packed and release the handoff on success or cancellation. Assert cache residency across transition in loading_screen_smoke.
- Fix lane: `game/ui/`
- Status: [ ] open

#### ID: R-4-04

- Severity: MAJOR
- Where: `game/combat/melee_hitbox.gd:145–168` step_hit
- Problem: Active sweeps allocate a sphere per travel sample and a parameter object per arc point on every active tick.
- Failing scenario: Sample a five-angle, three-distance action while moving 4 m between valid samples. Repeat during a multi-window attack.
- Evidence: The accepted upper bound gives 17 travel samples × 15 offsets = 255 parameter objects, 17 spheres and 255 physics result arrays before deduplication. The stationary gauntlet probe already issued 15 queries. No frame-time spike was attributed to this path.
- Fix: Reuse a shape and query object per hitbox in melee_hitbox.gd, update the transform in place and fold candidates as results arrive. Preserve all-or-nothing saturation handling. Verify p2_f08_hit_probe and rerun physics_tick_bench.
- Fix lane: `game/combat/`
- Status: [ ] open

#### ID: R-4-05

- Severity: MINOR
- Where: `game/vfx/vfx_warmup.gd:149–156` _process, `game/vfx/hit_spark.gd:95–105` recycle, `game/vfx/ash_burst.gd:157–168` recycle
- Problem: Detached particle pools remain alive at engine shutdown. The measured footprint plateaued across reentries.
- Failing scenario: Add a warmup to a fresh host, wait 12 process frames, remove the host, wait three frames and repeat three times.
- Evidence: Each cycle left 80 orphans. Exit reported 170 ObjectDB instances, 72 MultiMesh and 76 Instance RIDs. Explicitly freeing the spark, burst and steam pools before quitting yielded zero orphans and no exit errors.
- Fix: Give these pools an application-lifetime owner or explicit shutdown drain including game/vfx/weapons/status_fx.gd. Extend orphan_leak_smoke to check steady state and final cleanup separately.
- Fix lane: `game/vfx/`
- Status: [ ] open

#### ID: R-4-06

- Severity: MINOR
- Where: `game/vfx/weapons/status_fx.gd:235–237` prewarm_steam, `game/vfx/vfx_warmup.gd:14–16` SPARK_POOL and _ready
- Problem: Warmup promises four steam puffs but repeatedly returns the same one. Perfect guard and airborne landing also use unwarmed spark counts.
- Failing scenario: Complete Normal warmup and request simultaneous steam, then trigger spark counts 20, 16 and 40.
- Evidence: Probe found one pooled steam node. Miss counter went 63 → 63 → 64 → 65. The omitted counts are used in game/enemy/enemy_airborne.gd:36 and game/animation/guard_presenter.gd:190.
- Fix: Hold distinct puffs until all four are acquired in status_fx.gd and add the missing buckets in vfx_warmup.gd. Check distinct instances and the post-warmup miss delta in orphan_leak_smoke.
- Fix lane: `game/vfx/`
- Status: [ ] open

#### ID: R-4-07

- Severity: MINOR
- Where: `game/vfx/damage_number.gd:35–66` spawn and 70–110 _place
- Problem: Each new damage label scans every bar and live label again and allocates a fresh Label3D. Bursts increase the work for subsequent labels in the same frame.
- Failing scenario: Use an orthographic size-12 camera and five bars. Spawn 5, 10, 20 and 40 overlapping labels in one frame on fresh hosts, nine samples each.
- Evidence: Synthetic CPU-only median totals were 222, 531, 1240 and 2762 µs. The two group queries at 75 and 80 rebuild the same occupied geometry per spawn.
- Fix: Cache bar rectangles by viewport and frame in damage_number.gd and append newly occupied slots as labels spawn. Reuse bounded labels if measured useful. Check overlap in readability_smoke and repeat the burst measurement.
- Fix lane: `game/vfx/`
- Status: [ ] open

### 5. Enemies, encounters and settlement

#### ID: R-5-01

- Severity: BLOCKER
- Where: `game/enemy/enemy_motion.gd:17–22` move_clamped, `game/enemy/enemy_airborne.gd:29–36` fly
- Problem: Wall clipping places an airborne enemy on the floor while its simulation height keeps rising.
- Failing scenario: Launch a grunt at X=11 outward along +X with the launcher’s vertical speed 9 and knockback 1.5. Advance four air ticks at 60 Hz.
- Evidence: Training probe measured air.height=0.533333, global_position.y=0, airborne=true. The lateral clamp reconstructs the vector with a literal zero Y.
- Fix: In enemy_motion.gd clamp X and Z independently and preserve height. Extend arena_bounds_smoke to compare transform and air height each tick at all walls and corners.
- Fix lane: `game/enemy/`
- Status: [ ] open

#### ID: R-5-02

- Severity: BLOCKER
- Where: `game/playtest/playtest_logger.gd:498–522` _poll_grunts
- Problem: Two tracking dictionaries grow throughout Endless even after enemies return to their pool.
- Failing scenario: Repeat 30 Training cycles of spawn, poll, lethal damage, enemy physics step, death completion and poll.
- Evidence: Probe ended with live=0, states=30, hp=30. A separate 100-cycle despawn test retained 100 entries in each. game/playtest/arena_roster.gd:45–47 assigns a fresh stable ID per life.
- Fix: After final damage accounting, prune _grunt_states and _grunt_hp against live stable IDs in playtest_logger.gd. Assert bounded sizes after kills, falls and scripted despawns in playtest_auto_log_smoke.
- Fix lane: `game/playtest/`
- Status: [ ] open

#### ID: R-5-03

- Severity: BLOCKER
- Where: `game/progression/records/run_records.gd:128–166` load_records and _normalize, 95–105 settle
- Problem: A parseable record file with a string version breaks settlement. Nonfinite scores also pass normalization.
- Failing scenario: Set the records section version to the string “wrong”, load and settle a qualifying Lab victory. Separately round-trip a valid SS entry with time=NAN.
- Evidence: Probe produced Invalid operands 'String' and 'int' in operator '!=', then Nil.submit and an empty result. The NaN entry survived with count=1. Negative-only checks do not reject NaN.
- Fix: In run_records.gd check the version’s type before comparing and require finite nonnegative scores before snapping or integer conversion. Verify empty fallback and the next successful settlement in run_records_smoke.
- Fix lane: `game/progression/records/`
- Status: [ ] open

#### ID: R-5-04

- Severity: BLOCKER
- Where: `game/enemy/caster/caster.gd:213–219` stagger and 269–286 _physics_process
- Problem: A perfect-guarded bolt can leave its caster suspended and able to attack from a stale airborne position.
- Failing scenario: Launch the caster upward at 9 m/s after it fires. Perfect-guard the incoming bolt on tick 9 and continue for 120 physics ticks.
- Evidence: Arena probe went from stagger at height 1.05 to windup at the same height, with air.airborne=true and is_airborne()=false. Stagger replaces the only states that run the air integrator.
- Fix: In caster.gd preserve the airborne state on stagger and schedule the ground stun after a forced fall. Test guard while rising, falling and grounded in caster_smoke.
- Fix lane: `game/enemy/`
- Status: [ ] open

#### ID: R-5-05

- Severity: BLOCKER
- Where: `game/playtest/arena_style_wiring.gd:47–55` _on_issen_chain and _on_issen
- Problem: Chain Issen continuations never reach the Results counter or stored run entry.
- Failing scenario: Emit true and deflect via issen_performed and a second-link issen_chain(2,deflect,target), as the player does on completion.
- Evidence: Probe showed true=1, deflect=1, chain=0 while logger max_issen_chain=2. Only _on_issen forwards a kind to RunStats. tests/playtest/encounter_smoke.gd:180–181 injects a synthetic chain kind through the wrong signal.
- Fix: In arena_style_wiring.gd forward one chain count per continuation without a second mastery award. Replace the artificial signal in encounter_smoke and assert Results and stored counts separately from maximum link length.
- Fix lane: `game/playtest/`
- Status: [ ] open

#### ID: R-5-06

- Severity: MAJOR
- Where: `game/playtest/arena_style_wiring.gd:57–65` _on_hit, `game/style/style_meter.gd:136–144` _farm_factor
- Problem: A new enemy inherits the previous occupant’s anti-farming penalty when a pooled body returns.
- Failing scenario: Hit a grunt with light_opener_hit, recycle it, advance style 200 ticks, reacquire the same node and repeat the hit.
- Evidence: Probe reported same node, stable ID 201 → 202 and farm multiplier 1.0 → 0.8. Target history keys use object identity across lives.
- Fix: Use the per-spawn stable ID in arena_style_wiring.gd and expire stale history in style_meter.gd. In style_smoke contrast a repeat on the same life with a repeat after reuse.
- Fix lane: `game/playtest/`
- Status: [ ] open

#### ID: R-5-07

- Severity: MAJOR
- Where: `game/playtest/playtest_logger.gd:515–522` _poll_grunts, `game/playtest/playtest_arena.gd:480–486` _on_grunt_died
- Problem: Telemetry loses killing blows and collapses multiple contacts between polls.
- Failing scenario: After a baseline poll, one-shot each of 30 freshly spawned grunts before the next poll.
- Evidence: Probe returned kills=30, hits=0, damage=0.0. Death removes the actor before HP polling. A surviving actor contributes at most one hit and one move label per poll.
- Fix: In playtest_logger.gd account for each accepted HP transition before removal using ordered events from R-1-01. Avoid counting the same damage in the old poll. Extend playtest_auto_log_smoke with one-shot and simultaneous-hit totals.
- Fix lane: `game/playtest/`
- Status: [ ] open

#### ID: R-5-08

- Severity: MAJOR
- Where: `game/playtest/arena_run_settlement.gd:20–24` flush_writes and 89–102 _settle_economy, `game/progression/records/run_records.gd:95–108` settle
- Problem: Results can announce a new best or banked rewards that disappear on restart.
- Failing scenario: Point the record destination at an absent parent directory, settle a qualifying victory with deferred writes and flush it.
- Evidence: Probe returned new_best=true with saved=false. The queued closures discard save results. The immediate economy path ignores the result too.
- Fix: Propagate writer errors through arena_run_settlement.gd and run_records.gd. Mark unsaved results and retry the existing snapshot without rerunning rewards. Exercise an invalid destination and recovery in run_records_smoke.
- Fix lane: `game/playtest/`
- Status: [ ] open

#### ID: R-5-09

- Severity: RULE-VIOLATION
- Where: `game/playtest/playtest_logger.gd:80–95` _ready, 349–361 _write and 373–390 _input
- Problem: Private diagnostics expose an absolute path and retain physical key labels before the checkout log is sanitized.
- Failing scenario: Start a session, press a mapped key, flush and inspect the raw JSONL and console.
- Evidence: The raw probe contained the key field and the startup line printed the globalized path. Sanitization happens after the first write. No corresponding exposure was observed in the sanitized checkout copy.
- Fix: In playtest_logger.gd print a relative session name and sanitize both sinks before serialization. Keep logical actions only and skip unmapped keystrokes. Test raw, console and checkout output in playtest_auto_log_smoke. Leave binding configuration functional.
- Fix lane: `game/playtest/`
- Status: [ ] open

#### ID: R-5-10

- Severity: RULE-VIOLATION
- Where: `game/playtest/arena_waves.gd:11–22` _arena and advance
- Problem: The per-tick wave owner is untyped, so changing a required arena member can break a running encounter without a static diagnostic.
- Failing scenario: Rename the arena’s runner or timer member. Calls through _arena in advance and start_next_wave remain dynamically resolved.
- Evidence: The constructor accepts Node and assigns it to a bare var. The first access to runner, grunts and _wave_timer crosses this unchecked boundary.
- Fix: Type the reference and constructor against the existing arena script in arena_waves.gd, using a cross-file script type if needed. Run encounter_smoke and arena_integration_smoke for authored, Training and Endless routing.
- Fix lane: `game/playtest/`
- Status: [ ] open

### 6. Weapons and generated content

#### ID: R-6-01

- Severity: BLOCKER
- Where: `game/weapons/bow/bow_shooter.gd:103–112` _fire, `game/weapons/bow/bow_arrow.gd:87–98` _step_flight
- Problem: Arrows can spawn beyond a wall directly in front of the player.
- Failing scenario: In the bow_smoke fixture face −Z at (0,0.9,0), leave the targeting roster empty, place a grunt at Z=−4 and a static box sized (3,4,0.1) at Z=−0.6. Tap Light and wait 30 ticks.
- Evidence: The near-wall probe gave hits=1, arrows=1, world=false. Moving the wall to Z=−1.2 gave hits=0, arrows=1, world=true. The first world sweep begins after the 0.7 m muzzle offset.
- Fix: In bow_shooter.gd sweep the chest-to-muzzle segment against static world geometry before spawning. Reuse bow_arrow.gd obstruction handling and account for an origin inside geometry. Retain both distances as bow_smoke cases.
- Fix lane: `game/weapons/bow/`
- Status: [ ] open

#### ID: R-6-02

- Severity: BLOCKER
- Where: `game/weapons/bow/bow_shooter.gd:123–151` _bash
- Problem: Point-blank bash damages targets through solid cover and several metres above reach.
- Failing scenario: Use the same shooter with a roster grunt at Z=−1.2 behind the Z=−0.6 wall. Repeat without a wall with the grunt at Y=5.
- Evidence: Each probe produced hits=1 and bashes=1. The range check uses only XZ before direct damage. The arrow collision code never runs.
- Fix: In bow_shooter.gd filter by live receiver, vertical overlap and an unobstructed melee segment before ranking. Exercise wall, high, dead-nearest and clear targets in bow_smoke.
- Fix lane: `game/weapons/bow/`
- Status: [ ] open

#### ID: R-6-03

- Severity: BLOCKER
- Where: `game/weapons/bow/bow_shooter.gd:79–83` _fire and 123–139 _bash
- Problem: Two equidistant bash targets produce different victims when roster order changes.
- Failing scenario: Place fixed grunts 650 and 651 at Z=−1.2 and +1.2 with the player between them. Tap Light, then repeat from fresh state with the array reversed.
- Evidence: Roster [650,651] yielded hit counts [1,0]. Reversed order yielded [0,1]. Strict distance replacement keeps the first row and the bash runs before lock resolution.
- Fix: After R-6-02, break equal-distance ties in bow_shooter.gd by eligible lock then stable ID. Add permutations with and without lock to bow_smoke.
- Fix lane: `game/weapons/bow/`
- Status: [ ] open

#### ID: R-6-04

- Severity: RULE-VIOLATION
- Where: `game/weapons/bow/bow_rig.gd:62–67` on_equipped and 103–105 on_action, `game/player/player_weapons.gd:219–232` rigs_call and notify_action
- Problem: The visual bow rig owns the only shooter that spawns authoritative projectiles. Combat stops working if the presentation adapter is absent.
- Failing scenario: In the bow_smoke floor fixture place a grunt 4 m ahead and tap Light. Repeat with the slot’s rig reference cleared while retaining its definition, runner and target setup.
- Evidence: Both cases reached bow_light at tick 12. The control fired one arrow and recorded one hit by tick 30. The rig-free run fired zero and produced zero hits.
- Fix: Give the weapon slot a gameplay hook supplied by the bow definition and tick BowShooter once from player_weapons.gd independently of rig registration. Keep bow_rig.gd on presentation callbacks. Verify identical hit traces with and without a visual rig in bow_smoke.
- Fix lane: `game/weapons/bow/`
- Status: [ ] open

### 7. Characters, skins and animation

#### ID: R-7-01

- Severity: MAJOR
- Where: `game/characters/models/skeletal_animator.gd:163–180` attack_spec and 370–371 _spec_for
- Problem: Both KayKit skins animate the wrong opening hand for the gauntlet chain.
- Failing scenario: Enter Training as either chibi skin, equip gauntlets and tap Light twice with the second input at elapsed tick 5.
- Evidence: The clips were 1H_Melee_Attack_Slice_Horizontal then 1H_Melee_Attack_Slice_Diagonal. Measured peak opening hand displacement from idle was left 0.325, right 0.487. The Quaternius jab control gave left 0.862, right 0.437. The fallback uses action suffixes.
- Fix: Resolve rig-specific opening poses from weapon data in skeletal_animator.gd. Add a left then right assertion for both KayKit skins to gauntlet_body_smoke.
- Fix lane: `game/characters/models/`
- Status: [ ] open

#### ID: R-7-02

- Severity: MINOR
- Where: `game/characters/models/skeletal_animator.gd:196–198` _physics_process and 300–337 _try_launcher, `game/characters/models/superhero_animator.gd:154–156` _physics_process
- Problem: A stationary launcher can retain a frozen full-strength walking stride underneath its pose.
- Failing scenario: With the plate skin and gauntlets, walk forward while guarding for 32 ticks. Release both and press Launcher on the same tick.
- Evidence: At speed zero the probe still measured leg_target=1, leg_weight=1 and leg_time=0.906667 at ticks 0, 6, 12, 18 and 24. The early return skips _drive_legs and game/animation/pose_layer.gd:129–155 continues applying the override.
- Fix: Clear the lower-body override on launcher-layer entry in skeletal_animator.gd. Verify both animator paths and the transition back to motion in leg_drive_smoke.
- Fix lane: `game/characters/models/`
- Status: [ ] open

#### ID: R-7-03

- Severity: RULE-VIOLATION
- Where: `game/characters/skins/skin_registry.gd:142–157` validate
- Problem: Skin validation depends on a concrete model subclass, a specific costume scene and an armor implementation.
- Failing scenario: Supply a compatible Quaternius-family model implementing the skin contract through a sibling class.
- Evidence: The SuperheroCharacterModel type test determines family validity before any model-level validation. The next branch names the R34 scene and AshArmorKit explicitly.
- Fix: Move body and costume checks behind the shared model validation method in the owning model scripts. Have skin_registry.gd validate only registry relationships and invoke the contract. Add a sibling implementation fixture to skin_smoke.
- Fix lane: `game/characters/skins/`
- Status: [ ] open

#### ID: R-7-04

- Severity: RULE-VIOLATION
- Where: `game/characters/models/skeletal_animator.gd:52–55` CHAIN_POSES and 292–297 _launcher_style
- Problem: The shared animator owns gauntlet-specific action IDs, coupling generated content to shared code.
- Failing scenario: Rename the generated uppercut action while keeping its pose intent and resource references valid.
- Evidence: The lookup uses a literal action-name table. tests/playtest/weapon_containment_smoke.gd:48–50 only detects a quoted bare weapon ID, so the prefixed action names pass.
- Fix: Move the action-to-pose map into WeaponDef and its generator. Read that data from skeletal_animator.gd, and test with a synthetic renamed action in gauntlet_body_smoke. Coordinate generator ownership with lane 6.
- Fix lane: `game/characters/models/`
- Status: [ ] open

#### ID: R-7-05

- Severity: RULE-VIOLATION
- Where: `game/characters/kits/kagari_kit.gd:20–45` _activate, ward_active and _tick, `game/characters/vfx/ward_seal.gd:36–41` and 167–172
- Problem: A presentation node owns ward lifetime and area. Removing the seal ends the gameplay slow early.
- Failing scenario: Cast Kagari’s ward with an enemy 1.5 m away. After 10 ticks free only kit.ward and advance two more ticks.
- Evidence: Probe changed from active=true, speed=0.5, remaining=5.833 s to active=false, speed=1.0 with cooldown still 8.8 s. The kit queries the seal for containment and extends it directly on perfect guard.
- Fix: Keep centre, radius and remaining simulation ticks in kagari_kit.gd. Let ward_seal.gd render a snapshot. Compare identical enemy slow and expiry traces with the visual present and absent in character_smoke.
- Fix lane: `game/characters/kits/`
- Status: [ ] open

### 8. UI, settings and persistence

#### ID: R-8-01

- Severity: BLOCKER
- Where: `game/ui/main_menu.gd:235–237` _unhandled_input and 261–263 _input
- Problem: A standard controller can move focus but cannot confirm Enter Lab on the default map.
- Failing scenario: Start the main menu with untouched bindings, send D-pad Down from Tutorial and tap the standard south button.
- Evidence: Synthetic Godot input moved focus to ENTER LAB but selection stayed hidden. Adding the button to ui_accept in memory made the same tap work. tests/playtest/run_end_smoke.gd:114–121 installs this mapping only for a test.
- Fix: Register standard UI accept and cancel pad events once in the shared UI setup or project.godot while retaining keyboard bindings. Test one activation per press from menu through Results in shell_smoke and run_end_smoke using unmodified defaults.
- Fix lane: `game/ui/`
- Status: [ ] open

#### ID: R-8-02

- Severity: BLOCKER
- Where: `game/progression/skill_tree/skill_profile.gd:182–193` load_profile
- Problem: A malformed version can return null instead of an empty skill profile.
- Failing scenario: Load a syntactically valid skills section with a string version and otherwise empty data.
- Evidence: The isolated probe produced an invalid String versus int comparison at line 187 and returned null, before the field-type checks. Callers expecting a SkillProfile lose their safe fallback.
- Fix: Validate the version type before comparison in skill_profile.gd. Extend skill_tree_smoke with string, array and wrong integer versions and require a usable empty profile after each.
- Fix lane: `game/progression/skill_tree/`
- Status: [ ] open

#### ID: R-8-03

- Severity: MAJOR
- Where: `game/ui/controls_menu.gd:764–775` _on_apply_display, 793–797 _on_revert and 623–626 close
- Problem: Reapplying a display change overwrites the known-good rollback mode. Closing the screen can persist a change without Keep.
- Failing scenario: From windowed apply borderless, apply exclusive before confirmation and choose Revert. Separately apply exclusive, close and free the screen.
- Evidence: Headless settings probe gave 0 → 1 → 2, revert=1. The close-and-free case retained 2 without confirmation. This measures persisted mode only.
- Fix: Keep the original snapshot in controls_menu.gd until confirmation, disable repeated Apply and revert on dismissal or exit. Test both sequences and the timeout in display_smoke.
- Fix lane: `game/ui/`
- Status: [ ] open

#### ID: R-8-04

- Severity: MAJOR
- Where: `game/ui/skill_tree/skill_tree_screen.gd:225–235` _finish
- Problem: The skill screen announces a successful edit even when the profile cannot be saved.
- Failing scenario: Enable the tree, supply 500 Cinders, point the profile destination at a missing parent directory and buy Open Hand.
- Evidence: Probe returned save error 7, empty action error, message “Updated Open Hand”, 490 Cinders and no saved file. The save return code is discarded.
- Fix: In skill_tree_screen.gd retain a pre-edit snapshot for purchase, fork, refund and respec. On failure restore it or expose a retryable unsaved state. Exercise a failed write and single successful retry in skill_tree_ui_smoke.
- Fix lane: `game/ui/skill_tree/`
- Status: [ ] open

#### ID: R-8-05

- Severity: MAJOR
- Where: `game/ui/pause_menu.gd:127–151` _input and 195–219 open and resume
- Problem: Keyboard Pause can steal focus behind Results and leave the player unable to confirm Retry.
- Failing scenario: Trigger Lab defeat, wait five process frames, press Escape twice, then press the mapped confirm after the grace period.
- Evidence: Arena probe showed Results and Pause both open with focus on Resume. Closing Pause left focus null, the tree unpaused and confirmation ineffective. The keyboard path lacks a finished-run check.
- Fix: In pause_menu.gd ignore pause commands while Results owns the run, for victory and defeat. Preserve Training restart. Assert visibility, focus, pause state and confirmation in run_end_smoke.
- Fix lane: `game/ui/`
- Status: [ ] open

#### ID: R-8-06

- Severity: MAJOR
- Where: `game/settings/game_settings.gd:166–169` window_mode, 186–187 render_scale and 196–197 max_fps
- Problem: Display readers cast malformed but parseable values before validation.
- Failing scenario: Load a game section containing window_mode=[], render_scale={} and max_fps=[999]. Call get_display.
- Evidence: Probe produced three invalid numeric constructor script errors, scale=0.0 and max_fps=0 instead of 1.0 and 60.
- Fix: Guard these getters in game_settings.gd by Variant type, finite value and range before casting. Check per-field fallback and successful subsequent save in display_smoke.
- Fix lane: `game/settings/`
- Status: [ ] open

#### ID: R-8-07

- Severity: MINOR
- Where: `game/ui/controls_menu.gd:233` _build_visuals, 485–495 _add_segmented and 898 _input
- Problem: The highlighted effects level can disagree with the saved choice.
- Failing scenario: Start at Normal, focus High and use the mapped keyboard confirm.
- Evidence: Probe saved level 2 while pressed states remained [false,true,false]. Emitting pressed directly bypasses native toggle state and the three buttons have no shared exclusivity.
- Fix: In controls_menu.gd synchronize the pressed states after each pick for keyboard, mouse and pad. Assert exactly one matching button in options_smoke.
- Fix lane: `game/ui/`
- Status: [ ] open

#### ID: R-8-08

- Severity: MINOR
- Where: `game/ui/loadout_picker.gd:452–455` _input
- Problem: A former confirm key still commits a loadout after rebinding.
- Failing scenario: Move Light to Z and Heavy to J, open the run picker and focus Enter Battle. Press J.
- Evidence: Probe emitted applied and saved both slots. The native_accept branch recognizes the literal old key independently of InputSettings.is_accept.
- Fix: Remove the literal J alias in loadout_picker.gd and keep Return plus mapped accept. Test new and previous bindings in loadout_smoke.
- Fix lane: `game/ui/`
- Status: [ ] open

#### ID: R-8-09

- Severity: MINOR
- Where: `game/progression/skill_tree/skill_profile.gd:128–138` load_preset and 192–204 load_profile
- Problem: Malformed nested preset data can cause a script error after refunding the current tree.
- Failing scenario: Use a v1 profile with 50 Cinders and edge_honed_edge unlocked. Store the fork value 42 under presets → ronin → slot 0 → edge_honed_edge and load that preset.
- Evidence: Probe reached an invalid String constructor at line 138 after Cinders changed to 60 and unlocked became empty. The nested data passed the shallow dictionary check. Exposure is limited to callers of the preset API.
- Fix: In skill_profile.gd validate the whole slot and build the replacement before respec. In skill_tree_smoke ensure failure preserves balance and unlocks.
- Fix lane: `game/progression/skill_tree/`
- Status: [ ] open

### 9. Environment and rendering

#### ID: R-9-01

- Severity: MAJOR
- Where: `game/env/arena_environment.gd:22–28` build, 157–193 _add_environment and 228–240 _add_lights
- Problem: Decreasing effects in the pause menu leaves high-cost arena settings enabled while the UI and telemetry report Low.
- Failing scenario: Build High, switch to Low through the effects setter used by Controls and resume in the same arena.
- Evidence: Probe before and after one frame gave level 2 → 0 but SSAO=true, MSAA=2, fog=true and moon contact=true both times. The build-time consumers are not refreshed by game/ui/controls_menu.gd:233.
- Fix: Reapply the quality-dependent viewport, light, environment and particle settings to existing nodes in arena_environment.gd when the level changes. Test High → Low → High without rebuilding in env_style_smoke.
- Fix lane: `game/env/`
- Status: [ ] open

#### ID: R-9-02

- Severity: MINOR
- Where: `game/vfx/feedback/wind_trail_presenter.gd:8` DASH_LABEL and 63–67 _physics_process
- Problem: Four weapons lose the wind trail on dash attack because it recognizes one literal action label.
- Failing scenario: For each registry definition equip it, force_start its dash_action_id, bind the presenter and step once.
- Evidence: Probe returned active=true only for the default blade. Gauntlets, twin blades, chain whip and bow returned false. game/player/player.gd:548 emits the active action’s actual name.
- Fix: Use the active definition’s dash action or a shared dash-role predicate in wind_trail_presenter.gd. Iterate real definitions in wind_trail_smoke and check both start and stop.
- Fix lane: `game/vfx/feedback/`
- Status: [ ] open

### 10. Build, CI, tests and documentation

#### ID: R-10-01

- Severity: BLOCKER
- Where: `tests/playtest/flow_sweep_core.gd:576–587` _kill_player and _press_restart, 712–718 run_session
- Problem: The death-input sweep can hand a stale arena to the restart routine. Its assumption that Attack is inert after defeat conflicts with the Results confirm binding.
- Failing scenario: Run the full four-worker suite. In the death branch let Results cross its 600 ms real-time grace before the attack tap.
- Evidence: The runner reported one script error, invalid argument type at _press_restart on line 718, labelled Ronin with katana and chain whip. The standalone sweep passed 199 and 193 checks. _kill_player waits 20 simulation ticks, then Attack can activate Retry via game/ui/results_screen.gd:222–242. The exact invalid value was truncated, so this race is a candidate cause.
- Fix: In flow_sweep_core.gd separate dead-combat input from Results acceptance. Check scene identity after each awaited tap, reacquire on expected Retry and fail explicitly on unexpected changes. Run flow_sweep_smoke under load and idle.
- Fix lane: `tests/playtest/`
- Status: [ ] open

#### ID: R-10-02

- Severity: BLOCKER
- Where: `tests/playtest/perf_enemy_pool_smoke.gd:47–61` _run
- Problem: The required five-spawn performance gate failed under concurrent load. The allocation checks and the timing failure need separate diagnoses.
- Failing scenario: Run with four workers, then repeat the pool script while another sweep is active and once with the machine idle.
- Evidence: Median spawn time was 7.36 ms against a strict 5 ms limit. A direct repeat measured 5.51 ms and the focused runner measured 5.87 ms. The direct repeat’s twelve-cycle node count fell from 2124 to 2110. A subsequent isolated run passed.
- Fix: Preserve the 5 ms target. Separate the structural assertions from a warmed, isolated timing job in scripts/run_smokes.py. Report raw samples from perf_enemy_pool_smoke and profile spawn stages if the isolated median regresses. Do not infer a pool leak from elapsed time.
- Fix lane: `tests/playtest/`
- Status: [ ] open

#### ID: R-10-03

- Severity: BLOCKER
- Where: `tests/playtest/show_fps_smoke.gd:97–122` _slow_frame_probe, `game/ui/playtest_hud.gd:575–579` _on_fps_counter_timeout
- Problem: The FPS sampler can emit two timeout callbacks almost back to back after a long frame. The intended interval is 250 ms.
- Failing scenario: Run show_fps_smoke alongside other jobs. Its unpaced child delays 950 ms after a sample and timestamps the next two callbacks.
- Evidence: The full run and a concurrent focused rerun measured 1 ms versus the required minimum 180 ms. The isolated rerun passed. The HUD immediately restarts the one-shot Timer inside the callback. The exact scheduling cause remains unproven.
- Fix: Trace callback and actual refresh times together. Enforce a monotonic minimum spacing for UI refreshes in playtest_hud.gd and reschedule early callbacks. Check the resulting refresh cadence under stall and load in show_fps_smoke.
- Fix lane: `game/ui/`
- Status: [ ] open

#### ID: R-10-04

- Severity: MINOR
- Where: `docs/FEATURE_CATALOG.md:254` P3-F01, `project.godot:64–67` heavy_attack
- Problem: The gauntlet instructions give the wrong default heavy key and describe a superseded leg animation path.
- Failing scenario: Follow the documented two-light uppercut with the literal H key on a fresh map.
- Evidence: The map binds Heavy to K. The reviewed animator already supplies high kick, spin kick, axe kick and uppercut poses through game/characters/models/skeletal_animator.gd:52–55. The catalog still says only the greaves show the kicks.
- Fix: In FEATURE_CATALOG.md use Light and Heavy with the current defaults and describe the body poses. Check the recipe against gauntlet_chain_smoke and gauntlet_body_smoke.
- Fix lane: `docs/`
- Status: [ ] open

#### ID: R-10-05

- Severity: TEST-GAP
- Where: `tests/playtest/status_effects_smoke.gd:53–69` _run
- Problem: The burn-ticking assertion is unconditionally true and the later state check cannot see transient flinches.
- Failing scenario: Introduce a one-tick flinch on every burn pulse while preserving total burn damage and expiry.
- Evidence: Line 62 ends in “or true”. Line 69 checks only after the burn has expired. The total-damage checks can still pass.
- Fix: In status_effects_smoke.gd observe state and hit count on each burn event after the opening stun clears. Require at least one observed pulse and no new hitstun.
- Fix lane: `tests/playtest/`
- Status: [ ] open

#### ID: R-10-06

- Severity: TEST-GAP
- Where: `tests/playtest/orphan_leak_smoke.gd:20–29` _cycle and 48–55 _run
- Problem: The VFX plateau test destroys the warmup host before normal reclamation occurs.
- Failing scenario: Run orphan_leak_smoke, then repeat the same cycle with twelve process frames before deleting the host.
- Evidence: The smoke passed with 0 → 0. AshVfxWarmup requires eight frames, while the test waits four. The completed warmup probe in R-4-05 measured 80 orphans before draining.
- Fix: Wait for warmup completion with a finite guard in orphan_leak_smoke.gd. Require populated pools, stable subsequent counts and a clean shutdown drain.
- Fix lane: `tests/playtest/`
- Status: [ ] open

#### ID: R-10-07

- Severity: TEST-GAP
- Where: `scripts/run_smokes.py:67–69` _passed and 84–99 main, `tests/playtest/skill_tree_edge_smoke.gd:280–286` _trace
- Problem: Import failure, zero matched jobs and engine errors without SCRIPT ERROR can all escape the pass criteria.
- Failing scenario: Run python scripts/run_smokes.py --no-import definitely_no_match. Separately inspect the replay child’s output after its hash.
- Evidence: The empty filter returned 0/0 passed with exit 0. The replay printed a hash followed by 45 leaked ObjectDB instances and RID errors, yet its guard accepted the trace. The import subprocess result is discarded entirely.
- Fix: In run_smokes.py fail a bad import and an empty selection, and report unexpected engine errors with complete context. Have _trace propagate child diagnostics. Add runner self-tests for each condition and address R-4-05 before gating cleanup errors.
- Fix lane: `scripts/`
- Status: [ ] open

#### ID: R-10-08

- Severity: TEST-GAP
- Where: `tests/playtest/flow_sweep_core.gd:9–12` PAIRS and 809–828 run_all
- Problem: The advertised full character-by-weapon sweep omits every bow pairing.
- Failing scenario: Enumerate unordered pairs of five available weapons, then compare the six entries passed into run_session.
- Evidence: Ten combinations exist per fighter. All six listed combinations use the other four weapons. Standalone bow tests do not exercise those four missing menu, pause, restart and loadout routes.
- Fix: Generate pairs from the available registry in flow_sweep_core.gd and assert completed pair coverage per fighter. Split flow_sweep_smoke jobs by pair if necessary to retain bounded timeouts.
- Fix lane: `tests/playtest/`
- Status: [ ] open

### 11. Third-party provenance

#### ID: R-11-01

- Severity: BLOCKER
- Where: `game/ui/skill_tree/skill_tree_screen.gd:44–48` ART_PATHS and 695–714 illustration_for_id, `export_presets.cfg:9–11` Windows Release
- Problem: Three generated atlas sheets lack source and rights records required for distribution by the repository policy.
- Failing scenario: Export with the skill-tree flag off. The all-resources preset still includes game/ui/skill_tree/art/edge.png, vigil.png and pyre.png.
- Evidence: tests/playtest/skill_tree_ui_smoke.gd:112–118 treats them as required generated sheets. No matching source, rights or generation record was found in docs/asset_manifest.csv, THIRD_PARTY_NOTICES.md or project documentation. This is a provenance blocker under policy §§1, 9 and 11. Rights remain unresolved.
- Fix: Before distribution, obtain and record the creator or tool, date, brief, inputs, applicable terms, edits and use for each atlas in the manifest and notices, or replace with documented material. Recheck skill_tree_ui_smoke and the inventory guard in R-11-02.
- Fix lane: `game/ui/skill_tree/art/`
- Status: [ ] open

#### ID: R-11-02

- Severity: TEST-GAP
- Where: `scripts/validate_project.py:58–71` main, `tests/playtest/weapon_visual_smoke.gd:67–82` _check_imported_files
- Problem: The validation path cannot detect a newly shipped asset missing from the manifest.
- Failing scenario: Run the validator on this revision with the three undocumented atlases present.
- Evidence: The validator returned OK after reading status and charter. The weapon smoke visits already-listed weapon paths only. Neither compares the export inventory with recorded provenance.
- Fix: In validate_project.py reconcile shipped assets against manifest and notice coverage, allowing explicit project-created sources and linked glTF sidecars. Extend its self-test to reject an unlisted sheet and a blank license. Retain weapon_visual_smoke for import checks.
- Fix lane: `scripts/`
- Status: [ ] open

## Fix first

1. **R-1-01** — One receiver slot loses simultaneous hit reactions, including measurable elite damage.
2. **R-1-02** — Issen crosses a solid wall and awards the strike.
3. **R-5-01** — Wall launches separate the hurtbox from the simulated air height.
4. **R-1-03** — A dead projectile owner can still trigger a counter and chain credit.
5. **R-1-04** — Movement silently consumes a legal combo press.
6. **R-2-01** — Releasing lock while paused leaves targeting stuck after resume.
7. **R-5-03** — An invalid record version breaks the next settlement.
8. **R-4-02** — The loading cover can hide the menu needed to unpause.
9. **R-8-01** — Default pad confirmation blocks entry from the main menu.
10. **R-11-01** — Resolve the three missing atlas records before distributing the build.

## Not verified

- **Windows and peripherals.** No packaged executable, clean-machine installation, physical keyboard or physical gamepad acceptance run. Pad findings use synthetic Godot events. Desktop mode transitions were checked at the settings layer.
- **Rendering.** No native GPU capture or reliable 16:10 and ultrawide presentation check. The logical 1280×720 layout probe kept Results and skill controls in bounds. Headless runs cannot establish shader appearance, transparency order, Trail3D appearance, AO or moon-shadow cost. The benchmark does not identify the cause of any observed GPU slowdown or late-wave hitch.
- **Timing.** The exact cause of the invalid restart argument and the 1 ms FPS callback interval remains open. No full four-worker green rerun was observed. The 30/60/120 render-rate matrix, physical trigger thresholds and controller hot-plug behavior need separate validation.
- **Lifetime.** The model cache and preview viewports were inspected. Threaded and synchronous Kagari loading returned the same cached resource in a probe. No unbounded model, preview, signal or tween leak was demonstrated. Shutdown RID diagnostics and the growing gameplay logs are separate observations.
- **Determinism and balance.** A full replay including Issen, ward expiry and moving-target bow lead was not established. No ordinary-wave query overflow, director starvation or infinite aerial route was reproduced. Long-run balance and the benchmark outlier need controlled repeat runs.
- **Provenance.** Repository records and reproducible outputs were checked. The original generation terms for the three atlases could not be verified. No inference about their creator or license is warranted.
