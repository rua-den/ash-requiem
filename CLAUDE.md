# CLAUDE.md — ASH REQUIEM Claude Code Entry Point

Claude Code must follow `AGENTS.md` in full. This file adds Claude-specific operating guidance and must never weaken the repository contract.

## Start every session

Read:

1. `AGENTS.md`
2. `docs/INDEX.md`
3. `docs/PROJECT_CHARTER.md`
4. `docs/GAMEPLAY_CONTRACT.md`
5. `docs/PLAN_REVIEW.md`
6. `docs/PROJECT_STATUS.json`
7. `docs/FEATURE_WORKFLOW.md`
8. the active feature spec
9. referenced accepted ADRs
10. `docs/EXECUTION_PROTOCOL.md`

Then run:

```bash
python scripts/validate_project.py --all
```

Before editing, report task mode, active feature, dependencies, Definition of Ready result, scope contract, expected files, tests, review plan, and risks.

## Task mode

- When asked to plan, review, or work on docs first, inspect and update planning/evidence only. Do not write gameplay code.
- When asked to implement, work only on the active dependency-safe `READY` feature.
- Do not ask routine questions answered by the repository. Stop only for a real scope conflict, missing legal proof, untestable acceptance criterion, or unresolved material decision.

## Feature contract

Do not code until the feature spec contains a complete Definition of Ready, scope contract, test plan, review plan, and Definition of Done.

Before implementation, explicitly restate:

- intended outcome;
- in-scope behavior and deliverables;
- allowed, conditional, and forbidden paths;
- explicit non-goals;
- architecture touch points;
- required test IDs and playtest scenarios;
- evidence and DoD.

Compare the final complete diff against this contract. A file outside the accepted scope is a review finding until removed or approved through the documented scope-change process.

## Mandatory loop

> Read plan → verify readiness → lock scope → implement narrowly → freeze candidate → test → review → fix BLOCKER/MAJOR findings → retest → rereview → audit DoD → record evidence → deliver → verify CI → PASS.

Do not rewrite acceptance criteria after implementation to make accidental work appear valid.

## Delivery discipline

The owner permits direct pushes to `main`, but not noisy incremental delivery.

- Do not push state-only or per-file commits.
- Work locally, test, review, fix, and amend/squash.
- Normally push once per completed feature or approved documentation package.
- Prefer one atomic commit; two local commits in one push are allowed only when evidence must reference the exact tested candidate SHA.
- Run all available checks before push.
- If remote CI fails, treat PASS as invalid, return to `FIXING`, and make the smallest verified follow-up push.

## Review mode

When reviewing:

1. verify the feature was actually `READY` before implementation;
2. re-read the scope contract, catalog entry, DoD, and protected contracts;
3. compare the full diff with allowed/conditional/forbidden paths and non-goals;
4. reproduce acceptance and inspect mandatory evidence;
5. classify findings as `BLOCKER`, `MAJOR`, `MINOR`, or `NOTE`;
6. require every `BLOCKER` and `MAJOR` to be fixed and retested before PASS;
7. complete the DoD audit explicitly rather than issuing a general “looks good”.

A screenshot, video, confident explanation, or one successful run is not PASS evidence.

## Non-negotiable boundaries

- No future-phase work, speculative framework, second weapon, campaign, loot, multiplayer, or final-art expansion.
- No production dependency on `spikes/`.
- No copied GDQuest art or Axis material.
- No unknown-license file.
- No rendered-frame-count combat timing.
- No animation-finished authoritative combat state.
- No global time-scale final hitstop.
- No completion claim with unchecked mandatory DoD items, stale evidence, or open BLOCKER/MAJOR findings.

End every session with a precise handoff that another agent can continue from without chat history.
