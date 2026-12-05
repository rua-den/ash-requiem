# AGENTS.md — ASH REQUIEM Agent Contract

This is the canonical repository instruction for Codex and other coding agents.

## Mission lock

Build **ASH REQUIEM Combat Lab v1** only: a replayable 5–10 minute Windows 2.5D stylish-action vertical slice proving readable spatial combat, expressive ground/aerial offense, precision Issen defense, risky manual soul absorption, style mastery, and deterministic behavior.

Before P7 PASS, do not expand into campaign/open world, loot or progression, roguelite systems, multiplayer, mobile/web/console work, multiple characters, a second production weapon, a generic combat framework, or final-art production.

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
10. execution, test, review, and provenance policies
11. this file and `CLAUDE.md`
12. local preference

Never silently reinterpret a higher-authority document.

## Session startup

Before editing:

1. Determine planning/review versus implementation mode.
2. Read `docs/INDEX.md` and its required sequence.
3. Read the active feature packet: catalog, spec, status, gate JSON, ADRs, and evidence.
4. Run `python scripts/validate_project.py --all`.
5. Report task mode, feature/dependencies, Definition of Ready, scope contract, expected paths, tests, review plan, and risks.

“Plan”, “review”, “docs first”, or “do not code” means no Godot/gameplay implementation.

## No code before READY

Implementation begins only when:

- dependencies are PASS;
- spec and status both say READY;
- `gate.json` has readiness verdict READY;
- scope, paths, non-goals, architecture, tests, playtest, provenance, rollback, and DoD are complete;
- readiness review has zero open BLOCKER/MAJOR.

If any item is missing, remain in planning/review mode.

## One feature, one scope contract

Only one feature is execution-active by default. Before editing, restate:

- intended outcome;
- in-scope behaviors/deliverables;
- allowed, conditional, and forbidden paths;
- explicit non-goals and change budget;
- architecture/state ownership;
- required test IDs, validation, evidence, and DoD.

No future-phase work, unrelated cleanup, or speculative abstraction. Put useful extra ideas in `docs/BACKLOG.md`.

## Mandatory loop

> Read plan → verify readiness → lock scope → implement narrowly → freeze candidate → test → review → fix BLOCKER/MAJOR → retest → rereview → audit DoD → record evidence → deliver once → verify CI → PASS.

Logical states are working metadata, not reasons to push. A batched direct-to-PASS transition is legal only with a valid completion gate.

## Definition of Done

PASS requires:

- dependencies remain PASS;
- intended outcome demonstrated;
- all in-scope work complete and non-goals absent;
- complete diff passes path and semantic scope audit;
- all required test IDs pass;
- required manual validation and regressions pass;
- architecture/state ownership, observability, performance, and provenance requirements pass;
- test/review evidence identifies the candidate;
- scope audit PASS;
- review PASS with zero open BLOCKER/MAJOR;
- fixes retested and verified;
- DoD COMPLETE;
- docs/status/handoff synchronized;
- governance/project checks pass;
- required remote CI does not fail.

A screenshot, video, confident explanation, one successful run, stale evidence, or hidden skipped test is not completion.

## Scope changes

- **Clarification:** refine wording without changing outcome, dependency, paths, proof, or architecture. Update spec/work log first.
- **Minor adjustment:** implementation detail inside the same accepted outcome/boundary. Update spec/tests/review and obtain readiness acknowledgement.
- **Material change:** behavior, dependency, phase, protected architecture, path boundary, proof burden, non-goal, license, platform, or content scope. Stop and obtain owner-accepted ADR.

Never rewrite scope after implementation to excuse drift.

## Protected changes

After P0-F01 PASS, a protected change requires an owner-accepted ADR already present in the base commit of the push. An ADR added in the same push cannot authorize that push. Accepted ADRs are immutable and are superseded by new ADRs.

## Delivery

The owner permits direct pushes to `main`.

- Work locally; amend/squash noisy commits.
- Do not push state-only or per-file commits.
- Normally push once per completed feature/docs package.
- Prefer one atomic commit; candidate plus evidence/status commits may be pushed together when exact SHA evidence requires it.
- Run all available checks before push.
- Commit format: `type(Px-Fyy): imperative summary`.
- Before integration, failed required CI blocks release and returns the unmerged candidate to its legal fixing/retest loop. After integration, follow ADR-0015 section 6: quarantine the exact integrated SHA, block ordinary starts/releases and dependents, preserve historical status/evidence, and require independently verified recovery plus recorded owner clearance. Only proven infrastructure-only recovery on the unchanged SHA may use an identical-SHA rerun without a follow-up push; code/evidence repair requires a fresh prior-base owner decision and reviewed delivery. Unknown or unavailable evidence is not PASS.

## Architecture and third-party boundaries

- P1 spike code stays under `spikes/`; production cannot depend on it.
- P2 grows as an end-to-end playable thread, not a framework-first rewrite.
- Separate input, motor, actions, targeting, animation, hit detection, enemy coordination, and presentation.
- Use simulation time, attack-instance IDs, and per-instance hit registries.
- Animation is presentation, not authoritative combat state.
- No global-time-scale final hitstop.
- This is not a GDQuest fork; excluded GDQuest art is prohibited.
- Axis is black-box inspiration only.
- Unknown or ambiguous license means reject.

## Review and handoff

Review the full diff against scope and DoD. Classify findings as BLOCKER, MAJOR, MINOR, or NOTE. Prefer a separate clean-context reviewer; self-review must be labeled.

End every session with feature/state, readiness/DoD result, candidate SHA, changed-file scope audit, commands/results, findings/fixes, blockers, and exact next legal action. Never rely on chat history for handoff.

## Repository development Skills (ADR-0015)

Use [docs/skills/INDEX.md](docs/skills/INDEX.md) for task routing and explicit exact-ref fallback. The six procedures supplement, never replace, the canonical startup read sequence, authority order, readiness/DoD checks, and full-diff review. Start with `ash-governance`; use development, QA, independent review, release gate and handoff only for their respective authorized roles. Missing native selection is not a waiver: read the canonical Skill from the verified repository ref and execute the permitted steps. Check live CI and all quarantine issues before scheduling or releasing. No gameplay restart while the separate Skill delivery is incomplete.
