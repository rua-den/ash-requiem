# Third-Party Notices

ASH REQUIEM contains CC0 third-party 3D models only: the KayKit rigged characters and the Quaternius weapon meshes listed below. It contains no other imported third-party source code, textures, animations, audio or fonts.

The project has inspected external references for planning purposes only:

- GDQuest RoboBlast / Godot 4 third-person controller demo, pinned for research at commit `b3bd6e81084f568be8aa44a69a0c2b1e52e806b3`. No upstream file is currently copied into this repository.
- Axis, used only as black-box gameplay inspiration. No file or data is copied into this repository.

When third-party material is imported, this file must contain every notice required by its license before the material is committed or distributed. See `docs/THIRD_PARTY_POLICY.md`, `docs/provenance.md`, and `docs/asset_manifest.csv`.

## KayKit Character Packs (CC0)

Rigged, animated character models by Kay Lousberg (https://www.kaylousberg.com), released under Creative Commons Zero (CC0 1.0, http://creativecommons.org/publicdomain/zero/1.0/). Credit is not required; it is given here anyway. Each pack's license file ships next to its models. Per-file provenance is in `docs/asset_manifest.csv`.

- KayKit Character Pack: Adventurers 1.0, https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0 : `Knight.glb` (Ronin) in `game/characters/models/third_party/kaykit_adventurers/`.
- KayKit Character Pack: Skeletons 1.0, https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0 : `Skeleton_Rogue.glb` (Kagari) and `Skeleton_Warrior.glb` (Nokori) in `game/characters/models/third_party/kaykit_skeletons/`.

The glTF files are unmodified; recolouring happens at runtime through Godot materials.

## Quaternius LowPoly Medieval Weapons (CC0)

Weapon meshes by Quaternius (https://quaternius.com), released under Creative Commons Zero (CC0 1.0, https://creativecommons.org/publicdomain/zero/1.0/). Credit is not required; it is given here anyway. CC0 is stated on both https://quaternius.com/packs/medievalweapons.html and https://opengameart.org/content/lowpoly-medieval-weapons (verified 2026-12-11); the archive itself ships no license file, so `game/weapons/third_party/quaternius_medieval_weapons/PROVENANCE.txt` records that check. Per-file provenance is in `docs/asset_manifest.csv`.

- LowPoly Medieval Weapons (Sept 2018), https://opengameart.org/content/lowpoly-medieval-weapons : `Claymore` (Katana), `Dagger` and `Dagger_2` (Ember & Rime), `Scythe` (Gravechain head), `Bow_Evil` and `Arrow` (Ashen Longbow), as OBJ + MTL in `game/weapons/third_party/quaternius_medieval_weapons/`.

The files are unmodified; recolouring and scaling happen at runtime through Godot materials (`game/weapons/framework/weapon_model.gd`). The Radiant Fists gauntlets are built from Godot primitives and need no notice.

## Quaternius Superhero + Universal Animation Library (CC0, alternative character, unused by the game)

Superhero Male model and the UAL Standard animation clips by Quaternius (https://quaternius.com), released under CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/). Obtained through the Godot Asset Library entry "Quaternius_IK_Rigged" (asset 5235, CC0), repository https://codeberg.org/jamesonBradfield/Quaternius_IK_Rigged_with_animations at commit 5c4dae72e49ad4e5959571e00a25d3d872cacba5; its LICENSE file (CC0 1.0) ships as `game/characters/models/third_party/quaternius_superhero/LICENSE.txt`. The Universal Animation Library page (https://quaternius.com/packs/universalanimationlibrary.html) states CC0 for the Standard tier. Files are unmodified; per-file provenance is in `docs/asset_manifest.csv`. Used only by `game/characters/models/superhero_male_rigged.tscn`.
