# P1-F01 Test Report

- **Feature:** P1-F01 — Camera projection and framing spike
- **Candidate:** `092f5001ca6fb1ff2df953fece6672663b54e423`
- **READY base:** `68f5cc082e180a8c1c6f2c5fe3b9cb57a682d196`
- **Report status:** TESTING
- **Date:** 2026-12-02
- **Builder:** OpenAI GPT-5.6 Sol

## Candidate freeze

The implementation candidate is one squashed product commit from the accepted READY base. Its product diff is limited to:

- `spikes/camera/**`;
- three `PROJECT_OWNED` rows in `docs/asset_manifest.csv`;
- P1-F01 feature/status metadata.

No production camera, targeting, motor, combat, project setting, workflow, plugin, external asset or P0 harness file changed.

## Product Governance and P0 regression

Exact candidate `092f5001ca6fb1ff2df953fece6672663b54e423`:

- Governance run `46919915989`: **PASS**.
- P0-F06 runtime/build run `46919916159`: **PASS**.
  - Linux exact-head checkout PASS.
  - Official Godot `4.7.2.stable.official.ed1daf0bf` verified.
  - Governance validation PASS.
  - 35 Python governance/provenance tests PASS.
  - P0-F04 default harness: `AR_TEST_SUMMARY` PASS, zero failures.
  - P0-F02 bounded bootstrap: both READY markers PASS.
  - P0-F03 convention validator: `AR_P0_F03_AUTOMATED_SUMMARY PASS cases=7`.
  - Windows editor/templates checksum/version, import, development export and external launch PASS.
  - No required P0 regression failed.

## Cold-review fixes before freeze

Three material implementation findings were fixed before candidate freeze:

1. **Spike visibility:** lit materials without a light/environment made the arena and markers nearly black. Debug materials are now unshaded so the experiment is readable independently of production lighting.
2. **Observability contract:** HUD originally omitted required projection parameters, pitch/base yaw, focus position, on-screen/safe-margin flags and occlusion hit distance. Candidate HUD now exposes all required fields and labels PLAYER/SUBJECT plus scenario purpose.
3. **Yaw test coverage:** initial probe relied only on scenario-derived yaw and did not explicitly drive clamp extremes. Candidate probe now forces the limited-yaw request across `+12° → -12° → +12°` and verifies the per-step `≤0.51°` guardrail in both directions.

## Required test matrix

| Case | Result | Current evidence |
| --- | --- | --- |
| P1-F01-T01 | PASS | Full diff is inside allowed spike/manifest/docs scope; Governance/provenance pass on exact candidate. |
| P1-F01-T02 | PENDING | Exact 56-case headless probe has not yet been executed on the frozen candidate. |
| P1-F01-T03 | PENDING | Projection metric records require exact probe execution. |
| P1-F01-T04 | PENDING | Probe code now contains explicit two-direction clamp/rate test; runtime proof pending. |
| P1-F01-T05 | PENDING | Dynamic framing metrics/runtime guardrail proof pending probe. |
| P1-F01-T06 | PENDING | Automated airborne metrics + matched manual capture pending. |
| P1-F01-T07 | PENDING | Automated occlusion metrics + matched manual capture pending. |
| P1-F01-T08 | PENDING | Repeat hashes/rest jitter proof pending exact probe. |
| P1-F01-T09 | IN_PROGRESS | Owner manually exposed visibility and comprehension findings on earlier candidate heads; both were fixed. Full two-order A/B rubric on frozen candidate remains pending. |
| P1-F01-T10 | PASS | Exact candidate P0 Governance/Linux/Windows regression run is green; no production dependency added. |

**Passed case IDs so far:** P1-F01-T01, P1-F01-T10.

## Exact remaining automated command

On Godot `4.7.2.stable.official.ed1daf0bf`:

```text
GODOT_BIN --headless --path . --script res://spikes/camera/camera_probe.gd
```

Required final markers include:

- 56 `AR_P1_F01_CAMERA_METRIC` records;
- `AR_P1_F01_YAW_EXTREMES PASS negative=-12.00 positive=12.00`;
- `AR_P1_F01_AUTOMATED_SUMMARY PASS cases=56`.

The run must be repeated and metric/state hashes must match.

## Verdict

**TESTING.** Candidate scope and P0 regressions are clean. Automated camera evidence and full manual A/B evidence are still mandatory; P1-F01 is not PASS.
