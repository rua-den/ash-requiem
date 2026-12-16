# Character model options (dark fantasy)

Checked 2026-12-11 against the Godot Asset Library, filter CC0 + Godot 4.7 (123 assets, sorted by update). Only rigged humanoid entries were pursued. Downloads were inspected in a scratch folder, never executed.

| Candidate | URL | License (page / repo file) | Rig and animation | Verdict |
| --- | --- | --- | --- | --- |
| Quaternius_IK_Rigged (asset 5235): Superhero Male/Female + Universal Animation Library Standard | https://codeberg.org/jamesonBradfield/Quaternius_IK_Rigged_with_animations | CC0 / `LICENSE` is CC0 1.0; Quaternius site states CC0 for UAL Standard | UE-style 65-bone humanoid, 45 clips (Idle, Walk, Jog, Sprint, Sword_Attack, Hit_Chest, Death01, Roll, Spell_*, Pistol_*) on the same skeleton; model is 1.82 m, realistic proportions | Imported as an alternative, unused scene (`game/characters/models/superhero_male_rigged.tscn`). It is an unarmored base body: realistic but not dark fantasy until dressed. Not wired into the game. |
| Mesh: 3D Male Base (Rigged) (3690) | https://github.com/BoQsc/Godot-Male-Base-Mesh | CC0 / CC0-1.0 | Simple armature, T-pose, no animations | Rejected: no clips, nothing the Quaternius body does not give us. |
| Humanizer (3699) | https://github.com/NitroxNova/humanizer | Asset page says CC0, repository LICENSE is AGPL-3.0 | MakeHuman-based generator | Rejected: license conflict, AGPL is incompatible with our policy. |
| KayKit Adventurers / Skeletons (2129 / 2566) | already in the game | CC0 | KayKit rig, full melee set | Current characters (chibi proportions). |
| Weeping Angel Example, Godot Plush, Kenney Tiny Battle | asset library | CC0 | creature / plush / 2D | Not usable as player or enemy humanoids. |

Rejected on principle: Mixamo-derived and GDQuest content (none of the above is either).

## Recommendation

Nothing in the CC0 library is a drop-in dark-fantasy hero. The Quaternius Superhero body is the best foundation: real proportions, a 45-clip CC0 animation set, and a standard humanoid skeleton. Plan to build our own set on it without Blender:

1. Keep `superhero_male_rigged.tscn` as the base. Add a `BoneAttachment3D` kit: armor pieces (pauldrons, greaves, gorget, hood, cape strip) as procedural or CSG-baked meshes parented to bone attachments (`upperarm_*`, `spine_03`, `head`, `thigh_*`, `calf_*`). Mesh generation in GDScript (`ArrayMesh` via `SurfaceTool`, extrusions, beveled boxes), cached as `.res`. About 3 days for the 8 core pieces.
2. Hide the nude body surfaces under armor with a vertex-color or UV-region mask in the body shader, and apply a gothic shader (desaturated albedo, rim ember light, grime and edge wear from a triplanar noise). About 1.5 days. The existing `skeletal_character.gdshader` is the starting point.
3. Map our combat states to UAL clips in a `SuperheroAnimator` modelled on `SkeletalAnimator` (strike-fraction retiming). The clip set lacks heavy two-handed swings and bow poses; the IK modifier from `SkeletalBowPose` (bone names must be remapped to `upperarm_l`, `lowerarm_l`, `hand_l`, `spine_03`, `Head`) covers archery, and extra attacks can be authored as procedural bone-offset clips. About 3 days.
4. Three character variants from kit recombination (heavy plate, light hood, ragged cloth) plus enemy reuse of the skeleton. About 2 days.

Total estimate: 9 to 10 working days for one polished hero plus two variants, with a first presentable armored hero after about 4 days. Risk: procedural armor reads as blocky next to the realistic body; mitigate with strong silhouettes and the shader, or accept a stylized (low-poly faceted) body by decimating the base mesh.

## Active roster (2026-12-16)

Kane and Kagari are the only playable fighters. Kane uses the original `ronin`
save ID and the shared Quaternius scene `warden_rigged.tscn`. Kagari is available
in Play and Training. Retired Warden/Nokori selections resolve to Kane without
editing the existing save; preserved models and definitions are not roster
entries. Current rig smoke: `tests/playtest/kane_character_smoke.gd`.

## Historical status: playable Warden (2026-12-11)

`warden` is the fourth playable character on the Quaternius body (`game/characters/data/warden.tres`, model `warden_rigged.tscn`, `SuperheroCharacterModel` + `SuperheroAnimator`, `WardenKit`). Unlocked by default, passive "Steadfast" (perfect guard heals 4 HP), mid stats not above the existing three. Smoke: `tests/playtest/warden_character_smoke.gd`; capture: `tests/tools/capture/warden_capture.gd`.

Clip map (UAL1 Standard, `_Loop` suffix is stripped by the importer): idle Idle, walk Walk, run Jog_Fwd, guard Sword_Idle (no block clip), hit Hit_Chest, death Death01, dodge Roll, jump Jump_Start / Jump / Jump_Land, issen Punch_Jab. Attacks: katana, air and slam actions share Sword_Attack (slam uses Spell_Simple_Shoot); gauntlets use Punch_Jab / Punch_Cross; twin blades alternate Sword_Attack with punches; chain whip uses Sword_Attack. Strike fractions in `SuperheroAnimator` are measured from the clips (Sword_Attack 0.255, Punch_Jab 0.183, Punch_Cross 0.192, Spell_Simple_Shoot 0.12; see the STRIKE TABLE comment and `tests/tools/diagnostics/measure_strike_frames.gd`). Available clips not used: Sprint, Walk_Formal, Crouch_*, Pistol_*, Spell_Simple_Enter/Idle/Exit, Hit_Head, Roll_RM, Sword_Attack_RM, sitting, swim, interaction and dance clips.

Weapons mount on `hand_r` (off hand `hand_l`) through the shared `SkeletalCharacterModel` path with grip rotation (90, 0, 90). Bow: `SkeletalBowPose` auto-detects the UE bone names (upperarm_*, lowerarm_*, hand_*, spine_03, Head) and runs the two-bone IK with the hand bone as the chain end; arm reach differs from the KayKit rigs, so the draw pose has only been checked numerically.

The armour kit (`AshArmorKit`, `game/characters/models/quaternius_armor/armor_kit.gd`) is applied when present; without it the body is the bare, unarmoured base.

## Research: replacement bodies with hair and outfits (2026-12-12)

Pages read 2026-12-12; nothing downloaded and nothing added to the repo. Licence evidence is the pack page text; before any adoption, download the free Standard zip into a scratch folder and confirm its contents and the bundled licence file.

| Option | URL | Licence evidence | Hair / outfits | Rig | Open questions |
| --- | --- | --- | --- | --- | --- |
| Quaternius Universal Base Characters | https://quaternius.com/packs/universalbasecharacters.html | Page: "CC0 License", "Free to use in personal, educational and commercial projects"; "A portion of the kit is completely free" | 6 bodies (Superhero, Regular, Teen; male and female) and 20 hairstyles; no outfits | Humanoid rig, UAL-compatible, FBX and glTF | The page does not say which part is in the free Standard tier. Check that hair meshes are in it and that the CC0 line covers Standard (the Source tier adds .blend and shaders, no separate licence is stated). |
| Quaternius Modular Character Outfits - Fantasy | https://quaternius.com/packs/modularcharacteroutfitsfantasy.html | Page: "CC0 License", free for personal, educational and commercial use; "A portion of the kit is completely free" | 12 outfits from 62 modular parts with 3 colour textures each; hair not mentioned (meant for Universal Base Character heads) | Humanoid rig, UAL-compatible, FBX and glTF | Free portion size unspecified: probably a few outfits only. Source tier (.blend) licence not stated separately. |
| Quaternius Ultimate Modular Women (sibling Men pack exists) | https://quaternius.com/packs/ultimatemodularwomen.html | Page: licence "CC0", "free to use in personal and commercial projects" | 10 characters, 4 swappable parts each; hair and outfits not named | Humanoid rig version included, 24 animations | Older, lower-poly style; may not match the UAL skeleton, so clip retargeting needs a test. |

Findings: all three are Quaternius CC0 packs, and our current body (Superhero, UAL1) is from the same author, so the Universal Base Characters + Outfits - Fantasy pair is the lowest-risk swap (same UE-style skeleton family, UAL clips keep working, AshArmorKit bone names should still match). Hair is the unknown: only Universal Base Characters lists hairstyles.

Current state of this repo (this change): the Quaternius Superhero glTFs ship only eyebrows and eyes (material `MI_Hair_*` is the brow texture), so the female body is bald without a hood. `AshArmorKit` now generates hair (`hair_cap`, `hair_ponytail`, `hair_braid` pieces, material kind `hair`) for the two female kits. All male skins wear a helm that covers the head, so no scalp is visible there.

Recommendation: do not swap now. The procedural hair fixes the bald look at the cost of about 1 day, and the real blocker for "looks ugly" is silhouette and value at the game camera, which a model swap does not fix. Revisit if the owner still dislikes the bodies: download Universal Base Characters Standard to a scratch folder, check hair meshes and licence file, and if present replace `female_rigged.tscn` and the hair pieces with the shipped hair.
