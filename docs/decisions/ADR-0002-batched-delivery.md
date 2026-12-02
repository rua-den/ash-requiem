# ADR-0002 — Batched delivery and single-push feature flow

- **Status:** ACCEPTED
- **Date:** 2026-12-02
- **Owner/authority:** repository owner
- **Feature/phase:** P0-F01 / P0
- **Supersedes:** delivery portions of ADR-0001 where they imply frequent status pushes
- **Superseded by:** none

## Context and problem

The governance bootstrap correctly enforced plan → code → test → review → fix → PASS, but its early implementation produced many small commits and pushes while files and state transitions were being created. Each push started CI. This increased noise and cost without improving product confidence.

The owner explicitly permits direct pushes to `main` and requested that related work be collected into one commit/push instead of being pushed incrementally.

## Decision drivers

1. preserve evidence-backed testing and review;
2. reduce unnecessary CI executions;
3. keep history readable;
4. support autonomous Claude/Codex sessions;
5. avoid using GitHub pushes as a progress log;
6. keep current phase/feature IDs stable.

## Options considered

### A — Push every state transition

Accurate remote history, but excessive CI runs and noisy commits. Rejected.

### B — Remove status/test/review gates

Fewer commits, but loses the main drift-prevention mechanism. Rejected.

### C — Keep logical states, batch delivery

Agents work locally, test, review, fix, and amend/squash before delivery. Normally one push is made per completed feature or approved documentation package. Preferred.

## Decision

Choose Option C.

- Logical state changes do not require a commit or push.
- Do not push merely to record `IN_PROGRESS`, `TESTING`, `REVIEW`, or `FIXING`.
- Direct push to `main` is permitted after local checks and review.
- Prefer one atomic commit per completed feature/package.
- Two local commits may be included in one push only when evidence must reference the exact tested candidate SHA.
- One commit per file or per state transition is prohibited.
- Unfinished work may remain local with a handoff note.
- CI uses concurrency cancellation so a superseded run does not continue wasting resources.
- CI failure still requires an honest fix and follow-up push; it must not be hidden or bypassed.

The plan keeps eight phases and all existing stable feature IDs. The 55 IDs are acceptance units, not mandatory pushes.

## Consequences

### Positive

- CI normally runs once per delivered feature/package.
- History becomes easier to review.
- Agents still follow the complete test/review/fix loop.
- Direct-main autonomy is compatible with the owner’s preference.
- The project avoids plan churn caused only by workflow mechanics.

### Tradeoffs

- Some intermediate logical states exist only in the local worktree/work log.
- A crash before handoff may lose uncommitted progress; agents should keep precise local notes.
- When evidence requires an exact candidate SHA, one push may contain two commits rather than one.
- Direct pushes make local checks more important because CI runs after the commit reaches `main`.

## Validation

- `AGENTS.md`, `CLAUDE.md`, and `EXECUTION_PROTOCOL.md` describe the same batching policy.
- The Codex project instruction stays below the requested 8,000-character limit.
- Governance CI has concurrency cancellation.
- The reviewed package is delivered in one commit and one push.
- No gameplay code is introduced.

## Owner acceptance

- Decision: ACCEPTED
- Accepted/rejected by: repository owner
- Date: 2026-12-02
- Evidence: explicit instruction permitting direct `main` pushes and requesting one batched commit/push to reduce CI runs
- Notes: this changes delivery mechanics, not PASS quality gates or product scope.
