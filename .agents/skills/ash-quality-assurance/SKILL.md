---
name: ash-quality-assurance
description: "Run and document ASH REQUIEM candidate tests, mandatory regression, physical Windows/Godot playtest and fix verification. Use when a frozen SHA and required case IDs need exact evidence, including timing/render-rate matrix, deterministic smoke, failure propagation or native Skill matrix. Do not grant release or invent manual observations."
---

# Ash Quality Assurance

## When to use

Use for QA on a frozen candidate, regression after fixes, manual/physical proof, or native Skill acceptance. A request for code changes belongs to builder. Testing a different SHA is diagnostic only.

## Required inputs and tools

Need full tested candidate/base/tree, actual spec/gate, required case IDs, environment/toolchain versions, test runner and manual tester when required. Read `repo:docs/TEST_STRATEGY.md`, `repo:docs/FEATURE_WORKFLOW.md`, `repo:docs/templates/TEST_REPORT.md`, `repo:docs/templates/PLAYTEST_REPORT.md`, `repo:scripts/run_checks.py`, relevant ADRs and feature-specific acceptance. Confirm exact Git checkout and clean worktree or explain disposable fixture.

## Procedure

1. Recover test plan from exact feature packet; map each mandatory ID to method, expected invariant, result, environment and raw artifact. Confirm actual candidate object before executing.
2. Run canonical governance, affected regressions and required locked runtime/import/export/convention checks. Use UTF-8 explicitly; preserve inherited empty Git configuration. Report exit codes and markers, not just process exit or screenshot. Use controlled negative fixtures to prove refusal/failure propagation without mutating real evidence.
3. Execute feature-specific scenarios and boundary conditions. For render-rate matrix use distinct rendered processes at actual caps and fixed physics, capture effective cadence and invariant hashes; a label or manually stepped probe is not equivalent. Perform human manual cases with actual tester, hardware, build, repetitions, comparison rubric and observations. Never infer human feel from headless smoke.
4. On a failure record exact SHA, reproduction, raw log, expected/observed and severity; send to builder. Retest direct regression and affected suite after a new SHA, mark old proof stale.
5. For maintenance/native Skills, run actual explicit native invocation, intended and near-miss triggers and real read-by-path fallback separately for each claimed surface; record versions, archive hashes, exact output and scan/install evidence. Local metadata/ZIP checks do not prove installation.
6. Assemble test and manual reports with canonical exact identity and verdict fields; compare required IDs with passed IDs and gate/status links. No PASS with missing, skipped, failed or quarantined mandatory proof.

## Scope and stop conditions

Never edit candidate code as QA, fabricate a test, treat a fixture as live service proof, or mark a failed required check as optional. Missing Windows/Godot/native client or human tester is a named blocker, not a pass. Preserve earlier failure and original artifacts. Do not run destructive negative cases against main.

## Validation and Definition of Done

Verify full candidate SHA and evidence identity, exact commands, environment, each required ID exactly once, expected versus observed, raw logs, mandatory physical/manual and affected regression, explicit verdict and all gaps. Confirm scope/provenance and candidate did not move. Report test PASS separately from review and release eligibility.

## Deliverable and handoff

Provide test table, exact candidate/base/tree, commands and results, environment and tester, logs/URLs, failed or skipped IDs, manual/operational matrix, regressions, verdict and next action. Send failure to builder, complete evidence to independent reviewer; retain original evidence on each repair.
