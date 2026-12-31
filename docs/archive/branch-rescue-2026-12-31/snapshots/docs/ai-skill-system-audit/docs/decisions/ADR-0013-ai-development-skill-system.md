# ADR-0013 — Bind administrative authorization before integrating repository Skills

- **Status:** ACCEPTED
- **Date:** 2026-12-03
- **Owner/authority:** repository owner
- **Feature/phase:** governance maintenance during the P1 pause
- **Authorized feature:** P1-F03
- **Authorized paths:** `scripts/governance_history.py`; `scripts/test_governance_hardening.py`; `docs/GOVERNANCE_ENFORCEMENT.md`
- **Proposed maintenance ref:** `codex/skill-auth-bootstrap` → `main`, one reviewed PR
- **Supersedes:** none of the existing product or QA decisions

## Decision requested

Approve a **one-delivery administrative exception** to the active-feature-only rule in the enforcement contract. Its purpose is to make the existing protected-path checker understand a separately authorized maintenance delivery. The three header paths are the complete bootstrap scope. All are already registered or documentation. This decision requires a separate owner decision before implementing the six Skills and their protected integration.

The old checker requires the current active feature in the header. P1-F03 is the lookup key solely for bootstrapping the new rule. Authority would come from the owner's acceptance of this exception. The hit-feel spec grants no such authority. If the owner declines to use the legacy key for these three paths, this proposal stays blocked. The owner can reject it without changing any feature state.

**Why revise the earlier proposal?** The existing checker collects path patterns across accepted ADRs for a feature. It cannot distinguish the proposed maintenance PR from the gameplay PR, expire the grant, or honor a historical QA ref and product candidate. Giving it a long list of entry points and validators would leave a reusable grant. New Python tools also require provenance rows in a manifest already touched by PR #16. The revised bootstrap has three exact paths, uses existing modules and keeps the two PRs independent. [Audit and validation evidence](../AI_SKILL_SYSTEM_AUDIT.md)

## Publication and trust boundary

1. The owner reviews the exact proposal, records acceptance, identity, date and durable reference in an ADR-only authorization change. PR #17's audit may already be in the base. Verify that the accepted ADR is on `main` and that its own checks passed. Start the named bootstrap branch from that exact remote base. Same-push acceptance is insufficient.
2. Before changing the protected checker, lock the three paths, scope and regression cases, record the accepted base and obtain independent readiness review. Only the named PR to main can carry this bootstrap. The existing checker enforces the prior base and paths. An independent reviewer and owner must verify the source/destination refs, package purpose, complete diff and first delivery. If trusted PR identity or owner review cannot be obtained, stop.
3. In the existing history validator, keep each accepted grant and its restrictions together. Support scoped administrative authority independently of gameplay status for future **explicitly accepted** maintenance records. Verify exact authorized paths, trusted source and destination, authorizing base, and single delivery. For restricted records, missing or ambiguous context must deny protected writes. A local staged check can guide a developer. A local branch name alone cannot establish remote eligibility. Validate the same reviewed delivery across a PR head, the hosted test-merge ref and its main integration. A later push must not reuse the consumed grant. Scope any recognition of supersession to the decision it actually replaces.
   - Local staged checks verify the prior-base grant, staged paths and branch and report provisional authoring eligibility. This lets an installed pre-commit hook create the candidate. It confers no merge authority.
   - For a PR, capture GitHub's same-repository ID, PR number, source and destination refs, base SHA and reviewed head SHA. Check both the exact head used by runtime CI and the synthetic merge used by Governance. The independent reviewer and the repository owner must attest to the exact head through identifiable GitHub review or owner decision records. A head or base change requires renewed verification. This package uses the named PR only.
   - At main integration reconcile the push before/after SHAs with that same merged PR, reviewed head and resulting integration SHA using GitHub records. On a later delivery consult the first integration record to reject reuse. Store the receipt on the PR, including URLs and object IDs. Candidate code or text in a commit cannot establish the owner identity. Where trusted read access, merge mapping or the existing required CI cannot support that check, leave release blocked and seek a narrower decision. This ADR authorizes no new workflow permissions.
4. Validate historical branch-only QA restrictions against their immutable text, including both path spellings and candidate labels. Apply restrictions to the appropriate path: ADR-0007 describes its QA ref in prose; ADR-0008/0009 contain both product and QA-only paths. Preserve ordinary product permissions while limiting the historical QA paths. Check the intended product snapshot separately from a QA-wrapper commit. Existing accepted ADRs stay immutable. Preserve authorized historic deliveries and existing ordinary feature decisions. If trusted context cannot distinguish an old restricted grant or the intended delivery, stop and record the case for owner adjudication. Never widen a grant to make a check pass.
5. Cover the permitted route and refusals for unsupported/ambiguous fields, wrong scope/ref/candidate, same-push approval, repeated or unreviewed delivery, and an unrelated gameplay PR. Verify protection with the base implementation as well as the proposed implementation so the patch cannot attest to itself. The original checker is broader during this bootstrap. Require full owner-reviewed diff, independent review, positive/negative regressions and exact candidate CI. Do not merge on a green check alone.
6. After the bootstrap lands, verify its main run and one-use boundary. Obtain a **second, prior-base** owner-accepted ADR for the Skill package using the new maintenance mechanism. The second ADR must name its known planning base, PR boundary, files, proof and expiry. After acceptance record the resulting remote authorization-base SHA in the delivery receipt. The header on this ADR cannot authorize that package. No stage changes the gameplay status or branch.

## Skill package to put before the second decision

Deliver the six procedures listed in the audit at `.agents/skills/<name>/SKILL.md`, byte-checked Claude Code adapters, one deterministic upload archive per Skill and an explicit read-by-path fallback. Keep the index in `docs/skills/INDEX.md`. Use the existing project validator, test discovery, repository hooks and CI. Start with the existing registered modules and tests. If a new tracked source file would simplify the implementation, the **second** decision must name it, its non-conflicting manifest rows and scope before work begins. Keep archives as build outputs and compare extracted contents with the frozen canonical source.

The second decision should enumerate any needed changes to agent entry points, index, validator, tests, protected patterns and evidence paths after reviewing the actual bootstrap. It should specify forward evidence compatibility for manual, DoD and phase reports. Existing immutable historical attestations need individual compatibility checks. Do not relax the new rule globally. Require a defined decision for CI invalidation and dependent recovery before changing transitions. A phase has no FIXING state today. Record release conclusions against exact candidate, PR and integrated main runs.

QA can host the current timing experiment as a reference. Asset intake already has a policy and a validator. Defer standalone domain Skills until repeated use demonstrates an advantage over those procedures. Game design, gameplay implementation, project status, existing accepted ADR files, workflows, hooks, branch protection, dependencies and product evidence are outside the bootstrap. New CI infrastructure requires a separate decision.

## Acceptance, rollback and handoff

Bootstrap completion requires reviewed scope, regressions, replay of applicable historical behavior, zero open BLOCKER/MAJOR, verified candidate and main CI, and proof the grant cannot be reused. A missing prerequisite leaves the package BLOCKED. Skill System acceptance also requires all six procedures, index/adapters/exports, installed-client and fallback evidence as specified in the audit, synchronization validation, independent review and remaining governance decisions. Keep the Skill System NOT READY while these are outstanding.

If the bootstrap fails review, leave it unmerged. If an integrated revision needs rollback, obtain prior authorization for a narrowly reviewed revert retaining the previous protective behavior. The one-use exception confers no rollback or later implementation rights. Preserve accepted decisions and supersede them through a new owner record when necessary.

## Owner acceptance

- Decision: ACCEPTED — single three-path authorization bootstrap only; separate prior-base ADR required for the Skill package.
- Accepted/rejected by: repository owner `rua-den` (GitHub user ID 26972759), explicit instruction recorded on behalf of the owner by ChatGPT.
- Date: 2026-12-03 ICT
- Commit/reference: reviewed proposal `b1cba24c6e2ae6686a1b29c7463d7173ce274818`; [owner decision record](https://github.com/rua-den/ash-requiem/pull/17#issuecomment-7366817253).
- Proposed approval wording: “I accept ADR-0013 at [full reviewed commit] for the single three-path authorization bootstrap on `codex/skill-auth-bootstrap` into `main`. Require a separate prior-base ADR for the Skill package.”
