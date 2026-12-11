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

## Status: playable Warden (2026-12-11)

`warden` is the fourth playable character on the Quaternius body (`game/characters/data/warden.tres`, model `warden_rigged.tscn`, `SuperheroCharacterModel` + `SuperheroAnimator`, `WardenKit`). Unlocked by default, passive "Steadfast" (perfect guard heals 4 HP), mid stats not above the existing three. Smoke: `tests/playtest/warden_character_smoke.gd`; capture: `tests/tools/capture/warden_capture.gd`.

Clip map (UAL1 Standard, `_Loop` suffix is stripped by the importer): idle Idle, walk Walk, run Jog_Fwd, guard Sword_Idle (no block clip), hit Hit_Chest, death Death01, dodge Roll, jump Jump_Start / Jump / Jump_Land, issen Punch_Jab. Attacks: katana, air and slam actions share Sword_Attack (slam uses Spell_Simple_Shoot); gauntlets use Punch_Jab / Punch_Cross; twin blades alternate Sword_Attack with punches; chain whip uses Sword_Attack. Strike fractions in `SuperheroAnimator` are measured from the clips (Sword_Attack 0.255, Punch_Jab 0.183, Punch_Cross 0.192, Spell_Simple_Shoot 0.12; see the STRIKE TABLE comment and `tests/tools/diagnostics/measure_strike_frames.gd`). Available clips not used: Sprint, Walk_Formal, Crouch_*, Pistol_*, Spell_Simple_Enter/Idle/Exit, Hit_Head, Roll_RM, Sword_Attack_RM, sitting, swim, interaction and dance clips.

Weapons mount on `hand_r` (off hand `hand_l`) through the shared `SkeletalCharacterModel` path with grip rotation (90, 0, 90). Bow: `SkeletalBowPose` auto-detects the UE bone names (upperarm_*, lowerarm_*, hand_*, spine_03, Head) and runs the two-bone IK with the hand bone as the chain end; arm reach differs from the KayKit rigs, so the draw pose has only been checked numerically.

The armour kit (`AshArmorKit`, `game/characters/models/quaternius_armor/armor_kit.gd`) is applied when present; without it the body is the bare, unarmoured base.
