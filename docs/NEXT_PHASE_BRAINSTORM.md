# Next phase brainstorm (2026-12-18)

Not authorised work: input for the owner's next-milestone decision (see `LONG_TERM_ROADMAP.md`, `BACKLOG.md`).

## Where we are

- Built: ground and aerial combat, Issen, souls, style, 5 weapons, 2 fighters (Kagari has 3 skins), Combat Lab and Endless, skill tree (flag OFF), local best boards, tutorial, armory, settings with gamepad test.
- Not done: P3 to P7 gate reports beyond P3, human feel notes, physical gamepad proof on the packaged exe (P7-F04), Windows build on Godot 4.8 (templates missing), M1.5 pacing check with real players.
- Known soft spots: perf (CPU spikes at start, about 1000 draw calls, hi-dpi render target), no air dash, enemy art is still KayKit chibi, the tree's MID-tier offence is under target.

## Candidate directions

| # | Direction | What it buys | Cost | Risk |
|---|---|---|---|---|
| A | **Close v1** (gate reports P4 to P7, physical gamepad run, packaged 4.8 build, owner acceptance) | A defensible "v1 done" and a clean base | 3 to 5 days, mostly owner time | Low; may surface feel bugs |
| B | **Feel and perf pass** (startup hitch and shader warmup, draw-call budget, settlement hitch, input buffer and dodge-charge feel, air dash decision) | The 60 FPS and responsiveness that the combat identity depends on | 3 to 4 days | Low |
| C | **Enemies and bosses** (3 to 4 archetypes, one elite, one phased boss using posture and Issen) | Replay value; tests whether the combat holds up against variety | 8 to 12 days | Medium: balance against Issen and guard |
| D | **Art direction** (armored gothic heroes on the Quaternius base, realistic enemy set, one new arena) | The game looks like its pitch | 15 to 25 days | High cost; decision needed first |
| E | **Structure** (M3: campaign, roguelite or hub) | A reason to play beyond the lab | 20 to 40 days | Biggest decision; hard to reverse |
| F | **Progression ship** (turn the tree ON, fix MID tier, weapon/fighter unlocks, human pacing check) | Replay loop already built | 3 to 5 days | Medium: can hide weak combat behind stats |

## Ideas worth a spike (small, reversible)

1. **Roguelite lite on Endless:** between waves, pick 1 of 3 boons (reuse Vows and skill effects as data). Tests option B of M3 for about 2 days without new systems.
2. **Boss prototype:** the elite with a second phase, a posture bar and one Issen-only opening. Checks whether the posture model scales to a real boss.
3. **Weapon mastery moves:** a per-weapon finisher unlocked by Mastery, on the existing ActionRunner and data-driven actions.
4. **Arena hazards:** one environmental rule (braziers that burn, a collapsing edge) to make positioning matter, no new combat code.
5. **Replay and ghost runs:** the determinism work allows replays; share best runs as ghosts on the local board.
6. **Accessibility pack:** hold/toggle options, colour-blind telegraph cues, remappable everything (settings screen is ready for it).
7. **Camera zoom slider and Reset-to-defaults for all settings:** small leftovers from the settings audit.
8. **Steam-readiness checklist** early (cloud-save layout, achievements list) so M4 does not reshape saves.

## Recommendation

Run **A + B first** (about a week): it converts built-but-ungated work into a proven v1 and fixes the frame-time and feel issues that every later direction inherits. Then pick **one** of C or F as the next content step while the owner decides D and E. Idea 1 (boons on Endless) is the cheapest way to learn which M3 structure fits, so do it as a spike during B rather than committing to a structure now.

## Decisions needed from the owner

1. Is v1 accepted once A is done, or is there a feel bar that must be met first?
2. Heroes: keep chibi or go armored gothic (blocks D)?
3. Structure: campaign, roguelite or hub, or defer until after C?
4. Ship the skill tree ON by default after the pacing check?
5. Air dash: add it or keep ground-only dodge?
