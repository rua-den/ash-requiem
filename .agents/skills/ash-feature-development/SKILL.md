---
name: ash-feature-development
description: "Plan and implement only a dependency-safe, READY ASH REQUIEM feature or an explicitly accepted maintenance delivery. Use for scoped coding, readiness packet preparation, bug fixes after review, candidate freeze and QA handoff. Do not use for external review, release approval, out-of-scope gameplay or speculative refactoring."
---

# Ash Feature Development

## When to use

Use after governance has established the legal task. Use planning mode for readiness/spec work; use implementation mode only under an accepted READY scope. For a reviewer request, route to ash-independent-review instead of modifying code.

## Required inputs and tools

Need exact base, active spec/gate/status, dependency evidence, prior-base grant if protected, full scope and test IDs, toolchain and writable isolated checkout only after authorization. Read `repo:AGENTS.md`, `repo:docs/FEATURE_WORKFLOW.md`, `repo:docs/ARCHITECTURE.md`, `repo:docs/EXECUTION_PROTOCOL.md`, `repo:docs/TEST_STRATEGY.md`, `repo:docs/THIRD_PARTY_POLICY.md` and the current spec/ADRs per index.

## Procedure

1. Recover live refs and legal next action with ash-governance. In planning mode, complete DoR and proposed scope, then obtain independent readiness. No implementation before READY.
2. Restate outcome, allowed/conditional/forbidden paths, non-goals, dependencies, state ownership, change budget, acceptance IDs, manual proof, provenance, rollback and review plan. Confirm existing checkout changes belong to this task; isolate other work, never reset user changes.
3. Implement the smallest coherent outcome. Keep P1 spikes disposable; no production dependency on spikes. Preserve simulation time, attack-instance identity and authoritative/presentation separation. No future-phase work; follow actual current spec rather than general examples.
4. Test the direct change and affected suites. Add regression for each BLOCKER/MAJOR; preserve failures and fix history. If scope needs material change return to readiness and owner decision before edits.
5. Audit entire diff including semantic scope, tracked inventory, provenance and generated files. Freeze exact full candidate SHA/tree/base in an isolated branch. For one-use maintenance require the exact path set and atomic sole-parent commit; otherwise use approved batching. Hand to QA and then independent reviewer. If candidate changes, evidence is stale; retest and rereview.

## Scope and stop conditions

Do not widen scope, reinterpret tests, edit accepted ADRs, use other PRs as scratch branches, alter permissions, self-approve or push incomplete intermediate states. Never hide failing cases or untracked local changes. If toolchain, reviewer, manual test, authorization or readiness is missing, stop at named gate. Preserve original evidence. A separately authorized recovery may proceed only inside its repair boundary during quarantine.

## Validation and Definition of Done

DoR before code; exact candidate and complete diff, direct and affected tests, full governance/provenance validation, architecture and scope audit, mandatory manual/operational evidence handoff. Builder self-review is labeled SELF-REVIEW; external review and owner release approval remain separate. Missing proof prevents completion.

## Deliverable and handoff

Deliver frozen base/head/tree, branch/PR if available, complete changed-file list and classification, commands and raw results, test IDs and missing evidence, findings/fixes, scope limits and next action. Send exact candidate to QA; after all required builder proof, send to independent reviewer. Never mark PASS solely from implementation.
