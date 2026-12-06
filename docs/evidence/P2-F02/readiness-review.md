# P2-F02 Readiness Review

- **Feature:** P2-F02
- **Review stage:** READINESS
- **Report status:** Independent Stage A and fix verification complete; operational availability remains BLOCKED
- **Planning base:** bc007a18ecd921b9e80564b3b01a4c17914e0543
- **Planning tree:** 4a5741705575a26cfefdd80bcc8fb226bd7643d0
- **Date:** 2026-12-06 ICT
- **Reviewed replacement candidate:** 74d0320690226a29cbaf9254e15be937309d556e
- **Previously reviewed local candidate:** 74c641c74299180fe25fa5b0343de7e62e7b8637
- **Reviewed replacement tree:** 268a7017712738d7266eaa6a1f8a730c0e49d4e2
- **Independent reviewer:** /root/motor_stage_a_review

## Verified starting point

PR #29 merged P2-F01. Product candidate 21738502229feb1611081b32de75217f8cc0deb5 and delivery head 4005dee1b99337add5bf004139d336f9a03ee438 are ancestors of this planning base. P0, P1 and P2-F01 are PASS. P2-F02 is the active BLOCKED handoff.

Both required push workflows on the integrated main SHA completed successfully on attempt 1:
- [Governance 47604149428](https://github.com/rua-den/ash-requiem/actions/runs/47604149428), 2026-12-06 10:37:21 ICT.
- [P0-F06 Runtime and Windows CI 47604149493](https://github.com/rua-den/ash-requiem/actions/runs/47604149493), 2026-12-06 10:37:39 ICT.

Independent read-only audit /root/ci_quarantine_audit inspected all three jobs and raw logs. Governance and Linux proof included 114 regressions, the locked engine, existing deterministic smoke, 74 P2-F01 assertions and seven conventions cases; Windows export/launch passed. No step was failed, cancelled, pending or skipped.

## Quarantine and PR reconciliation

Direct open issue listing at 100 per page returned three records on page 1 (PRs #23/#24 and issue #18), and page 2 was empty. Zero titles begin with AR-CI-QUARANTINE followed by a space. Closed listing returned 26 records on page 1, and page 2 was empty.

Historical [incident #22](https://github.com/rua-den/ash-requiem/issues/22) has the [recovery receipt](https://github.com/rua-den/ash-requiem/issues/22#issuecomment-7437865040) and a separate attributable [owner clearance](https://github.com/rua-den/ash-requiem/issues/22#issuecomment-7437877506), binding recovery bceeec2eef0ac3bfeef65f78879652e8932e80be. Its two required recovery main workflows passed. The auditor enumerated 102 main push runs across two pages and found all required runs since clearance successful at attempt 1. No missing incident was identified.

PR #29 had three conversation comments, one APPROVED review and zero inline review threads. The [integration receipt](https://github.com/rua-den/ash-requiem/pull/29#issuecomment-7450841054) preserves the requirement for separate P2-F02 readiness and physical Windows proof before PASS. Use the corrected delivery/integration tree 4a5741705575a26cfefdd80bcc8fb226bd7643d0 from [the correction](https://github.com/rua-den/ash-requiem/pull/29#issuecomment-7450836179); the PR body's earlier tree is stale.

## Authority and scope

The owner explicitly requested P2-F02 readiness. Routine spec, evidence, gate, status and project-owned manifest paths are not in PROTECTED_PATTERNS. FEATURE_WORKFLOW Steps 1–2 permit this ordinary readiness route, and no accepted design/proof decision is changed. A source-backed independent cross-check confirmed no new ADR is required solely for those paths. ADR-0025's P2-F01 grant is not being reused for protected P2-F02 work.

The current six-path package is documentation only. Planned product paths stay within cataloged motor ownership. Production camera, target selection, attacks, action runner, future-phase systems, protected files and third-party assets are excluded. A completion-only P2-F03 BLOCKED stub is explicitly bounded and is not created in this readiness package.

## Actual local checks

On the clean planning base, python scripts/validate_project.py --all passed. python scripts/run_checks.py --all --require-godot exited 0: 114 Python regressions, locked Godot import, deterministic smoke and 74 P2-F01 assertions passed. Raw baseline output is retained in [readiness-validation.log](readiness-validation.log). These checks prove the starting environment and unchanged dependencies, not motor behavior or a physical controller.

## Operational prerequisite

The current execution environment is Linux. The physical Windows controller route has been requested from the owner; current tester/hardware availability is not yet confirmed. P2-F01's historical empty connected-joypad list and hosted export success cannot establish that availability. The concrete T11–T14 [procedure](manual-validation-plan.md) preserves all proof requirements.

A completed hardware test is not a readiness prerequisite. Confirmation of a feasible native Windows/human/physical-device route is the outstanding operational readiness item under FEATURE_WORKFLOW section 2.5. Independent review must determine the final readiness disposition after that confirmation; never silently waive the future physical PASS gate.

## Initial independent Stage A

Independent reviewer /root/motor_stage_a_review, using a clean context with a narrow consistency cross-check by /root/motor_stage_a_review/motor_contract_consistency, reviewed the full six-file diff at 33721980cb24f9270b18730ef4f6da954c20c2bb, tree 0c8c196ea165a035e17ee3b4bfde2349262bd10f, against the planning base. The reviewer made no edits or external posts.

The reviewer independently verified dependency ancestry, canonical contracts, the actual collector API and runner/export seams, all integrated-main CI/job/log facts, full quarantine pagination/clearance and PR #29 records. The documentation scope audit was PASS; Stage A was BLOCKED with 1 BLOCKER, 1 MAJOR and 1 MINOR. Both initial validator modes and diff checks passed. The clean exact-candidate wrapper log was independently inspected, SHA-256 e8fa49bf05ec822fbcc3fcd415d7eea2f0d397eca28bb46b8d90c1da42c0e282.

The first candidate wrapper attempt exited 0 but emitted missing UID/cache warnings after the builder removed generated UID files while retaining the import cache. It is not credited as clean runtime proof. A new detached checkout of the same candidate ran the full wrapper without warnings/errors. Both original attempt and clean rerun are preserved in the validation log; no source or acceptance criterion changed to obtain the clean environment.

## Findings

### P2-F02-RA01 — Operational hardware test route not yet confirmed

- **Severity:** BLOCKER
- **Status:** OPEN

Expected: an available native Windows/rendered/manual controller test route is recorded before implementation readiness under FEATURE_WORKFLOW section 2.5. Actual: only historical Windows evidence and the current Linux environment are verified; no physical standard controller availability is established in this session. Required resolution: confirm tester or concrete assignment, Windows execution route, physical controller availability and ability to capture logs/recording, including a feasible high-rate rendered test route. Completed T12/T13 results are not required before code; they remain required on the exact product candidate before PASS.

### P2-F02-RA02 — Grounded/airborne lifecycle and request precedence conflicted

- **Severity:** MAJOR
- **Status:** VERIFIED

The initial spec simultaneously required airborne momentum preservation, unconditional velocity clearing after override omission and unconditional disconnect braking. It also allowed rejected airborne requests to fall back to ordinary intent, contradicting no air steering.

The consolidated fix defines explicit precedence: focus/reset safety clearing first; collision/landing resolution; ordinary airborne momentum; then grounded request exit and intent. A valid request departing a ledge preserves resolved velocity/facing until collision/landing. Grounded omission or rejected replacement clears prior override velocity before ordinary acceleration. Disconnect clears input while falling without deleting physical inertia. Landing clears departure momentum. T04/T06/T08 now combine these boundaries, and the physical disconnect stop bound is explicitly grounded.

Independent fix verification closed RA02 on 74c641c74299180fe25fa5b0343de7e62e7b8637. This is a specification correction within the existing scope, not a gameplay fix or claim of motor tests.

### P2-F02-RA03 — Analog target speed versus transient cap

- **Severity:** MINOR
- **Status:** VERIFIED

The initial table called 5 times input magnitude a maximum, which conflicted with bounded deceleration after a smaller nonzero input. The fix distinguishes the desired/steady-state target from the absolute 5 m/s locomotion cap. T02 explicitly checks a 5 m/s full-input state reduced to magnitude 0.25: the next 60 Hz tick is 4.5 m/s under 30 m/s squared convergence, tending to 1.25 m/s. Independent fix verification closed RA03 on the same replacement candidate.

## Final independent fix verification

Reviewer /root/motor_stage_a_review independently verified the replacement candidate 74c641c74299180fe25fa5b0343de7e62e7b8637 and tree 268a7017712738d7266eaa6a1f8a730c0e49d4e2 against the unchanged planning base. The scoped consistency reviewer independently agreed. The complete six-file range remains allowed; no gameplay, protected-path edit, external material or future-feature implementation is present. RA02 and RA03 are VERIFIED, with no further specification defects identified.

Both reviewer validator modes and diff checks passed. The exact replacement-candidate full wrapper exited 0 with 114 Python regressions, locked Godot import, deterministic smoke and 74 P2-F01 assertions PASS, and no ERROR/WARNING. The original raw log SHA-256 is 8a944a52e7791ada304457ae2c8a7e6a5e9adeba8073a4b89410a0c9c640323c and is preserved in readiness-validation.log. The reviewer verified original log-byte preservation and hashes for the earlier baseline, excluded warning attempt and clean rerun.

Live refresh confirmed main remains bc007a18ecd921b9e80564b3b01a4c17914e0543, both required main workflows are successful and complete open-issue pagination remains free of quarantine. The historical incident clearance remains valid.

The evidence-recording commit changes only finding dispositions, gate/status/work-log metadata and the preserved validation log; the reviewed motor design and manual plan remain unchanged. No physical availability confirmation was received. That outstanding resource question is retained as RA01 rather than inferred from prior Windows automation.

## Publication identity verification

The CLI push route had no Git credentials. The existing authorized GitHub connection created remote candidate 74d0320690226a29cbaf9254e15be937309d556e with the same exact tree 268a7017712738d7266eaa6a1f8a730c0e49d4e2, sole parent bc007a18ecd921b9e80564b3b01a4c17914e0543 and commit message as the previously reviewed local candidate. GitHub author/committer metadata changed the commit SHA; no file content or mode changed.

Reviewer /root/motor_stage_a_review independently read the remote commit and explicitly verified this identity change. The review applies to 74d0320690226a29cbaf9254e15be937309d556e with RA02/RA03 VERIFIED, RA01 OPEN, scope PASS and readiness BLOCKED (1 BLOCKER, 0 MAJOR, 0 MINOR). Original logs retain their actual original tested SHAs.

The exact remote candidate was fetched into the validation checkout and the complete canonical wrapper rerun. It exited 0 with 114 Python regressions, locked Godot import, deterministic smoke and 74 P2-F01 assertions PASS, with zero ERROR/WARNING. The newly appended raw log has SHA-256 be6fbfd151f54f207919a8b903e8abdcd78472ca29bcd786a3faafa04e668bbc. The final evidence commit descends directly from this reviewed remote candidate and records this transport and validation without changing the motor contract or manual plan.

## Historical verdict before ADR-0026

- **Open BLOCKER count:** 1
- **Open MAJOR count:** 0
- **Readiness verdict:** BLOCKED

Documentation scope audit is PASS and no MINOR remains open. P2-F02 product DoD and all motor acceptance cases remain unexecuted. The named operational route is the only remaining readiness blocker.

## Historical handoff before ADR-0026

Obtain attributable confirmation of the available Windows execution route, a standard physical gamepad, responsible tester or concrete assignment, ability to capture logs/recording and a feasible 30/60/120 rendered-test route. Review that evidence against RA01, then synchronize spec/status/gate to READY only if all readiness prerequisites pass. No new ADR is required for the currently scoped ordinary readiness package. Motor implementation may begin only after READY.

On the later frozen motor candidate, actual Windows keyboard/manual and physical-controller tests must pass before P2-F02 PASS. An unavailable or failed controller test remains blocking under ADR-0025. This report supplies no motor, rendered-rate or physical-controller result.

## ADR-0026 keyboard-first Stage A refresh

- **Authorization base:** `ecb1152c85ba886f21b5e4f33861fae5df1f0752`, sole parent `bc007a18ecd921b9e80564b3b01a4c17914e0543`. The standalone ADR publication passed [Governance](https://github.com/rua-den/ash-requiem/actions/runs/47641070420) and [Runtime and Windows](https://github.com/rua-den/ash-requiem/actions/runs/47641070467). The open issue inventory had no CI quarantine.
- **RA01 current operational route:** This Codex Windows station runs Windows 11 Enterprise build 26300 and enumerates a working Standard PS/2 Keyboard and HID Keyboard Device. Godot 4.7.2.stable.official.ed1daf0bf rendered at 1280×720 on NVIDIA RTX A1000 Laptop GPU, driver 32.0.15.9672, Vulkan 1.4.329 and Forward+. With VSync disabled for the run, the camera fixture reported median 30/60/120 FPS respectively and 30 of 30 sampled seconds within 15% at each cap. Source logs and capture command/output are identified in the validation log. This measures capability before motor code.
- **Planned manual assignment:** Repository owner `rua-den`, using the physical keyboard on the available Windows station for the five-minute T12 on the frozen product. Codex stages the exact build and lab, initializes the candidate's motor log and prepares capture. Windows Game Bar 7.326.11042.0 and Snipping Tool 11.2609.15.0 are available for recording the actual session. A separate 120-frame AVI from native Godot verified local recording output, independently of the FPS samples.
- **Proof transfer:** P2-F02 retains required T01–T12 and T14 and the same design, tuning and tolerances. T13 remains reserved, with the full physical controller procedure mandatory at P7-F04. No motor case has been run.

## Verdict

- **Independent reviewer:** `/root/readiness_review`
- **Reviewed candidate:** `cb4e05c84198fc95e5ae8d8e5e7f11a1c9207240`, tree `820b976f9bcc7a8340d1752d2ed305d15342c5b9`
- **Readiness verdict:** READY
- **Open BLOCKER count:** 0
- **Open MAJOR count:** 0
- **Open MINOR count:** 0

Independent Stage A verified the complete documentation range, exact 13-case declaration, sole manual T12, unchanged motor contract and tolerances, deferred T13 destination and native Windows operational route. RA01 is VERIFIED on the authorization base. Worktree, staged and exact range governance validation passed. The READY metadata records that decision; all product cases remain PLANNED. The builder may now implement the exact P2-F02 scope and must retain the actual physical keyboard T12 for the frozen product.
