# Part I from an empty save

**Campaign interaction update.** World inspections and the King's order use G on a fresh profile. Enter still activates menu controls. The runner verifies each original QA archive and member before adapting only the listed world gestures in memory. The independent archive remains intact. The derived scripts must match the separate hashes in `world_interact_sha256`. At the final cold launch Campaign must already have focus, then the chooser must reveal and focus the duel Replay without modifying any save.

**Chapter IV billet cradle waypoint (test only).** On `2eb57180`, the frozen driver finished the smith encounter, then stalled against the billet cradle on its way to the next room. After verifying the original capsule, its GDScript member and the existing G adapter, the runner replaces one exact waypoint source line in `iv_v_handoff.gd`. The bot steers west of the cradle before continuing down the lane with physical movement keys. The runner checks that the source line occurs exactly once and verifies the final script against `billet_cradle_route_sha256`. The IV stop still requires the earned seal, the full ending and the actual Results handoff into V.

**Chapter VI physical waypoint update (test only).** On 2d3fc14, the legacy QA bot successfully persisted the repaired road, then drove diagonally into the existing SplitTrunk corner. Native telemetry and the corrected actual path are preserved in the independent repair evidence. The runner now verifies the capsule and original member, applies and verifies the existing G transform, then replaces just one west-gap waypoint in the authenticated VI driver: first move laterally outside the trunk, then walk through the genuinely opened west lane. The final derived bytes are pinned by west_gap_route_sha256. No route/terrain, collision, AI, save, award or combat behavior is changed. The source archive is preserved; the clean run still enters with an empty HOME and physical key events.


[What has actually cleared, with immutable traces](JOURNEY_INDEX.md) · [single-build acceptance command](#single-revision-final-acceptance). A clear across compatible stages is kept separate from a fresh run on one frozen Git revision.

## Veyr: title to a retained first seal

`veyr_from_zero.gd` is a bot playthrough, not a human readability/performance test. It starts through the project’s actual main scene, presses Campaign, plays/skips **both** opening beats using their own buttons, walks the Aqueduct path with stock Kane and Vesper, operates the lift and forge, opens the red door, and fights Varkhan. It watches the earned ending through real Results. A separate process on the same test profile checks the durable seal and the Garden button. The test focuses the real, visible button and sends Enter; it does not claim to test keyboard tab order. Optional chests and the north weir are **not** covered. No runtime code or production save path is patched, no player/actor is placed by the test, and no damage, credit or encounter transition is injected.

Run after the ordinary Godot 4.8 project import, from the repository root (Linux):

```sh
RUN=$(mktemp -d "${TMPDIR:-/tmp}/ash-part1-XXXXXX")
mkdir -p "$RUN/home" && touch "$RUN/home/.ash-part1-test"
export ASH_PART1_TEST_HOME="$RUN/home" HOME="$RUN/home" XDG_DATA_HOME="$RUN/home"
godot --headless --fixed-fps 60 --single-threaded-scene --audio-driver Dummy --path . \
  --script res://tests/tools/part1_journey/veyr_from_zero.gd -- mode=fresh seed=1 >"$RUN/fresh.log" 2>&1 && \
godot --headless --fixed-fps 60 --single-threaded-scene --audio-driver Dummy --path . \
  --script res://tests/tools/part1_journey/veyr_from_zero.gd -- mode=cold >"$RUN/cold.log" 2>&1
printf 'Retain the original HOME and both logs in %s\n' "$RUN"
```

Check `VEYR_FRESH_PASS` **and** `VEYR_COLD_PASS` before using this directory for a later Garden/menu journey. A fresh run refuses any existing Veyr save. `mode=resume` may pick up a real *incomplete* attempt through Campaign; do not call its output “from zero” unless you preserved the uninterrupted chain of logs. Never use the parent Garden journey bot’s `_write_veyr` fixture on this profile. For downstream testing use this same isolated HOME, the actual Garden row and real input. A defeat is retained as a defeat, even if the bot later reaches Retry.

## First native clear, 26 December 2026

Godot 4.8 stable, Linux headless, Dummy audio, stock Kane/Vesper, seed 1. [Fresh input trace](evidence/veyr-seed1-fresh.txt) and [separate cold-title trace](evidence/veyr-seed1-cold.txt) are raw stdout/stderr. The first pilot found a **test driver** typed-array mistake before CP0 movement. It failed; its profile was discarded. The successful run below began in a different, empty marked HOME and contains no reused progress.

| Check | What happened |
|---|---|
| Fresh title | Campaign, Veyr opening and Awakening via visible focused buttons; started at CP0 with no cleared group and no I. |
| Aqueduct route | 11 mandatory groups on the first map, court lift and map exit operated from the floor. Forge stop and red door operated on the second. No chest. |
| Combat and failure | 34 distinct authored actors seen; 185 positive-damage hit notifications across the whole run. First Varkhan fight began at 68 HP and ended in a real **defeat**. Results Retry took Kane to CP2; no earlier fight was recreated artificially. 46 positive hit notifications on Varkhan **across both attempts**, not 46 kills. |
| Reward and cold process | 17 distinct groups cleared. The actual end screen offered **Continue to the Garden** at 12,134 observed physics ticks / 530.9 m of horizontal motor travel. Separate F5 on the same test HOME showed Garden Continue, `Veyr.Seal.I`, `outro_seen=true`. |

Tested local source `a98ebad279bbd9a3ebc927dd9a1ccf9ddaef79ab`; driver Git blob `d22d50571e2756fa74200c2b7c22d1b929994e4b`. Veyr runtime tree `e8b3436a2f41247d8a279047094a3fa2a1a3913d`, map tree `640a193e6e6ba4d9eac81b260538e11df31421e2` and main menu `072985adea5993469f27a8893df8b7a14f4bd20b` match repository baseline `486cc3d3004e2c3cf380a8ef5c2995e8b00ef0e3`. This is the start-of-chain proof; it is **not** proof of later chapters, human playtime, audio, rendering, or hardware acceptance.

SHA-256: [fresh trace](evidence/veyr-seed1-fresh.txt) `7b191a00ef204278c29f2b80d3025ea19b06ba8434ecb16b2ef021d6d852a066`; [cold trace](evidence/veyr-seed1-cold.txt) `3167388e5d6d3b2d263edd77aa12603e4cfe02ec8df62fe2f586a2440d0c6bfa`. The earned Veyr file before/after cold title was byte-identical: `98310caad40c5109531ba19704bfb7b5fb1dc4064de0c7506326e36a58d4839b`. No completed save is shipped in this folder; hand forward the authentic isolated profile, not a generated fixture.

## Continue the same test history (II and III)

Use the same marked test HOME, or a **separate copy of it**, retaining the ordinary Godot chapter filenames. The new adapters refuse an existing destination slot or receipt; both override the relevant parent save-fixture methods with fail-closed stubs, so even accidental dispatch cannot manufacture I or II. A native missing-predecessor check returned `chain_verified=false`, exit 1 and no campaign files for both adapters. If a test fails, retain that attempt. For a whole fresh retry, make a new copy of the preceding **earned** test HOME rather than editing/resetting a save. In the following commands `$HOME`, `$XDG_DATA_HOME` and `$ASH_PART1_TEST_HOME` must all be that marked directory. The dedicated output directory also prevents pointing `out=` at a campaign file.

```sh
scratch="$ASH_PART1_TEST_HOME/part1-harness"; mkdir -p "$scratch"
first="$ASH_PART1_TEST_HOME/godot/app_userdata/ASH REQUIEM/veyr_r03.cfg"
i=$(sha256sum "$first" | cut -d' ' -f1)
godot --headless --fixed-fps 60 --single-threaded-scene --audio-driver Dummy --path . \
  --script res://tests/tools/part1_journey/garden_after_veyr.gd -- \
  scratch="$scratch" out="$scratch/garden.json" seed=1 expected_i="$i"
# Only continue if garden.json reports chain_verified=true; pin its actual II byte digest.
ii=$(python3 -c 'import json,sys; r=json.load(open(sys.argv[1])); assert r["chain_verified"]; print(r["ii_digest"])' "$scratch/garden.json")
godot --headless --fixed-fps 60 --single-threaded-scene --audio-driver Dummy --path . \
  --script res://tests/tools/part1_journey/morthis_after_garden.gd -- \
  scratch="$scratch" out="$scratch/morthis.json" seed=1 expected_i="$i" expected_ii="$ii"
```

Garden watches R01–R04, checks the actual Complete chooser and preserves I. Morthis verifies I+II at entry and after its own Results, observes **each** ending beat `0..13`, then presses the real **Continue to the Foundry** and verifies a loaded IV arena. This final check requires a build containing playable IV and the durable Morthis ending acknowledgement. Both retain the existing Garden/Morthis pilot's movement and fight keys through the live player input collector (not direct damage/teleports); menus use real `InputEventKey` events with Enter. These are separate processes with a shared file history, not an unbroken live game session. Before combat the adapters also load the real ending scene **off-tree** and check its actual imported textures (four Garden plates or 14 Morthis beats). Run a normal `godot --headless --editor --path . --import` in the chosen worktree: copying `.godot/` alone can leave ignored `.webp.import` sidecars missing. A positive combat outcome alone is not enough: JSON `chain_verified` and `journey_failures` are authoritative. See [JOURNEY_INDEX.md](JOURNEY_INDEX.md) for which links have actually run.


## Single-revision final acceptance

From a **local frozen checkout** that contains the complete input manifest, run once on Linux with Git, Python 3.12+ and Godot `4.8.stable.official.6b1d9928d`:

```sh
python3 tests/tools/part1_journey/run_frozen.py --revision "$(git rev-parse HEAD)"
```

This command is the **recipe**. The [completed single-revision run and full receipts](evidence/FROZEN_LINUX.md) are for exact `b0627d161400df6bf6d115f18e50a4742c6ac797`; they are not automatic evidence for a different revision. `--plan` validates the chosen commit, whole independent QA archives and extracted script bytes **without** starting the engine or creating a home. For a deliberate diagnostic use `--through IV` (or another prefix); a prefix can never report finished Part I. An incomplete recipe fails before any native process. Existing [carried-save](JOURNEY_INDEX.md) and isolated milestone results are not substituted.

| Primary history | Required stops on the frozen product |
|---|---|
| I–III | Clean F5, both openings, Veyr fights/Results and separate cold Garden button; Garden watched rebirth; Morthis watched all 14 beats and the Results button loaded the Foundry. |
| IV–VII | Physical first entries and full fights, watched endings and real consecutive Results handoffs into V, VI, VII, VIII. VI must include the high-arrow landing, VII the actual case and real light cycles. These entrance→handoff combinations are new qualifications where an older gate exercised the button from a checkpoint. |
| VIII | All three hand pairs and a legitimate surrender checkpoint with **no seal**. Fresh process on that checkpoint, three failed attempts, genuine shelter of the separate soldier, ending and real Results → throne. |
| Throne | All eight named authorities. An actual live Stone Wings threshold of **64**, then a new process on that same natural checkpoint reads **64**, lands hits in multiple real wards and earns the crown without ordering retreat. Separate normal withdrawal, full five-plate epilogue, then an extra cold read of the real completed chooser. No ninth seal. |

The public command does not request write faults, alter the save, preload sample profiles or rewind an intact primary slot. The deliberately failed order write in the older carried history is distinct. The normal plan has **14 progression/ending processes + one extra read-only completed-title process**; the editor import is separate. Each uses the same real campaign files in the one new test home. The frozen run uses `--headless --fixed-fps 60 --single-threaded-scene --audio-driver Dummy`; some earlier regional runs used the default scene threading. The receipt records the actual arguments, separately measured wall time and trace for each process.

The runner retains a new uniquely named directory in the checkout’s ignored `.agent-work/part1-frozen/`; it does not read an owner's Godot saves, import cache or existing campaign worktree, and does not need the network. It exports the tracked revision, checks the complete bundle SHA-256 and originating reviewed product listed in [the manifest](frozen_chain.json), then copies **only allowlisted, separately hashed GDScripts** (never the archived example saves), performs a real editor import in a separate home and verifies the actual campaign textures. Six pre-existing optional third-party normal/roughness image import messages, when present, are enumerated in the receipt; runtime errors still fail. The game begins in a different, blank home. Do not prefill it.

Real visible title/Results controls and physical gameplay inputs are required. Cold checks run in new processes; independent key drivers can focus visible buttons or observe game state and are not humans/controllers. Each step checks its native success marker, relevant durable state, and unchanged predecessor SHA-256. The runner writes `receipt.json`, the exact revision/tree, engine, harness digests and all raw logs, and stops on any missing gate without deleting the failed run. A green `--plan`, game process exit 0, or partial receipt is **not** an ending.
