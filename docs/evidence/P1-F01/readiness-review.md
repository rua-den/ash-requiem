# P1-F01 Readiness Review

- **Feature:** P1-F01 — Camera projection and framing spike
- **Stage:** READINESS
- **Review type:** SELF-REVIEW / cold review
- **Baseline:** `c7d916015f9b01658ddf45c89482fb541f5c5c31`
- **Date:** 2026-12-02 ICT
- **Dependencies:** P0-F06 PASS; P0 phase PASS
- **Spec:** `docs/features/P1-F01-camera-projection-framing-spike.md`

## Readiness question

Can the next implementation produce decision-quality camera evidence without accidentally building production camera/targeting/motor code or choosing the answer before the comparison exists?

## Contract reconciliation

Catalog requirements are fully represented:

- orthographic vs low-FOV perspective: eight locked base variants;
- fixed/limited yaw: explicit modes, clamp and rate;
- static/dynamic framing: explicit modes and camera-step guardrail;
- launcher-height placeholder: CAM-S04 at 3.5 m;
- occlusion cases: CAM-S05 with OFF/BOOM_SHORTEN comparison;
- identical scenarios: scenario world state is independent of camera variant and hash-checked;
- readability rubric: two-order manual A/B pass with six dimensions;
- jitter test: settle/rest thresholds plus deterministic repeat;
- frame bounds: normalized player/subject screen metrics and safe-margin ratios.

## Scope audit

Allowed implementation is only disposable `spikes/camera/**`, three project-owned manifest rows and feature-local docs/evidence/status.

No protected file, production path, project setting, InputMap, workflow, targeting, motor, combat, plugin or external asset is required.

Architecture remains correct:

- scenario supplies explicit subject marker;
- camera spike does not select combat targets;
- production camera has no dependency on spike;
- spike can be deleted after P1 synthesis.

## Evidence quality review

The packet avoids winner-by-screenshot:

- world-state identity is machine checked;
- metrics are recorded for every variant/scenario;
- bad variants may produce bad frame-bound ratios without invalidating the measurement;
- deterministic/jitter guardrails distinguish measurement failure from design weakness;
- manual order is reversed on the second pass;
- decision brief must state rejected alternative/tradeoffs.

## Risks challenged

### Scope leakage into targeting

Resolved by explicit scenario marker; no candidate discovery/scoring/lock state exists.

### Production-camera leakage

Resolved by `spikes/camera/**` only and production-to-spike dependency governance rule.

### Parameter bias

The ortho size and perspective distance/FOV are experimental matched-coverage inputs, not accepted tuning. Both projections use the same pitch/yaw baseline and exact world states.

### Manual subjectivity

Manual rubric is required but paired with deterministic screen/jitter metrics and order reversal.

### Occlusion overreach

Only one disposable boom-shortening candidate is compared against OFF. No production collision architecture is claimed.

### Provenance drift

Only built-in primitives/project-owned scripts/scene; reserved manifest IDs are explicit.

## Findings

No open BLOCKER or MAJOR.

### P1-F01-R01 — physical gamepad proof

- **Severity:** NOTE
- **Status:** NOT APPLICABLE TO THIS FEATURE
- Camera spike local controls are tooling-only raw keys and do not define production input. ADR-0006 gamepad parity remains assigned to production input/controller work.

### P1-F01-R02 — final camera ADR

- **Severity:** NOTE
- **Status:** DEFERRED TO P1-F05 SYNTHESIS
- P1-F01 must produce decision-quality evidence/brief; accepted ADR set belongs to P1-F05.

## Open counts

- BLOCKER: 0
- MAJOR: 0
- MINOR: 0
- NOTE: 2 (non-blocking, explicitly assigned)

## Readiness verdict

**READY**

Dependencies pass, the scope is disposable and isolated, scenarios/metrics/manual proof are concrete, provenance/rollback are safe, and no protected path change is needed to implement the planned spike.

## Exact next legal action

Land this docs-only READY packet and require Governance/P0-F06 permanent CI green. Then set P1 to IN_PROGRESS and implement only the listed spike + manifest files.


## Post-readiness evidence-transport review — ADR-0011

After candidate freeze, exact automated evidence could not be executed in the current model compute because the pinned Godot runtime was unavailable there. The alternative of modifying product code or permanent CI only to run the spike would violate the frozen scope.

Owner accepted ADR-0011 to authorize one branch-only QA workflow. Cold review confirms:

- product candidate `092f5001ca6fb1ff2df953fece6672663b54e423` remains unchanged;
- only `.github/workflows/p1-f01-camera-qa.yml` is conditionally authorized;
- the workflow exists only on `qa/p1-f01-camera`;
- permanent Governance/P0-F06 CI remain unchanged;
- QA pins the exact candidate and exact Godot version;
- QA evidence does not replace human camera readability/comfort judgment.

This clarification leaves the original readiness outcome **READY** with zero open BLOCKER/MAJOR and supplies a legal path to complete T02-T09 evidence.
