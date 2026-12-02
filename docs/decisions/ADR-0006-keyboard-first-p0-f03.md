# ADR-0006 — Keyboard-first P0-F03 input proof

- **Status:** ACCEPTED
- **Date:** 2026-12-02
- **Owner/authority:** repository owner
- **Feature/phase:** P0-F03 / P0
- **Authorized feature:** P0-F03
- **Authorized paths:** `docs/FEATURE_CATALOG.md`; `docs/ROADMAP.md`
- **Supersedes:** the P0-F03 requirement that physical gamepad smoke is mandatory before this feature can proceed
- **Superseded by:** none

## Context

P0-F03 was blocked because its catalog proof required a standard physical gamepad and reference Windows machine. The owner explicitly directed that, for now, the controller baseline is keyboard input.

The product charter still requires standard gamepad support from the first production-controller phase. This decision therefore changes only the P0 foundation proof burden and sequencing: P0-F03 locks stable device-neutral action semantics and validates keyboard bindings now; physical gamepad implementation/parity and hardware smoke are deferred to the later production input/controller feature where they can be tested honestly.

## Decision

For P0-F03:

- keyboard is the only required physical input device for readiness and PASS;
- action names remain device-neutral so later gamepad bindings do not require renaming gameplay actions;
- P0-F03 must validate keyboard bindings, deadzones/policy where applicable, collision layers, debug flags, resolution baseline, deterministic seed convention, and reference environment;
- no claim of gamepad parity or physical gamepad validation may be made in P0-F03;
- standard gamepad support remains required later by the charter and by the production input/controller feature before gameplay acceptance depends on it.

## Consequences

- The unavailable gamepad no longer blocks P0-F03 planning or implementation.
- P0 can proceed using keyboard-only operational proof.
- Later gamepad support must reuse the same stable action semantics and add its own parity/hardware evidence.
- This does not authorize a player motor, combat input buffer, camera, targeting, or any gameplay behavior.

## Validation

- P0-F03 catalog and roadmap are synchronized to keyboard-first proof.
- The active feature spec states keyboard-only validation and explicitly defers physical gamepad proof.
- Project status no longer lists missing gamepad hardware as a blocker.
- Governance validation remains green.

## Owner acceptance

- Decision: ACCEPTED
- Accepted by: repository owner
- Date: 2026-12-02
- Evidence: explicit instruction: “update status và controller thì trước mắt là bàn phím nhé”
- Notes: keyboard-first is temporary sequencing, not removal of the v1 standard-gamepad requirement.
