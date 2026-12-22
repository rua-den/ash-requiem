# Veyr runtime plates

Exact byte copies of the active canon shots in the [story manifest](../../image/manifest.json) at base `3be381be69529e13307d6775a299179aaa14031c`. The original `image/` archive intentionally has `.gdignore`. Only these runtime plates are copied for import and export.

| ID | Canon source | SHA-256 |
|---|---|---|
| I01 | [`AR1_I01_r01.webp`](../../image/frames/intro/AR1_I01_r01.webp) | `ed40c08c6b5a6959246ab8e1de1d84a0010fdb31de9b1f14fd1ded0cb74efc0a` |
| I02 | [`AR1_I02_r01.webp`](../../image/frames/intro/AR1_I02_r01.webp) | `8139716acd78cae2630266c32a77fd4f207588e860734d8a706a04436ae5dd05` |
| I03 | [`AR1_I03_r01.webp`](../../image/frames/intro/AR1_I03_r01.webp) | `73b413763e7ee572d78c2f99255b2f0bbcdf7ccf93f161d245b0c8fbcf43fd7b` |
| I04 | [`AR1_I04_r01.webp`](../../image/frames/intro/AR1_I04_r01.webp) | `cd02aa48fc13838096fc6ac057bf4db3ec2c8094676d9c770919b2c2f9ec39ac` |
| I05 | [`AR1_I05_r03.webp`](../../image/frames/intro/AR1_I05_r03.webp) | `32031b173a67a3a1680a2c01b09a08f41b554330c50eeb5d3fb742d16fa94c4f` |
| I06 | [`AR1_I06_r01.webp`](../../image/frames/intro/AR1_I06_r01.webp) | `5ca62ef6acd16bd24b3fa88a1c61aac2148fd55d58e30ef6ad8e0fbb844a9de3` |
| I07 | [`AR1_I07_r02.webp`](../../image/frames/intro/AR1_I07_r02.webp) | `d58a262c3142d0f026abd3342e67e81024affa30922bfd33fea0f3d3343687b5` |
| I08 | [`AR1_I08_r02.webp`](../../image/frames/intro/AR1_I08_r02.webp) | `e0ad13765ca5cfdb7be3c88383c3e854bb576680ba02877444013fa66898603c` |
| I09 | [`AR1_I09_r01.webp`](../../image/frames/intro/AR1_I09_r01.webp) | `aa10d8462eccb747d6867d1d2f03fc0597ef17c9024e0fc2828518ebb2c4bd97` |
| I10 | [`AR1_I10_r01.webp`](../../image/frames/intro/AR1_I10_r01.webp) | `13dbb1554587405d712de452ce15f7a570416cb9441c34519caafb9c636e71ee` |
| I11 | [`AR1_I11_r01.webp`](../../image/frames/intro/AR1_I11_r01.webp) | `6022538884feb976f3b627c3baefed82067932741fb9a9fe8b0f66aefb057c7d` |
| I12 | [`AR1_I12_r01.webp`](../../image/frames/intro/AR1_I12_r01.webp) | `355ad22cad01b13149a8c4c858387bd791dad954aaa0b9c43869799e9d4aacb2` |

## Kane Awakening fallback

If a movie is missing or cannot play, Awakening reuses three public illustrations as
symbolic beats: I07 (struggle), I11 (awakening) and I12 (resolve). The section captions
describe the actual transition. These are not frames from the 3D Awakening film.

After cloning or fetching the branch, open `project.godot` in Godot 4.8, press F5 and choose
**Campaign**. Both approved English movies are included; no extra media download or setup is
required. The runtime files use Ogg Theora video and Vorbis audio and are included by the
existing all-resources export presets.

| Film | Runtime file | SHA-256 |
|---|---|---|
| Veyr | [`media/veyr_intro.ogv`](media/veyr_intro.ogv) | `ab9a4b5f9d723b887a424ea3324df5fdb7003b50a6dc7eb27e8862ac1bb91c0a` |
| Kane Awakening R3 (Full HD) | [`media/kane_awakening.ogv`](media/kane_awakening.ogv) | `801664b0a6f6b733b76ca3aac980ee99eba3d5fd40f669c3a11500fb57758e95` |

## Playable opening

Choose **Campaign** to see Veyr, then Kane's awakening. Each film can be skipped
individually. Both play spaces use the live Kane JawPinned (`kane_r4_graphite`)
and Vesper. Neither map writes to the Lab selection, economy or records.

1. **[Map I: Veyr Causeway](maps/map_one.tscn).** Follow **Aqueduct** (single teal chevrons)
   to draw the patrol along one bank, or **North Weir** (double bronze chevrons) to fight guards
   approaching from opposite piers. Both trails point to the same north arch. When close to
   a waystone you'll see a short **Veyr Echo** from the prologue and a separate boss cue;
   keep walking to leave it behind. Aqueduct recalls Kane during the trap (I05); North Weir
   recalls Tur's offer to save him (I09). The lines are from the existing
   [English Veyr captions](veyr_intro.gd), not new events.
   Both are optional: defeat the first sentry to take the direct North Weir approach. Waiting
   alone never selects a path. Defeat all three guards to open the passage automatically.
2. **[Map II: Bellfoundry](maps/map_two.tscn).** Fight two melee guards and one caster; only after
   all three are down does Varkhan enter. His rush and the boundary of his bell sweep are
   signalled in the arena whether or not you read a waystone. Defeating him completes the opening.
3. **Retry** on defeat starts the current map at full health with its encounter
   reset. Results count the cleared opening plus the current attempt, not
   previous failures. **Replay Chapter** after victory starts both films again.

To expand the maps, change their art builders independently of the combat
director. Map I's sentry and patrol timing is in [map_one_encounter.tres](maps/map_one_encounter.tres); its approaches and waystones live in [causeway_fork.gd](maps/causeway_fork.gd). Map II's guard composition, stagger timings and boss sequence live
in [map_two_encounter.tres](maps/map_two_encounter.tres). These are prototype
campaign maps; finishing them does not mark the separate Combat Lab phases PASS.
