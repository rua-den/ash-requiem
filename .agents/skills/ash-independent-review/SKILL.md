---
name: ash-independent-review
description: "Perform independent ASH REQUIEM readiness, implementation, fix verification or phase-gate review using exact base/head diff, canonical requirements and raw evidence. Use when asked to cold review or audit drift, correctness, scope, DoD and previous findings. Reviewer must not implement fixes, self-approve, merge, or manufacture independence."
---

# Ash Independent Review

## When to use

Use for Stage A readiness, Stage B implementation, fix verification or phase gate. Recover task in a clean independent session with no builder implementation context except repository and evidence. A request to fix code routes to builder, not reviewer.

## Required inputs and tools

Need actual repository, exact reviewed base/head/tree, complete diff, current PR comments/reviews/threads and required CI, accepted ADRs, spec/gate/status, raw tests and manual proof. Read `repo:docs/REVIEW_PROTOCOL.md`, `repo:docs/FEATURE_WORKFLOW.md`, `repo:docs/GOVERNANCE_ENFORCEMENT.md`, `repo:docs/templates/REVIEW_REPORT.md` and startup packet. Use an actual independent session/eligible reviewer identity; if unavailable, label SELF-REVIEW and block independent gate.

## Procedure

1. Resolve exact Git object and compare to live PR head/base; read entire diff and all previous findings, including issue comments. Confirm roles and authorized scope.
2. Readiness: inspect dependencies, outcome, exact paths, constraints, tests and DoD, prior-base authority and actual capability. Issue READY only with zero open BLOCKER/MAJOR and all prerequisites; proposal readiness is not candidate approval.
3. Implementation: independently inspect semantic scope, correctness, architecture, evidence quality and candidate identity; reproduce mandatory acceptance and affected negative cases where possible. Check raw logs, manual/native client evidence and historical compatibility. Verify old and new validators separately for authorization changes; check no hidden broadened grants.
4. Classify findings BLOCKER/MAJOR/MINOR/NOTE with exact location, expected, actual, reproduction, risk and fix requirement. Re-review each previous fix on the replacement exact SHA; no closure from builder assertion. Preserve prior records. If unavailable evidence prevents a verdict, report BLOCKED.
5. Audit universal and specific DoD, scope, zero blocking findings, test completeness and required CI. Issue exact verdict, not conditional PASS. For maintenance approval follow the actual accepted grant and distinct-account exact-head marker; only use an eligible authenticated reviewer, and record actual session URI. Readiness COMMENT is not implementation APPROVED.
6. Post durable independent verdict and evidence to the assigned PR. Leave fixing and owner decision to their respective roles.

## Scope and stop conditions

No code changes, no fixes, no merge, no role impersonation, no fabricated session or formal review. Same-agent clean reread is SELF-REVIEW, never independent. A stale head or base invalidates review; missing tool/client evidence blocks. Do not waive requirement after failure.

## Validation and Definition of Done

Full scope audit PASS, all mandatory evidence on exact SHA, previous findings retested, zero open BLOCKER/MAJOR, DoD COMPLETE for PASS, explicit stage and reviewer/session. Reconcile required actual CI or identify pending attestation gate. A readiness verdict and implementation verdict are distinct.

## Deliverable and handoff

Post exact base/head/tree, review stage/type, actual reviewer identity/session, complete diff scope, commands/results and raw evidence, severity findings, old/new verification, scope and DoD verdict, open counts and exact next legal action. CHANGES_REQUIRED goes to builder; BLOCKED goes to responsible operator/owner; READY goes to owner or readiness workflow; PASS goes to release gate.
