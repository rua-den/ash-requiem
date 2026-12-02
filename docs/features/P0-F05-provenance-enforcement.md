# P0-F05 — Provenance enforcement hardening

- **Phase:** P0
- **Status:** BLOCKED
- **Dependencies:** P0-F01
- **Referenced ADRs:** ADR-0001, ADR-0004
- **Gate evidence:** `docs/evidence/P0-F05/gate.json`

## Outcome

Prove that the conservative third-party policy created in P0-F01 actually blocks unsafe material in the real Godot repository and correctly accepts documented project-owned or commercially compatible material.

## Scope Contract

### In scope

- Scan the real tracked Godot/source tree for asset-like and imported-source files.
- Positive fixture for project-owned bootstrap material.
- Negative fixtures for unknown license, missing proof, non-commercial restriction, missing notice, and unregistered imported source.
- Consistency checks across `asset_manifest.csv`, `provenance.md`, source headers, and `THIRD_PARTY_NOTICES.md`.
- Local and CI proof that unsafe material blocks checks.
- Removal/contamination response smoke.

### Existing foundation, not completion evidence

P0-F01 already provides policy text, empty ledgers, research-only GDQuest/Axis records, and baseline manifest validation. P0-F05 must test/harden them against actual files; it may not mark PASS merely because those documents exist.

### Non-goals

No asset sourcing, art pipeline, marketplace integration, license exception, or gameplay asset pack. No GDQuest art or Axis material.

## Definition of Ready

Requires P0-F01 PASS, P0-F02 project tree, finalized fixture paths, stable local/CI test wrapper, and readiness review.

## Definition of Done

- Real project-owned bootstrap files pass manifest/provenance checks.
- Unknown/unregistered/restricted fixtures fail locally and in CI.
- Direct imported source requires origin/version/license/header/notice records.
- Notice/manifest/provenance inconsistencies fail.
- Removal flow is documented and tested.
- Full scope/DoD review has zero open BLOCKER/MAJOR.

No implementation is authorized while status is PLANNED.
