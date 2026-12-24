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

## Garden rebirth plates

Exact byte copies of R01-R04 from `image/frames/rebirth`, shown by
[`garden/rebirth`](garden/rebirth/rebirth.gd) after Kagari yields. R05 is not copied. R03 starts with her hand
in shadow (a shader, the file is unchanged). The art shows Kane with a plumed helm and a greatsword, unlike in game.

| ID | Canon source | SHA-256 |
|---|---|---|
| R01 | [`AR1_R01_r02.webp`](../../image/frames/rebirth/AR1_R01_r02.webp) | `8223a0b38ff48a056c1574b3cc51bda854d986942812660d74ee6878ff0d7929` |
| R02 | [`AR1_R02_r01.webp`](../../image/frames/rebirth/AR1_R02_r01.webp) | `a7f43e22fe73f730c0b47db8b19914bde007106e4b6512ce675ec8de63657da2` |
| R03 | [`AR1_R03_r02.webp`](../../image/frames/rebirth/AR1_R03_r02.webp) | `887adf686a1ee08de568a7ce895b38542b89e0650ae2a9e4a14b21f68fcb3636` |
| R04 | [`AR1_R04_r01.webp`](../../image/frames/rebirth/AR1_R04_r01.webp) | `a3e2f8b59334fc13583477d134241f45655346b3601e58ed2e619ea03ec4f248` |

## Morthis ending plates

Exact byte copies of B03A (active revision r02) and B03C from `image/frames/b03`, shown by
[`morthis/ending`](morthis/ending/ending.gd) after Morthis yields. B03B is not used. As with the rebirth plates,
the art shows Kane with a plumed helm, unlike in game.

| ID | Canon source | SHA-256 |
|---|---|---|
| B03A | [`AR1_B03A_r02.webp`](../../image/frames/b03/AR1_B03A_r02.webp) | `89f969ee969aa9479483f38adda4c2d3b53212fce34d927216ead54b1f0c6956` |
| B03C | [`AR1_B03C_r01.webp`](../../image/frames/b03/AR1_B03C_r01.webp) | `e3d27447783fc915e60da800be016cb032a3d383b4f3c13b1247cf429e26ebc5` |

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

## Veyr R03

Choose **Campaign** to start or resume Kane’s chapter. Skip each opening film
independently. Both maps use Kane JawPinned (`kane_r4_graphite`) and Vesper.
The Lab retains its own fighter, loadout, economy and records.

1. **[Causeway](maps/map_one.tscn)**. Clear the approach to CPR. Walk across
   either route threshold to choose the Aqueduct (one teal stripe) or North
   Weir (two bronze stripes). The two waystone Echoes are optional. Retreating
   resets the unfinished group after a warning. At the Weir, lower the bridge
   by its winch. Complete either branch to reach the common court.
2. **Court**. Use the east winch and defeat the hammer guard. At CP1 you can
   unlock the shortcut back to the fork, explore the opposite route in reverse
   or interact at the north arch. Use the displayed interaction prompt, normally
   G or D-pad Down. Custom bindings may change which free input appears.
3. **[Bellfoundry](maps/map_two.tscn)**. Watch the hammer demonstration and
   stop the machine to reach CPX. The vault is optional. Clear the last watch
   for CP2 and open the red door to confront Varkhan. The game saves Seal I
   before the skippable surrender sequence. Results end the chapter.
4. **Retry** restores full health at the local checkpoint. Before CPX, Map II
   uses its entrance for CP1. A return to Map I preserves later progress.
   Replay starts a fresh run and retains unique entitlements. Saves live in
   `user://veyr_r03.cfg`.

See [terrain and Blender source](veyr/terrain/README.md), [actor IDs](veyr/logic/encounter_data.tres),
[run rules](veyr/logic/run.gd) and [live groups](veyr/encounter_field.gd).
