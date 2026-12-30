# ASH REQUIEM — Part I Content Depth & Campaign Expansion Plan

**Date:** 2026-12-30  
**Origin branch:** `design/part1-playtime-audit-handoff`  
**Status:** High-level plan/team and docs integration approved 2026-12-30; **IV→VII rollout approved; bounded IV pilot execution approved 17:14 ICT; bounded VII choices approved for preparation 17:41 ICT; VII execution HOLD until IV release/visual and post-IV scope review**.  
**Scope:** Design planning only. No gameplay implementation is authorized by this document. Read the [Stage A audit and gated delivery plan](PART_I_CONTENT_DEPTH_AUDIT_AND_DELIVERY.md) for the current source/evidence comparison, team, approved pilot sequence and acceptance conditions. [IV Bragor packet](part1-depth/BRAGOR_IV_PILOT_PACKET.md) approved bounded scope, see [test-first plan](../superpowers/plans/2026-12-30-bragor-iv-pilot.md); [VII Nocthar paper packet](part1-depth/NOCTHAR_VII_PILOT_PACKET.md) owner choices recorded, [executable plan](../superpowers/plans/2026-12-30-nocthar-vii-pilot.md) prepared but rollout gated by IV review (parallel work requested at 17:09 ICT; IV→VII rollout retained).

> This document turns the Part I length concern into a structured design/review task. It is not a replacement for the owner’s Design Lock, story canon, ADRs, gameplay contracts, or implementation evidence. Suggestions below are hypotheses for discussion. Do not silently convert them into LOCKED decisions.

## 1. Why this plan exists

The owner’s Design Lock R01-07 sets a **3–5 hour Main Story Part I target**. The current campaign reaches all eight seals, the Throne/Malachar finale, the separate withdrawal order, the Cradle opening and the two-apple epilogue. However, the current evidence does not demonstrate a 3–5 hour experience.

The current automated journey evidence is useful for continuity and route coverage, not for human playtime:

| Chapter | Current bot evidence | Approx. simulated time |
|---|---:|---:|
| I — Veyr | 12,134 ticks on primary route; alternate route 13,083 ticks | 202.2 s primary |
| II — Garden | 259.8 s primary; 228.5 s alternate | 259.8 s primary |
| III — Morthis | 176.6 s | 176.6 s |
| IV — Bragor / Foundry | 2,846 ticks in the frozen carried-profile handoff | 47.4 s |
| V — Nerissa | 1,811 ticks | 30.2 s |
| VI — Gharoth | 2,224 ticks | 37.1 s |
| VII — Nocthar | 1,685 ticks | 28.1 s |
| VIII — Azrakar | surrender + separate checkpoint/rescue processes | 40.5 s combined |

The arithmetic sum through Seal VIII is approximately **821.9 seconds / 13m42s**, assembled from separate bot/test segments. The full automated route is roughly 14–15 minutes after adding separately observed finale events. Neither figure is a continuous stopwatch run or a player completion time. The existing **20–40 minute first-clear figure is only a low-confidence planning estimate**, not a user-test result.

The most important design signal is the imbalance: I–III have more route and interaction material, while many IV–VIII test segments are only about 28–48 simulated seconds. The current later chapters often express their identity through one compact mechanic and a boss/ending sequence, with too little intermediate journey. OC-15 also flags repetitive corridor/ending-card rhythm and a need for meaningful traversal, optional story stakes and route variety.

**Problem statement:** Part I has a complete story spine and progression path, but its level journeys are not yet designed or evidenced at the depth implied by the 3–5 hour target.

Sources: [Design Lock §10](../ASH_REQUIEM_DESIGN_LOCK.md), [Story & Encounters](endgame-r01/STORY_AND_ENCOUNTERS.md), [OC Critical Playtest](endgame-r01/OC_CRITICAL_PLAYTEST.md), [Part I journey evidence](../../tests/tools/part1_journey/evidence/FROZEN_LINUX.md), [journey method](../../tests/tools/part1_journey/README.md).

## 2. Goals and non-goals

### Goals

1. Make every region feel like a place the player travelled through, not a short corridor connecting a mechanic tutorial to a boss.
2. Give each chapter its own identity through spatial layout, traversal, encounter composition, environmental interaction and narrative discovery.
3. Add meaningful optional exploration and discoveries without making them mandatory gates.
4. Make combat density and enemy pairing serve the place and the player's learned skills.
5. Use existing weapon, mastery, Cinders, Kagari and boss-unlock systems as design inputs rather than inventing unrelated progression systems.
6. Reassess the total Part I pacing only after the chapter structures are credible.

### Non-goals / guardrails

- Do **not** lengthen the game by inflating enemy HP, adding repetitive waves, slowing animations, or making players wait for gates.
- Do **not** add arbitrary collectibles, repeated identical rooms or mandatory backtracking purely to reach a duration number.
- Do **not** add a Seal IX, change the eight-seal order, remove the separate withdrawal order, or move Heaven retaliation / Part II into this scope.
- Do **not** replace the current boss identities or their signature mechanics merely to create more encounters.
- Do **not** decide unresolved owner choices (including R06 Corruption) on the owner's behalf.
- Do **not** change runtime code, save data, production ADRs, contracts, or project files as part of this planning pass.
- Do **not** treat existing concept art, image count, bot success or CI time as proof of a playable level's depth or readability.

## 3. Campaign structure that must remain intact

1. I — Veyr
2. II — Garden (Kagari)
3. III — Morthis
4. IV — Foundry / Bragor
5. V — Nerissa
6. VI — Gharoth
7. VII — Nocthar
8. VIII — Azrakar
9. Finale — Throne / Malachar (ninth boss encounter, **not** a ninth seal)

After Malachar: the player separately issues the withdrawal order; both sides evacuate wounded; the Cradle opens from inside; Tur takes leave; the two-apple epilogue completes Part I.

The three small zones mentioned in the existing encounter plan are **three stages along a route**, not a promise of three separately loaded maps. Any expanded topology must respect this production note unless a later owner decision explicitly changes it.

## 4. Proposed design principles

These are review principles, not new locked rules.

### 4.1 Every area needs a gameplay purpose

For each sub-area, state what the player does and why it exists. Examples include learning a threat, applying a previously learned skill under pressure, choosing a route, changing the battlefield, discovering a story fact, earning an optional reward, or preparing for the boss. An area that only adds walking distance does not count as depth.

### 4.2 Use a varied chapter rhythm

A chapter may contain some or all of the following beats, in a chapter-specific order:

- Arrival, orientation and a readable landmark.
- Traversal or environmental interaction.
- A safe or low-pressure discovery that teaches a rule.
- One or more combat encounters that develop that rule.
- A meaningful branch, shortcut, optional challenge or hidden discovery.
- A narrative turn that changes the player's understanding or stakes.
- A signature encounter / boss that tests the chapter's ideas.
- Aftermath, reward and a forward hook.

Do not force every chapter into an identical room formula. A chapter may deliberately be more combat-heavy, exploration-heavy, escort-like, investigative or atmospheric.

### 4.3 Build on skills; do not stack unreadable threats

R05 calls for roster diversity, enemy pair cooperation, archetype strengths/weaknesses and boss mechanics that can reuse learned rules. Introduce threats legibly: teach one new pressure in a safe context, then combine it with a previously learned pressure only after the counterplay is clear. Preserve readable telegraphs via enemy/boss pose and weapon motion, audio and recovery windows, following current Gameplay Contract §9 (no overhead attack symbols, warning flashes or attack-area graphics; retain projectiles, contact feedback, ally commands and environmental hazard visuals). Difficulty does not change encounter composition or AI under R05-07.

### 4.4 Optional content must have a real payoff

An optional route should reward curiosity with at least one meaningful result: world/story context, a useful resource, a combat mastery opportunity, a shortcut, a distinct encounter, or a visible consequence. Avoid empty dead ends and checklist collectibles with no narrative/gameplay value. Optional content must not silently become a required seal condition.

### 4.5 Progression should make the journey feel cumulative

Chapter plans should show where a boss reward, weapon/technique unlock, weapon mastery opportunity, Cinders/passive/upgrade decision and chapter Style Rank settlement fit into the journey. R02/R03 are constraints. The exact distribution of weapons/techniques per boss remains open; do not invent a final reward table in this pass.

### 4.6 Preserve established special rules

- Kagari's general companion direction follows R04, but Morthis remains governed by ADR-0029: no HP damage/credit, no hurtbox/collider and cannot be targeted in that chapter.
- Azrakar's surrender-and-protect-the-other-soldier beat remains mandatory to earn Seal VIII.
- Malachar's defeat does not automatically issue the withdrawal order.
- Corruption is still an open design area. Chapter designs may identify narrative or visual opportunities, but must not depend on an unchosen Corruption formula or consequence.

## 5. First-pass chapter depth briefs

These are candidate directions to help a second reviewer find omissions and challenge weak assumptions. They are **not** approved level layouts. For each region, the next design pass must produce a route/beat map, meaningful encounter progression, optional-content proposal and a reasoned time budget.

### I — Veyr: the fallen aqueduct and city approach

**Existing anchor:** Aqueduct route, lift, forge, red door and Varkhan. The frozen fresh bot journey took Aqueduct A: 11 distinct cleared groups on Map 1, 6 on Map 2, 17 unique total and 18 fight entries due to the Varkhan retry. North Weir B is an alternative route to the same court, not a missing optional branch; CP1 permits an existing reverse-route shortcut. Optional chests and reverse exploration are outside that cited fresh run.

**Depth question:** Does Veyr feel like the player is crossing a damaged military/civilian district, or mostly clearing a sequence of gates?

**Candidate work to investigate:**
- Make the aqueduct, residential/fortified ruins and approach to the forge feel spatially connected, with a readable sense of elevation and destination.
- Evaluate optional exploration via the existing fork, reverse shortcut and side spaces; preserve both valid critical-path branches.
- Add environmental evidence of the attack and the city's failed defenses so the player learns the place through objects and spaces.
- Vary encounter function across the route: orientation, positional pressure, a pair of enemy roles, then a stronger test before Varkhan. Avoid repeating the same pack with larger numbers.
- Audit lift/forge/red-door pacing so traversal and interaction have purpose rather than being gate waits.

**Must preserve:** Veyr's opening, the first seal and its existing campaign handoff. New optional content cannot block the Garden route.

### II — Garden: a corrupted living ecosystem

**Existing anchor:** Garden/Kagari chapter with a distinct companion introduction and a fresh journey containing 16 groups and four watched rebirth beats.

**Depth question:** Does the Garden become a place with its own ecology and navigable structure, or does it play like a combat lane with a companion introduction?

**Candidate work to investigate:**
- Give the space multiple readable layers or ecological zones (for example, exposed growth, overgrown structures and a deeper corrupted heart) if consistent with the existing map/source.
- Make environmental interactions reveal how corruption has changed the garden, not just open doors.
- Build encounters around Kane reading Kagari's threat and the held-arrow/Still motif; Kagari is an opponent until the actual rebirth. Do not introduce companion cooperation, damage or later R04 abilities during this chapter.
- Consider a side route that reveals what the garden protected or what was lost, with a tangible reward or shortcut.
- Give the chapter at least one traversal/exploration sequence that changes the player's relationship to the space, not only enemy composition.

**Must preserve:** the chapter's actual unlock/teaching order and the current save/Results handoff.

### III — Morthis: the underground and the puppet strings

**Existing anchor:** Underground route, souls/puppet-string language, knot gates and Kagari's Morthis-specific behavior. The journey includes eight groups and an optional well.

**Depth question:** Is the underground journey sufficiently varied in topology and discovery, or does the central puppet-string mechanic carry too much of the entire chapter?

**Candidate work to investigate:**
- Expand the underground as connected spaces with distinct functions (descent, discovery, manipulation of a knot/route, pressure encounter, and exit), not a repeated tunnel.
- Use optional routes to expose evidence about who is being controlled and what the souls/strings mean.
- Let traversal and environmental interactions demonstrate the puppet system before asking the player to solve it under combat pressure.
- Use one or more enemy pair combinations to test positioning around strings or knots, provided their counterplay is readable.
- Build on the well’s already meaningful consequence: completing W removes two extra strings in the Morthis boss (morthis_field.gd). Do not remake it as a rewardless detour.

**Must preserve:** ADR-0029's Morthis companion restrictions and all accepted Morthis story/interaction rules. Do not redesign Chapter III by applying the game-wide companion intent retroactively.

### IV — Foundry / Bragor: the machinery behind the war

**Existing anchor:** Chain well, two authored enemy rooms, an optional [quench-tray witness](endgame-r01/FORGE_WITNESS_R01.md), mandatory scarred anvil, hammer floor, three armor plates, Bragor yields. The signature test is reading the clamp/armor weakness and using the hammer or Kagari's chain.

**Depth question:** How does the player explore and interfere with a working infernal foundry before the final armor-break test?

**Candidate work to investigate:**
- Turn the chain well, anvil row and hammer floor into connected production spaces with distinct hazards and visual logic.
- Add a machinery/traversal sequence in which the player changes or exploits the production line, rather than simply walking from one scripted setpiece to the next.
- Use optional side machinery or work areas to reveal how the legion equips itself or how the clamp/armor was made.
- Vary combat spaces around machinery: cover/line-of-sight, moving danger, a positional enemy pair, and a fixed elite/mini-boss only if it has a distinct purpose and reward.
- Build a clear pre-boss learning arc for the three armor plates, keeping the existing hammer/chain solution and local retry behavior.

**Must preserve:** Bragor is the maker of the clamp, not Kane/the Cradle/the sword. A failed timing attempt must remain recoverable and must not permanently remove the seal.

### V — Nerissa: the sea of memory

**Existing anchor:** Black shore, submerged tower, reflection/memory transition, optional domestic remnant, a local timing/rope window, Kane crossing toward Kagari and then supporting her, Nerissa's reflection/exposure mechanic.

**Depth question:** Can the player navigate and interpret the sea of memory over a meaningful journey, rather than seeing the reflection rule once and immediately fighting Nerissa?

**Candidate work to investigate:**
- Build distinct shoreline, submerged structure and memory-space beats that communicate a transition between the physical and remembered worlds.
- Use reflections as navigation/information with more than one application, but avoid repeating the exact same puzzle in every room.
- Add optional memory fragments or side spaces that clarify one specific loss or choice; do not turn them into mandatory collectible counts.
- Include a small number of safe interpretation moments followed by combat applications, not constant visual noise.
- Let the chapter's relationship shift (Kane supports Kagari) emerge through player action and level staging, not only an ending line.

**Must preserve:** the player must leave the false line and reach the real interaction; dodge is not a mandatory solution when ordinary movement is valid. Retry should remain local and readable.

### VI — Gharoth: the caravan through the living forest

**Existing anchor:** overturned cart, child and bowl, three feeder lines, choices of feeder order, exposed flank, west repair/return checkpoint vs east bypass, visible stretcher passage, optional ration station and Gharoth's living-shell encounter. Existing repair can already change the later Throne officer's report.

**Depth question:** Does the player experience a journey protecting the caravan, or only a short rescue interaction followed by feeder cuts?

**Candidate work to investigate:**
- Structure the forest as a short route with multiple pressure points around the caravan, not a single stationary cart.
- Let route choice change the order or risk of encounters: a safer passage may take longer or expose a different threat; a risky passage may open an earlier boss window.
- Use the feeder network as a spatial system that the player can read from the ground and manipulate from near/far positions.
- Consider optional salvage, a side shelter or a civilian story beat that rewards leaving the main road, provided it does not become an escort fail condition.
- Vary encounter patterns as the caravan moves; protect the existing rule that the child is not a damageable target or gameplay resource.

**Must preserve:** both currently described feeder orders remain valid, the child has no hurtbox, and the bowl/civilian beat remains narrative rather than a source of souls, style or currency farming.

### VII — Nocthar: investigating the city of eternal night

**Existing anchor:** lamp cellar, columns/light cycle, physical heel/dust marks, real body among projections, optional balcony note and petition docket, actual courier's case and letters showing someone requested a truce.

**Depth question:** Does the player investigate a city and uncover a political/military truth, or only identify the real body in a short arena?

**Candidate work to investigate:**
- Give the city a few distinct districts or connected spaces with a reason to explore each (lighting, patrol routes, abandoned civic spaces, messenger infrastructure).
- Use the Ma Nhãn and physical evidence as investigation tools; let clues be observed and cross-checked rather than asking the player to memorize spawn positions.
- Let combat ambushes emerge from investigation and position, not turn the whole chapter into an unannounced stealth system.
- Make the courier's case and optional balcony/letter meaningful without requiring a collectible checklist.
- Extend the already authored optional balcony/docket investigation only where new evidence serves a purpose; the current case grants VII, the optional read does not. Preserve the limits of what the letters prove.

**Must preserve:** a missed read should be recoverable; hitting projections must not grant damage/souls; the letters prove that someone asked for a truce, not that all of Heaven knew or unanimously rejected it.

### VIII — Azrakar: the origin ruins and the cost of command

**Existing anchor:** fossil columns, three pairs of stone hands, memory slab with Tur, surrender, and the player protecting a separate surrendered soldier to earn Seal VIII.

**Depth question:** Does the ancient ruin build context and pressure toward the moral test, or is the surrender/protect moment almost the entire chapter?

**Candidate work to investigate:**
- Develop the approach through the fossil/ancient structure so the player can read age, scale and the relationship between Tur, Kane and the old soldiers.
- Introduce the three hand pairs through a clear traversal/combat progression, with safe tells and varied use of cover/position.
- Use optional memory spaces to reveal specific evidence about Tur's command and the cost of the war; avoid exposition dumps.
- Create a pre-surrender encounter sequence that tests learned skills from earlier Lords rather than introducing unrelated mechanics at the end.
- Ensure the protect-the-soldier moment remains a clear, fair, local challenge with a checkpoint at surrender and a recoverable failure.

**Must preserve:** lowering Azrakar's HP to zero does not itself grant the seal; the separate surrendered soldier must be protected; do not turn this into a morality dialogue choice or a missable bad ending.

### Finale — Ash Throne / Malachar: victory, responsibility and release

**Existing anchor:** eight seal sockets, Malachar's sword/ward and true form, local ward window, crown, separate withdrawal order, two armies evacuating wounded, the Cradle opening from inside, Tur farewell and two apples.

**Depth question:** Does the finale feel like the culmination of eight regions and the war, without becoming a ninth region or undermining the quiet ending?

**Candidate work to investigate:**
- Audit the approach to the Throne for a sense of arrival, the eight seals' meaning and the visible city still under protection.
- Ensure Malachar's fight combines previously learned ideas in a fair culmination, with his own identity retained.
- Consider whether a short pre-fight or interstitial exploration beat can add context without another disposable enemy gauntlet.
- Preserve the post-boss interaction as playable responsibility: the player issues the order; the game must not auto-trigger it.
- Give the withdrawal/Cradle/epilogue enough emotional space, but do not stretch the apple beat or add a Heaven cliffhanger to hit duration.

**Must preserve:** eight seals only; no Seal IX; no automatic withdrawal; no Part II content in this campaign ending.

## 6. Provisional playtime allocation — hypothesis only

The table below is a **planning envelope for review**, not a promise, measurement, acceptance threshold or owner decision. It is intended to expose whether the proposed chapter depth could plausibly support the already-locked 3–5 hour target.

| Segment | Draft design budget |
|---|---:|
| I — Veyr | 25–35 min |
| II — Garden | 25–35 min |
| III — Morthis | 20–30 min |
| IV — Foundry / Bragor | 20–30 min |
| V — Nerissa | 20–30 min |
| VI — Gharoth | 20–30 min |
| VII — Nocthar | 20–30 min |
| VIII — Azrakar | 25–35 min |
| Finale — Throne / Malachar / ending | 20–30 min |
| **Total** | **195–285 min (3h15–4h45)** |

This is not a mandate to make every player spend this long in each chapter. It is a first allocation to test against route complexity and encounter design. Reviewers must challenge it if the chapter concepts do not justify the time.

Before the allocation can be treated as useful, define the measurement model:
- Is the 3–5 hour target for a first-time main-path clear, or does it assume some optional exploration?
- Are story/cutscene/dialogue viewing, retries and checkpoint recovery included?
- Are menu time, pauses and idle time excluded?
- Is the target measured on a chosen difficulty, with which default route and which weapon unlock state?
- How should a fast experienced replay be reported separately?

The existing Design Lock says **Main Story Part I** 3–5 hours but does not settle all of these measurement conventions. Do not quietly invent them.

## 7. Required output for each chapter design pass

Each chapter should eventually have a compact but actionable design packet:

1. **One-sentence identity:** what makes this region unlike the others.
2. **Player journey map:** arrival → sub-areas → transitions → boss → aftermath. Show critical path and optional branches separately.
3. **Area purpose table:** for every area, state traversal/exploration/combat/narrative purpose and the new or reinforced player skill.
4. **Encounter sequence:** enemy roles, pairs, arena geometry, learning order, recovery/checkpoint behavior and how the boss tests the chapter.
5. **Exploration/reward map:** optional route, secret/discovery, reward and why it matters; no empty collectibles.
6. **Narrative delivery:** what the player can infer from the environment/actions, what is spoken, and what changes in the story.
7. **Progression touchpoints:** weapon/technique unlock implications, mastery opportunities, Cinders/passive/upgrade decision points and chapter Style Rank; do not choose unresolved reward assignments.
8. **Time budget:** mandatory path, expected optional branch, retries/learning allowance and confidence level.
9. **Risks/open decisions:** lore conflicts, implementation/ADR constraints, unclear telegraphs, content reuse, production cost and owner questions.

## 8. Work sequence

### Stage A — Evidence and level audit

**2026-12-30 disposition:** [OC + Advisor source/evidence audit complete](PART_I_CONTENT_DEPTH_AUDIT_AND_DELIVERY.md); no new runtime play or timing has been performed. Owner selected IV Bragor first, then VII Nocthar, 30/12 17:03 ICT. [IV packet](part1-depth/BRAGOR_IV_PILOT_PACKET.md) owner choices 1A/2B/3B+C/4B/5B/6A recorded and execution gate approved after scope verification; [VII packet](part1-depth/NOCTHAR_VII_PILOT_PACKET.md) now 1A/2B/3B+C/4A/5A/6A approved for preparation, exact dialogue wording OPEN; concurrent work is not permission to start VII runtime before IV release/visual and reconciliation. Retain the audit method for future re-pins:

- Read the current chapter source, scene/map structure, encounter scripts, ADRs, contracts, story and sprint reports before proposing additions.
- For I–III, identify actual existing routes and content instead of assuming the old README is current.
- For IV–VIII and the Finale, compare the story/encounter plan to the playable source and journey evidence; distinguish written beats from implemented/verified beats.
- Produce a per-chapter gap table: **existing and verified / documented but unverified / proposed / missing / conflicting**.
- Do not yet change the owner Design Lock or decide R06.

### Stage B — Chapter structure expansion

- Design each chapter's critical path and optional branches.
- Owner selected IV rollout first then VII, and requested parallel working. Draft both critical/optional routes on paper concurrently; obtain a separate packet approval before production. VII implementation/integration follows IV review (or separate explicit authority for disjoint concurrent implementation, still ordered integration). Compare the rest of the campaign without assuming equal chapter lengths.
- Review chapter identity and mechanic variety across the whole campaign to avoid repeating the same puzzle/combat formula.
- Explicitly map enemy/mini-boss reuse and reward purpose; do not set arbitrary mini-boss counts.
- Track dependencies on R02/R03 progression and R05 enemy/boss rules.

### Stage C — Campaign pacing and progression audit

- Sum chapter budgets and inspect the alternation of high/low-intensity chapters.
- Check weapon/technique rewards and mastery opportunities against the order in which players need them.
- Check Cinders and passive/upgrade opportunities without inflating currency income.
- Check Kagari's role and availability at each point; preserve the Morthis exception.
- Check chapter transitions, checkpoints, Results handoffs, narrative reveals and the emotional landing after Malachar.
- Revisit the 3–5 hour allocation only with owner approval; do not treat a planning estimate as a reason to change R01-07.

### Stage D — Validation plan (later, after design approval)

- Run paper/route review first; no implementation is implied.
- Once implementation is separately authorized, use actual play sessions from several first-time players plus at least one experienced replay.
- Record chapter/route/seed, build SHA, difficulty, weapon/loadout, active time, menu/paused/idle time, dialogue/cutscene viewing, deaths, retries, optional routes, skipped content and completion state.
- Report median and range by chapter and for the full campaign. Separate first-clear, replay and completionist profiles.
- Capture screenshots/video from the actual gameplay camera for readability and visual continuity. Concept art does not replace in-game acceptance.
- Keep Linux bot continuity, human readability/playtime, Windows, physical controller, audio, FPS/hardware and final visual quality as separate acceptance dimensions.

## 9. Open questions for owner decisions (do not answer on owner's behalf)

1. What exactly counts toward the 3–5 hour Main Story target: mandatory main path only, or an expected amount of optional exploration too?
2. Should each region have at least one meaningful optional route, or should optional density vary by chapter identity?
3. How much backtracking is welcome in this campaign, and should shortcuts persist after unlocking?
4. Should optional content mainly reward story/context, resources/progression, combat challenge, or vary by region?
5. Should fixed mini-bosses be distributed across all eight regions, or only appear where the level fiction supports them? R05 only locks their existence in some areas, not a count.
6. How much environmental puzzle/traversal complexity is appropriate relative to combat?
7. Is any chapter allowed to be deliberately short as a pacing contrast, provided the campaign total and rhythm work?
8. What is the expected first-playthrough difficulty and weapon availability baseline for timing/design reviews?
9. Which chapter structures should be expanded first after the independent review?

**R06 Corruption remains unanswered and is not cancelled.** It is intentionally deferred until the higher-level Part I journey/level-depth direction has been reviewed. Its original questions remain in the thread handoff and should return to the agenda later.

## 10. Independent agent review brief

The owner plans to give this document to another agent for an independent review. That reviewer should act as a critical Level Design Director / Campaign Designer, not as an implementation agent.

**Requested review:**

1. Verify all factual claims against the current branch's source, ADRs, contracts, chapter scenes/maps, encounter scripts and evidence. Correct stale or inaccurate statements with file references.
2. Challenge whether each chapter proposal adds a real player journey or merely adds rooms/time.
3. Identify repeated mechanics, repeated encounter rhythms, lore contradictions, progression gaps and places where a proposed activity conflicts with an existing rule.
4. Evaluate whether the provisional 3h15–4h45 allocation is plausible. Recalculate the total if recommending a different envelope and explain the basis; do not present estimates as measured player time.
5. Separate recommendations into **Must-have for a complete Part I**, **Optional depth**, **Could defer**, and **Do not add**.
6. Identify opportunities to reuse existing rooms, enemies, interactions, assets or mechanics before proposing entirely new systems/content.
7. Assess risks to chapter pacing, difficulty readability, Kagari's role, weapon progression, Cinders economy, Corruption dependencies and the post-Malachar ending.
8. Return a chapter-by-chapter critique with concrete revised beat/route suggestions, plus a campaign-level pacing/progression map.
9. List factual uncertainties and owner decisions that must remain open. Do not choose for the owner.
10. Do not edit code, runtime assets, saves, ADRs or the Design Lock. Do not mark any proposal LOCKED. Review output should be a separate document/comment for owner discussion.

**Suggested review response structure:**
- Executive verdict (what is structurally wrong/right).
- Verified facts vs stale/unverified assumptions.
- Chapter-by-chapter gaps and proposed journey beats.
- Cross-chapter mechanic/encounter repetition audit.
- Progression and reward continuity audit.
- Revised playtime envelope and explicit assumptions.
- Must-have / optional / defer / reject.
- Owner questions and design risks.
- Suggested order for the next owner-led design rounds.

## 11. Completion criteria for this planning phase

This planning phase is ready for owner decisions only when:
- All nine campaign segments have a verified baseline/gap table.
- Each region has a distinct identity and a proposed critical/optional journey map.
- Every new area/encounter has a player-facing purpose and readable counterplay.
- Main-path and optional content are separated clearly.
- Boss, weapon, technique, mastery, Cinders and Kagari progression touchpoints are mapped without inventing locked rewards.
- The chapter time envelopes and full-campaign sum are internally consistent and clearly labelled as estimates.
- Contradictions with existing story, ADRs, contracts and playable source are listed, not hidden.
- Independent review findings have been reconciled with the owner's preferences.
- Owner choices are recorded in the appropriate design record; only then can any approved design be handed to implementation separately.

---

## Change log

- 2026-12-30: Initial planning proposal created after the owner flagged that Part I felt far too short. No owner choices were changed. No runtime/code changes were made.
- 2026-12-30: OC + Advisor reconciled the proposal against current source and historical receipts; corrected Veyr count/route, IV sample, Garden order, existing optional consequences, and current enemy-cue contract. Owner approved plan/team and incremental main integration; added gated delivery plan and kept pilot/layout/timing choices OPEN. Docs only.
