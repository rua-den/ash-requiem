# P0-F03 — Input, collision, debug, and reference conventions

- **Phase:** P0
- **Status:** BLOCKED
- **Owner/builder:** unassigned
- **Reviewer:** pending clean-context readiness review
- **Dependencies:** `P0-F02` — PASS
- **Referenced ADRs:** ADR-0001, ADR-0002, ADR-0003, ADR-0004
- **Created:** 2026-12-02
- **Last updated:** 2026-12-02

## Outcome

Define and verify the stable conventions that later camera, targeting, movement, combat, debug, and test features may reference without redefining input names, collision layers, display baseline, deterministic seed policy, or reference hardware records.

No gameplay behavior is implemented by this feature.

## Current blocker

The catalog requires controller smoke on at least one standard physical gamepad mapping and a reference test-machine record. No specific physical gamepad/reference Windows machine has yet been identified as available evidence for this feature.

Implementation must not begin until:

1. the reference Windows machine and controller are identified;
2. the manual controller-smoke procedure is executable;
3. the complete feature packet resolves exact action names, bindings, deadzones, collision-layer names/bits, debug flags, reference resolution, seed convention, tests, and DoD;
4. an independent readiness review reports zero open BLOCKER/MAJOR;
5. the machine gate and project status move together to `READY`.

## Catalog contract

- **Deliverables:** stable keyboard/gamepad action names; deadzone policy; collision-layer table; debug-build flags; reference resolution; reference test-machine record; deterministic seed convention.
- **Mandatory proof:** automated input-map presence test; collision-layer validation; controller smoke on at least one standard gamepad mapping; documentation review.
- **PASS when:** later features can refer to named actions and layers without redefining them.

## Preliminary scope boundary

### In scope when READY

- `project.godot` input-map and collision-layer names only.
- Documentation for input semantics, bindings, deadzones, collision masks, debug settings, resolution baseline, deterministic seeds, and reference environment.
- Bounded validation scripts/tests required to prove these conventions without implementing the P0-F04 general test harness.
- P0-F03 evidence and status.

### Explicit non-goals

- No player motor.
- No combat action execution.
- No camera/target-selection policy decision.
- No enemy, hitbox, hurtbox, animation, UI, audio, style, soul, or arena behavior.
- No rebinding UI.
- No final accessibility settings.
- No synthetic claim that a virtual mapping equals a physical controller smoke.

## Blockers

- `P0-F03-B01`: standard physical gamepad model and accessible Windows reference machine are not yet recorded.
- `P0-F03-B02`: full readiness packet and independent readiness review have not yet been completed.

## Exact next action

Record the available Windows test machine and standard controller, then complete and review the full P0-F03 Scope Contract, test matrix, operational controller-smoke script, and machine gate. Do not edit input or collision settings while this feature is BLOCKED.
