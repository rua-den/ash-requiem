# Plan Review — 2026-12-02

**Review scope:** product direction, phase order, technical risk, documentation readiness, scope control, Definition of Done, AI handoff, testability, and delivery workflow.

**Verdict:** keep the eight-phase roadmap and 55 stable feature IDs. The product direction is sound. Development remains documentation-first until the active feature packet is ready and reviewed.

## 1. Decisions retained

The following remain correct and binding:

- Build a narrow Combat Lab before story, progression, or content production.
- Use a clean Godot project, not a GDQuest fork.
- Treat GDQuest as an MIT code reference only; exclude its art.
- Treat Axis as black-box inspiration only.
- Prove camera, targeting, one-hit feel, hit queries, placeholder animation/motion ownership, and Issen input through disposable P1 spikes.
- Build ground combat before aerial combat.
- Add Issen, posture, and souls only after ordinary offense is reliable.
- Add style and presentation only after mechanics remain correct with effects disabled.
- Keep one playable character, one weapon, two normal enemy archetypes, one elite, one arena, and three waves for v1.

## 2. Documentation-first operating model

No feature implementation begins because its catalog entry exists. It begins only when its feature packet passes Definition of Ready.

Every feature now has three explicit contracts:

1. **Definition of Ready:** proves the feature is safe and clear enough to start.
2. **Scope Contract:** defines outcome, behavior, deliverables, allowed/conditional/forbidden paths, non-goals, architecture touch points, and change budget.
3. **Definition of Done:** defines all proof required for PASS.

The canonical rules live in `docs/FEATURE_WORKFLOW.md` and the expanded feature template.

The current task remains documentation/governance review. No Godot or gameplay code should start until P0-F01 is honestly closed and P0-F02 passes readiness review.

## 3. Delivery correction

The state machine is useful for truth, but states are not delivery units.

- no push for each file;
- no push merely to record `IN_PROGRESS`, `TESTING`, `REVIEW`, or `FIXING`;
- work locally and amend/squash;
- normally one push per completed feature or approved documentation package;
- one atomic commit is preferred;
- two local commits in one push are acceptable only when evidence must reference the exact tested candidate SHA;
- direct push to `main` is permitted by the owner after local checks and review;
- CI concurrency cancels an obsolete run when a later push supersedes it;
- remote CI failure invalidates the claimed PASS and returns the feature to FIXING.

This keeps evidence gates without using GitHub pushes as a progress logger.

## 4. Feature-count interpretation

The 55 feature IDs remain to preserve dependency clarity and stable acceptance units. They are not 55 mandatory branches, 55 push events, or hundreds of status commits.

Feature specs are completed just in time. A feature should remain small enough to test and review, but it may contain several tightly coupled implementation subtasks when splitting them would create fake boundaries.

## 5. Scope and DoD review findings

### 5.1 Existing strengths

The repository already contained:

- catalog deliverables, mandatory proof, and PASS conditions;
- per-feature in-scope and non-goal sections;
- allowed-path fields;
- automated test matrices;
- manual playtest plans;
- acceptance checklists;
- evidence and review templates;
- dependency/status validation.

### 5.2 Previous gap

These requirements were distributed across multiple files and did not clearly distinguish:

- readiness before code;
- scope contract during implementation;
- DoD audit before PASS.

The updated workflow makes those gates explicit and requires a readiness review plus full-diff scope audit.

### 5.3 Automation boundary

The current validator does not semantically understand every scope statement or DoD checkbox. Until code support is added, the following are mandatory manual review gates:

- full diff versus path contract;
- semantic detection of future-phase behavior inside allowed directories;
- evidence mapping for every DoD item;
- subjective feel/readability/fairness judgment.

Documentation must state this truthfully rather than claiming full automation.

## 6. Technical review findings

### 6.1 Animation is a first-class combat dependency

The one-hit and Issen spikes must use project-owned or clearly licensed placeholder motion. Combat feel cannot be judged from hitboxes alone.

P1 evidence must decide:

- placeholder rig/animation provenance;
- code-driven attack displacement versus root motion;
- animation-event timing versus authoritative action timing;
- how visual clips can be replaced without changing combat rules.

No unknown-license animation pack may enter the repository.

### 6.2 P2 must be vertical-thread development

P2 contains multiple architectural components, but must not become a framework-first build.

Every P2 step preserves one playable end-to-end thread:

> input → action → animation presentation → target → hit query → reaction → hitstop → debug evidence.

Do not build generic plugins, broad inheritance trees, or unused extension points.

### 6.3 Automation versus feel

Automated tests should cover deterministic invariants:

- state transitions;
- input timing boundaries;
- target scoring;
- duplicate-hit prevention;
- Issen eligibility;
- juggle limits;
- stale-state cleanup.

Automation cannot prove that a strike feels powerful, a camera is comfortable, or an Issen window feels fair. Those claims require repeatable human playtest scripts and recorded observations.

### 6.4 Full builds belong at gates

Fast governance/headless tests may run on delivered pushes. Windows export, soak, broad performance, and long repeated scenarios run only where feature/phase gates require them—not on every documentation edit.

### 6.5 Unresolved decisions remain intentionally unresolved

Do not pre-decide before evidence:

- orthographic versus low-FOV perspective;
- fixed versus limited camera yaw;
- manual direction, soft target, and hard-lock policy;
- final Issen timing windows;
- attack steering/displacement strength;
- local hitstop details;
- minimal gameplay use of absorbed souls;
- second enemy archetype.

These belong to assigned spikes/features.

## 7. Scope-pressure checks

Reject or backlog a proposal when it introduces:

- second production weapon;
- full RPG/stat/inventory layer;
- campaign or lore production;
- boss beyond the elite proof case;
- final art before combat gates;
- reusable combat framework;
- speculative non-Windows support;
- a feature not tied to active acceptance criteria;
- unrelated refactoring hidden in allowed files.

## 8. Current recommendation

Do not start gameplay code from this review task.

The next sequence is:

1. finish and review P0-F01 documentation/governance packet;
2. close P0-F01 only with complete DoD/evidence;
3. complete P0-F02 Definition of Ready and readiness review;
4. then create only a clean Godot bootstrap—no player controller and no combat.

## 9. Review conclusion

The eight-phase direction is approved with the readiness, scope, DoD, delivery, animation, and vertical-thread clarifications above. The project remains combat-first, spike-first, evidence-gated, narrow, and honest about which checks are manual versus automated.
