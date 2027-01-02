---
name: ash-quality-loop
description: Use when Ash Requiem feels visually cluttered, confusing to navigate, flat in combat, repetitive, unfair, or under-polished; when comparing UX, encounter or game-feel variants; or when a playtest finds a quality problem despite green smokes.
---

# Ash Quality Loop

A green smoke establishes correctness, not player experience. Keep an improvement only when comparable evidence supports it. This complements `ash-dev` (implementation), `ash-review` (correctness), and Superpowers (planning/TDD); it does not override AGENTS.md, approved chapter packets, gameplay contracts, or owner taste.

## One bounded round

1. **Freeze.** Record exact clean base SHA, mode/chapter, seed, loadout/fighter, difficulty, save start, input script, graphics/camera, resolution(s), and approved visual anchor. Choose 2–4 representative situations *before* changing anything; include a negative/control case, other route or chapter if affected, and resize/input-device cases for UI. Preserve artifacts and independent capture instructions.
2. **Observe.** Run the current build in the real game, not a mockup. Capture whole frames and sequences (combat), event/tick traces, and the existing relevant smokes. Historical artifacts are hypotheses, not current proof. Read [rubrics.md](references/rubrics.md). Record one reproducible defect, affected player verb and evidence. If no defect is reproduced, stop with HOLD.
3. **Choose.** State one candidate hypothesis and success/failure criteria *before* implementation. Separate UI/UX and combat hypotheses into own rounds/diffs. Reject ideas that change protected mechanics or reward/progression without authorization. Prefer smallest local change with a focused red→green test where behavior changes. Freeze scope and assign disjoint files under repo routing.
4. **Build + replay.** Make a reversible single change (branch, commit or isolated variant; no permanent feature flag unless justified). Repeat the same real scenario from the same initial state, settings and input; capture evidence independently of the author where practical. Compare timing, paths, action outcomes, save/reward and performance. Run required checks under AGENTS.md. See [experiment.md](references/experiment.md).
5. **Judge.** A separate critic gets only the intent, contracts, capture commands and evidence; they independently inspect whole frames/sequences, rank concrete defects and record KEEP/HOLD/REJECT. For subjective or contested changes follow the blinded comparison rules. A smoke pass alone, builder opinion, historical screenshot, or non-comparable capture cannot earn KEEP. When independent review or native evidence is unavailable, label a candidate UNVERIFIED/HOLD. Do not fabricate votes, human evidence, or timing.
6. **Retain or revert.** Regression, failed contract or loss → REJECT and revert candidate only; insufficient/ambiguous evidence → HOLD, no claim of improvement; demonstrated improvement and all gates pass → KEEP locally, subject to repo merge/push policy. Report the worst remaining defect, scope, test platform and costs. After 2–3 rounds compare with the original approved anchor, not only the preceding candidate. Record rejected alternatives and the reason so they are not re-proposed blindly.

## Decision gate

| Outcome | Required |
|---|---|
| KEEP (objective bug) | Comparable before/after reproduction, focused green check, applicable regression checks, independent review |
| KEEP (taste/game feel) | Above plus blinded review of full scenes/sequences: more than 2/3 preference, majority of valid judges, no represented scene type loses |
| HOLD | Missing evidence/approval/independence, uncertain verdict, budget exhausted, or no reproduced defect |
| REJECT | Regression, contract break, evidence contradicts hypothesis, or candidate loses |

No claim of improved UI/UX or gameplay from code inspection alone. Never use a comparison against unrelated commercial screenshots as evidence of a win. Follow the push policy in `AGENTS.md`, including mandatory pushes in Codex Cloud.

## Economy mode (owner preference)

- One hypothesis and one implementation lane per round. Keep advisor and reviewer briefs to the scope, exact SHA/diff, evidence and requested verdict.
- Reuse baseline receipts only for the same unchanged revision and setup; recapture the affected scene when its state was not included. Do not repeat successful unrelated checks; follow AGENTS.md's focused/full-suite gate.
- One independent critic is sufficient for an objective defect. If quota cannot support a valid three-reviewer taste vote, record HOLD or request owner taste review; never lower the threshold or invent votes.
- Stop at the first defensible result or blocker; avoid unbounded polish loops. Record remaining work instead of repeatedly reopening the same issue.

## Artifacts

Use repo scratch convention (`.agent-work/`) for private raw captures; commit only authorized source and review summaries. Use [round-record.md](references/round-record.md) for the completed record. Report differences in state and results, distinguish real bot, assisted fixture, human play and simulated vs physical input. Retain named rejected ideas and their evidence.

Method adapted and condensed for Ash from “Making games with Grok 5” by Fatih Arslan, https://github.com/fatih/grok-5-gamedev (CC BY 4.0, https://creativecommons.org/licenses/by/4.0/). No upstream game code, game content or media included.
