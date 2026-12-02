# P1-F01 Review Report

- **Feature:** P1-F01 — Camera projection and framing spike
- **Review stage:** IMPLEMENTATION / CANDIDATE
- **Review type:** SELF-REVIEW / cold review
- **Reviewed candidate:** `092f5001ca6fb1ff2df953fece6672663b54e423`
- **Base:** `68f5cc082e180a8c1c6f2c5fe3b9cb57a682d196`
- **Date:** 2026-12-02
- **Reviewer:** OpenAI GPT-5.6 Sol

## Full-diff scope audit

Candidate changes only the feature-local spike, P1-F01 status/spec metadata and the three reserved project-owned provenance rows.

No changed production file can import the spike because no production file changed. No workflow, project setting, export preset, InputMap, player motor, targeting, combat, camera production code, plugin or external asset is present in the candidate diff.

**Scope-audit verdict: PASS**

## Cold-review findings

### R01 — unreadable scene

- Severity: MAJOR for manual evidence quality.
- Finding: debug geometry was nearly black without lighting.
- Resolution: unshaded project-owned debug materials.
- Status: FIXED; owner screenshot confirmed geometry/colors became visible on the subsequent head.

### R02 — insufficient live observability

- Severity: MAJOR against the locked HUD contract.
- Finding: HUD omitted required projection/FOV-or-size, pitch/base yaw, focus, on-screen/safe flags and occlusion hit distance; scenario purpose was cryptic.
- Resolution: complete observability fields, PLAYER/SUBJECT labels, scenario explanation and WHAT TO WATCH guidance.
- Status: FIXED in candidate; candidate-specific manual retest remains part of T09.

### R03 — yaw-extreme probe gap

- Severity: MAJOR against P1-F01-T04.
- Finding: the 56-case matrix validated natural limited-yaw values but never explicitly drove override requests beyond both clamp extremes.
- Resolution: dedicated two-direction `+12° → -12° → +12°` rate/clamp validation with stable marker.
- Status: FIXED in candidate; runtime proof remains pending exact probe execution.

## Candidate code review

- Scenario world state is supplied explicitly; no target discovery/scoring/lock state exists.
- Camera math is local to `spikes/camera`.
- Scenario switch resets transient state.
- Motion scenario uses deterministic four-second mirrored paths.
- Probe records deterministic world/camera metrics and repeats each matrix case.
- Occlusion boom-shortening remains a disposable comparison, not production architecture.
- No per-frame scene-node/resource creation was introduced.
- Project-owned manifest rows match all three persistent spike source/scene files.

## Remaining acceptance blockers

- Exact 56-case probe has not run on the frozen candidate.
- Full two-order manual A/B rubric and S06 performance capture have not run on the frozen candidate.
- A camera decision brief cannot honestly choose a production direction until those data exist.

## Counts

- Open BLOCKER: 0
- Open MAJOR: 2 acceptance-evidence gaps (automated probe; manual A/B)
- Open MINOR: 0

## Overall verdict

**CHANGES_REQUIRED / EVIDENCE_PENDING**

Implementation scope is clean and the code findings above are fixed. P1-F01 must remain TESTING until the mandatory automated and manual evidence is complete.


## R04 — evidence execution environment

- Severity: MAJOR acceptance-evidence gap, not a product-code defect.
- Finding: the frozen candidate's feature-specific probe is not part of permanent CI, and the current model compute cannot obtain the pinned Godot binary directly.
- Resolution: owner-accepted ADR-0011 authorizes one QA-only workflow on `qa/p1-f01-camera`, pinned to the frozen candidate. Product/permanent workflow history remains unchanged.
- Status: IN VERIFICATION until the hosted probe/capture evidence is recorded.
