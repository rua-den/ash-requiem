# Long-term roadmap — ASH REQUIEM (draft, 2026-12-11)

> **2026-12-20 planning update** — [Kế hoạch feature chi tiết trên main 99e1651](NEXT_FEATURES_VI.md) follows the [workbook](wiki/plan_workbook.html) milestone numbering and the campaign + roguelite direction. The alternatives and estimates below preserve the earlier draft.

**Status: draft for owner review.** Per `ROADMAP.md` ("After P7"), nothing here is authorised until v1 passes and the owner accepts an ADR for the next milestone. Backlog ids refer to `BACKLOG.md`.

Estimates are in agent-assisted working days (one orchestrator plus up to four coding agents), excluding owner playtest time. They are rough and should be re-estimated at each milestone start.

## M1 — v1 Combat Lab complete (≈ 4–6 days)

Goal: the combat identity is proven and accepted.

- Chain Issen (P5-F04).
- Enemy models (CC0, readable against the player characters).
- Owner playtest rounds; tune from `user://playtest_logs`.
- Physical gamepad test on the packaged exe (P7-F04, owner).
- Gate reports P3–P7, final QA (P7-F05), owner acceptance (P7-F06).

Exit: P7 PASS and a written direction decision.

## M1.5 — Progression (≈ 6–8 days) — BL-004

Goal: a reason to play again.

- Skill tree from `SKILL_TREE_PLAN.md`: branches Edge, Vigil and Pyre, 27 nodes, with costs paid in Cinders.
- Save/load profile (unlocks, Cinders, settings), versioned save format.
- Endless mode with best-score board (local).
- Unlock flow for weapons/characters (optional, owner decision).
- Balance pass so the tree never replaces skill (budgets in the plan).

Exit: a 30-run progression curve that playtests well; no stat path trivialises Issen or guard.

## M2 — Content and art (≈ 15–25 days) — BL-010, BL-011

Goal: looks and sounds like a dark-fantasy game.

- Character art direction decision: keep KayKit chibi, or build armored gothic heroes on the Quaternius base. Building gothic heroes takes about 4 days for the first and 9–10 days for the full set; options are in `CHARACTER_MODEL_OPTIONS.md`.
- Enemy roster: 3–4 normal archetypes, 1–2 elites.
- 1–2 bosses with phases, posture and Issen interaction.
- 2–3 additional arenas (biomes) on the gothic kit.
- Audio: CC0/commissioned music per arena, SFX pass, mix.
- VFX and UI polish pass; accessibility options (colour-blind cues, hold/toggle).

Exit: a vertical slice trailer-ready build.

## M3 — Game structure (≈ 20–40 days) — BL-002 / BL-003 / BL-006

The biggest decision. Pick **one** before starting:

| Option | What it is | Fits | Cost |
|---|---|---|---|
| A. Short campaign | 5–8 authored levels, light story (story/soul lore already drafted), cutscene cards | Story-driven action | Higher content cost |
| B. Roguelite | Procedural arena runs, run-based boons + meta skill tree | Combat-first, replayable | Higher systems cost |
| C. Hub + missions | Small hub, mission select, NPC upgrades | Middle ground | Medium |

Exit: a complete game loop from start to credits (A/C) or a full run structure (B).

## M4 — Release (≈ 10–15 days) — BL-008

- Performance pass (low-end PC target), settings and graphics presets.
- Localisation (EN, VI, plus others as needed).
- Steam build pipeline, achievements, cloud saves.
- Store page assets.
- Optional console evaluation.

## Not planned

- Co-op/PvP (BL-007): needs a separate architecture decision.
- Loot/crafting economy (BL-005): parked unless M3 picks roguelite and needs it.
- Combat framework as plugin (BL-012).

## Decisions the owner needs to make

1. Approve the skill tree plan and mockup.
2. Art direction for characters (M2).
3. Game structure A/B/C (M3).
4. Push/publish policy for the repo.
