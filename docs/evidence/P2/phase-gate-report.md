# P2 Gate Report — Production combat core

- **Phase:** P2
- **Gate status:** PASS
- **Verified commit/build:** `a976df7fd12e882ff8761e085bcb96f2b58563ad`
- **Verified tree:** `62dca8c3eb9bae33099c0c32d708d1b1325eb180`
- **Reviewer(s):** Independent phase auditor `/root/f05_stage_b` and integration verification by the coordinator
- **Engine/platform:** Godot 4.7.2 native Windows, D3D12 Forward+, 1280×720, 60 Hz physics

## Feature status

| Feature | Status | Test evidence | Review evidence | Verified commit |
| --- | --- | --- | --- | --- |
| P2-F01 | PASS | `docs/evidence/P2-F01/test-report.md` | `docs/evidence/P2-F01/review-report.md` | `21738502229feb1611081b32de75217f8cc0deb5` |
| P2-F02 | PASS | `docs/evidence/P2-F02/test-report.md` | `docs/evidence/P2-F02/review-report.md` | `52679df774b0b7d7ea2950d70df30d6a7833a464` |
| P2-F03 | PASS | `docs/evidence/P2-F03/test-report.md` | `docs/evidence/P2-F03/review-report.md` | `63d3c60741526df5d3658731d27ef926ff1d99fb` |
| P2-F04 | PASS | `docs/evidence/P2-F04/test-report.md` | `docs/evidence/P2-F04/review-report.md` | `82892a0dd69711dbd73deb8a0df00cb14a259602` |
| P2-F05 | PASS | `docs/evidence/P2-F05/test-report.md` | `docs/evidence/P2-F05/review-report.md` | `688d8255abfc0af9d18d5081d2b0c516c269fae2` |
| P2-F06 | PASS | `docs/evidence/P2-F06/test-report.md` | `docs/evidence/P2-F06/review-report.md` | `989b387c3240d15cf5c59d129f723b0169758ca6` |
| P2-F07 | PASS | `docs/evidence/P2-F07/test-report.md` | `docs/evidence/P2-F07/review-report.md` | `2f56b5631de6b2106c04bdd63e770928c3abbccb` |
| P2-F08 | PASS | `docs/evidence/P2-F08/test-report.md` | `docs/evidence/P2-F08/review-report.md` | `d8e2bf319a0c61edf1cc2f28d73a3c64bd87c274` |
| P2-F09 | PASS | `docs/evidence/P2-F09/test-report.md` | `docs/evidence/P2-F09/review-report.md` | `7a0b7a0f209814b70a972b78f1fc57cda0d1c3d0` |
| P2-F10 | PASS | `docs/evidence/P2-F10/test-report.md` | `docs/evidence/P2-F10/review-report.md` | `77de5b88791a7e44eac49981d6d5e9801c68adc6` |
| P2-F11 | PASS | `docs/evidence/P2-F11/test-report.md` | `docs/evidence/P2-F11/review-report.md` | `74c5273fd20b619a23b80e9af218cff06b93eb99` |

## Roadmap gate criteria

| Criterion | Evidence/scenario | Result |
| --- | --- | --- |
| Repeat a production attack without duplicate hits, stuck state or unstable target | Real headless cases link W/J movement, selector score and target 101, repeated distinct instances, reset, exact held-edge handling and natural completion | PASS |
| Keep production independent of spikes | Governance validation and scope review verified production paths, resource references and provenance | PASS |
| Preserve timing across render rates | Fresh integrated Windows archive measured 30.006 / 60.007 / 120.033 FPS, with six steady seconds per cap and matching 480-tick gameplay and overlay hashes | PASS |
| Expose required combat state | F10 and F11 native evidence shows the actual input, action/phase/windows, selected target, instance, hit registry and hold | PASS |
| Pass headless combat core tests | 12 groups pass on the integrated base, with three matching exact F11 runs and a controlled damage mutation yielding named failure and exit 1 | PASS |

## Integration scenarios

| Scenario | Setup/repetitions | Expected | Observed | Result |
| --- | --- | --- | --- | --- |
| Headless combat thread | Three fresh scenes per run and three independent F11 canonical runs | Select and hit one target, retain the held edge through resume, reset and end cleanly | Target 101 stable, 10 damage per successful instance, unique instances, exact buffer decision and fresh post-reset hit | PASS |
| Exact integrated Windows build | Inject W/J/F1 through the native Godot callback at measured 30/60/120 caps | Same damage, hold, hit count, state and visibility | One hit at tick 36, health 100 to 90, local hold 37–39. All cap hashes also match F10 | PASS |
| Negative control | Exact F11 archive with one disposable authored-damage mutation | Named oracle fails with exit 1 | P2-F11-T02 reports damage failure; pristine exact archive passes | PASS |

## Earlier-phase regression

| Earlier invariant/suite | Result | Artifact |
| --- | --- | --- |
| Canonical governance, provenance and 114 Python tests | PASS | [F11 exact report](../P2-F11/test-report.md) |
| Seven conventions, native export and bootstrap | PASS | [Integrated native archive](verified-artifacts.json) |
| Independent F11 visual evidence and prior binding decisions | PASS | [F11 video](../P2-F11/playtest-report.md), [P1 gate](../P1/phase-gate-report.md) |

## Scope and architecture review

The full member audit found zero open blocker or major. The P2 gameplay slice covers one attack against a dummy and preserves the approved player, selector, action runner, hitbox, local-clock and presentation owners. No P3 chain or later enemy systems enter this package. The current delivery changes only phase status and evidence. P3-F01 remains blocked for its own independent readiness after the phase integration checks.

## Provenance review

The exact integrated `validate_project.py --all` passed. The member reports and manifest account for project-owned test, gameplay and lab source. The independent phase review confirmed no open provenance or spike isolation issues.

## Performance/stability

The native Windows archive is `D:/stu/repo/ash/ash-requiem-artifacts/P2/a976df7fd12e882ff8761e085bcb96f2b58563ad`. Development executable SHA-256 is `4a27d23a7b9088033df9e7b4e6d97616b85ba25df21bc34e142c05648e2c313e`. Native input was software-injected. The fixed video uses a separate run from true cadence. Earlier F10 rejected cadence attempts remain archived and the transient cause was undetermined. [Artifact manifest](verified-artifacts.json)

## Open findings and known issues

| ID | Severity | Status | Impact | Tracking/reference |
| --- | --- | --- | --- | --- |
| P2-F07-M01 | MINOR | ACCEPTED_KNOWN_ISSUE | Extra blank line at end of animation driver. Exact bytes are retained as tested and the reviewer found no runtime impact. | [F07 independent review](../P2-F07/review-report.md#p2-f07-m01--extra-blank-line-at-eof) |

## Risks carried forward

Reference hardware soak remains owned by P6-F05. Physical standard-gamepad proof remains assigned to P7-F04. The new ground chain will need its own responsiveness evidence. The owner authorized phase closure in this chat, and the independent phase reviewer accepted tracking the formatting-only minor at closure.

## Verdict

- **Open BLOCKER count:** 0
- **Open MAJOR count:** 0
- **Verdict:** PASS
- **Next phase/feature if PASS:** P3-F01 readiness after exact phase delivery CI
- **Owner/reviewer sign-off:** Owner-authorized coordination and independent phase review on `a976df7fd12e882ff8761e085bcb96f2b58563ad`.

Both required workflows passed on the exact phase product SHA. Phase delivery itself requires exact PR and resulting main CI. [Product Governance](https://github.com/rua-den/ash-requiem/actions/runs/47760294032) · [Product Runtime and Windows](https://github.com/rua-den/ash-requiem/actions/runs/47760293995)
