# ADR-0013 — Authorize bounded AI Development Skill System maintenance

- **Status:** PROPOSED
- **Date:** 2026-12-03
- **Owner/authority:** repository owner
- **Feature/phase:** P1-F03 / P1 (administrative maintenance while gameplay paused; not a new feature)
- **Authorized feature:** P1-F03
- **Authorized paths:** `AGENTS.md`; `CLAUDE.md`; `docs/INDEX.md`; `docs/CODEX_PROJECT_INSTRUCTION.md`; `docs/FEATURE_WORKFLOW.md`; `docs/GOVERNANCE_ENFORCEMENT.md`; `docs/EXECUTION_PROTOCOL.md`; `docs/REVIEW_PROTOCOL.md`; `docs/AI_SKILL_SYSTEM_AUDIT.md`; `docs/skills/**`; `.agents/skills/**`; `.claude/skills/**`; `scripts/governance_config.py`; `scripts/governance_gate.py`; `scripts/governance_status.py`; `scripts/governance_history.py`; `scripts/validate_project.py`; `scripts/validate_skills.py`; `scripts/sync_skills.py`; `scripts/test_governance.py`; `scripts/test_governance_hardening.py`; `scripts/test_governance_skills.py`
- **Supersedes:** none; a narrow administrative exception to active-feature implementation paths only if owner accepts
- **Superseded by:** none

## Context and problem

See [Repository Audit and Requirements](../AI_SKILL_SYSTEM_AUDIT.md), pinned main 2076668d9b63086c3ce3bc708f7f8c950eca0235 and draft gameplay PR #16 at 35b05fff54bae1675fecd9bf6fe6ba1311a463fb. The owner requested an AI Development Skill System before continuing gameplay. The canonical protected entry points and validator cannot be changed under existing authorizations; P1-F03 explicitly excludes governance/CI edits. Prior owner acceptance of a concrete administrative exception is necessary.

## Constraints

AR-CLV1 goal, charter, gameplay contract, feature dependencies/IDs, roadmap, accepted ADRs, test obligations and platform remain unchanged. No Godot/gameplay, source asset, CI workflow, hooks, branch protection, project settings, status, feature-spec or gameplay PR edits. No new product feature ID, no claim that the Skill System is a completed gameplay feature, no scope bypass via skill code. Only the exact maintenance paths listed above may be used; broad directories are limited to the described Skill/adapter/evidence contents. Do not weaken any existing gate or authorize unrelated work. Any substantive invalidation/recovery policy choice not fully specified in this proposal requires a separate owner decision.

## Options

A. Keep all procedures in entry points: no additional machinery, but repetition and context cost remain.
B. Maintain independent per-client skills: discovery convenient but stale copy risk and duplicated policy.
C. One canonical repository Skill source with generated or packaged adapters, existing validator/runner, explicit entry point bootstrap: best balance of portability and drift resistance. Prefer C, pending explicit acceptance.

## Proposed decision

Allow a separate Skill System maintenance branch/PR while P1-F03 gameplay is paused. P1-F03 remains the active feature for the existing machine authorization key; it is not redefined and its spec's gameplay path contract remains unchanged. The exception applies only to this administrative package, not P1-F03 implementation. Require an accepted ADR present in the PR/push base before the authorized protected edits.

Implement six CORE procedures from the audit; add at most the evidence-supported domain procedures (P1-F03 combined combat evidence; asset intake if independently justified); defer future domains until ready. Canonical .agents/skills, generated Claude copies, per-skill ChatGPT export instructions, tool-neutral fallback. All policy facts remain in existing authoritative docs and status. Skills define procedures only. Prefer simple validation and existing unittest/CI integration. Audit and strengthen deterministic evidence identity and references where backwards-compatible without weakening or relabeling historical evidence. Reproduce any proposed governance bug with a positive/negative fixture first. A05 (PASS invalidation) requires specific recovery semantics and separate approval before any transition-policy change; A06 (branch-only ADR scope) must not broaden old permissions. If compatibility or design cannot be proven, keep finding open and seek a narrower ADR rather than inventing approval. Do not modify CI workflows or branch protection.

## Consequences and migration

- Positive: smaller context, repeatable handoff, early detection of drift, no independent per-tool policy source.
- Cost: adapter synchronization and maintenance, client-dependent loading, required real review/testing. Skills are instructions, never proof of actual behavior or permission.
- Publication order: land owner-accepted ADR in a standalone base commit (after its own governance/review); branch from that exact base; perform scoped work with actual checkout; tests and independent review before merge; verify required CI; retain exact evidence. Do not place protected changes in the same authorization push.
- Do not edit PR #16 or overlap its seven paths. Recheck base and owner state before starting. Audit findings involving product status/CI/branch settings are separate owner actions, not license to edit those files.

## Validation and readiness

Use the audit S01–S12 matrix, real local canonical checks, positive/negative tests, existing permanent CI, actual Codex/Claude/ChatGPT discovery or explicit fallback tests, and independent clean-context reviewer. Require exact candidate, no unresolved BLOCKER/MAJOR, proof of no regression or unauthorized product change and repository owner merge conditions. If any required step is missing, leave the Skill System NOT READY. No automatic advancement of gameplay.

## Rollback

Revert only the authorized maintenance package with review and required authorization; preserve accepted ADR history and existing gameplay branches/status. Disable generated adapters if a tool cannot load safely; keep canonical bootstrap and all existing gates effective. Supersede accepted decisions with a new ADR if needed.

## Owner acceptance

- Decision: PENDING
- Accepted/rejected by: pending
- Date: pending
- Commit/reference: pending
- Notes: This proposal does not authorize protected changes. The owner's explicit acceptance of this concrete decision is required before the separate authorization-base delivery.
