# W5 owner feedback repair — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax. **Owner review pending; no product code in this planning branch.**

**Goal:** Address seven real owner-play observations with reproducible bug gates, deliberate UX, and fair combat pressure.

**Architecture:** Work against fresh product baseline `674f9bfe` (docs-only atop `31591d2`). Keep encounter life separate from persistence, settlement separate from read-only UI, gameplay attacks separate from presentation. Reproduce unknown symptoms before patches. Each lane is an isolated worktree, then independent QA and exact integrated verification.

**Tech Stack:** Godot 4.8 stable GDScript, authored resources/scenes, Python smoke runner, native Linux X11 capture.

**Spec:** [2027-01-02-w5-owner-feedback-design.md](../specs/2027-01-02-w5-owner-feedback-design.md).

## Global constraints

- Read AGENTS.md; host chooses team (Dot or Codex). Sole OC; actual model/effort verified, no silent fallback. Max four Dot active children or two Codex active children and at most two heavy Godot jobs/machine; no second OC. Owner approves execution; scope below only.
- Existing RC is frozen. Plan branch is docs only. Do not merge experimental capture branch, recreate expired artifacts, change save schema/economy/rewards, introduce permanent R2, touch other chapters arbitrarily, or hide legitimate enemy attack tells.
- Tests first, prove RED on baseline when a bug is established, then GREEN and scoped regressions, validator, exact commit and no unrelated edits. Replacing obsolete physical walk-away reset assertions intentionally is not permission to weaken explicit Retry, stale token, settlement or gate tests.
- Synthetic QA profile, actual scenes and input; no owner save manipulation. Distinguish human W5, headless simulation, native software render, Windows and hardware FPS.
- No logs yet. Confirm played SHA/mode/map if logs later arrive; never block clearly source-proven repairs. For unexplained terrain/projectile symptoms only patch a reproduced failing case. No blanket buffs or global materials/camera changes.
- Source findings are static verified against main and select RC blobs, not a Windows reproduction.

## Review focus

1. Retreat during partial kill, pending delayed wave, vertical walkable floor or companion event must not duplicate spawn/credit or softlock a gate (T1).
2. First reward persists when save succeeds; on failed write, zero delta, replay, Back/reopen/double confirm or quit, no phantom reward/no extra screen or second payout (T3).
3. Player skill misses and blocked input must not produce false contact VFX; enemy warning still occurs even when no target is hit (T4/T5).
4. Floor hidden by camera vs nonexistent collision must be distinguished using actual terrain/actor/camera evidence (T6).
5. Kagari intro/HELD/FLYING phase, height, invulnerability, guard, true stationary contact and long stall are separate events (T7/T8).

## Wave 0 — freeze and prove the scope

### T0: baseline and reproducible routes (OC + Dev/Advisor, evidence-only)
**Files:** existing owner handoffs, `docs/qa/` and ignored `.agent-work/w5-feedback/`; no production change.

- [ ] Fetch origin/main; record exact SHA/tree, pristine worktree, Godot version, synthetic profile and seed. Compare RC `fd835d47` if the owner's logs indicate RC; do not equate version 0.9.0 to revision.
- [ ] For available W5 JSONL, classify by `session_start.source_head`, mode/chapter/map, actual run boundaries, and capture exact incidents. Do not infer loss/win from missing session_end; frozen RC lacks later skill/Ultimate denial rows.
- [ ] Record source-confirmed retreat, Moon gate + missing name, Results overlay/mutation, authored skill footprint; classify terrain and Kagari collision as unconfirmed owner symptoms. Baseline actual combat paths described in later tasks; attach proof to each own test/capture, not one global generic pass.
- [ ] Existing native workflow is `qa/ash-ui-capture-20270102` at `78ec8cf4`. Reuse approach via isolated QA workflow pinned to tested source, actual PNG dimensions, source/renderer/profile metadata; no direct merge. Log captures only, no human FPS.

## Wave 1 — encounter reliability and Veyr canon

### T1: one activation, one roster, pursuit in live map (Dev E; priority P0)
**Files:** `game/campaign/veyr/encounter_field.gd` (`tick/_check_retreat/retreat/_cleanup/_guard_far_edge/note_death`), `game/campaign/garden/route/garden_field.gd` (`tick/_check_retreat/retreat/clear/_advance_spawns/note_death`), `game/campaign/morthis/route/morthis_field.gd` (+ `_advance_release/release_summons`). `game/campaign/veyr/logic/run.gd` (`activate/register_spawn/record_death/_end_attempt/retry_checkpoint`) and `ground.gd::step` are invariants, edit only if exact RED requires. Audit `game/campaign/legs/required_leg.gd` recover/skip separately. Existing tests `tests/playtest/{veyr_playtest_log,veyr_assassin_proportion,veyr_gate_entry,garden_route,morthis_route,veyr_logic_save}_smoke.gd`; add `w5_encounter_persistence_smoke.gd`.

- [ ] RED: actual Veyr 01a activate, wound one, partially kill roster, leave >7m then return 3 times on valid walkable ground; preserve instance/death token, HP, enemy count, delayed wave/gate state and run ID. Verify enemy moves toward player on reachable terrain; no actor teleport through gap or premature gate.
- [ ] RED: same Garden and Morthis threshold; Veyr 07b delayed wave, 10b companion and 05d opening-bash attempt guard, Morthis release summons, existing 04c/CP1 route alternative. Kill one enemy away from origin once; souls/XP/unlock/gate exactly once; no off-map spawned duplicates.
- [ ] Implement minimal separation: crossing retreat threshold in live connected map is NOT an attempt reset. Preserve roster identities, attempt tokens, pending spawn/release counters and death signals; path/target AI still obeys valid map topology, existing caps and attack range. Explicit death, Retry/checkpoint, confirmed scene transition/teardown and true victory remain legal cleanup.
- [ ] Split obsolete walk-away assertions in specific tests from explicit reset (do not delete stale-token/pool/Retry/save cases). Verify re-entry after partial kill does not repay; stale death ignored; cold save loads prior lawful checkpoint, no new persistence schema.
- [ ] Run `python scripts/validate_project.py` and `python scripts/run_smokes.py --jobs 2 w5_encounter_persistence veyr_playtest_log veyr_assassin_proportion veyr_gate_entry garden_route morthis_route veyr_logic_save`; run actual connected route witness and native pursuit frames. GREEN, no duplicate spawn/reward/gate regression. Separate commit `fix(campaign): preserve activated encounter across retreat`.

### T2: local Veyr ordinary monster silhouettes (Designer + Dev art)
**Files:** `game/campaign/veyr/art/ash_watch.tscn`, `ash_watch_look.gd`, local Veyr model/resources, `veyr/encounter_field.gd` visual binding only if necessary, `tests/playtest/veyr_ash_watch_smoke.gd`; read `docs/ENEMY_VARIETY_PLAN.md` and `DOC quality R04` actual path `docs/campaign/endgame-r01/DOT_QUALITY_R04.md`. Respect THIRD_PARTY_POLICY. Schedule after T1 if same field files are needed.
- [ ] Inventory 28 ordinary G across 17 groups and opening 01a/01b, mixed A2 and Bellfoundry 05c; compare all ordinary role silhouettes in early Veyr (melee, shield, caster, heavy). Existing human guard model is intentional older pilot, not a loader bug. Capture exact current source.
- [ ] Update owner canon in local scene/assets: original or currently licensed clearly demonic silhouette, distinctive role cues; no simple human recolor. Preserve existing rig/animations, collision, telegraph, HP/AI/spawn IDs, boss model/phase/subdual and other regions/Lab. Replace donor-specific human assertion with owner-approved monster binding check; do not weaken actual AI/collision tests.
- [ ] `python scripts/run_smokes.py --jobs 2 veyr_ash_watch veyr_gate_entry veyr_playtest_log`, validator; native matched camera comparisons 720p/1080p, busy combat frames, boss separate. Independent QA verifies ordinary foe distinct from human boss. Commit visual lane only.

## Wave 2 — progression receipt, unlock and readable skills

### T3a: authoritative immutable receipt + actual Moon transaction (Dev R, P0/P1)
**Files:** `game/campaign/veyr/logic/run.gd::record_death` (seal awarded only after _commit succeeds), `game/campaign/maps/campaign_map_route.gd::note_death` before _begin_outro, `game/playtest/playtest_arena.gd::_finish/_present_results_deferred/_flush_settlement`, `game/progression/arsenal/mastery_observer.gd::flush`, `game/style/chapter/chapter_style.gd::settle`, current `game/ui/results_screen.gd::_show_weapon_ranks`. Create one run/chapter-scoped receipt representation in the existing progression/settlement domain (no schema migration). Existing tests `arsenal_unlock_smoke.gd`, `arsenal_choice_smoke.gd`, `arsenal_mastery_smoke.gd`, `chapter_style_smoke.gd`, `campaign_varkhan_smoke.gd`; add `w5_progression_receipt_smoke.gd`.

**Receipt contract:** a read-only frozen result at arena settlement boundary, keyed by actual run/chapter, containing successful before/after mastery delta/ranks, first committed weapon unlock IDs, and actual existing chapter/score reward delta; distinct failed-save status. Zero delta means no valuable extra page. It is computed from actual committed transitions, not by seeing a preexisting Seal or rendering UI. Existing pending failure/retry behavior, save schema and reward amounts untouched.

- [ ] RED: clean Story Vesper-only, ordinary Lab Vesper/Moon separately; actual Varkhan subdual commits Seal I and awards Moon once; no fresh award on replay, existing save/restart Veyr, rematch, failed _commit, or Retry. Full run/chapter mastery deltas are accurate across earlier map(s); defeat/abandon routes do not masquerade as successful new rank.
- [ ] RED: repeated Results open/double flush/back/exit; receipt identical, no double grants; failed commit leaves pending correctly, no congratulatory receipt. Existing Kagari Chapter VIII notice unaffected. 
- [ ] Implement capture of actual successful commit flag from `record_death` through map route; freeze receipt after normal settlement and chapter-style result, before Results opens. `mastery_observer.flush` exposes only successful deltas, not speculative or cross-run total. Remove writes/extractive one-time ownership from view. Retain existing idempotent exit flush on abandoned paths.
- [ ] Run `python scripts/run_smokes.py --jobs 2 w5_progression_receipt arsenal_unlock arsenal_choice arsenal_mastery chapter_style campaign_varkhan skill_tree_economy`, validator; exact save byte/ledger/ownership comparisons. Commit authoritative receipt and tests before UI.

### T3b: dedicated Progression / Update Information screen (UI/UX)
**Files:** `game/ui/results_screen.gd` (`show_results`, `_continue_region`, `_offer_next`, existing route/focus callbacks), new local progression summary Control/scene in `game/ui/` only if needed, consumes T3a immutable receipt. Test `tests/playtest/campaign_results_smoke.gd` + `w5_progression_receipt_smoke` and dedicated `w5_progression_screen_smoke.gd`.
- [ ] RED: actual successful Varkhan Results (or exact committed fixture through real title route); press existing Next/Continue, receipt screen displays `WEAPON UNLOCKED · MOON (Gauntlets)`, source Varkhan/Seal I, where Campaign → Weapons; groups mastery before→after and meaningful existing chapter/score deltas. No bottom-overlap. Zero delta proceeds directly to same route. 
- [ ] RED: selected Next/Continue target frozen before separate page; confirm held/repeated/rapid click cannot skip screen or advance twice; Back returns prior control with no repaying; repeated open same receipt. Menu/Retry/Replay remain explicit, failed-save notice stays reachable, input remap focus correct and no gameplay input leakage.
- [ ] Build distinct read-only page after Next/Continue then button to same destination. Use safe margins, scroll/sections if required; no preview as success, no extra UI navigation for zero delta. Preserve standard victory/defeat and Chapter VIII Kagari notice.
- [ ] Scoped `python scripts/run_smokes.py --jobs 2 w5_progression_screen w5_progression_receipt campaign_results menu_resize_focus arsenal_unlock chapter_style skill_tree_economy`, validator; pointer/KB/remapped key/sim pad, actual 1024×576/1280×720/1920×1080 including resize both ways. Inspect current rendered PNGs of actual first unlock, multi-mastery, zero-delta/back. Commit as UI only.

### T4: one icon identity per authored skill (UI/UX)
**Files:** `game/weapons/framework/skill_def.gd` stable id (read), `game/weapons/{katana,gauntlets,twin_blades,chain_whip,bow}/skills/{skill_set,r2_alternate}.tres` (read), `game/weapons/framework/r2_skill_catalog.gd` (resolve actual equip), `game/player/player_skills.gd` HUD slot payload, `game/ui/icons/ash_icon.gd` shared original glyph convention, `game/ui/playtest_hud.gd`, `game/ui/armory/armory_progress.gd`, `game/ui/r2/r2_training_picker.gd`. Existing relevant tests, new `w5_skill_icon_consistency_smoke.gd`.
- [ ] RED: all stable IDs of 10 ordinary and 5 alternates resolve to a unique nonempty semantic glyph; actual equipped A/B original/replacement uses same ID/glyph across HUD/Armory/Training details. No new equip slot, alternate unavailable in Story, no extra focus node.
- [ ] Implement original 24-unit vector glyph map in existing in-code style. E.g. Armor Break fist/shield vs Quake shock rings; Twin Rail twin paths vs Scatter fan. Convey different silhouette, not color only. Unknown/invalid ID fails safe with readable fallback icon/text, no falsely named skill. Preserve actual name, cost/lock/ready/countdown, binding and tooltip; no asset from inspiration games.
- [ ] Real title→Armory and Training prototype, active weapon swap, original↔alternate and remapped input. `python scripts/run_smokes.py --jobs 2 w5_skill_icon_consistency armory weapon_skills r2_skill_selection r2_alternates_ui r2_training_skill_details menu_resize_focus` + validator. Actual 576/720/1080p, keyboard/pointer/pad focus, no overlap, image review across all five weapons and protected save hashes unchanged. Commit only presentation/payload fields. Shared player payload => integration full gate.

### T5: remove diagnostic-looking player skill footprints (Dev combat/VFX)
**Files:** `game/vfx/skill_fx.gd` authored torus/streak/impact/sample contour; existing weapon VFX resources only if necessary; tests `weapon_skills_smoke.gd`, `r2_alternate_cue_smoke.gd` and new `w5_skill_visual_cue_smoke.gd`. Do not touch enemy telegraphs, hit query geometry or skill rules.
- [ ] RED visual/contract: legacy cast footprint and R2 sample radius lines visible on actual cast and whiff. Take pinned live views in ordinary and Training modes for all five roles. Capture accepted cast and actual contact separately; an invalid/denied action must not create false hit feedback.
- [ ] Replace ground reach/hitbox shape outlines with anticipation/trail at weapon, actual impact and suitable recovery cue. Preserve genuine placed hazards, projectiles, environmental signals, enemy tells and accessibility. Optional debug overlay explicitly OFF for normal play. Not a blanket ban on all rings: artistic material/impact effect allowed if not a diagnostic boundary.
- [ ] `python scripts/run_smokes.py --jobs 2 weapon_skills r2_alternate_cue w5_skill_visual_cue`, validator. Same seed/input/event/HP and hit/whiff trace (no gameplay mutation). Render before/after at 720/1080 actual camera with busy effects, inspect silhouette, cue readability and performance limitations. Commit VFX presentation only.

## Wave 3 — terrain triage and Kagari

### T6: distinguish missing physical floor from occlusion (Dev map/QA, conditional)
**Files:** `game/camera/view_cover.gd::mark/prepare/update/restore`, `game/camera/combat_camera.gd::get_camera_snapshot`, affected exact scene/prop/terrain only once isolated; `game/campaign/veyr/ground.gd::step`; evidence `docs/campaign/endgame-r01/OC_CRITICAL_PLAYTEST.md`, `evidence/oc05-camera/README.md` A4 past bug. Existing `veyr_camera_cover_smoke.gd`, `veyr_terrain_smoke.gd`, `veyr_ground_smoke.gd`, `garden_terrain_smoke.gd`, `morthis_place_smoke.gd`; new narrow reproducer only once defect located.
- [ ] Reproduce authored F5 Veyr opening→both route paths/A4→Bellfoundry and Garden 07a→08a; later Morthis if indicated. Cross scenery along routes; min/default/max zoom and lock/unlock. Real 720p/1080p pre/during/post PNG, ray/collider/grounded actor Y, camera boom+near plane+cover mesh. Use fixed historic A4 patch as known control (physical floor was intact).
- [ ] If physical floor missing/fall/stuck, escalate P0 and write exact route RED; if optical cover, P1 and bounded cover/occlusion fix. If no reproduction, keep issue open with route evidence & request map/position/log only when needed; no speculative patch. 
- [ ] GREENS exact route + existing terrain/camera/ground/place regressions, no global shader/layer/camera behavior change; `python scripts/run_smokes.py --jobs 2 veyr_camera_cover veyr_terrain veyr_ground garden_terrain morthis_place` + validator. Render route same input. Commit only proven map pair.

### T7: Kagari arrow contact policy and readable state (Dev combat P0 if actual hit broken)
**Files:** `game/campaign/garden/boss/kagari_demon.gd`, `game/campaign/garden/rules/{held_arrow.gd,held_arrow.tres,garden_target.gd}`, `game/player/player.gd` receive_enemy_attack path read unless RED; `game/campaign/rematch/boss_rematch.gd`, existing `garden_rules_smoke.gd`, `garden_boss_smoke.gd`, `garden_route_smoke.gd`, `boss_rematch_smoke.gd`; new `w5_kagari_arrow_contact_smoke.gd`.
- [ ] Actual Garden chapter boss route and after Seal II Rematch: stand stationary unguarded in intended-height middle FLYING arrow path, and walk across it; log phase, state, sweep segment/head position, player height, HP delta, collision result, guard/i-frame. Existing isolated _volley/_zone tests already expect 13.8 damage: extend actual route/proof rather than pretend missing unit coverage. Also guard, Issen/dodge, wrong-height, intro harmless and held pre-release cases. Flying arrow must damage once unless lawful defense, never falsely hit HELD intro or rematch save.
- [ ] If actual FLYING hit fails, fix only proven query/receiver cause and rerun RED→GREEN. Differentiation: held/intro thinner/ghosted, nock/draw release anticipation, flying solid active trail/impact/actual cue. Not color only. Preserve telegraph timing, avoid false threat. Do not turn held arrow into damaging area without explicit separate design approval.
- [ ] `python scripts/run_smokes.py --jobs 2 w5_kagari_arrow_contact garden_rules garden_boss garden_route boss_rematch`, validator. Native real campaign/Rematch screenshots/motion receipts, same save/rewards and unchanged lawful guard/evade.

### T8: evidence-backed Kagari pressure after T7 (Dev combat + Designer, conditional tune)
**Files:** `game/campaign/garden/boss/kagari_demon.gd::_idle`, `kagari_tuning.gd`, `kagari_tuning.tres`; actual pressure test extension `garden_boss_smoke.gd`, new `w5_kagari_pressure_smoke.gd`; existing `tests/tools/garden_boss_bot/boss_bot.gd`.
- [ ] Baseline actual Normal campaign and rematch across multiple fixed seeds: idle/walk-in unguarded, rush/attack spam, deliberate dodge/guard/Issen, cautious kite. Compare per-phase first live threat, time between real threats, longest no-pressure gap, reposition ticks, punishable recovery, accepted damage/defenses. For isolated comparative tool: `$GODOT_BIN --headless --fixed-fps 60 --path . --script res://tests/tools/garden_boss_bot/boss_bot.gd -- weapon=katana seeds=1,2,3,4,5 style=press defence=off` vs cautious/defence on; separate real route witness. Existing _idle waits hazards then rest and can reposition up to 120 ticks; hypothesis only.
- [ ] If evidence shows long unanswered window/kite exploit, shorten only proven wasted rest/reposition or choose closer reachable position based on distance while retaining attack pattern, recognizable startup, lawful evasion and punishable recovery. Same AI choices across Story/Normal/Hard per difficulty contract; existing timing/movement/HP multipliers continue. No global HP/damage/intro buff, no unavoidable overlapping threats. If baseline already credible, retain mechanics and report owner-feel need.
- [ ] Specify measured post-change target from W0/T7 observation before coding (reduce identified excess gap without deleting punish window, ensure at least one clean dodge/guard/punish witness per signature). Compare same seeds and policies. Validate Story reaction margin and Hard behavior. New pattern or armed stationary arrow hazard only after separate owner approval.
- [ ] `python scripts/run_smokes.py --jobs 2 w5_kagari_pressure w5_kagari_arrow_contact garden_boss garden_rules garden_route boss_rematch` + validator. Render matched boss route with visible tells; optional `python tests/tools/garden_bot/run_garden_bot.py --journey --only watch --pictures .agent-work/previews/w5-garden`, not FPS. Commit scoped tuning only after metric and QA evidence.

## Wave 4 — merge / verification / owner play

### T9: integrate, verify, publish (OC + independent QA)
- [ ] OC merges small lanes in order T1→T2, T3a→T3b, T4 and T5 independent if files disjoint, T6 only confirmed patch, T7→T8. Rebase/test dependent lanes against latest accepted main; owner log arrives separately. Keep provisional uncertainty visible, no artificial tests.
- [ ] Every integration validator and targeted smoke list exact files. Since encounter/runtime and shared player payload changed, run canonical `python scripts/run_smokes.py --jobs 2` once on exact integrated frozen revision, manifest/output exit status, zero SCRIPT ERROR, no duplicate/failed test. No blind CI rerun; verify correct exact tree and reported actual test SHA.
- [ ] Independent fresh QA validates all seven user-facing criteria, including unowned Moon and replay eligibility, actual actor pursuit/door reward, real Cinders/mastery receipt, full control/focus/resizes, all skill glyphs and authentic cues, map collision vs optical, lawful arrow damage/feel metrics. If terrain not reproduced mark OPEN, not fixed; if Kagari collision expected behavior say so, preserve design distinction. Capture evidence source SHA, platform/renderer, fixture, exact resolution. User's Windows human acceptance and hardware FPS separate.
- [ ] Per owner authorization and AGENTS.md for host, merge/push only tested changes and verify exact remote main non-force; no temporary capture workflow, no protected save/raw personal logs. Handoff includes baseline, commit, tests, risks and next. W5 owner replay and actual logs guide later D4/progression/taste, not automatic expanded scope.

## Execution staffing (proposal)

| Dot team role | Model/effort requested by repo | Lanes |
| --- | --- | --- |
| OC (existing root) | report actual if known; no second OC | coordination, integration |
| Advisor | GPT-6.2 Astra Ultra | scope/risks, independent design check |
| Dev encounter | GPT-6.2 Astra High | T1 and T6 |
| Designer/Dev art | GPT-6.2 Astra Max / High | T2 |
| Dev progression / UI/UX | GPT-6.2 Astra High / Max | T3a, T3b, T4 |
| Dev combat/VFX | GPT-6.2 Astra High | T5, T7, T8 |
| Independent QA | GPT-6.2 Astra Ultra | per-lane exact candidate then T9 |

If owner chooses Codex Cloud instead of Dot, **use the Codex team column of AGENTS.md** and verify supported models; cap two active children. User requested plan, no code executed; seek review/Go of this design/plan. Do not reuse Dot team attribution as Codex attribution.
