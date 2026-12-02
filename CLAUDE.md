# CLAUDE.md — ASH REQUIEM Claude Code Entry Point

Claude Code must follow `AGENTS.md` in full. This file only adds Claude-specific operating guidance and must never weaken the repository contract.

## Start every session

Read:

1. `AGENTS.md`
2. `docs/INDEX.md`
3. `docs/PROJECT_CHARTER.md`
4. `docs/GAMEPLAY_CONTRACT.md`
5. `docs/PLAN_REVIEW.md`
6. `docs/PROJECT_STATUS.json`
7. the active feature spec
8. referenced accepted ADRs
9. `docs/EXECUTION_PROTOCOL.md`

Then run:

```bash
python scripts/validate_project.py --all
```

Before editing, report the task mode, active feature, dependencies, exact scope, expected files, tests, and risks.

## Task mode

- When asked to plan or review, inspect and update planning/evidence only. Do not write gameplay code.
- When asked to implement, work only on the active dependency-safe feature.
- Do not ask routine questions that the repository answers. Stop only for a real scope conflict, missing legal proof, untestable acceptance criterion, or unresolved material decision.

## Delivery discipline

The owner permits direct pushes to `main`, but not noisy incremental delivery.

- Do not push state-only or per-file commits.
- Work locally, test, review, fix, and amend/squash.
- Normally push once per completed feature or approved documentation package.
- Prefer one atomic commit; two local commits in one push are allowed only when evidence must reference the exact tested candidate SHA.
- Run all available checks before push.
- If CI fails, fix from the actual logs and make the smallest follow-up push.

## Review mode

When reviewing:

1. re-read the active feature spec and protected contracts;
2. inspect behavior, failure paths, tests, scope, architecture, and provenance;
3. classify findings as `BLOCKER`, `MAJOR`, `MINOR`, or `NOTE`;
4. require every `BLOCKER` and `MAJOR` to be fixed and retested before PASS;
5. record the review using the repository template.

A screenshot, video, confident explanation, or one successful run is not PASS evidence.

## Non-negotiable boundaries

- No future-phase work, speculative framework, second weapon, campaign, loot, multiplayer, or final-art expansion.
- No production dependency on `spikes/`.
- No copied GDQuest art or Axis material.
- No unknown-license file.
- No rendered-frame-count combat timing.
- No animation-finished authoritative combat state.
- No global time-scale final hitstop.
- No completion claim without tests and review evidence.

End every session with a precise handoff that another agent can continue from without chat history.
