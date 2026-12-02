# Plan Review — 2026-12-02

**Review scope:** project direction, phase order, technical risk, AI handoff, testability, and delivery workflow.

**Verdict:** keep the eight-phase roadmap. The product direction is sound. The main correction is operational: the previous process encouraged too many status commits and pushes, causing unnecessary CI runs. The review therefore keeps all stable phase/feature IDs but changes how work is delivered.

## 1. Decisions retained

The following remain correct and binding:

- Build a narrow Combat Lab before story, progression, or content production.
- Use a clean Godot project, not a GDQuest fork.
- Treat GDQuest as an MIT code reference only; exclude its art.
- Treat Axis as black-box inspiration only.
- Prove camera, targeting, one-hit feel, hit queries, and Issen input through disposable P1 spikes.
- Build ground combat before aerial combat.
- Add Issen, posture, and souls only after ordinary offense is reliable.
- Add style and presentation only after mechanics remain correct with effects disabled.
- Keep one playable character, one weapon, two normal enemy archetypes, one elite, one arena, and three waves for v1.

## 2. Delivery correction

The state machine is useful for truth, but states are not delivery units.

From now on:

- no push for each file;
- no push merely to record `IN_PROGRESS`, `TESTING`, `REVIEW`, or `FIXING`;
- work locally and amend/squash;
- normally one push per completed feature or approved documentation package;
- one atomic commit is preferred;
- two local commits in one push are acceptable only when evidence must reference the exact tested candidate SHA;
- direct push to `main` is permitted by the owner after local checks and review;
- CI concurrency cancels an obsolete run when another push supersedes it.

This keeps evidence gates without using CI as a live progress logger.

## 3. Feature-count interpretation

The 55 feature IDs are retained to avoid plan churn and preserve clear dependencies. They are acceptance units, not 55 mandatory branches, 55 design meetings, or hundreds of status commits.

Feature specs are written just in time. A feature should remain small enough to test and review, but it may contain several tightly coupled implementation subtasks when splitting them would create fake boundaries.

## 4. Technical review findings

### 4.1 Animation is a first-class combat dependency

The one-hit and Issen spikes must use a project-owned or clearly licensed placeholder motion source. Combat feel cannot be judged from hitboxes alone.

P1 evidence must explicitly decide:

- placeholder rig/animation provenance;
- code-driven attack displacement versus root motion;
- animation-event timing versus authoritative action timing;
- how visual clips may be replaced without changing combat rules.

No unknown-license animation pack may enter the repository.

### 4.2 P2 must be vertical-thread development

P2 has many architectural components. The risk is building a framework before a game.

Every P2 feature must preserve one playable end-to-end thread:

> input → action → animation presentation → target → hit query → reaction → hitstop → debug evidence.

Do not build generic plugins, broad inheritance trees, or unused extension points. The architecture exists to support the current one-weapon vertical slice only.

### 4.3 Automation versus feel

Automated tests should cover deterministic invariants:

- state transitions;
- input timing boundaries;
- target scoring;
- duplicate-hit prevention;
- Issen eligibility;
- juggle limits;
- stale-state cleanup.

Automation cannot prove that a strike feels powerful, a camera is comfortable, or an Issen window feels fair. Those claims require repeatable human playtest scripts and recorded observations.

### 4.4 Full builds belong at gates

Fast governance and headless tests may run on every delivered push. Windows export, soak, broad performance, and long repeated scenarios should run when their feature or phase gate requires them, not on every documentation edit.

### 4.5 Unresolved decisions remain intentionally unresolved

The plan must not pre-decide these before evidence:

- orthographic versus low-FOV perspective;
- fixed versus limited camera yaw;
- manual direction, soft target, and hard-lock policy;
- final Issen timing windows;
- attack steering and displacement strength;
- local hitstop details;
- the minimal gameplay use of absorbed souls;
- the second enemy archetype.

These belong to their assigned spike or production features.

## 5. Scope-pressure checks

Reject or backlog a proposal when it introduces:

- a second production weapon;
- a full RPG/stat/inventory layer;
- campaign or lore production;
- a boss beyond the elite proof case;
- final art before combat gates;
- a reusable combat framework;
- speculative support for platforms other than Windows;
- features that cannot be tied to an active acceptance criterion.

## 6. Current recommendation

No gameplay code should start from this review task.

After the reviewed documentation package is accepted and governance is green, the next legal implementation feature is `P0-F02 — Clean Godot bootstrap`. It should create only a clean Godot project, primitive scene, locked engine settings, and export bootstrap—no player controller and no combat.

## 7. Review conclusion

The eight-phase direction is approved with the delivery and technical clarifications above. The project remains combat-first, spike-first, evidence-gated, and narrow. The process is now intended to prevent drift without turning every state transition into a commit or CI run.
