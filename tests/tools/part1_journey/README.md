# Part I: a retained, naturally earned Seal I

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

Garden watches R01–R04, checks the actual Complete chooser and preserves I. Morthis verifies I+II at entry and after its own Results, observes **each** ending beat `0..13`, then presses the real **Continue to the Foundry** and verifies a loaded IV arena. This final check requires a build containing playable IV and the durable Morthis ending acknowledgement. Both retain the existing Garden/Morthis pilot's movement and fight keys through the live player input collector (not direct damage/teleports); menus use real `InputEventKey` events with Enter. These are separate processes with a shared file history, not an unbroken live game session. A positive combat outcome alone is not enough: JSON `chain_verified` and `journey_failures` are authoritative. See [JOURNEY_INDEX.md](JOURNEY_INDEX.md) for which links have actually run.
