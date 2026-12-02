# Third-Party and Provenance Policy

**Status:** protected

This policy is intentionally conservative because ASH REQUIEM may later become a commercial product. It is an engineering policy, not legal advice.

## 1. Default rule

No external code, model, texture, animation, sound, music, font, shader, icon, dataset, scene, or generated asset enters the repository until its source and rights are documented.

**Unknown, missing, conflicting, or ambiguous license means: do not use.**

Prototyping status does not waive this rule. Temporary external assets create long-lived contamination and are therefore prohibited unless fully documented and allowed.

## 2. Project-owned placeholders

Prefer:

- Godot primitive meshes and built-in resources;
- original code written for this repository;
- project-created textures, sounds, and animations;
- clearly documented CC0/public-domain material;
- commercially compatible assets with explicit attribution requirements.

Project-owned primitives still receive an `asset_manifest.csv` row when they become persistent production placeholders, using `PROJECT_OWNED` as the license/source class.

## 3. GDQuest RoboBlast policy

Reference repository:

`https://github.com/gdquest-demos/godot-4-3d-third-person-controller`

Pinned reference commit for initial research:

`b3bd6e81084f568be8aa44a69a0c2b1e52e806b3`

The repository license states:

- script files, scene files, shaders, and generally Godot-generated resources are MIT;
- image textures and 3D models are CC-BY-NC-SA 4.0.

ASH REQUIEM policy:

### Allowed with process

- Study the implementation.
- Reimplement ideas independently.
- Import a necessary MIT-covered code/scene/shader portion only after recording exact file, commit, license, modifications, local destination, and retained notice.

### Prohibited

- Forking the repository as the ASH REQUIEM base.
- Copying the whole `player`, `shared`, enemy, level, or project tree.
- Importing GDQuest models, textures, UI art, or other CC-BY-NC-SA art assets.
- Using excluded art as “temporary” committed placeholders.
- Treating the itch.io description as overriding the current repository license.

When practical, prefer an independent implementation informed by the MIT reference rather than a direct code copy.

## 4. Axis policy

Axis currently has no sufficiently clear license for reuse in this project.

It is **black-box behavioral inspiration only**:

- allowed: play, observe, describe player-visible behavior, and independently design a mechanic;
- prohibited: copy code, scenes, animation data, assets, shaders, configuration files, decompiled output, or unidentified numeric tables;
- prohibited: use the project as a dependency or source tree;
- prohibited: claim license permission from absence of a notice.

Gameplay concepts such as lock-on, dodge, hitstop, stagger, and melee attacks must be implemented independently from this project's own contracts and tests.

## 5. License preference

### Generally acceptable after verification

Code:

- MIT;
- BSD-2-Clause / BSD-3-Clause;
- Apache-2.0;
- Zlib;
- ISC;
- project-owned code.

Assets:

- CC0;
- verified public domain;
- CC BY 4.0 with attribution plan;
- commercial license explicitly covering game distribution;
- project-owned assets.

Fonts:

- SIL Open Font License with required notices;
- project-owned fonts or system fallback where distribution permits.

### Requires owner and legal-risk review before use

- MPL;
- LGPL;
- GPL/AGPL;
- source-available but non-open licenses;
- marketplace/EULA assets;
- licenses with field-of-use restrictions;
- assets whose creator does not clearly own all included components.

### Rejected for the intended product direction unless a future owner-approved ADR says otherwise

- NonCommercial (`NC`);
- NoDerivatives (`ND`) when modification or integration is required;
- ShareAlike art where its effect on the distributed game/assets is unacceptable or unclear;
- “free to use” without actual terms;
- ripped/extracted game assets;
- fan uploads of commercial media;
- AI-generated material with unclear provider rights or deliberately copied protected character/style assets.

## 6. Intake workflow

Before adding a third-party item:

1. Identify original author and authoritative source.
2. Save the exact source URL and version/commit.
3. Read the complete license/EULA.
4. Confirm commercial game distribution, modification, platform distribution, and attribution rights.
5. Add a row to `docs/asset_manifest.csv`.
6. Add detailed provenance to `docs/provenance.md` when code or a nontrivial asset is involved.
7. Add required notice text to `THIRD_PARTY_NOTICES.md`.
8. Place the file only in the declared path.
9. Run governance validation.
10. Include license review in feature review.

Documentation must land before or in the same commit as the imported material, never later.

## 7. Manifest fields

`docs/asset_manifest.csv` records:

- stable ID;
- local path;
- kind;
- title/description;
- author;
- authoritative source URL;
- source version/commit;
- SPDX or exact license name;
- license proof URL/path;
- commercial use allowed;
- modification allowed;
- attribution required;
- share-alike/coproyleft notes;
- imported/created date;
- importing feature;
- status;
- notes.

Valid statuses are `APPROVED`, `PROJECT_OWNED`, `REJECTED`, and `REMOVED`. Only `APPROVED` and `PROJECT_OWNED` may correspond to active repository files.

## 8. Direct code reuse

When importing MIT-compatible source:

- preserve the original copyright and license notice;
- keep or add a source header where reasonable;
- record upstream file and commit;
- describe substantial modifications;
- avoid mixing copied and original code so thoroughly that provenance becomes impossible;
- add tests proving the adapted behavior;
- never imply upstream endorsement.

A high-level concept reimplemented independently should be described as inspiration, not copied source.

## 9. Generated assets

For AI/tool-generated material, record:

- provider/tool and version when known;
- date;
- prompt or generation brief when retention is permitted;
- reference inputs and their rights;
- provider usage terms applicable on that date;
- human edits;
- local path and intended use.

Do not generate or accept assets intentionally imitating a protected living artist's style or reproducing copyrighted game characters/assets. Generated does not automatically mean legally safe.

## 10. Removal and contamination response

If an item is later found unsafe:

1. stop distribution of affected builds;
2. mark the manifest row `REJECTED` or `REMOVED`;
3. remove the file and derivatives;
4. replace or independently recreate it;
5. review Git history/distributed artifacts as appropriate;
6. add a regression/provenance rule if the failure could recur;
7. reopen affected feature/phase status when acceptance evidence relied on the item.

## 11. Release check

Every phase gate and final build review runs a provenance scan. P7 cannot pass with:

- unknown files;
- missing notice text;
- non-commercial restrictions;
- unresolved license conflict;
- direct Axis material;
- GDQuest excluded art.
