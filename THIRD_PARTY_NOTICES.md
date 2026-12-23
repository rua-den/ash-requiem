# Third-Party Notices

ASH REQUIEM uses CC0 third-party models and material inputs listed below. The Kagari R34 derivative also includes project-authored artwork and motion.

The project has inspected external references for planning purposes only:

- GDQuest RoboBlast / Godot 4 third-person controller demo, pinned for research at commit `b3bd6e81084f568be8aa44a69a0c2b1e52e806b3`. No upstream file is currently copied into this repository.
- Axis, used only as black-box gameplay inspiration. No file or data is copied into this repository.

When third-party material is imported, this file must contain every notice required by its license before the material is committed or distributed. See `docs/THIRD_PARTY_POLICY.md`, `docs/provenance.md`, and `docs/asset_manifest.csv`.

## Godot Engine

The game is built with and embeds Godot Engine (https://godotengine.org), released under the MIT licence. The engine licence and the notices for the third-party components bundled in the engine are in `GODOT_ENGINE_NOTICES.txt`, shipped beside this file.

## KayKit Character Packs (CC0)

Rigged, animated character models by Kay Lousberg (https://www.kaylousberg.com), released under Creative Commons Zero (CC0 1.0, http://creativecommons.org/publicdomain/zero/1.0/). Credit is not required; it is given here anyway. Each pack's license file ships next to its models. Per-file provenance is in `docs/asset_manifest.csv`.

- KayKit Character Pack: Adventurers 1.0, https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0 : `Knight.glb` (Ronin) in `game/characters/models/third_party/kaykit_adventurers/`.
- KayKit Character Pack: Skeletons 1.0, https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0 : `Skeleton_Rogue.glb` (Kagari) and `Skeleton_Warrior.glb` (Nokori) in `game/characters/models/third_party/kaykit_skeletons/`; `Skeleton_Minion.glb` (grunt), `Skeleton_Warrior.glb` (elite) and `Skeleton_Mage.glb` (caster) there too, with the pack's `Skeleton_Blade`, `Skeleton_Axe`, `Skeleton_Staff` and `Skeleton_Shield_*` props (glTF + bin + texture) in its `props/` folder. The enemies wore these until 2026-12-22; they now use the Quaternius outfit rigs.

The glTF files are unmodified; recolouring happens at runtime through Godot materials.

## Ember Warden app icon (OpenAI ChatGPT generated)

`game/ui/branding/ash_requiem_icon.png` was generated with OpenAI ChatGPT, as confirmed by the owner on 2026-12-17. The retained record does not identify the model/version or exact generation date; the asset is present and selected in PR #62 and its branding commit by 2026-12-15. The known generation brief is an Ember Warden helmet app icon. Reference inputs, the full prompt, and a share URL were not supplied, so no further provenance is claimed.

The recorded human edit is a transparent 256x256 downsample. The exact asset and integration are traceable through [PR #62](https://github.com/rua-den/ash-requiem/pull/62) and [commit abaf41ed5e5793726f1a0088cdd901c5af000d8b](https://github.com/rua-den/ash-requiem/commit/abaf41ed5e5793726f1a0088cdd901c5af000d8b). It is used as the project icon and in both Windows Release and Windows Debug export presets.

The applicable provider terms are [OpenAI Terms of Use](https://openai.com/policies/row-terms-of-use/), effective 2026-01-01. Those terms state ownership of content as between the user and OpenAI to the extent permitted by applicable law. This notice makes no CC, open-license, or copyright guarantee claim; the terms and provenance record should be reviewed for the intended distribution.

## Quaternius LowPoly Medieval Weapons (CC0)

Weapon meshes by Quaternius (https://quaternius.com), released under Creative Commons Zero (CC0 1.0, https://creativecommons.org/publicdomain/zero/1.0/). Credit is not required; it is given here anyway. CC0 is stated on both https://quaternius.com/packs/medievalweapons.html and https://opengameart.org/content/lowpoly-medieval-weapons (verified 2026-12-11); the archive itself ships no license file, so `game/weapons/third_party/quaternius_medieval_weapons/PROVENANCE.txt` records that check. Per-file provenance is in `docs/asset_manifest.csv`.

- LowPoly Medieval Weapons (Sept 2018), https://opengameart.org/content/lowpoly-medieval-weapons : `Claymore` (Katana), `Dagger` and `Dagger_2` (Ember & Rime), `Scythe` (Gravechain head) and `Arrow` (Ashen Longbow arrows), as OBJ + MTL in `game/weapons/third_party/quaternius_medieval_weapons/`.

The files are unmodified; recolouring and scaling happen at runtime through Godot materials (`game/weapons/framework/weapon_model.gd`). The Ashen Longbow body (`game/vfx/weapons/bow/bow_mesh.gd`) is original procedural geometry (no third-party mesh; the earlier `Bow_Evil` mesh was removed from the repo). The Radiant Fists gauntlets are built from Godot primitives and need no notice.

## Quaternius Superhero + Universal Animation Library Standard (CC0)

Superhero Male and Superhero Female models (the Female body: `game/characters/models/third_party/quaternius_superhero_female/`, same repository commit, same CC0 LICENSE, pack page https://quaternius.com/packs/universalbasecharacters.html states CC0, verified 2026-12-11, see its PROVENANCE.txt) and the UAL Standard animation clips by Quaternius (https://quaternius.com), released under CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/). Obtained through the Godot Asset Library entry "Quaternius_IK_Rigged" (asset 5235, CC0), repository https://codeberg.org/jamesonBradfield/Quaternius_IK_Rigged_with_animations at commit 5c4dae72e49ad4e5959571e00a25d3d872cacba5; its LICENSE file (CC0 1.0) ships as `game/characters/models/third_party/quaternius_superhero/LICENSE.txt`. The Universal Animation Library page (https://quaternius.com/packs/universalanimationlibrary.html) states CC0 for the Standard tier. Files are unmodified; per-file provenance is in `docs/asset_manifest.csv`. CC0 verified 2026-12-11 (repository LICENSE file, Godot Asset Library entry https://godotengine.org/asset-library/asset/5235, Quaternius pack page above); `game/characters/models/third_party/quaternius_superhero/PROVENANCE.txt` records the check. Used by the playable Ronin and Warden (male) and Kagari and Nokori (female) through `game/characters/models/warden_rigged.tscn` / `female_rigged.tscn` (`game/characters/models/warden_rigged.tscn`) and the comparison scene `game/characters/models/superhero_male_rigged.tscn`. The Warden's armour pieces are generated by our own code and need no notice.

## Kagari R34 Motion v1.0 (Crimson Shroud)

Project-authored playable skin from [ASH Asset Lab](https://github.com/rua-den/ash-asset-lab/blob/f38b6442e589dec75edf8bc4bc0ac769972f4313/docs/ASSET_SOURCES.md), 2026-12-17. Uses the Quaternius Superhero Female body and UAL Standard motions (CC0, above). Material inputs include [ambientCG](https://ambientcg.com/) Leather037, Fabric054 and Metal032 and Poly Haven [Rough Linen](https://polyhaven.com/a/rough_linen) by Rico Cilliers and colormass, CC0 1.0. [Material source records](https://github.com/rua-den/ash-asset-lab/blob/f38b6442e589dec75edf8bc4bc0ac769972f4313/input/kagari_v2_pbr/LICENSE.txt).

Asset Lab used the project's Kagari Goal V1.2 portrait and clothing studies, Blender and procedural detailing to sculpt the hooded character and cape. Motion v1.0 adds a rising kick and three-strike sword chain using Python and the existing rig. These original additions are project assets. The CC0 designations apply to the upstream inputs.

## Kane R4 · JawPinned (optional skin)

Published source, exact source hashes and packing: [Kane R4 provenance](game/characters/models/kane_r4/PROVENANCE.md). Quaternius Superhero Male and Universal Animation Library, CC0 1.0 (Quaternius). Scanned bases: Metal032, Leather037 and Fabric054 by Lennart Demes / ambientCG, and Rough Linen by Rico Cilliers and colormass / Poly Haven, CC0 1.0. The reworked costume, face, hair and mesh/material pass are ASH project art, not CC0 grants. No reference boards are bundled.

## Vesper (katana) and MOON (gauntlets)

Original ASH project visuals, not new combat actions. [Asset Lab bundle and manifest](https://github.com/rua-den/ash-asset-lab/tree/1049fd29265edbfc9f655c2dd8c20589517e8fd4/reports/weapons/combined). Vesper Final Fit (SHA-256 `7817d7ccaedc8c6bee38393f79506953122c2a8bae176da0472638176fc7f4c1`) and MOON R02 (`ae9302a601eedcd561ca05676d8c0132a43c8921e6cd68a8549552b515183159`) are byte-identical to the bundle; no private blueprint is redistributed. Scope: ASH REQUIEM only. See [Vesper project-use notice](game/weapons/katana/vesper.glb.LICENSE.txt), [Vesper provenance](game/weapons/katana/PROVENANCE.txt) and [MOON project-use notice](game/weapons/gauntlets/moon.glb.LICENSE.txt). In the roster these retain the existing katana and gauntlet slot IDs.

## Jupiter R4, Mars R5 and Ember & Rime V5/E

The owner authorized the game integration of these ASH project meshes. Their fixed
[Asset Lab source and review files](https://github.com/rua-den/ash-asset-lab/tree/b0c1383cfba357326387a35b7c2e729ccc8824b5/input/weapons/goal-95-review)
include the authored materials and meshes. This project-specific use is not a
general license to redistribute the source art for unrelated products. No Goal
painting, blueprint, character source or premounted display pose is bundled from
this archive. Jupiter replaces the old procedural bow body, Mars supplies three
pieces to the existing moving chain, and Ember & Rime replaces the paired blades.
Existing third-party notices still apply to the unchanged arrow and character inputs.

Upstream SHA-256 before any runtime repacking:

- Jupiter: `2ba0d79ffbb90e7c70d1fee23533d14d09257c441f660ccde76c37191b58a783`
- Mars grip/link/finial kit: `6043a2a756cca5aae6502c376573082daf918fafc2defbb14ecdc2062dc5ac39`
- Ember & Rime: `7c25b2dcba0d4a05b9c272632dd8435b5f258e96625e8397f5666bce0ac71bc8`

## Quaternius Modular Character Outfits - Fantasy, Standard (CC0)

Outfit meshes and textures by Quaternius (https://quaternius.com), released under CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/). Credit is not required; it is given here anyway. Source: https://quaternius.com/packs/modularcharacteroutfitsfantasy.html and https://quaternius.itch.io/modular-character-outfits-fantasy (verified 2026-12-22). Only the free Standard tier is used. Files are in `game/characters/models/third_party/quaternius_fantasy_outfits/` with the archive's licence file; meshes are unmodified and textures are downscaled to 1024x1024. The enemy rigs in `game/enemy/models/baked/` are merged from these meshes (see that folder's `PROVENANCE.txt` and `tests/tools/authoring/enemy_model_bake.gd`).
