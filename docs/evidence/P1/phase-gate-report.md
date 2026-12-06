# P1 Gate Report — Risk spikes and binding decisions

- **Phase:** P1
- **Gate status:** PASS
- **Verified commit/build:** `e02fb59815809d27b564b4d87e2ed824094d48e8`
- **Date/time:** 2026-12-06 ICT
- **Reviewer(s):** Codex with independent P1-F05 product and phase review
- **Engine/platform:** Godot 4.7.2 stable native Windows, WSL governance

## Feature status

| Feature | Status | Test evidence | Review evidence | Verified commit |
| --- | --- | --- | --- | --- |
| P1-F01 | PASS | `docs/evidence/P1-F01/test-report.md` | `docs/evidence/P1-F01/review-report.md` | `896079c5469d38f2c6a54fb0c984a401324de1ab` |
| P1-F02 | PASS | `docs/evidence/P1-F02/test-report.md` | `docs/evidence/P1-F02/review-report.md` | `51c0b85661a9bcf432f22a3870e23d17520f5593` |
| P1-F03 | PASS | `docs/evidence/P1-F03/test-report.md` | `docs/evidence/P1-F03/review-report.md` | `18656758b7d3a2d4cfc03cb2a9986dc033b58373` |
| P1-F04 | PASS | `docs/evidence/P1-F04/test-report.md` | `docs/evidence/P1-F04/review-report.md` | `3b14a2e3216113d0081f9f4efa5b4949a867902f` |
| P1-F05 | PASS | `docs/evidence/P1-F05/test-report.md` | `docs/evidence/P1-F05/review-report.md` | `e02fb59815809d27b564b4d87e2ed824094d48e8` |

## Roadmap gate criteria

| Criterion | Evidence/scenario | Result |
| --- | --- | --- |
| Camera projection, pitch, rotation and baseline framing | P1-F01 56-case probe and native A/B captures. [ADR-0024](../../decisions/ADR-0024-p1-f05-camera-and-synthesis.md) accepts the starting policy and assigns nearer obstruction handling | PASS |
| Manual/Soft/Hard intent | P1-F02 exact native keyboard/joypad evidence and persistence, invalidation and cadence checks. [ADR-0023](../../decisions/ADR-0023-p1-f02-targeting-policy.md) | PASS |
| Action authority and swept hit | P1-F03 crossing, stable receiver deduplication and local pause. 100 attacks produced 100 unique IDs and 100 single hits. [ADR-0018](../../decisions/ADR-0018-p1-f03-hit-and-feedback.md) | PASS |
| Precision activation and anti-mash | P1-F04 activation/timing and quiet recovery, 36 steady 5 Hz trials with zero unintended True. [ADR-0021](../../decisions/ADR-0021-p1-f04-issen-activation-and-timing.md) | PASS |
| Disposable versus production boundary | All 18 spike paths documented and isolated. Eleven P2 owners and later proof obligations traced in the [synthesis](../P1-F05/production-boundary.md) | PASS |

## Integration scenarios

The exact synthesis witness ties all four earlier witnesses into one history. Independent cross-review verified shared input, camera/selector eligibility, action/hit authority, local clock and precision token responsibilities. The four spikes are retained as separate evidence fixtures. Their production integration is owned by P2-F11 within the one-attack/dummy thread.

## Earlier-phase regression

| Earlier invariant/suite | Result | Artifact |
| --- | --- | --- |
| Locked import, bootstrap and deterministic runner | PASS | [T04](../P1-F05/test-report.md#5-mandatory-case-results) |
| P0-F03 conventions, seven cases | PASS | [T04](../P1-F05/test-report.md#5-mandatory-case-results) |
| Governance, provenance and 114 governance regressions | PASS | [T06](../P1-F05/test-report.md#5-mandatory-case-results) |

## Scope and architecture review

The final feature adds one docs synthesis and synchronized test, review, phase and status evidence. Production/bootstrap paths, source, CI, engine config, assets, notices, manifest and spike contents do not change. No P2 implementation begins. See the [independent scope audit](../P1-F05/review-report.md).

## Performance/stability

The spike timing, coverage and soak evidence remains attached to its original witness. The synthesis keeps the 100-attack and steady-cadence anti-mash proof within their tested envelopes. P2-F08 owns supported geometry and query budgets. P6-F05 owns production reference hardware budgets.

## Open findings and known issues

| ID | Severity | Status | Impact | Tracking/reference |
| --- | --- | --- | --- | --- |
| P1-N01 | NOTE | ACCEPTED_KNOWN_ISSUE | The 0.35 m buffer and 5 m minimum on the boom ray conflict for a first hit closer than 5.35 m | ADR-0024 and P2-F03 |

## Risks carried forward

Owners, acceptance tests and failure consequences are recorded in the [P2 production boundary](../P1-F05/production-boundary.md#4-production-ownership-and-proof). Packaging exclusion is verified under P7-F04.

## Verdict

- **Open BLOCKER count:** 0
- **Open MAJOR count:** 0
- **Verdict:** PASS
- **Next phase/feature if PASS:** P2 / P2-F01 BLOCKED for its own readiness
- **Owner/reviewer sign-off:** Owner accepted ADR-0024. See the independent [P1-F05 review](../P1-F05/review-report.md) for candidate and closure audit.

Required exact PR and integrated main workflows are delivery gates. The GitHub integration receipt records their run identities after execution.
