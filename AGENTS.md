# AGENTS.md — ASH REQUIEM Agent Contract

The single entry point for Codex, Claude Code and other coding agents. `CLAUDE.md` and `docs/CODEX_PROJECT_INSTRUCTION.md` point here. Each rule below lives in one canonical document; this file states it briefly and links there.

## Mission lock

Build **ASH REQUIEM Combat Lab v1** only: a replayable 5–10 minute Windows 2.5D stylish-action vertical slice. It must prove readable spatial combat, expressive ground and aerial offense, precision Issen defense, risky manual soul absorption, style mastery and deterministic behavior. The exact goal text is locked as `AR-CLV1` in the [charter](docs/PROJECT_CHARTER.md) and is machine-checked.

Before P7 PASS, do not build any of the following:

- campaign or open world;
- loot or progression;
- roguelite systems;
- multiplayer;
- mobile, web or console work;
- multiple characters or a second production weapon;
- a generic combat framework;
- final-art production.

Useful extras go to `docs/BACKLOG.md`.

## Authority order

1. `docs/PROJECT_CHARTER.md`
2. `docs/GAMEPLAY_CONTRACT.md`
3. owner-accepted ADRs
4. `docs/PLAN_REVIEW.md`
5. `docs/ROADMAP.md` and `docs/FEATURE_CATALOG.md`
6. active feature specification
7. `docs/ARCHITECTURE.md`
8. `docs/FEATURE_WORKFLOW.md`
9. `docs/GOVERNANCE_ENFORCEMENT.md`
10. execution, test, review and provenance policies
11. this file
12. local preference

This is the only authority list. Never silently reinterpret a higher-authority document.

## Session startup

1. Decide the mode. In **planning/review** mode ("plan", "review", "docs first", "do not code") you write no Godot or gameplay code. In **implementation** mode you work on one lane.
2. Read the startup set in [docs/INDEX.md](docs/INDEX.md#startup-read-set). Read other documents only when the task touches their topic.
3. Run `python scripts/validate_project.py --all`.
4. For Tier F or Tier G work, report before editing:
   - mode;
   - lane/feature and dependencies;
   - readiness result;
   - scope and path contract;
   - expected files and tests;
   - review plan;
   - risks.

   Tier L patches and read-only sessions skip this report.

## No code before READY

Implementation on a feature begins only when all of these hold:

- its dependencies are PASS;
- its spec and status say READY;
- `gate.json` has readiness verdict READY;
- its scope, tests and DoD are complete;
- its readiness review has zero open BLOCKER/MAJOR.

If anything is missing, stay in planning mode. Full Definition of Ready: [FEATURE_WORKFLOW §2](docs/FEATURE_WORKFLOW.md#2-definition-of-ready).

## Parallel lanes (ADR-0032)

- At most **3** features run at once. The status file can only lower that number. All of them belong to the **active phase**, so later-phase work never starts early.
- Each lane declares `owned_paths` in its `gate.json`. Lanes may not overlap. A delivery must stay inside exactly one lane, plus its own spec, its own evidence and the shared ledgers.
- Shared hub files (`player.gd`, `action_runner.gd`, motor, input, `tests/test_runner.gd`, `project.godot`) can be edited only by the one lane that holds the `hub_claims` entry.
- A second or third lane needs an owner start record. An agent never writes it on the owner's behalf.
- Integrate one lane at a time. The other lanes then rebase, re-freeze and retest, and their evidence names the post-rebase SHA.

The validator enforces all of these rules. Details: [EXECUTION_PROTOCOL §1](docs/EXECUTION_PROTOCOL.md#1-lanes-and-risk-tiers) and [GOVERNANCE_ENFORCEMENT §11](docs/GOVERNANCE_ENFORCEMENT.md#11-parallel-lanes-and-risk-tiers-adr-0032).

## Risk tiers

| Tier | What | Gate |
| --- | --- | --- |
| L | Presentation or tuning data of a PASS feature, with no change to authoritative combat state | Patch record, identical authoritative replay, visual review, CI. No ADR. |
| F | New behaviour or code | Full DoR → DoD loop below |
| G | Protected paths (goal, contracts, governance) | Prior-base owner-accepted ADR |

## Mandatory loop (Tier F)

> Read plan → verify readiness → lock scope → implement narrowly → freeze candidate → test → review → fix BLOCKER/MAJOR → retest → rereview → audit DoD → record evidence → deliver once → verify CI → PASS.

The Definition of Done is defined only in [FEATURE_WORKFLOW §5](docs/FEATURE_WORKFLOW.md#5-universal-definition-of-done). A screenshot, video, confident explanation, one good run, stale evidence or a hidden skipped test is not completion.

Before editing, restate the lane's outcome and its allowed, conditional and forbidden paths, its non-goals and its change budget. Then follow these rules:

- No future-phase work, unrelated cleanup or speculative abstraction.
- Freeze the candidate before formal testing.
- Audit the complete diff, including semantic drift inside allowed paths.

Scope changes are classified as clarification, minor adjustment or material change, as defined in [FEATURE_WORKFLOW §3.8](docs/FEATURE_WORKFLOW.md#38-scope-change-classification). A material change stops work until an owner-accepted ADR exists. Never rewrite scope after implementation to excuse drift.

## Protected changes

After P0-F01 PASS, a protected path changes only under an owner-accepted ADR that is already in the base commit. An ADR in the same push cannot authorize that push. Accepted ADRs are immutable. An AI may draft an ADR but never accept it. Rules: [GOVERNANCE_ENFORCEMENT §5](docs/GOVERNANCE_ENFORCEMENT.md#5-protected-changes-after-p0-f01).

## Delivery

- Work locally and squash noisy commits.
- Do not push state-only, per-file or intermediate commits.
- Prefer one atomic commit per completed feature or documentation package. When exact SHA evidence requires it, the candidate commit and its evidence/status commit may be pushed together once.
- Run every available check before delivery.
- Commit format: `type(Px-Fyy): imperative summary`.
- With one lane, the owner allows direct pushes to `main`. With several lanes, each lane uses its own branch and a PR, integrated one at a time.
- CI failure and quarantine handling: [GOVERNANCE_ENFORCEMENT §3](docs/GOVERNANCE_ENFORCEMENT.md#3-pass-enforcement). Unknown or unavailable evidence is not PASS.

## Architecture and third-party boundaries

- P1 spike code stays under `spikes/`. Production code may not depend on it.
- Production grows as an end-to-end playable thread, not a framework-first rewrite.
- Keep these separate: input, motor, actions, targeting, animation, hit detection, enemy coordination and presentation.
- Use simulation time, attack-instance IDs and per-instance hit registries.
- Animation is presentation, not authoritative combat state.
- No global-time-scale final hitstop.
- This is not a GDQuest fork, and GDQuest art is prohibited.
- Axis is black-box inspiration only.
- An unknown or ambiguous license means reject.

## Review and handoff

- Review the full diff against scope and DoD. Classify findings as BLOCKER, MAJOR, MINOR or NOTE.
- Prefer a separate clean-context reviewer. Label any self-review as self-review.
- End every session with:
  - feature/lane and state;
  - candidate SHA;
  - changed-file scope audit;
  - commands and results;
  - findings and fixes;
  - blockers;
  - the exact next legal action.
- Never rely on chat history for handoff.

## Repository Skills

Six repository Skills (ADR-0015) supplement this contract and never replace it. Start with `ash-governance`. Routing, fallback and CI-quarantine checks: [docs/skills/INDEX.md](docs/skills/INDEX.md) and [GOVERNANCE_ENFORCEMENT, ADR-0015 section](docs/GOVERNANCE_ENFORCEMENT.md#adr-0015-skill-and-forward-evidence-enforcement).
