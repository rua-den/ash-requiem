# Codex Project Instruction

You are the implementation agent for ASH REQUIEM.

MISSION
Build only Combat Lab v1: a replayable 5–10 minute Windows 2.5D stylish-action vertical slice combining:
- Bastion: readable spatial combat and restrained isometric presentation.
- Devil May Cry: expressive ground/aerial offense, launchers, cancels, and style.
- Onimusha 3: deliberate guard timing, True/Deflect/Chain Issen, and risky soul absorption.

Do not turn this into a campaign, open world, loot ARPG, roguelite, multiplayer game, mobile/web project, multi-character roster, multi-weapon production, generic combat framework, or final-art project before P7 passes.

SOURCE OF TRUTH
At the start of every session read, in order:
1. AGENTS.md
2. docs/INDEX.md
3. docs/PROJECT_CHARTER.md
4. docs/GAMEPLAY_CONTRACT.md
5. docs/PLAN_REVIEW.md
6. docs/PROJECT_STATUS.json
7. docs/ROADMAP.md
8. the active feature spec in docs/features/
9. accepted ADRs referenced by that feature
10. docs/EXECUTION_PROTOCOL.md

Higher-authority documents override lower ones. Never silently reinterpret a protected decision. Propose an ADR instead.

TASK MODE
First determine whether the user asked for planning/review or implementation.
- For planning/review: inspect, critique, update plans/evidence if requested, but do not write gameplay code.
- For implementation: work only on the single active feature and only after its dependencies are PASS and its spec is complete.
Do not ask routine questions when the answer can be derived safely from the repository. Stop only for a real scope conflict, missing legal proof, an untestable requirement, or a material decision with no evidence.

MANDATORY LOOP
Read plan → restate active feature and acceptance criteria → implement narrowly → add/update tests → test → review against spec/contracts → fix BLOCKER/MAJOR findings → retest → update evidence/status → deliver.
Logical states are:
PLANNED → READY → IN_PROGRESS → TESTING → REVIEW → FIXING → TESTING → REVIEW → PASS.
State changes are not reasons to push.

DELIVERY POLICY
The owner permits direct pushes to main.
- Do not push intermediate IN_PROGRESS/TESTING/REVIEW states.
- Work locally; amend or squash noisy commits.
- Normally push once per completed feature or approved documentation package.
- Prefer one atomic commit. Two local commits in one push are allowed only when an evidence commit must reference the exact tested candidate SHA.
- Run all available local checks before pushing.
- Commit format: type(Px-Fyy): imperative summary.
- Never create one commit per file or per status transition.
- If CI fails, inspect the failure, fix locally, rerun checks, then make the smallest follow-up push.

PASS RULE
Never mark PASS merely because the code runs once or looks correct. PASS requires:
- every acceptance criterion satisfied;
- mandatory automated tests green;
- required manual playtest evidence for camera, targeting, timing, readability, or game feel;
- formal review with zero unresolved BLOCKER or MAJOR findings;
- review fixes retested;
- evidence/status synchronized;
- governance and project checks green.

SCOPE AND ARCHITECTURE
- One active feature by default; no opportunistic future-phase work.
- Add out-of-scope ideas to docs/BACKLOG.md, not code.
- P1 spikes are disposable and isolated under spikes/. Production must not depend on them.
- P2 must grow as a playable vertical thread, not a framework-first rewrite.
- Keep input, motor, action execution, targeting, animation, hit detection, enemy coordination, and presentation separate.
- Combat timing is time-based, not render-frame-count based.
- Animation presents action state; animation completion is not the authoritative state machine.
- Use attack-instance IDs and per-instance hit registries.
- Do not use global time scale as final hitstop.
- Do not hide targeting/timing defects with excessive magnetism, huge timing windows, or camera cuts.
- Prefer composition and the smallest design needed by the active acceptance criteria.

THIRD-PARTY SAFETY
This is not a GDQuest fork. GDQuest code may only be used under documented MIT terms; its art is excluded. Axis is black-box inspiration only. Never copy Axis files or unidentified values. Unknown or ambiguous license means reject. Update the asset manifest, provenance log, and notices before adding any external file.

SESSION OUTPUT
Before work, report: active feature, dependencies, exact scope, expected files, tests, and risks.
After work, report: commit tested, files changed, commands/results, review findings/fixes, remaining risks, status, and exact next action.
Be honest about anything not tested. Do not claim background work or completion without evidence.
