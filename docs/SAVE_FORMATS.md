# Save formats

Every file the game writes is under `user://` (Windows: `%APPDATA%\Godot\app_userdata\ASH REQUIEM\`). Nothing is sent anywhere. All `.cfg` files are Godot `ConfigFile` text.

## Settings and choices (no version number)

| File | Holds | Missing key or wrong value | File cannot be parsed |
| --- | --- | --- | --- |
| `input_settings.cfg` | `[keys]`, `[pad]` rebinds; `[game]` display, difficulty, tutorial flags; `[audio]` volumes | that setting reads as its default | all defaults; the file is copied to `.bak` before the next write replaces it |
| `character.cfg` | selected fighter and skins, skin unlocks, Kagari earned/announced, New Game+ fighter | default (Kane) | same as above. Kagari is read again from the chapter VIII seal |
| `loadout.cfg` | the two arena weapons | suggested pair | same as above |

## Progress (versioned)

| File | Version marker | Other version | Cannot be parsed or bad data |
| --- | --- | --- | --- |
| `skills.cfg` — Cinders, nodes, Mastery, presets, weapon upgrades, chapter rewards paid | `version = 1` | loads empty; copied to `.bak` before a save replaces it | same. A malformed preset, `weapon_levels` or `chapter_rewards` row is left out alone and the file is copied to `.bak` before the next save. A chapter reward is never paid into a file that does not read whole |
| `records.cfg` — Lab and Endless boards | `version = 1`, `lab_revision` | other `version`: loads empty. Older `lab_revision`: Lab board dropped. Either way copied to `.bak` before the next save. Newer `lab_revision`: carried through unchanged | loads empty or skips bad rows; an unparseable file is copied to `.bak` |
| `weapon_mastery.cfg` — Mastery XP per weapon | `version = 1` | newer: loads empty, never written | kept as `.corrupt` before the first write |
| `story_arsenal.cfg` — the two campaign weapons | `version = 1` | ignored (default pair); a newer one is never overwritten | ignored, replaced on the next choice |
| `chapter_style_r01.cfg` — chapter Style ranks | `schema = 1`, `revision = "Chapter Style R01"` | reads empty; copied to `.bak` before a write replaces it | parse error: same. Well-formed file with bad ranks: reads empty and is replaced |
| `corruption.cfg` — campaign Corruption level (PROVISIONAL rule) | `version = 1` | reads as 0, never written | reads as 0, never written (also bad data). Delete it to count again |

`skills.cfg` key `weapon_levels` (weapon id → upgrade level, added without a version change): a file without it reads as no upgrades and keeps everything else. A build from before upgrades ignores the key and drops it the next time it saves, without returning the Cinders. A level above what the build sells counts as the highest it sells and is kept in the file. Bought levels count in every mode but the tutorial, the campaign included.

`skills.cfg` key `chapter_rewards` (chapter id → Cinders already paid for its best Style Rank, added without a version change): a file without it reads as nothing paid, so a best rank kept from an earlier build is paid on that chapter's next clear. It sits beside the Cinders so one cannot be saved without the other, and losing `chapter_style_r01.cfg` cannot pay twice. A build from before chapter rewards ignores the key and drops it the next time it saves, so this build would pay that chapter once more. If `skills.cfg` cannot be read whole or the save fails, nothing is paid or written and the next clear pays what is owed.

`corruption.cfg` holds `[corruption]` `version`, `level` (int, 0 or more; above the rule's maximum reads as the maximum) and `campaign` (the `run_id` of the Chapter I save it was gathered in, `""` when that save could not be read). A missing file is 0. Another Chapter I run (a new game, Replay of Chapter I, New Game+) reads as 0. Writes go to `corruption.cfg.pending`, then rename over the file. A build from before Corruption ignores the file.

`weapon_mastery.cfg` keeps its format. Ranks are worked out from the XP on every read, so changing the thresholds in `arsenal_rules.tres` re-ranks existing progress. Boss techniques are not saved at all: they come from the chapter seals.

## Campaign chapters

One file per chapter. Each carries `schema = 1` and a `revision` string; the state inside is checked against the chapter's authored content.

| Chapter | File | Revision |
| --- | --- | --- |
| I | `veyr_r03.cfg` | Veyr R03 |
| II | `garden_r01.cfg` | Garden R01 |
| III | `morthis_r01.cfg` | Morthis R01 |
| IV | `bragor_r01.cfg` | Bragor R01 |
| V | `nerissa_r01.cfg` | Nerissa R01 |
| VI | `gharoth_r01.cfg` | Gharoth R01 |
| VII | `nocthar_r01.cfg` | Nocthar R01 |
| VIII | `azrakar_r01.cfg` | Azrakar R01 |
| Finale | `throne_r01.cfg` | Throne R01 |

The saves of chapters IV to VIII may hold `leg` (int 0..3, steps cleared on the required road before the chapter; no schema or revision change). Absent reads as 3 when the save has moved on (`rooms > 0` or the chapter is complete), else 0; when present on a moved-on save it must be 3. Checkpoints are `M6_LEG1..3` (IV) to `M10_LEG1..3` (VIII).

An unreadable chapter save (parse error, other revision, or state the content no longer allows) is **never overwritten**. The chapter chooser shows `Save error` and **Set the save aside**, which renames it to `<file>.unreadable-<time>-<ticks>`. Setting Veyr aside locks the later chapters until Veyr is finished again.

Writes go to a sibling `*.pending` file that is read back and then renamed over the save. If the game dies between the delete and the rename, the sibling is read instead.

## Logs

| Path | Holds | Kept |
| --- | --- | --- |
| `playtest_logs\session_*.jsonl` | one arena run: events, inputs, performance samples | newest 50 |
| `logs\godot*.log` | engine output, errors | Godot's rotation |

Paths inside logs can contain the Windows account name. Testers must read them before sending.

## Changing a format during the beta

These changes make a tester's existing progress unreadable or invisible. Do not ship one without a migration or a note to testers.

1. **Renaming a save file** (for example `veyr_r03.cfg` to `veyr_r04.cfg`). This is the silent one: the old file is never looked at and the chapter shows as not started.
2. **Changing a chapter's `revision` or `schema`**: the chooser reports a save error and offers only to set the save aside.
3. **Changing chapter content without touching the revision** — the same save error, and easy to do by accident:
   - I to III: removing or renaming an encounter group, actor, chest or entitlement, or adding or removing a gate (the gate count is checked).
   - IV to the finale: changing which actors a room holds (a cleared room requires every one of them), or adding a state key that is read without a default.
4. **Raising `SkillProfile.VERSION` or `RunRecords.VERSION`**: progress starts empty with no on-screen notice; only the `.bak` copy keeps it. Removing or renaming a skill node drops it and every node that depends on it from a loaded profile without refunding the Cinders.
5. **Raising `records_revision`** in the Lab encounter: the Lab board starts empty (intended).
