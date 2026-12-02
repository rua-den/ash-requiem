# P1-F01 Review Report

- **Feature:** P1-F01 — Camera projection and framing spike
- **Review stage:** IMPLEMENTATION / FIX_VERIFICATION / DoD
- **Review type:** SELF-REVIEW / cold review
- **Reviewed candidate:** `896079c5469d38f2c6a54fb0c984a401324de1ab`
- **READY base:** `68f5cc082e180a8c1c6f2c5fe3b9cb57a682d196`
- **Date:** 2026-12-02
- **Reviewer:** OpenAI GPT-5.6 Sol
- **Final QA:** https://github.com/rua-den/ash-requiem/actions/runs/46925922079

## Full-diff audit

Candidate product changes are limited to:

- `spikes/camera/README.md`;
- `spikes/camera/camera_spike.tscn`;
- `spikes/camera/camera_spike.gd`;
- `spikes/camera/camera_probe.gd`;
- three project-owned rows in `docs/asset_manifest.csv`;
- feature/status work-log metadata.

Evidence/authorization commits after the candidate add only P1-F01 docs/ADRs.

The final QA workflow exists only on `qa/p1-f01-camera-final` and is absent from product history.

No `game/**`, `project.godot`, export preset, permanent workflow, governance script, InputMap, targeting, motor, combat, plugin or external asset changed.

**Scope-audit verdict: PASS**

## Findings and fixes

### R01 — dark debug scene

- Severity: MAJOR evidence usability.
- Fix: project-owned unshaded debug materials.
- Verification: owner and final captures show readable gray arena, blue player and orange subject.

### R02 — cryptic/incomplete HUD

- Severity: MAJOR against observability contract.
- Fix: labels, scenario explanation, WHAT TO WATCH, projection/FOV-or-size, pitch/yaw, focus, on-screen/safe flags and occlusion distance.
- Verification: final capture matrix contains all required overlay information.

### R03 — yaw extremes not explicitly driven

- Severity: MAJOR against T04.
- Fix: explicit -999/+999 override drive across both clamps with per-step rate check.
- Verification: final marker `AR_P1_F01_YAW_EXTREMES PASS negative=-12.00 positive=12.00`.

### R04 — Variant inference parse errors

- Severity: BLOCKER to automated evidence.
- Fix: explicitly type three yaw-delta locals as `float`.
- Verification: final probe parses and executes twice with 56 PASS cases.

### R05 — impossible occlusion fixture

- Severity: BLOCKER to T07.
- Finding: the original blocker face lay inside the locked 5 m minimum boom; camera could not also remain 0.35 m before the hit.
- Fix: keep the same fixed baseline-ray world scenario but use a smaller blocker farther along the ray; do not weaken minimum boom or hit buffer.
- Verification: final boom distances 6.800873–8.934004 m; minimum margin 0.349999 m; all eight boom cases PASS.

### R06 — stale QA authorization candidate pin

- Severity: MAJOR governance/evidence provenance.
- Finding: ADR-0011 named the original candidate; repair candidates made later repins unsuitable as final acceptance proof.
- Fix: ADR-0012 authorizes fresh `qa/p1-f01-camera-final` from a prior docs-only base and exact repaired candidate.
- Verification: final QA commit `2f210d1495d71352094e86d362b26e66aca12db9` is a one-workflow-path descendant of ADR-0012 base; canonical governance, probe and captures all PASS.

All blocking findings were fixed and retested before PASS.

## Architecture review

- spike receives explicit player/subject scenario anchors; no target selection exists;
- camera experiment remains disposable and has no production importer;
- no input/gamepad production behavior is claimed;
- scenario world-state key remains independent of camera variant;
- camera comparison logic is isolated under `spikes/camera`;
- final direction is evidence for P1-F05, not hidden production architecture;
- rollback remains deletion of spike/evidence/manifest rows with no production breakage.

## Test / manual / provenance review

- T01–T10 PASS;
- exact candidate product Governance PASS;
- exact candidate permanent Linux/Windows regression PASS;
- final authorized probe runs twice and matches across processes;
- final 1280×720 A/B capture matrix includes >2 S06 loops;
- project-owned manifest rows AR-PO-0024..0026 match the persistent spike files;
- no external asset/code/plugin/license entry was added.

## Definition of Done

| DoD area | Result |
| --- | --- |
| Dependencies P0/P0-F06 remain PASS | PASS |
| Disposable outcome complete | PASS |
| Full diff within scope | PASS |
| Mandatory automated proof T01–T08 | PASS |
| Manual A/B T09 | PASS |
| P0 regression/handoff T10 | PASS |
| Provenance | PASS |
| Decision brief sufficient for P1-F05 | PASS |
| Rollback | PASS |
| Zero open BLOCKER/MAJOR | PASS |
| Required remote candidate CI | PASS |
| QA evidence authorization/history | PASS |
| Final product delivery CI | required on completion head/main, not a candidate blocker |

**DoD verdict: COMPLETE**

## Residual notes

- Physiological nausea is not claimed from image review. The owner's live manual session did not report a stop condition; fixed-yaw visual stability is the evidence used here. Integrated human comfort remains a later camera tuning concern.
- Exact camera tuning values remain provisional until P1-F05 accepts the binding ADR set.
- Manual frame-time average/p95 was not available; it is explicitly diagnostic in the feature spec and no performance claim is invented.

## Verdict

- Open BLOCKER: 0
- Open MAJOR: 0
- Open MINOR: 0
- **Overall verdict: PASS**
- **Scope-audit verdict: PASS**
- **DoD verdict: COMPLETE**


## Delivery-head verification

The completion head is documentation-only after the reviewed candidate. Required PR Governance and permanent Linux/Windows CI must pass on this head before merge; after merge, the same required workflows must pass on main. This note does not change the reviewed candidate or any acceptance verdict.


Delivery PR #14 exists only to obtain fresh pull-request checks on the completed evidence package after GitHub did not emit a synchronize run for the previous delivery ref update. It does not change the reviewed candidate, scope, or verdict.
