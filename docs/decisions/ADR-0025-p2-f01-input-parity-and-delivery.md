# ADR-0025 — P2-F01 input proof and delivery authority

- **Status:** ACCEPTED
- **Date:** 2026-12-06
- **Owner/authority:** Repository owner
- **Feature/phase:** P2-F01 / P2
- **Authorization kind:** feature
- **Authorized feature:** P2-F01
- **Authorized paths:** `docs/PROJECT_STATUS.json`; `docs/asset_manifest.csv`
- **Planning base:** `af25cb29b7155331c8c601a990d3492a9332e373`

## Context

P1 and P1-F05 passed on the verified main base. The P2-F01 catalog requires bounded timestamped intent and keyboard/gamepad parity. ADR-0006 deferred physical gamepad proof from P0-F03 to the first production input/controller feature, and the P0 statement in the roadmap and catalog records that sequencing. Godot 4.7.2 running natively with the D3D12 renderer on the current Windows QA machine reported an empty connected joypad list. P2-F02 already owns the gamepad deadzone playtest with the production motor.

## Proposed proof sequence

Require functional keyboard and standard-gamepad parity at P2-F01. Both devices use the real project InputMap and the collector's ordinary Godot input callback. Use deterministic injected events for the full mapping, held/edge, direction, ordering, expiry and pause cases. Require a separate native Windows replay of both input routes and the normal Windows development export/launch proof. Preserve the distinction between injected events and physical hardware.

Assign the physical standard-gamepad smoke deferred by ADR-0006 to P2-F02, alongside its existing deadzone playtest. That feature must exercise a physical Windows controller through the P2-F01 collector and P2-F02 motor before P2-F02 can PASS. Verify connection, movement/deadzone, the mapped button press/release with observed collector intent, and disconnect cleanup. A failed or unavailable hardware proof blocks P2-F02 PASS. This supersedes only the earlier placement of the physical smoke described by ADR-0006 and the corresponding historical P0 roadmap/catalog wording. Action parity, standard-gamepad support, its physical validation, production scope and phase prerequisites remain required.

## Scoped authority and delivery

Authorize P2-F01-only readiness and completion metadata, the P2 phase transition from BLOCKED to IN_PROGRESS, and the matching P2-F02 BLOCKED planning stub and state at P2-F01 completion. Authorize only the project-owned manifest rows for newly tracked P2-F01 source and test files that require registration. The accompanying scope contract enumerates the ordinary paths, which include purely additive standard-gamepad InputMap bindings and the minimal change to the P0-F03 keyboard probe assertion to retain all keyboard, deadzone and collision checks with added bindings. Existing keyboard bindings and action names are preserved. The collector owns input state and fixed-tick intent; motor, action legality, camera, hitstop, Issen and production combat behavior remain in their owning features.

Publish the accepted ADR alone on main. Verify required CI and rerun independent readiness against that authority before implementation. Deliver the exact tested and independently reviewed feature range with required PR CI, then verify integrated-main CI. This proposal excludes other protected docs, CI changes, third-party material, later-feature implementation, and rollback authority. Retain original evidence and follow ordinary governance for any later correction.

## Owner decision

- Decision: ACCEPTED
- Accepted by: Repository owner, `rua-den`
- Date: 2026-12-06 ICT
- Commit/reference: The repository owner expressly approved ADR-0025 at proposal `d407554961ff02ad8fef4bee66f333517b74972b`, blob `b69fa125748cdd73ff66997cecd6cbe7e391c514`, in the P2-F01 Codex session. The owner authorized standalone publication, a fresh readiness review and scoped implementation after green publication CI, and merge after review and required CI.
