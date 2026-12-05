---
name: ash-governance
description: "Establish legal next action, dependency readiness, prior-base authority and drift prevention for ASH REQUIEM Combat Lab v1. Use at session startup, scope decisions, requests to resume or start a feature, or uncertainty about project status, PR identity, CI quarantine or protected paths. Do not implement or approve a candidate under this procedure."
---

# Ash Governance

## When to use

Use for onboarding, status reconciliation, scope or dependency selection, and before any write action. Route approved feature building to ash-feature-development; QA and independent review remain separate roles. A general Godot question outside this repository is not a trigger.

## Required inputs and tools

Obtain the task, requested mode, repository identity and authorized actor. Need read-only access to exact Git objects, live remote refs, PR conversations/reviews/threads, issues, Actions runs and repository files. Use Git and Python in an isolated checkout, or equivalent trusted read-only connector. Read `repo:AGENTS.md`, `repo:docs/INDEX.md`, `repo:docs/PROJECT_STATUS.json`, `repo:docs/GOVERNANCE_ENFORCEMENT.md`, `repo:docs/FEATURE_WORKFLOW.md`, `repo:docs/decisions/ADR-0015-skill-system-delivery.md`, then every startup document and the active feature packet listed by the index. Resolve all paths against the actual task ref.

## Procedure

1. Classify the task as planning, review, implementation, recovery or release. Resolve full current main SHA, relevant PR base/head, source/destination, latest accepted decisions and exact gate evidence. Read issue comments as well as submitted reviews and inline threads. Never assume chat history is current.
2. Run `python scripts/validate_project.py --all` in the verified checkout (`PYTHONUTF8=1` on Windows). Reconcile phase/feature, dependency statuses, scope, required test IDs, readiness and higher-authority decisions. Status and spec must agree on the same ref.
3. Apply ADR-0015 section 6: enumerate all pages of open repository issues with exact title prefix `AR-CI-QUARANTINE `, reconcile actual required main CI since last verified checkpoint, current PR CI and relevant closed incidents. Inspect original failure and owner clearance, not search summaries alone. Missing/unknown evidence blocks work. If integrated CI failed and incident missing, open/escalate an exact-SHA quarantine under authority; preserve failure and transitive dependency closure.
4. If quarantine is open, allow only read-only diagnosis, disposable tests, incident documentation, proposal review or separately accepted narrow recovery. For an unchanged-SHA infrastructure failure require independent cause proof, all exact reruns and owner clearance; for a changed repair require fresh prior-base ADR and full release loop. Do not modify tracked PASS states to represent the operational pause.
5. Select one legal active feature or exact accepted maintenance delivery. Verify owner authorization existed in its actual prior base, paths, source, expiry, exact accepted ADR and readiness. For material scope change, stop for ADR. Provide decision and route next action.

## Scope and stop conditions

Do not write gameplay, status, accepted ADRs, workflows, permissions or protected files without the applicable prior-base grant. Do not start future features or treat an accepted plan as implementation review. A missing repo read, readiness item, CI or quarantine record is BLOCKED. Local staged validation is only provisional. Goal and non-goals remain locked; e.g. a second production weapon before P7 PASS is out of scope.

## Validation and Definition of Done

Confirm complete startup read, current exact refs, dependency and active feature, scope path contract, prior-base authorization and expiry, readiness with zero open BLOCKER/MAJOR, and actual CI/incident discovery. Report available versus unexecuted checks. Never infer PASS from a green workflow unrelated to the candidate.

## Deliverable and handoff

Record mode, current phase/feature, main and PR SHAs, dependencies, readiness, accepted ADR/grant, allowed and forbidden paths, CI and quarantine links, blockers and exact next legal action. Send to builder for READY implementation, reviewer for proposal/readiness, or owner for decision. No write authority is created by the report.
