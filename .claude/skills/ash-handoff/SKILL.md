---
name: ash-handoff
description: "Recover or transfer ASH REQUIEM work across Codex, Claude Code, ChatGPT or human sessions using exact Git refs, PR discussions, authorization and test/review evidence. Use at pause, agent switch, interrupted task, status request or restart. Do not silently resume blocked gameplay or rely on memory as source of truth."
---

# Ash Handoff

## When to use

Use when ending or restarting a session, handing off roles, recovering a stalled PR, or answering status/next-step requests. Do not use to authorize new work or to treat a narrative summary as evidence.

## Required inputs and tools

Need repository access, current task and role, exact main and in-flight refs, all PR comments/reviews/threads, active spec/gate/status, accepted ADRs, required CI and raw evidence. Read `repo:AGENTS.md`, `repo:docs/INDEX.md`, `repo:docs/EXECUTION_PROTOCOL.md`, `repo:docs/PROJECT_STATUS.json`, `repo:docs/decisions/ADR-0015-skill-system-delivery.md`. Use trusted read-only connector/Git; if missing capability, report exact missing item.

## Procedure

1. Resolve live main and relevant PR base/head/tree, source/destination, branch state and recent changes. Verify previous handoff claims against actual objects and status/spec/gate on the same ref. Read ordinary issue comments, submitted reviews and inline review threads.
2. Recover mission, active feature/dependency, readiness, authority scope, exact change list, latest builder candidate and test results. Distinguish verified, failed, planned, stale and unknown; identify uncommitted work without deleting it.
3. Discover CI quarantine issues by exact title prefix across all pages, actual required main CI since verified checkpoint, current PR CI, related closed clearance receipts. Record every open incident, affected SHA, transitive closure and effective BLOCKED state. Unknown reads prevent legal resume. Follow ADR-0015 section 6; only read-only diagnosis or separately authorized recovery may proceed during pause.
4. Identify current role and legal next action: builder fixes review findings, QA tests frozen candidate, independent reviewer reviews only, owner decides and release operator verifies. Preserve all failures and exact old/new evidence. Never skip re-review after a SHA change.
5. Publish a durable handoff in the appropriate PR/evidence location only when authorized; otherwise return the exact text. For a new agent, supply repository URL, pinned docs/refs, role boundaries, proof and blockers rather than relying on chat history. Verify recipient can reconstruct the task from these references.

## Scope and stop conditions

Do not modify code, status, governance or PR state from a handoff alone. Never override active pause, start out-of-order work, invent a session, infer CI from stale comments, or assign reviewer to fix code. Unverified facts stay UNKNOWN/BLOCKED. Do not leak secrets or machine-local credentials into handoff.

## Validation and Definition of Done

Complete source-backed exact refs, status/dependency and authority, all outstanding findings and test IDs, latest CI, quarantine discovery and clearance where applicable, actual allowed scope and next legal action. A fresh recipient can reproduce without earlier chat context. Report unavailable reads as blockers.

## Deliverable and handoff

Handoff record: mission/role, current phase/feature/effective status, main and PR base/head/tree, authority/grant/expiry, scope and changed paths, commands/results with links, findings/fixes, open gates/quarantine, next authorized action, recipient and conditions for proceeding. Separate queued work from authorized work.
