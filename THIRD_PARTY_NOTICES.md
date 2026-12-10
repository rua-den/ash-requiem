# Third-Party Notices

At the current P0 governance stage, ASH REQUIEM does not contain imported third-party source code, models, textures, animations, audio, fonts, or other distributable assets.

The project has inspected external references for planning purposes only:

- GDQuest RoboBlast / Godot 4 third-person controller demo, pinned for research at commit `b3bd6e81084f568be8aa44a69a0c2b1e52e806b3`. No upstream file is currently copied into this repository.
- Axis, used only as black-box gameplay inspiration. No file or data is copied into this repository.

When third-party material is imported, this file must contain every notice required by its license before the material is committed or distributed. See `docs/THIRD_PARTY_POLICY.md`, `docs/provenance.md`, and `docs/asset_manifest.csv`.

## KayKit Character Packs (CC0)

Rigged, animated character models by Kay Lousberg (https://www.kaylousberg.com), released under Creative Commons Zero (CC0 1.0, http://creativecommons.org/publicdomain/zero/1.0/). Credit is not required; it is given here anyway. Each pack's license file ships next to its models. Per-file provenance is in `docs/asset_manifest.csv`.

- KayKit Character Pack: Adventurers 1.0, https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0 : `Knight.glb` (Ronin) in `game/characters/models/third_party/kaykit_adventurers/`.
- KayKit Character Pack: Skeletons 1.0, https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0 : `Skeleton_Rogue.glb` (Kagari) and `Skeleton_Warrior.glb` (Nokori) in `game/characters/models/third_party/kaykit_skeletons/`.

The glTF files are unmodified; recolouring happens at runtime through Godot materials.
