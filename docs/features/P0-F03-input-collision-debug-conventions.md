# P0-F03 — Input, collision, debug, and reference conventions

- **Phase:** P0
- **Status:** BLOCKED
- **Owner/builder:** unassigned
- **Reviewer:** pending clean-context readiness review
- **Dependencies:** `P0-F02` — PASS
- **Referenced ADRs:** ADR-0001, ADR-0002, ADR-0003, ADR-0004, ADR-0006
- **Created:** 2026-12-02
- **Last updated:** 2026-12-02

## Outcome

Define and verify the stable conventions that later camera, targeting, movement, combat, debug, and test features may reference without redefining input names, collision layers, display baseline, deterministic seed policy, or reference-environment records.

No gameplay behavior is implemented by this feature.

## Owner sequencing decision

ADR-0006 records the owner's keyboard-first direction for P0-F03.

For this feature:

- keyboard is the required physical input device;
- action names must remain device-neutral;
- no P0-F03 PASS claim may imply physical gamepad support or parity;
- standard gamepad bindings/parity/hardware smoke are deferred to the first production input/controller feature;
- the v1 standard-gamepad requirement remains intact.

The missing physical gamepad is therefore no longer a blocker.

## Planning state

The physical-gamepad blocker is removed by ADR-0006. P0-F03 remains `BLOCKED` only because the repository validator requires the selected active feature to be active/blocked rather than `PLANNED`, while its full readiness packet and clean-context readiness review are still incomplete.

Implementation must not begin until the packet resolves exact action names, keyboard bindings, analog deadzone policy for later gamepad support, collision-layer names/bits, debug flags, reference resolution/environment, seed convention, tests, rollback, evidence, and DoD; then the machine gate, spec, and project status must move together to `READY`.

## Catalog contract

- **Deliverables:** stable device-neutral action names with keyboard bindings for the P0 baseline; deadzone policy for later analog bindings; collision-layer table; debug-build flags; reference resolution; reference test-machine record; deterministic seed convention.
- **Mandatory proof:** automated keyboard input-map presence/binding test; collision-layer validation; keyboard operational smoke; documentation review.
- **Deferred proof:** standard gamepad parity and physical gamepad smoke move to the first production input/controller feature and may not be claimed here.
- **PASS when:** later features can refer to named actions and layers without redefining them, and later gamepad support can bind to those same actions without renaming gameplay intent.

## Preliminary scope boundary

### In scope when READY

- `project.godot` input-map and collision-layer names/bindings only.
- Keyboard bindings for the accepted P0 action set.
- Device-neutral action semantics that allow later gamepad parity.
- Documentation for input semantics, keyboard bindings, later analog deadzones, collision masks, debug settings, resolution baseline, deterministic seeds, and reference environment.
- Bounded validation scripts/tests required to prove these conventions without implementing the P0-F04 general test harness.
- P0-F03 evidence and status.

### Explicit non-goals

- No player motor.
- No combat action execution or input buffering.
- No camera/target-selection policy decision.
- No enemy, hitbox, hurtbox, animation, UI, audio, style, soul, or arena behavior.
- No rebinding UI.
- No final accessibility settings.
- No physical gamepad support claim in P0-F03.
- No synthetic/virtual gamepad result presented as hardware evidence.

## Remaining readiness work

- `P0-F03-R01`: complete the full Scope Contract with exact action names, keyboard bindings, collision-layer table, debug flags, reference resolution/environment, and seed policy.
- `P0-F03-R02`: define stable P0-F03 test IDs and keyboard operational-smoke procedure.
- `P0-F03-R03`: create the machine-readable gate/readiness evidence and complete independent clean-context readiness review with zero open BLOCKER/MAJOR.

These are the only remaining blockers. None requires gamepad hardware.

## Exact next action

Complete and review the P0-F03 readiness packet using keyboard as the P0 physical input baseline. Do not edit input or collision settings until spec, gate, readiness review, and `PROJECT_STATUS.json` all say `READY`.
