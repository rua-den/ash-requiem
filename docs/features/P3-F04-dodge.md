# P3-F04 — Dodge

- **Status:** BLOCKED
- **Dependencies:** P2-F02 PASS, P2-F06 PASS.
- **Readiness blocker:**
  - **Independent Stage A review.** An independent reviewer must review the exact packet and record the reviewed base, head and tree. Spec, status and gate move to READY together, after a READY verdict with zero open BLOCKER or MAJOR findings.
  - **Lane decision.** This feature edits two hub files, `game/player/player.gd` and `tests/test_runner.gd`, and the open P3-F02 candidate already registers its probe in `tests/test_runner.gd`. So P3-F04 starts **after P3-F02 PASS** as the single active lane. The alternative is an owner `lane.start` record with `hub_claims` that P3-F02 does not hold.

## Outcome and baseline

On the ground, the player presses F (gamepad B) to make one short, committed repositioning. The dodge goes toward the current movement direction, or straight back when there is no direction input. While it lasts, the player:

- moves a bounded distance;
- has a short invulnerability window that does not start on the first frame;
- recovers before acting again;
- cannot chain dodges without a cooldown.

From an attack, a dodge is allowed only during that attack's recovery. Commitment in startup and active stays real. [Catalog](../FEATURE_CATALOG.md#p3-f04--dodge) · [Gameplay contract §5 Dodge](../GAMEPLAY_CONTRACT.md)

The baseline is `main` at `70c446f1dd0a18dd4ce3e6662aa87e81824c7694`. These existing interfaces already cover most of what dodge needs:

- **Collector:** emits `dodge` press edges with the same freshness rules as attacks (`MAX_EDGE_AGE_TICKS = 8`).
- **`AshPlayerMotor.step_motor(..., motion_request)`:** already accepts grounded planar velocity requests up to `MAX_REQUEST_SPEED = 8.0` m/s, collides through `move_and_slide`, and zeroes horizontal velocity when a request ends.
- **`Hurtbox.enabled`:** already makes `MeleeHitbox` skip a receiver without registering a hit.
- **`ActionRunner`:** already exposes `snapshot().phase` and `interrupt(reason, collector)`.

## Timing and input contract

All windows are half-open, measured in seconds of local dodge time at fixed 60 Hz physics. Local tick 0 is the physics step that consumes the edge.

| Item | Value | Local ticks at 60 Hz |
| --- | --- | --- |
| Travel | [0.000, 0.250) s at a requested **7.2 m/s** | 0–14, **1.80 m** on open floor |
| Invulnerability | [0.050, 0.250) s | 3–14 (ticks 0–2 vulnerable) |
| Recovery | [0.250, 0.400) s, velocity request zero, no turning | 15–23; neutral at tick 24 |
| Cooldown | The next dodge is legal at ≥ **0.550 s** after the previous start | Earliest restart at local tick 33 |

- **Direction.** At consumption, map the collector direction through the player's camera basis (`camera_right`, `camera_back`), using the dodge node's own copy of that mapping, because the motor helpers are private. Then **unit-normalize** it, so analog and diagonal input both travel 1.80 m. With zero intent, use `-motor.facing` (backstep). Facing is preserved through the dodge. Direction is fixed for the whole dodge.
- **Eligibility.** A `dodge` press edge starts a dodge only when all of these hold:
  - the player is grounded;
  - no dodge is in progress;
  - the cooldown has elapsed;
  - `melee_hitbox.is_feedback_held()` is false. Hits received by the player do not block a dodge, because this feature adds no player hitstun;
  - the ActionRunner phase is `neutral`, `recovery` or `terminal`. The dodge steps before the motor and the runner, so it reads `action_runner.snapshot()` as left by the previous tick's runner step. If a queued follow-up would have started on this tick, the dodge cancels it, because the previous phase was recovery.

  A press in `startup` or `active` is consumed and rejected. Rejected edges never become buffered requests.
- **Cancelling from an attack.** A dodge in the recovery phase calls `action_runner.interrupt("dodge_cancel", collector)`. This clears the current action, any reserved follow-up, and pending attack/heavy edges.
- **Attack input during a dodge.** While a dodge is in travel or recovery, the action runner is not stepped. Attack and heavy edges pressed during the dodge are consumed and rejected each step. The first attack after a dodge needs a fresh press consumed at or after local tick 24. There is no delayed surprise attack out of a dodge.
- **Losing the floor.** The motor rejects requests while the player is airborne and keeps horizontal velocity. So on the first dodge step that begins airborne, travel ends: the player wiring zeroes `motor.velocity.x/z`, the same way the focus-loss handler already does, and the player falls straight down under gravity. The timeline, including invulnerability and recovery, continues unchanged. Travel does not resume on landing.
- **Interruption.** On reset or focus loss, the dodge ends immediately. The hurtbox is re-enabled, horizontal velocity is zero, and the cooldown is cleared.
- **Invulnerability semantics.** The dodge step of local tick 3 sets the player `Hurtbox.enabled = false`, and the dodge step of local tick 15 sets it back to true. In the lab, the hazard node sits **after** Player in the scene tree, so its `step_hit` at physics step k runs after the dodge step of local tick k. That ordering defines "a sample at local tick k". A hazard sample during those ticks is skipped and not registered. If the same hazard instance is still active after tick 14, it may still land: a late or badly timed dodge stays punishable.

## Scope and ownership

Stage A covers only this spec and the P3-F04 status entry. The following paths are the proposed maximum for the implementation delivery after READY.

| Path | Deliverable |
| --- | --- |
| `game/player/player_dodge.gd` | New `AshPlayerDodge` node: edge consumption, eligibility, timeline, direction, motion request, hurtbox toggle, snapshot. No other owner. |
| `game/player/player.gd` (**hub**) | Optional wiring only: if a `Dodge` child exists, step it before the motor and pass its motion request. Gate the action-runner step and the attack-edge rejection while it is active. Reset and focus-loss forwarding. Scenes without a `Dodge` child behave exactly as before. |
| `game/debug/combat_debug_overlay.gd` | One additional line, shown only when the source dictionary has a `dodge` key: phase, local tick, invulnerable, cooldown remaining. The dodge lab overrides `_update_f10_state` to add that key. |
| `tests/scenarios/p3_f04_dodge_lab.tscn`, `tests/scenarios/p3_f04_dodge_lab.gd` | One opt-in lab inheriting the P3-F01 lab. It adds a `Dodge` child, a lab-only player `Hurtbox` + `HitReceiver` (team 1), one scripted hazard using the existing `MeleeHitbox`, and wall/corner/ledge geometry. |
| `tests/scenarios/p3_f04_hazard_strike.tres`, `tests/scenarios/p3_f04_hazard_long.tres` | Lab-only hazard CombatActions, not production enemies, damage 10 each. Strike: startup 0.300 s, active 0.100 s, recovery 0.200 s, hit window [0.300, 0.400) s. Long: startup 0.100 s, active 0.250 s, recovery 0.100 s, hit window [0.100, 0.350) s, which is 15 ticks. |

**Lab hazard wiring.**
- The player's lab `Hurtbox` is on collision layer `1 << 4`, which matches the `MeleeHitbox` mask. The player's `HitReceiver` has a unique `receiver_id` and team 1.
- The hazard `MeleeHitbox` uses its own attacker receiver id and team 2.
- For every case, the lab script places the hazard so that its query sphere (0.25 m at hazard position + facing × 1.0) is centered on the player capsule's scripted position at the target sample tick.
- The lab script drives `step_hit` with a synthetic snapshot: its own `instance_id`, `elapsed_seconds` and phase.
| `tests/integration/p3_f04_dodge_probe.gd`, `tests/test_runner.gd` (**hub**) | One integration probe and its registration |
| `docs/asset_manifest.csv` | Provenance rows for new persistent project-owned content |
| `docs/features/P3-F04-dodge.md`, `docs/PROJECT_STATUS.json`, `docs/evidence/P3-F04/{gate.json,readiness-review.md,test-report.md,playtest-report.md,review-report.md,handoff.md}` | Feature evidence and status |

**Conditional paths.** `.uid` sidecars generated for the new scripts are allowed. Record them in the scope audit.

**Lane block for the gate after READY.**
- `owned_paths`: the paths above, except the shared ledgers.
- `hub_claims`: `["game/player/player.gd", "tests/test_runner.gd"]`.

**Outside the contract.** Everything else, in particular:
- the motor, input collector, `project.godot` input map, ActionRunner, CombatAction schema and validator, MeleeHitbox, HitReceiver, Hurtbox, targeting, camera;
- the original P3-F01 and P3-F02 scenes and resources;
- export configuration and governance.

If an existing interface cannot meet this contract, return to Stage A before touching it.

**Budget.**
- In: one controller, one optional wiring path, one overlay line, one lab, one lab hazard, one probe.
- Out: no dodge animation clip (P5 presentation), no stamina resource, no perfect-dodge reward, no air dodge, no dodge attack, no new physics queries per tick, no change to the default Windows entry point.

## Required test matrix

| Case ID | Acceptance/DoD item | Layer | Setup/action | Expected | Evidence |
| --- | --- | --- | --- | --- | --- |
| P3-F04-T01 | Direction, distance and timeline | B/C | On open floor, drive real collector edges for 8 camera-relative directions plus neutral backstep. | Displacement 1.80 m ± 0.01 along the intended direction at tick 15, facing unchanged, recovery 15–23, neutral at 24, grounded throughout. | Runner log and per-tick position/phase trace |
| P3-F04-T02 | Invulnerability boundaries | C | Time the hazard hit window so its first sample lands at dodge local tick 2, 3, 14 and 15, each in a separate reset, using the strike hazard. In one more reset, start the long hazard so that its hit window covers dodge local ticks 10–24. | Hit at 2 and 15, no hit at 3 and 14. The spanning hazard lands once at tick 15, with no hit registered during 10–14. Player health matches. | Runner log with hazard instance, sample tick, hurtbox state and receiver events |
| P3-F04-T03 | Cost, cancel and edge rules | C | Dodge again at local tick 32 and 33. Mash F, hold F, key echo. Try dodge in light opener startup, active and recovery, and with a reserved follow-up. Also try one dodge consumed on the exact tick a queued follow-up would start. Press J during dodge travel and recovery, then a fresh J at 24. Try a dodge edge while airborne and during local hitstop. | 32 rejected, 33 starts. Held/echo/mash start nothing extra. Startup/active rejected; recovery starts a dodge, interrupts the action and clears the queue. The same-tick queued follow-up never starts. J inside the dodge starts nothing, ever. Fresh J at 24 starts the opener. Airborne rejected. No stale edge starts a late dodge. | Runner log with edge sequence, consumption tick, decision and runner snapshot |
| P3-F04-T04 | Walls, corners, ledges and interruption | C | Dodge straight into a wall, at 45° along a wall, into a 90° corner, and off a ledge. Reset and focus loss at ticks 5 and 18. | No penetration: after each step, `motor.test_move(motor.global_transform, Vector3.ZERO)` is false and the slide-collision trace shows no depth beyond `safe_margin`, displacement ≤ open-floor distance, slide along the wall, timeline unchanged. In the ledge case, horizontal velocity is zero from the first airborne step, the fall is straight down, and there is no travel after landing. Interruptions leave the hurtbox enabled, velocity zero and no cooldown. | Position/contact trace and snapshots |
| P3-F04-T05 | Responsive but committed on Windows | E | A human runs the dodge lab from the exact Windows development export, overlay on and off. | Matches the manual rubric below. | `playtest-report.md`, footage and matched input/dodge trace |
| P3-F04-T06 | Render-rate independence and full regression | A/D/F | Run governance, the full strict Godot wrapper, conventions, import, Windows development export, bootstrap, and an explicit dodge-lab launch. Replay the T01–T03 schedule at 30/60/120 render with fixed 60 Hz physics. | All existing groups plus the new probe pass. Authoritative traces are identical across caps. The P3-F01 light-chain baseline is unchanged, and so is P3-F02 if integrated first. | Raw logs, traces and comparison, build hash, exact PR/main CI receipts |

## Manual validation

Use the reference Windows setup, the project-locked Godot editor and matching export templates. Record:
- OS, renderer, inputs and resolution;
- the exact candidate commit and tree;
- the binary hash.

From the exported binary, launch the dodge lab explicitly. Demonstrate at least:
- five dodges in different directions, plus a backstep;
- three dodges through the hazard, timed early, on time and late;
- one dodge cancelling a light-attack recovery;
- one attempted dodge during an attack's startup;
- one attempted double dodge inside the cooldown;
- one dodge into a wall.

Do at least two of these with the overlay hidden.

Judge each attempt on four questions:
- Is the dodge responsive?
- Is its distance and direction predictable?
- Is the late dodge visibly punished?
- Does attack commitment still read as real?

Stop and record a failure in any of these cases:
- a dodge fires without intent;
- the visible result disagrees with the trace;
- the dodge feels like a free cancel out of any attack.

## Rollback, evidence and DoD

While unmerged, discard the candidate. After integration, a scene without a `Dodge` child is unaffected. Rollback removes the wiring and the lab. Any tracked revert follows the normal review and delivery rules.

Store raw outputs outside the product diff. Link them with:
- exact commit and tree;
- hashes;
- commands, environment and verdicts.

The gate names T01–T06 individually. DoD requires:
- all six cases PASS;
- an allowed-path audit;
- unchanged regression baselines;
- native human observations;
- provenance;
- exact-candidate Stage B with zero open BLOCKER/MAJOR;
- the required PR/main workflows.

### Handoff

This packet is a Stage A proposal drafted by an AI agent. A clean-context agent pre-review found 4 MAJOR and 6 MINOR issues in the first draft. All are addressed above except MINOR-6, the evidence scaffolding: as with P3-F02, `docs/evidence/P3-F04/{gate.json,readiness-review.md}` are created in the metadata-only READY move after the formal review. The pre-review is not the recorded Stage A review. It still needs an independent readiness review and the lane decision above. No implementation exists.
