# ADR-0042 — Continuous Playable Experience

- **Status:** PROPOSED
- **Date:** 2026-12-09
- **Owner/authority:** Repository owner (rua-den); exact proposal acceptance pending
- **Feature/phase:** P3 development experience; future P4–P7 incremental integration
- **Planning baseline:** `c5ec0e20908efb1fa71c75dd23f3841d8c496dd2`
- **Supersedes:** none; proposes a narrow early development-shell scope, not a general phase-order exception
- **Superseded by:** none

## Context and problem

The owner wants a usable menu and cumulative gameplay experience in parallel with combat development, so they can play and provide game-feel feedback rather than only review isolated test scenes. The owner endorsed this direction in the 2026-12-09 conversation; this is not an acceptance of the exact ADR text or a lane start record.

On the planning baseline, P0–P2 are PASS, P3-F01 is PASS, P3-F02 is the sole active feature, and P3-F03/F04 are planned. PR #57 already proposes one cumulative Combat Lab, including explicitly labelled Heavy preview and sequential ownership transfer for Dash/Dodge. The project default startup remains the diagnostic bootstrap scene. The roadmap places the formal encounter director, results/restart, settings and packaging in P7. ADR-0032 and ADR-0041 retain a maximum of three same-phase lanes and disjoint path/hub ownership.

## Constraints and decision drivers

1. Preserve AR-CLV1, gameplay contracts, phase order, deterministic fixed-step behavior, simulation authority, action timing, hitboxes, targeting and replay evidence.
2. Reuse the real production player, combat resources, camera and approved cumulative Lab composition; no parallel combat engine, fake combat mechanics, or imports from tests/spikes in production.
3. Make frequent owner playtests easy with a single Windows development build and repeatable session.
4. Do not displace committed Heavy/Dash/Dodge work or increase the lane cap. No speculative framework, campaign, progression, loot, second weapon, final art, or third-party assets without proof.
5. Preserve existing required CI, evidence, protected-path rules, review routes and owner acceptance. No release or feature PASS based on preview playability.

## Evidence

- Baseline: the planning SHA above; docs/PROJECT_STATUS.json, docs/ROADMAP.md, docs/FEATURE_CATALOG.md, project.godot.
- [PR #57](https://github.com/rua-den/ash-requiem/pull/57): cumulative Lab Stage A proposal; not READY or merged at the observed snapshot.
- ADR-0032, ADR-0041: path ownership, three-lane cap, same-phase work, review and gate rules.
- No new code, build, replay, test execution or native playtest evidence exists for this proposal.

## Options considered

### A — Wait until P7
Preserves original sequence but delays coherent owner playtesting.

### B — Isolated development shell around the cumulative Lab (selected proposal)
Early menu/navigation and development settings compose existing approved gameplay. Later feature owners add their real capabilities to the same Lab. Small scope, but requires explicit early-phase authorization and careful scene/ownership boundaries.

### C — Separate gameplay prototype or fourth implementation lane
Rejected: duplicates combat behavior, risks drift and exceeds the existing lane cap.

## Proposed decision

Authorize planning of one bounded P3 development-experience feature (tentative ID P3-F09, subject to catalog/validator and dependency review). This is a narrow scope change to permit early *development* navigation and playtesting, not early completion of P7. Formal P7 wave director, results, settings/packaging gates, full QA, controller proof and owner acceptance stay in P7. The implementation feature must not be activated until the exact ADR is accepted, required prior-base authorization is published, a valid readiness packet exists, dependencies are PASS, and the owner records the start and path allocation.

### First playable delivery

- Optional development entry scene: Main Menu with Enter Lab, Training (same approved Lab composition or approved resettable training preset), Settings and Exit.
- Existing approved cumulative Lab: actual production movement, camera, targeting, hit detection and PASS light chain; training dummy and reset/retry. If a production Lab entry is not yet ready, stop at planning or menu-only smoke; do not create a competing Lab, import a test scene into production, or claim a playable build.
- In-session development HUD: controls, build/commit identifier, feature availability, and existing debug information via read-only presentation interfaces where available. Pause/resume/back/reset must preserve defined simulation/session behavior. No new authoritative combat state, enemy behavior or fabricated results.
- Minimal settings: frame-cap selection 30/60/120 through presentation configuration, and existing debug-overlay visibility if supported by a public interface. Volume only when an actual audio bus exists; otherwise omit or visibly disable. No input rebinding or gameplay tuning. Verify user-facing settings actually operate and restore defaults.
- Use keyboard-first navigation consistent with current accepted input contracts. No changes to shared input map, default main scene or project.godot in the first delivery; use an explicit alternate development scene launch and approved packaging path. Any change to export/CI/project configuration requires separate explicit path claim and applicable protected authorization.
- No claim of finished HUD, gamepad acceptance, wave director, formal victory/defeat, results scoring, audio production or shipping release.

### Cumulative gameplay policy

A single Lab composition owns the gameplay entry. PR #57 or its successor owns initial Lab implementation, not the menu lane. The shell consumes a documented scene/resource interface only after ownership and dependency review. It does not touch Lab internals. Feature integration proceeds sequentially with rebase, refreeze and affected tests. PASS features are the default playable baseline; unpassed features may only appear in an explicitly opted-in PREVIEW build if individually authorized, with exact SHA, status and known limitations. Never label preview as PASS or release-qualified; no unauthorized preview code on main.

Indicative owner playtest milestones (not new gates or promised dates):

| Milestone | Available experience after applicable gates |
| --- | --- |
| Dev v0.1 | Main menu, real movement/camera/light chain, dummy, reset and basic settings |
| Dev v0.2 | Heavy, Dash, Dodge as each integrates; preview only if explicitly approved |
| Dev v0.3 | Guard/Perfect Guard, normal enemy and ground-combat encounter |
| Dev v0.4 | Bounded aerial offense |
| Dev v0.5 | Issen/posture/souls per accepted feature contracts |
| Dev v0.6 | Style, feedback, second enemy and performance work |
| Dev v0.7 | P7 full Combat Lab, three waves, results and packaging after applicable gates |

### Scheduling and ownership

Keep at most three active implementation lanes and one active phase. Heavy P3-F02 and the PR #57 Dash/Dodge plan retain priority and existing claims; planning this ADR consumes no implementation slot. If Heavy, Dash and Dodge occupy all slots, the shell waits for a verified lane release; no fourth lane. The owner can reprioritize in a separate explicit record consistent with dependencies. Claim only disjoint shell paths, tentatively `game/ui/dev_menu/**`, `game/ui/dev_hud/**`, `game/flow/dev_session/**` and a dedicated shell smoke fixture/evidence. Final paths, feature ID, test entrypoint, budget and dependencies require Stage A review; no implied right to edit `game/lab/**`, combat, player, camera, targeting, shared test runner, project.godot, export presets or CI. Shared claims require verified prior-base release/acquisition.

Builder/integrator owns composition and integration; UI/experience agent owns shell only; tester verifies actual native builds and gameplay regressions; independent reviewer evaluates full scope as required by active policy; owner plays and provides game-feel feedback. Roles may be performed sequentially if actual independent-review requirements are satisfied; no fabricated separate review.

## Consequences

The owner can navigate and repeatedly test a progressively richer Lab without opening individual scenes. The tradeoff is a small development UI maintenance surface; keep it thin and replace or promote it only through later accepted scope. Packaging may lag gameplay integration if a real Windows artifact cannot be verified. A preview build is not a feature PASS or final release.

## Affected scope

- Proposed future canonical updates: roadmap, feature catalog, status and feature/evidence packets, only through applicable prior-base authorization and governance.
- Proposed future feature: P3 development shell (tentative P3-F09). P7 remains intact.
- No actual production paths authorized by this proposal alone.
- Original project-owned primitive art only; no asset import implied.

## Migration and implementation plan

1. Review exact proposal, owner accepts or revises it, publish through applicable STRICT route and required CI. Do not merge on conditional review.
2. Resolve PR #57 Stage A/owner decisions independently; confirm actual Lab entry, dependency PASS and path ownership. Draft shell spec and test contract; inventory all active lanes.
3. Obtain necessary protected-path authorization and publish READY packet and explicit owner start record before implementing; verify validator and lane limit.
4. Implement shell in dedicated branch, use approved Lab entry, freeze candidate and verify smoke/regressions, scope, native proof, required review and CI. Integrate one lane at a time.
5. Produce Windows development artifact only through existing approved export path or separately approved packaging change. Provide a launchable alternate entry, exact SHA, controls, PASS/PREVIEW list, checksum, known issues and download link; if export cannot be proven, report blocker instead of claiming a build.
6. Gather owner playtest feedback in a repo issue or PR thread. Route defects/tuning through relevant feature scope and accepted risk rules; no automatic redesign or progression expansion.

## Validation plan

Proposed test inventory, to become concrete acceptance cases at Stage A:
- DEV-01: menu loads without default bootstrap regressions, keyboard navigation and exit work.
- DEV-02: enter the real Lab; existing movement, camera, light chain, hit detection and dummy work through approved production composition; no test/spike production dependency.
- DEV-03: training/reset/retry/back cycles restore clean initial state without stale attack IDs, inputs, target references or duplicated nodes.
- DEV-04: pause/resume and menu input do not leak gameplay inputs, mutate authoritative combat state, or introduce catch-up ticks; compare equivalent active simulation steps against baseline.
- DEV-05: actual frame-cap settings 30/60/120 and supported debug toggle apply; native baseline replay/required cap evidence and physics invariants remain unchanged for equivalent scripted input. Do not weaken existing thresholds.
- DEV-06: unavailable or unapproved functionality is hidden/disabled; preview status and exact build provenance are visible.
- DEV-07: Windows launch/enter/reset/return/exit smoke using packaged exact candidate; manual owner experience explicitly reported as performed or pending, never synthesized.
- DEV-08: complete diff and ownership audit, existing regression suite, project validator, required CI and evidence linked to actual frozen SHA.

## Rollback or supersession

Keep the original startup/bootstrap and current gameplay entry intact. Remove or disable the optional shell/export entry via a scoped reviewed rollback if it breaks smoke, replay or ownership boundaries. Do not erase acceptance history or modify historical PASS evidence. Supersede by later accepted ADR if P7 promotes the shell.

## Owner acceptance

- Decision: PENDING (direction endorsed; exact text not yet accepted)
- Accepted/rejected by: pending
- Date: pending
- Commit/reference: pending exact proposal review
- Notes: This planning proposal does not start a lane, grant protected-path authorization, waive review/CI or authorize gameplay changes.
