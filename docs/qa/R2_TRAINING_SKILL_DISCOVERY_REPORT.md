# R2 Training skill discovery — final UI-only follow-up

Owner requested UI information/readability, delegated routine UI work, and parent separately approved this last narrow patch. R3 evidence already published and verified remote main `cdc4f03c7a2c627d81494ec64193a96e23a5bd75` tree `fce76fa317adeb820736c18e84744f251347cecf`, equivalent local receipt `91286c2d41bfbbea6bbbb860ddc28cf63f3ece4f`; remote R3 tested-source equivalent `4c6363fbdc9adfcba1ccde93c15b9d615d15dec9` equals actual local c66544b tested tree4a307339… (different commit metadata, local SHA actually tested). R3 remains evidence-only and all measured production rules KEEP.

## Scope and behavior

Exact UI/UX GPT-6.2 Astra Max lane `ccc5e51703b859cd427a057dfb06bfe3f267c7ef` tree `15a61effcc715ce4551bcbb66973ab9bb46eed91` from actual R3 source. Brief SHA `100cb4519c98ae9012d58b18ae80a68a59e6b41a40e7ecd6ad45042b01f8b43b`. Three paths only: `game/ui/r2/r2_training_picker.gd`, new `tests/playtest/r2_training_skill_details_smoke.gd` and UID. No changed skill resources, skill stats/timing, input bindings, runtime, save/catalog/settlement, score, mode or reward. Training prototype still clean-profile/no-power, two equipped skills per weapon, RAM-only.

Existing title picker now has one read-only three-cell detail below the existing two weapon columns. Focus/click a column to inspect its currently equipped selection (not a mere hovered candidate); footer retains inspected slot. Each cell uses actual resource name and description. `CURRENT A`, `CURRENT B` and `AVAILABLE REPLACEMENT A/B` distinguish the chosen two skills from the other possible slot alternative; no third skill, no added button/focus stop, no duplicated numerical copy. Switching original/alternate reverses current and replacement truthfully for all five weapons:

| Weapon | Original slot replaced | Alternate shown |
|---|---|---|
| Vesper | B Single Point | Epitaph Cut (mark, then flank) |
| Moon | B Quake | Anvil Gate (exposed frontal posture, raised shield blocks) |
| Twin | A Twin Pass | Cross Weave (stationary diagonal ember/rime crossing) |
| Mars | B Chain Cyclone | Reave Line (up to three eligible light bodies aligned, not heavy/blocked) |
| Jupiter | A Scatter Arrows | Twin Rail (two separate rails, center open, one arrow per receiver) |

Empty optional column clears stale details; invalid/duplicate selection doesn't mutate actual draft; reopen resets to default first weapon. Missing original resource in a reversible in-memory fixture exposed existing picker null `display_name` dereference; now unavailable comparison and toggle clear/hide, source asset untouched and restored in test. No runtime admission semantics changed.

## Actual native verification

- Genuine initial RED 0/1 expected missing detail, exit1/no script errors `30d78013385a249b8a9c49418c6890dcce758ad959bdd3a885efed92989c28a1`; GREEN1/1 exit0/no script errors `4eae13576ec7fad28ace5b93d4cae743462de8a3a2d495ef50b26034e22ad1b5`.
- Separate actual missing-original RED exit1 with `Invalid access … display_name … Nil`, raw `3b7c3f2cdfcdf91611cf1db047ea617606b90bd410934865e689e271cae23f0d`; guard + re-run final exact six-filter suite **6/6**, 39s, every exit0/script_errors0, raw `8564e54c810a8311576506411911ddd47dc43bb1c519d307aac5bfcf533e7836`. `menu_resize_focus`, `r2_alternates_ui`, `r2_skill_selection`, `r2_training_picker`, `r2_training_session`, `r2_training_skill_details`. Validator/diff clean.
- Native headless Godot Control/layout/line count actuals checked at 1024×768, 1280×720, 1920×1080 after resize; readable font floor14, no hidden/overlapping/clipped labels or existing buttons, focus graph unchanged. Real pointer/remapped keyboard and simulated pad, no added focus stop/input leak, actual all-five original/alternate content, empty/malformed/duplicate/missing/refocus/reopen, original RAM confirm, no protected bytes changed. Native rendered pixels/taste, physical pad, Windows boot, actual GPU FPS and human W5 NOT_RUN; headless does not prove visual taste.

Exact merged local source `6a75a622e988c9b32d7a657e6efe76e63e444579`, tree `a613af298ecc82d9b94d643eaccddf615b20a8db`. Exact integrated focused **4/4**, all exit0/script_errors0, overall exit0 wall29s: `r2_alternates_mode_isolation`13.9s, `r2_alternates_ui`5.1s, `r2_training_picker`5.9s, `r2_training_skill_details`3.8s; raw SHA `6fec109a8015b4ba10bf2b94de4439c5fa8a30f587e4bb12d24129234104c6f5`. Independent QA GPT-6.2 Astra Ultra **SHIP**, verified same three source/test blobs as lane ccc5e517, lane6/6 and both actual REDs, exact merged unique four names/exits/raw hash and validator/diff; no blocker. Generated sidecars archived and clean exact source restored. No new full suite for one UI file. No new Windows ZIP or release per parent: previous R2 experimental ZIP is from local8d609f5e **before** post-R2 Skill Tree/HUD/logger and this panel. RC owner W5 artifact remains separately preserved. Source qualified for authorized parent non-force publish, not a new binary; remote actual readback separately recorded. Receipt docs-only after source test, no claim docs SHA executed.

## Follow-through

Tonight's scope complete after exact verification and non-force publish; no new feature wave. First owner W5 RC gameplay baseline and experimental R2 hands-on skill comparison, including actual pose/cue/whiff and deliberate swap timing. Later D4 persistent equip/unlock/old-save behavior merits separately reviewed design after player feedback; do not add mass skills, buffer/cancel, XP payout or enemy HP tuning without actual evidence. R3 native results established local optional choices, not full campaign length nor player taste.
