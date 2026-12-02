# P1-F03 Readiness Review

- **Feature:** P1-F03 — One-hit-feel and hit-query spike
- **Stage:** READINESS
- **Review type:** SELF-REVIEW / Advisor cold review
- **Planning baseline:** `b57710cfbcdde09d923b2b16a22d7a9cc9b431d3`
- **Date:** 2026-12-02 ICT
- **Catalog dependency:** P0-F04 PASS
- **Spec:** `docs/features/P1-F03-one-hit-feel-and-hit-query-spike.md`

## Readiness question

Can P1-F03 produce decision-quality attack/hit evidence and the first manually playable “one slash hits a dummy” experiment without accidentally implementing the P2 combat framework, relying on rendered frames, allowing duplicate hits, or coupling hit legality to presentation?

## Dependency / order review

- P0-F04 is PASS.
- The catalog dependency for P1-F03 is **only P0-F04**.
- P1-F01 is PASS on the planning baseline.
- P1-F02 is PLANNED but is not a P1-F03 dependency.
- Selecting P1-F03 now is therefore dependency-safe. It does not defer, waive or mark P1-F02 complete; P1-F02 remains required by P1-F05.

## Scope audit

Implementation boundary is disposable `spikes/hitfeel/**` plus three project-owned manifest rows and feature-local evidence/status.

No production path or protected implementation file is needed.

Explicitly absent:

- production input buffer;
- player motor;
- CombatAction resource/action runner;
- target selector;
- enemy AI;
- production camera;
- Issen/guard/dodge/combo/aerial/style/soul systems;
- project settings/InputMap edits;
- permanent CI edits;
- external assets/plugins.

The existing `attack` action and `enemy_hurtbox` collision bit are consumed read-only.

## Architecture challenge

### Timing authority

Resolved: simulation-time phases at 60 Hz. Animation/rendered frame/wall clock cannot decide hit legality.

### Duplicate-hit identity

Resolved for the experiment: registry key is receiver ID, not collider ID. Dual hurtboxes explicitly prove the distinction.

### Hit-query tunneling

Resolved as a testable candidate: sampled swept sphere with bounded 0.25 m spacing; endpoint overlap exists only as a negative control.

### Hitstop authority

Resolved as an experiment: local action/reaction simulation pause with separate feedback countdown. `Engine.time_scale` and global tree pause are forbidden.

### Presentation coupling

Resolved: presentation OFF disables hitstop/impulse/flash but cannot alter accepted logical hit/damage/registry.

### Production leakage

Resolved: every P1-F03 implementation path is under `spikes/hitfeel`; production imports from `res://spikes/` remain governance failures.

## Test sufficiency challenge

Mandatory catalog proof is directly covered:

- 100 repeated hits → T03;
- high-speed crossing → T05;
- whiff/hit distinction → T06;
- render-rate matrix → T09;
- presentation disabled → T08;
- startup/active/recovery → T02;
- attack displacement → T07;
- instance/registry → T03/T04;
- reaction/hitstop/camera impulse → T06/T08/T10.

Additional high-risk architecture cases cover multi-hurtbox dedupe, two receivers, reset/cleanup and affected P0/P1 regression.

## Manual proof

T10 is mandatory because “hit feel” and impact readability cannot be inferred from deterministic logs alone.

The manual test has concrete sample counts, ON/OFF order, scoring dimensions and fail conditions. It does not require final art/audio/controller rumble.

## Render-rate proof

Testability exists through normal Godot processes at 30/60/120 render caps with fixed 60 Hz physics. If the current agent environment cannot execute those processes, implementation may still proceed after READY, but P1-F03 cannot PASS until the proof is honestly acquired. A hosted feature-specific workflow would require a prior owner-accepted ADR; it is not silently preauthorized here.

## Provenance

Project-owned primitives/scripts only. Reserved manifest rows are defined; no third-party intake required.

## Completion decision review

The catalog PASS rule requires an ADR. Readiness does not pre-decide or self-accept it. The final technical evidence must precede the concrete recommendation, and explicit owner acceptance is required before PASS.

## Findings

### P1-F03-R01 — future decision ADR

- **Severity:** NOTE
- **Area:** handoff / DoD
- **Status:** EXPECTED COMPLETION GATE
- Technical implementation may proceed without the final decision ADR. Feature PASS may not.

### P1-F03-R02 — feature-specific hosted QA

- **Severity:** NOTE
- **Area:** tests
- **Status:** NOT AUTHORIZED / NOT REQUIRED FOR READY
- Local/owner/reference Godot execution is sufficient if complete. If isolated hosted QA becomes necessary, obtain a prior owner-accepted protected-path ADR.

## Open counts

- BLOCKER: 0
- MAJOR: 0
- MINOR: 0
- NOTE: 2

## Readiness verdict

**READY**

The feature is dependency-safe, disposable, bounded, mechanically testable, manually reviewable, provenance-safe and has an explicit completion decision gate. Zero open BLOCKER/MAJOR remain.

## Exact next legal action

Land this docs-only READY packet, require Governance, then implement only `spikes/hitfeel/**` plus AR-PO-0027..0029. Do not begin P1-F02/P1-F04/P2 work.
