# Stage D · VI, first supply cart: tactical retention and a separate cold return defect

**Baseline:** `814f941d9a234f875ea30cfa7707db95f9183d78`, tree `b6bf9dadd48a2c37dff50aba7be2c62e94ccd049`. Godot 4.8 Linux headless, stock Vesper, physics 60 ticks/s. No production changes.

**Design verdict:** keep the existing first root, guards, timer and escape. Keep guard kills optional. Three intentional approaches reach the road with distinguishable ordering and cost. The apparent collapse of a naive guard-first approach is partly legitimate area-contact overlap, not proof the authored encounter lacks choices. **Separate correctness defect:** a genuine cold Supply road continuation loses unpaid guards even on deliberate return. Do not eagerly spawn guards into a direct repaired-station cold continuation or mandate kills.

## Provenance

Fresh I and II were earned for the independent III probe (not archive saves). Reusing those exact two files, the native III journey earned III and watched all 14 beats, IV earned IV and played all seven beats (2018 ticks), and V earned V and played all seven beats (1801 ticks). Actual V Results entered VI at the clean branch (rooms 0, bits 0, no seal). Every case entered the ordinary title→Campaign→Continue VI, physically struck both lit demo roots to earn M8_CART, then approached the first wheel. All preceding files kept their byte digests. No health, transforms, checkpoint or combat writes in the observer. Only exact predecessor copies into isolated test HOMEs. The [manifest](trace-manifest.json) records all five save hashes and predecessor process logs.

## Tactical comparison

Ages are the cart's live timer, not elapsed wall time. Later times below are driver ticks from entering VI, including the demo. Guard bits 1/2 stand for guard identity 0/1. Guard-hit receipts include actual action serials; root contact takes no damage or kill credit. Two seeds (1/3) replayed each intended route with identical outcomes.

| Approach | First guard threat | Actual cut age, bits and state | Road reached | Final two credits |
|---|---|---|---|---|
| [A, wheel first](traces/A3.json) | t387 (after cut); first guard contact at t333, same serial 3 as root; guard0 HP48, guard1 HP60 | age59, bits0; HP120 | t389 | t599, HP100 |
| [B, west flank](traces/BF3.json) | t361, age55; first guard hit t366 age61 | age225, bits1; HP120; surviving guard1 HP14, winding up | t586 | t612, HP120 |
| [C, bait both toward entry](traces/C3b.json) | t416 age141; first contacts t421 age147, one serial hits both | age320, bits3; HP120, no waiting after both kills | t650 | t650, HP120 |
| [D, deliberate timeout](traces/D3.json) | t426 age151 | no cut at exhaustion; second attempt cut age42, bits0, HP100 | t1032 | t1113, HP100 |

All four successful routes reached M8_GROVE with actual escape tick55, two paid guard bits eventually, and no Seal VI. No defeat. A experienced 20 incoming damage after the wheel contact; B/C none. D took 20 before timeout. At timestamp 935, age659→0 and attempt1→2, both original guard instance IDs remained, HP100 and bits0 unchanged, root coordinates unchanged; cart pose briefly remained at end before the next ordinary tick. No extra enemies, kill/credit, save advance or free healing. The root remained valid and was cut on the new pull. These are comparisons of inputs, not human or balancing conclusions.

The initial J-first B/C approach [B3](traces/B3.json), [C3](traces/C3.json) actually cut the wheel while contacting guard0 in serial3, age65: **both were A-like contact outcomes**. A deliberately baited C separates both, and crossing west to x≈−5.5 before entering the cart threshold yields actual B. A heavy-bait B experiment [B3c](traces/B3c.json) killed both instead (both appeared in the same heavy serial). Retain that evidence rather than pretending it was the desired one-credit B. The difference in pressure/reward remains measurable without moving anything.

## Independently reproduced missing guard receipts on cold return

- [Prep0](traces/Prep0.json): real release at age59 and escape55; at M8_GROVE (t389) **bits0 and two live guards**, guard0 HP48, guard1 HP60.
- [PrepFlank](traces/PF3.json): real west B, age225, escape55. M8_GROVE at t586, **bits1 and one live guard**, guard1 HP14. Kane took 20 damage while intentionally waiting out escape.
- Each exact earned VI file was copied without editing into an isolated cold HOME with the same I–V files. Real title Continue landed at M8_GROVE (0,0.9,−29) with no guards. Real keys walked north toward the original combat, through the open gate at z−26 and reached (0,0.901,−17.05) at t240; **zero spawns and no guard credits** in both [bits0](traces/cold0walk.json) and [bits1](traces/cold1walk.json). Both VI saves are byte-identical to entry; the five prior files remain byte-identical. No restarted cart or restored unearned credits. No backtrack obstruction.
- Source `grove_route.gd` invokes `_spawn_guards()` only when the first cart activates in room1. Cold room2 lacks that branch. The optional ration station is source-gated by `guard_bits != 3` even if repaired, preventing inspection after permanent loss of unpaid guards. Actual repaired inspection in a cold profile was NOT_RUN; this is source evidence for the consequence, not a played event.

The proposed remedy must restore only unpaid guards on **deliberate return**, before the meadow and leaving optional A/B/C intact; no immediate guard appearance or damage in a direct repaired cold station. This receipt does not approve any runtime change. Baseline bits2 is symmetric by code but was not tested with an independently earned bit2 slot; report NOT_RUN.

## Reproduction scope

Keep the tested commit immutable, import in an isolated editor HOME. Use the previous III baseline probe's fresh I–II prefix, then `reproduce/prefix.sh` (same location under ignored `.agent-work/cart`). The IV and V harnesses are the pinned bundle members from `tests/tools/part1_journey/frozen_chain.json`. Extract only `menu_probe.gd`, `bragor_journey.gd`, `iv_v_handoff.gd`, `v_vi_handoff.gd` into ignored `.agent-work/independent/`, authenticate SHA-256 and apply the exact G-interact and IV billet-cradle adapters in `run_frozen.py`. This run invoked those scripts directly and verified the three native ending/Results markers. No archived save needed.

Copy the supplied scripts to `.agent-work/cart/`. Then serially (not concurrent), run:

```bash
bash .agent-work/cart/prefix.sh
bash .agent-work/cart/run.sh A3 A 3
bash .agent-work/cart/run.sh BF3 Bflank 3
bash .agent-work/cart/run.sh C3b C 3
bash .agent-work/cart/run.sh D3 D 3
bash .agent-work/cart/run.sh Prep0 Prep0 3
bash .agent-work/cart/run.sh PF3 PrepFlank 3
bash .agent-work/cart/run.sh cold0walk cold0 3 Prep0
bash .agent-work/cart/run.sh cold1walk cold1 3 PF3
```

Repeat seed1 for A/Bflank/C/D using new run names. A3/C3b/D3 used earlier equivalent control script versions; those copies are preserved under `reproduce/cart-initial.gd`, `cart-bait.gd`, `cart-heavy.gd`, `cart-flank.gd`. The final script preserves the input policies and fixes the deliberate cold backtrack loop so movement isn't overwritten by the ordinary idle branch. Our earlier stationary cold runs are not credited as a backtrack. For exact raw historical B3/C3 use the initial control; for B3b/C3b use bait, and B3c/B1 use heavy. Raw JSON files retain the original engine instance IDs. **No borrowed user saves included.** Native screenshots blocked by local X11 socket permission; visual readability, full canonical, meadow/Bell gates, remaining bosses, repaired cold return, Windows, physical pad, hardware FPS and human duration are NOT_RUN in this probe.
