# ADR-0005 — Authorize the P0-F02 Windows bootstrap workflow

- **Status:** ACCEPTED
- **Date:** 2026-12-02
- **Owner/authority:** repository owner
- **Feature/phase:** P0-F02 / P0
- **Authorized feature:** P0-F02
- **Authorized paths:** `.github/workflows/p0-f02-bootstrap.yml`
- **Supersedes:** none
- **Superseded by:** none

## Context

P0-F02 must prove that the clean Godot bootstrap builds and launches as a Windows development export. The current execution environment cannot natively launch a Windows executable, while the repository workflow contract requires an actual Windows export-launch smoke rather than an inferred result.

The P0-F02 Scope Contract already permits a narrowly bounded workflow change when Windows smoke cannot otherwise be recorded, provided the change does not implement the broader P0-F06 CI system.

## Decision

Authorize one feature-specific workflow at `.github/workflows/p0-f02-bootstrap.yml`.

The workflow may only:

- acquire and checksum-verify the official standard Godot 4.7.2 editor and matching export templates;
- validate the exact engine identity;
- run clean import, headless startup, cache-independence, path-with-spaces, Windows export, and exported-build launch smoke;
- retain bounded P0-F02 logs/build artifacts needed for evidence.

It must not:

- become the general project CI owned by P0-F06;
- add third-party actions beyond official GitHub checkout/artifact actions;
- introduce gameplay, content, plugins, or reusable test-framework behavior;
- weaken the existing Governance workflow.

## Consequences

- Windows operational proof can be produced on a genuine Windows runner.
- P0-F02 remains narrowly scoped to engine/toolchain/bootstrap validation.
- The workflow may be retired, narrowed, or absorbed by P0-F06 after this feature passes, through a later authorized change.
- Downloads occur only in the runner workspace and are never committed.

## Validation

- The authorization exists in the base commit before the protected workflow is added.
- Governance CI remains green.
- The P0-F02 workflow verifies official checksums before executing Godot.
- The workflow does not touch player, combat, input, enemy, animation, UI, audio, style, or soul systems.

## Owner acceptance

- Decision: ACCEPTED
- Accepted by: repository owner
- Date: 2026-12-02
- Evidence: the owner issued the explicit implementation signal “Start!” after the final documentation/readiness review.
- Notes: this authorizes only the protected workflow path above and does not authorize gameplay work.
