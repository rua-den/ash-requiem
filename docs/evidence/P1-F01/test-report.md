# P1-F01 Test Report

- **Feature:** P1-F01 — Camera projection and framing spike
- **Candidate:** `896079c5469d38f2c6a54fb0c984a401324de1ab`
- **READY base:** `68f5cc082e180a8c1c6f2c5fe3b9cb57a682d196`
- **Report status:** PASS
- **Date:** 2026-12-02
- **Builder:** OpenAI GPT-5.6 Sol
- **Final authorized QA:** https://github.com/rua-den/ash-requiem/actions/runs/46925922079

## Candidate and product regressions

Final product candidate `896079c5469d38f2c6a54fb0c984a401324de1ab` is the repaired disposable spike candidate.

Exact candidate delivery checks:

- Governance run [46924999102](https://github.com/rua-den/ash-requiem/actions/runs/46924999102): **PASS**.
- Permanent Linux/Windows run [46924999217](https://github.com/rua-den/ash-requiem/actions/runs/46924999217): **PASS**.
  - exact candidate checkout;
  - official Godot `4.7.2.stable.official.ed1daf0bf`;
  - 35 governance/provenance Python regressions;
  - P0-F04 default harness PASS;
  - P0-F02 bounded bootstrap markers PASS;
  - P0-F03 seven-case convention summary PASS;
  - Windows import/export/external launch PASS.

## Final authorized feature proof

ADR-0012 authorization base: `16756823962edbfc0b3d5df04e48b642bdaa7c93`.

QA workflow commit: `2f210d1495d71352094e86d362b26e66aca12db9`.

Final QA run [46925922079](https://github.com/rua-den/ash-requiem/actions/runs/46925922079) is **SUCCESS** and proves:

- QA range contains only the authorized workflow path;
- canonical governance PASS before product proof;
- exact candidate `896079c5469d38f2c6a54fb0c984a401324de1ab` checked out;
- official Godot checksum/version verified;
- probe run A: 56 metric records + yaw-extreme PASS + summary PASS;
- probe run B: same;
- normalized run A/B metric JSON is equal;
- `AR_P1_F01_QA_VERIFIED PASS records=56 cross_process_equal=true`;
- no accepted probe `ERROR:` or `WARNING:`;
- 56 exact 1280×720 still captures;
- 144 S06 motion captures, 18 per base variant at 0.5 s spacing = 9 s per variant (>2 complete 4 s loops).

Final artifacts:

- probe artifact id `15631560295`;
- capture artifact id `15630978349`.

The 200 final authorized PNG files and final aggregate JSON were byte/hash compared against the locally reviewed evidence set: all image hashes and aggregate content match exactly.

## Automated metrics summary

Family aggregate:

| Family | Player on-screen | Subject on-screen | Player safe | Subject safe | Max camera step | Max yaw step |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| ORTHO/FIXED/DYNAMIC | 1.000 | 1.000 | 1.000 | 1.000 | 0.047865 m | 0° |
| ORTHO/FIXED/STATIC | 0.857143 | 1.000 | 0.857143 | 1.000 | 0 | 0° |
| ORTHO/LIMITED/DYNAMIC | 1.000 | 1.000 | 1.000 | 1.000 | 0.120581 m | 0.5° |
| ORTHO/LIMITED/STATIC | 0.857143 | 1.000 | 0.857143 | 1.000 | 0.140227 m | 0.5° |
| PERSPECTIVE/FIXED/DYNAMIC | 1.000 | 1.000 | 1.000 | 1.000 | 0.047865 m | 0° |
| PERSPECTIVE/FIXED/STATIC | 0.857143 | 1.000 | 0.857143 | 1.000 | 0 | 0° |
| PERSPECTIVE/LIMITED/DYNAMIC | 1.000 | 1.000 | 1.000 | 0.857143 | 0.120581 m | 0.5° |
| PERSPECTIVE/LIMITED/STATIC | 0.857143 | 1.000 | 0.857143 | 1.000 | 0.140227 m | 0.5° |

Key facts:

- S03 static framing puts the player outside the screen; dynamic framing keeps both actors safe for both projections.
- S04 airborne metrics remain valid/safe across the compared families.
- S06 dynamic fixed camera step is 0.047865 m; limited-yaw families remain under the 0.25 m guardrail but add up to 0.5° yaw per physics step.
- explicit yaw override proof reaches exactly -12° and +12° without exceeding 0.51°/step.
- all boom-shortening variants hit the blocker and remain within the locked distance/buffer policy.
- observed boom distance spans 6.800873–8.934004 m; minimum hit-plane margin is 0.349999 m (numeric tolerance around the 0.35 m target).
- non-motion rest jitter stays inside the locked position/angular thresholds.
- cross-process metric equality is exact after JSON parsing.

## Required test matrix

| Case | Result | Evidence |
| --- | --- | --- |
| P1-F01-T01 | PASS | Full product diff only uses allowed spike/manifest/docs paths; provenance and Governance pass. |
| P1-F01-T02 | PASS | Per-scenario world key is identical across camera variants; final two-process run is deterministic. |
| P1-F01-T03 | PASS | Complete 56-record projection/frame-bound metric set. |
| P1-F01-T04 | PASS | Fixed yaw remains fixed; explicit -12°/+12° clamp and ≤0.51°/step rate proof PASS. |
| P1-F01-T05 | PASS | Static/dynamic data complete; dynamic motion max step 0.120581 m < 0.25 m. |
| P1-F01-T06 | PASS | S04 airborne metrics valid plus matched 1280×720 captures. |
| P1-F01-T07 | PASS | S05 OFF/BOOM comparison valid; hit/distance/buffer guardrails pass plus matched captures. |
| P1-F01-T08 | PASS | Rest jitter thresholds and cross-process deterministic metrics PASS. |
| P1-F01-T09 | PASS | Two-order visual A/B rubric complete; rejected variants recorded; selected direction has no unresolved stop-condition. |
| P1-F01-T10 | PASS | Exact candidate Governance + Linux/Windows P0 regressions PASS; no production dependency on spike. |

**Passed case IDs:** P1-F01-T01 through P1-F01-T10.

## Fix/retest history

1. Manual owner review exposed nearly-black debug geometry; switched disposable debug materials to unshaded.
2. Manual comprehension finding exposed cryptic/incomplete HUD; added actor labels, scenario purpose and locked observability fields.
3. Cold review exposed missing explicit yaw-extreme exercise; added two-direction clamp/rate proof.
4. First isolated probe run `46923143016` exposed warning-as-error parse failures in three Variant-inferred yaw deltas.
5. Typed repair allowed all 56 cases to execute; run `46923546863` then exposed an impossible occlusion fixture: first hit was inside the 5 m minimum boom.
6. Blocker geometry was reduced/repositioned along the same fixed world ray without weakening the 5 m minimum or 0.35 m buffer.
7. Diagnostic QA runs then passed technically; ADR-0012 was issued because the original ADR candidate pin had become stale after repairs.
8. Final authorized run `46925922079` reran the entire proof from the correct authorization base and passed.

No failed/superseded run is used as final acceptance evidence.

## Verdict

**PASS.** All automated, manual-visual, scope, provenance and P0 regression requirements have valid evidence on the final candidate.
