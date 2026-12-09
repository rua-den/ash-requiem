# ADR-0041 — ASH Harness v2: Lean Development

- **Status:** ACCEPTED
- **Date:** 2026-12-09 ICT
- **Planning baseline:** `83e7f5928ce88a586f5b9c965bbb821e929b26b9`
- **Scope:** Development governance and delivery, not gameplay
- Decision: ACCEPTED
- Accepted by: Repository owner `rua-den` in the ChatGPT conversation, 2026-12-09 ICT
- **Accepted proposal:** PR #56, head `7dfcc6f39317a9ad0b3c5736a396012bc5089669`, ADR blob `63d71490e9413def75a48b2dcdbd8c0040b31559`
- **Publication review:** Author SELF-REVIEW; independent review expressly waived by the owner for this policy-only publication once

This is an accepted policy decision, not a protected-file authorization grant. Sections 3 and 4 become effective only after the publication conditions in section 9 are met. Sections 5–8 describe future implementation and verification; they do not authorize protected edits or waive current gates.

### Exact owner decision and one-time publication exception

On 2026-12-09 ICT the repository owner explicitly stated:

> Tao xác nhận duyệt ADR-0041 tại head 7dfcc6f39317a9ad0b3c5736a396012bc5089669. Cho phép ngoại lệ bỏ independent review riêng lần ban hành chính sách này, giữ nguyên các kiểm tra bắt buộc. Ghi nhận quyết định owner, chạy lại CI và merge main khi PASS.

This explicit owner exception supersedes ADR-0037's governance/ADR independent-review requirement **only for publication of ADR-0041 through PR #56**, on the stated base, with the exact accepted proposal plus the acceptance record and its corresponding activation wording. The author verifies the acceptance-only delta and full one-file diff. Fresh required PR CI must pass on the accepted revision and required main CI must pass after integration. No independent review is claimed; no review record is fabricated. Any other substantive change or different base requires a new owner decision. The exception is exhausted by publication and grants no future waiver, including for the technical implementation, other ADRs, protected files, maintenance delivery, or pending PRs. Existing branch protection, tests, and CI quarantine remain intact.

## 1. Context and objective

ASH REQUIEM is building the AR-CLV1 Windows Combat Lab, not operating a mature production service. Preserve the product contract and deterministic correctness while reducing repeated review, evidence transcription, approval waits, and idle implementation time.

ADR-0032 already enables three dependency-safe lanes and Tier L maintenance. ADR-0035 adds a narrowly authenticated solo-advisor route. ADR-0036 allows specific independently operated Windows playtest fallback. ADR-0037 permits self-review for small low-risk PRs; both required main checks on its integration passed. These remain effective until expressly superseded by an accepted, implemented decision.

Observed baseline:
- P3-F02 is READY, P3-F01 is PASS, P3-F03 and P3-F04 are PLANNED. One of three possible lanes is active.
- PR #46 (two-file SwordArc maintenance) was open for 3h 05m; PR #47 (Stage A docs) for 2h 30m; PR #50 (governance repair) for 5h 09m; PR #51 (Heavy feature) for 9h 11m. These are elapsed PR lifetimes, not measured review-only time.
- PR #52 is a draft fixing Heavy lab dummy removal; its required exact-head CI was green at the observed snapshot. PR #55 is a one-workflow repair under ADR-0040; its required checks failed with `range authorization denied: missing or ambiguous separate exact-head advisor report and owner attestation`, despite all 14 Godot groups and Windows export/launch passing. This is not a release waiver.
- Issue #48 documents a prior out-of-gate integration; owner clearance was recorded after independently verified recovery. Do not repeat that integration or discard its evidence.

References: [PR #46](https://github.com/rua-den/ash-requiem/pull/46), [#47](https://github.com/rua-den/ash-requiem/pull/47), [#50](https://github.com/rua-den/ash-requiem/pull/50), [#51](https://github.com/rua-den/ash-requiem/pull/51), [#53 / ADR-0037](https://github.com/rua-den/ash-requiem/pull/53), [#52](https://github.com/rua-den/ash-requiem/pull/52), [#55 failure](https://github.com/rua-den/ash-requiem/actions/runs/48230718028/job/148053546225), [#48 owner clearance](https://github.com/rua-den/ash-requiem/issues/48#issuecomment-7513013733).

## 2. Non-negotiable boundaries

- Keep AR-CLV1, gameplay contract, phase order, real dependency requirements, production/spike separation, state authority, licensing/provenance and path ownership intact.
- Preserve required acceptance cases, deterministic fixed-step behavior, hit/timing/input/cancel/targeting/hitstop invariants, and native 30/60/120 evidence where required. No threshold reduction, skipped required case, false human playtest, forged approval, or stale evidence.
- A BLOCKER or MAJOR that affects acceptance, correctness, scope, evidence integrity, security, legal compliance or governance prevents integration/PASS as applicable. Do not downgrade findings to meet schedules.
- Keep accepted ADRs and historical PASS tuples, receipts, failures and review records immutable. Do not retroactively apply this decision to PR #52, #55 or any already published grant.
- No force pushes to main, disabling required checks, branch-protection bypass, or owner impersonation. No authorization for gameplay or repository-admin changes in this proposal.

## 3. Proposed review routing — policy-first activation

The owner can adopt this review policy without first rewriting protected source or adding a new maintenance authorization mode. Upon the exact owner acceptance and one-time publication exception recorded above, author scope/acceptance-delta verification, accepted publication on main, and successful required main CI, the rules in sections 3 and 4 become the standing operational review policy for new work. They supersede inconsistent reviewer-role and rereview requirements in ADR-0037 and the execution/review documents only within the stated scope. Sections 5 and 6 remain future implementation proposals, not active waivers. The current protected-delivery authorization, CI, quarantine, feature evidence and state-transition rules remain fully enforced.

The existing gate schema and `scripts/governance_gate.py:validate_feature_gate` already validate the Stage A READY verdict, report presence, test inventory and zero blocking findings without requiring a distinct Stage A reviewer identity. Use the same report with an explicit SELF-REVIEW label. No validator change or skipped test is required for the initial review-policy pilot. Do not misrepresent a self-check as independent.

Classify by the full semantic effect of the diff, not its size. Mixed or uncertain risk escalates to the highest applicable tier. Every PR has a concise scope, tests, risk class and actual review result.

| Route | Eligibility | Required review |
| --- | --- | --- |
| FAST | ADR-0037 small docs/test changes preserving coverage, localized fixes restoring the documented contract, eligible Tier L presentation changes | Author full-diff SELF-REVIEW, affected tests, existing replay/visual proof where applicable, required CI |
| STANDARD | Bounded new feature within accepted contracts and path scope, no STRICT trigger | Readiness self-check, then one clean-context independent implementation review of the complete frozen diff and DoD, required feature tests and CI |
| STRICT | Protected governance/CI/release/acceptance changes, shared or authoritative combat contract changes, cross-system refactor, security, material scope change, unclear risk | Prior-base owner authority where required, independent readiness and full implementation/DoD review, required tests and CI, owner release authorization under the applicable policy |

An isolated ordinary bugfix is FAST only if it restores the existing contract and has regression coverage; authoritative gameplay changes are never FAST. Tier L is not a way to change action timing, hitboxes, embedded script or authoritative state. Preserve explicit classification and escalation in the validator and review templates where mechanically verifiable; semantic classification remains a reviewer duty.

### Readiness and implementation

For STANDARD, the author may record Stage A as SELF-REVIEW with concrete dependency, outcome, allowed/conditional/forbidden paths, non-goals, test IDs, manual validation, provenance, rollback and DoD. Keep the existing READY meaning and zero open BLOCKER/MAJOR requirement; no code before a valid readiness packet. STRICT retains independent Stage A. FAST does not invent a new feature packet for an eligible patch.

Keep logical states for truthful audit but batch their publication. Avoid a separate PR, push, or approval merely to record a state if the range validator can verify the same ordered readiness and implementation history. A READY packet must be present before its implementation commit; do not allow a final status edit to excuse earlier unready code.

After freeze and completion of mandatory local tests, run independent review and applicable CI in parallel when the trusted-delivery policy permits. Final approval binds the actual delivery head, scope and proof. A full initial review is mandatory for STANDARD/STRICT; no repeated full review for each minor follow-up if a delta review reconciles all changed paths, prior findings and affected tests to the final candidate. Escalate to full rereview on changed scope, contract, risk class, invalidated proof or uncertain impact. A review of a superseded SHA is not final approval.

MINOR findings may be tracked with owner or backlog issue and acceptance rationale without blocking merge if they do not affect any required case or DoD criterion. Resolve or explicitly disposition them before phase PASS. NOTE is not authorization.

## 4. Separate implementation throughput from feature completion

Keep the existing three-lane cap. Start any active-phase feature with PASS dependencies, a complete READY packet, disjoint owned paths and explicit owner start authority. Owner may approve a batch of lane starts in one explicit decision, but an agent must not invent the record. No shared hub may be held by more than one lane; integrate sequentially and rebase, re-freeze and retest affected lanes under ADR-0032. A pending QA lane does not freeze an otherwise eligible independent lane.

Immediate application after normal authorization, without waiting for the new policy:
- Lane 1: P3-F02 Heavy, finish its current QA/release under ADR-0036/0039/0040 and the actual PR evidence.
- Lane 2 candidate: P3-F03 Dash, dependencies P2-F02/P2-F04/P3-F01 are PASS.
- Lane 3 candidate: P3-F04 Dodge, dependencies P2-F02/P2-F06 are PASS.
- Prepare both readiness packets; inventory all shared hub claims, including `tests/test_runner.gd`, before activation. If ownership conflicts, sequence the shared-hub work; never silently broaden a lane. No automatic start or status change is authorized here.

Keep PASS distinct from implementation/merge: mandatory native and manual cases, review, DoD and verified required CI must be complete before PASS and before dependent feature starts. If partial integration is separately allowed by an existing decision, keep status truthful and do not promote or release the incomplete feature.

## 5. Protected maintenance authorization and review identity

The existing prior-base maintenance grant and historical authorization checks remain in force for this proposal and its own implementation. Bootstrap the replacement through the existing STRICT route; no candidate may authorize itself or modify the verifier to validate its own delivery.

For future grants only, implement a simpler explicitly opted-in maintenance mode:
- A standalone owner-accepted ADR binds repository, planning/authorization base, unique source, destination, exact allowed paths, objective and expiry/consumption. It may pre-authorize ordinary delivery within that reviewed scope. No wildcard grants, unbounded reuse or changes outside it.
- All protected changes still require independent review, exact candidate identity, passing tests, and required CI. A verified distinct eligible reviewer may be sufficient with prior explicit owner delegation for routine bounded maintenance; retain a separate exact-head owner decision for high-impact controls, scope deviations, or ambiguous authority.
- For solo-advisor delivery where a separate eligible GitHub reviewer cannot be authenticated, retain an actual independently produced clean-context report and one authenticated owner release record explicitly approving its exact head and report digest. Never substitute author self-review or manufacture a reviewer. A single owner record is a proposed replacement for the two-comment ceremony, not permission to omit independent review.
- Use a trusted authenticated GitHub source for the review/owner record with complete identity, body/digest, commit/tree binding, chronology, edit and dismissal metadata. Avoid double transport reads when one authoritative observation supplies the same facts; if a required property is missing, retain the existing verification route or fail closed. Recheck live authority and exact refs immediately before integration. CI may run alongside review, but release still requires a verified decision and current checks; do not certify a post-merge review.
- Preserve exact base/head/tree and real merge mapping, immutable grant identity, single-use prevention, historical compatibility, and fail-closed handling for stale, edited, duplicate, missing, forged or ambiguous records. The existing human/solo-advisor modes remain valid for previously accepted grants unchanged.

Do not generalize this mode to product acceptance or branch protection. Use one durable policy, not a succession of ad hoc exceptions. Define the exact new mode, parser, trusted record format, evidence and negative tests in the reviewed implementation before activation.

## 6. Evidence, native QA and CI

One canonical structured evidence packet should bind feature/spec, required and observed cases, product commit/tree, delivery identity, review class/findings, environment/toolchain, build and artifact digests, raw logs, manual observations, and CI run IDs. Generate existing required Markdown reports and gate JSON from it deterministically while retaining backward-compatible formats. Do not delete required historical reports or auto-mark unsupported criteria PASS. Reviewer still judges semantic and manual quality.

Run only affected checks during local iteration; run all mandatory acceptance/regressions on the frozen release candidate. Reuse immutable proof only when the exact proof inputs, product bytes, relevant dependency closure, test cases, environment and artifact identities remain unchanged and the reviewer can verify equivalence. Otherwise rerun. No arbitrary SHA retagging, report-only waiver, or reduced required matrix.

For native QA, automate reproducible Windows inputs, footage, trace comparison and artifact collection where observable acceptance permits it. Keep human-perception and physical-device criteria unless separately and explicitly replaced by an accepted decision; do not describe agent observations as human experience. Preserve original failed attempts and raw evidence.

Consolidate duplicated governance checks currently invoked by Governance and Runtime/Linux. Execute the same governance suite once for a verified snapshot; propagate its actual result to every required delivery check that depends on it. Keep canonical Godot, Windows export/launch, and required native evidence. A missing, failed, stale or unverified dependency is not green. Maintain required GitHub check identities or obtain separately reviewed owner-admin migration before changing them. Do not create unconditional-success stubs or skip checks with untrusted path filters.

For post-integration CI failure, keep the exact-SHA incident, original failure, affected closure and owner-controlled clearance. A lane-local quarantine may allow other lanes to continue only after an independently verified impact assessment demonstrates no affected shared hub, dependency, baseline, governance/security, artifact provenance or required release signal. Unknown/shared/core failures remain repository-wide pauses. No dependent feature PASS or integration against an unverified shared baseline.

## 7. Implementation sequence and bounded scope

This section is a rollout plan, NOT an authorization grant. The exact file list and current base must be reviewed before any protected delivery; no automatic edit of all listed files.

A. **Policy-first pilot:** Activate only sections 3 and 4 through the accepted standalone policy decision described above. For the next eligible STANDARD feature, use the existing readiness report, gate JSON, full independent implementation review, mandatory tests and CI. Do not modify protected files, status or gameplay as part of the policy publication. Compare its actual review cycle with the baseline. If a specific current gate rejects this path, report the exact conflict and keep that gate until a reviewed protected change resolves it; do not bypass it.

A2. Documentation alignment after the pilot: align `AGENTS.md`, `docs/REVIEW_PROTOCOL.md`, `docs/EXECUTION_PROTOCOL.md`, `docs/FEATURE_WORKFLOW.md`, `docs/GOVERNANCE_ENFORCEMENT.md` and the affected validator/tests and repository skill adapters. Implement FAST/STANDARD/STRICT routing, readiness self-review for STANDARD, delta review and parallel review/CI where allowed. Preserve identical canonical/adaptor skill bytes. Keep existing authorization modes unchanged in this tranche.

B. Authorization simplification: implement the new future-only maintenance mode in `scripts/governance_history.py` and its regression tests, update governance/review/release documents and paired release skill. No old grant reinterpretation. Test trusted hosted delivery under real required CI and preserve pre-existing checks until activation.

C. Evidence/CI automation: update `scripts/governance_gate.py`, `scripts/run_checks.py`, affected templates, regression tests, exact workflow files, and paired skill adapters only as needed. Generate proof from one packet; remove duplicate CI work without losing signal. Add the independently assessed lane-local quarantine protocol and test its fail-closed cases.

Prefer one coherent reviewed delivery per independently testable tranche rather than a large unreviewable rewrite. The owner may authorize a single bounded maintenance grant for a coherent tranche under the current rules; new grants remain necessary wherever the current policy demands them. Do not let the draft itself become an accepted maintenance grant in the same commit as protected changes.

## 8. Acceptance and rollout tests

| ID | Required verification |
| --- | --- |
| H2-01 | FAST accepts eligible self-review with current CI; rejects mixed scope, changed authoritative data, weakened tests, protected path and missing required Tier L proof. |
| H2-02 | STANDARD permits complete self-reviewed readiness and one independent implementation review; rejects unready code, missing case, stale final approval and unresolved BLOCKER/MAJOR. STRICT escalation cannot be downgraded by file count. |
| H2-03 | Delta review preserves prior findings and reconciles full final scope; changed product/test inputs require fresh affected proof; material drift requires full review and appropriate owner authority. |
| H2-04 | Three dependency-safe disjoint lanes may proceed; overlapping hubs, unapproved lane starts, failed dependencies, early future phase, and cross-lane writes fail. |
| H2-05 | New maintenance mode allows only future exact accepted grants; negative tests cover wrong actor, missing independent review, wrong ref/tree/path, edited/late/dismissed/duplicate records, unavailable trusted data, consumed grant and self-authorized verifier. Preserve old grant fixtures and receipts. |
| H2-06 | Canonical packet generates valid required reports and gate; missing/failed/manual cases, stale artifact, fake human claim, and historical mutation are rejected. |
| H2-07 | Required CI signals retain true dependencies and exact identity; governance suite executes once per snapshot without false green; failed/missing dependency fails delivery. Verify actual Linux/Godot and Windows export/launch. |
| H2-08 | Local quarantine permits only independently proven disjoint continuation; shared/unknown cause blocks repository; recovery preserves history and requires owner clearance. |
| H2-09 | Full existing governance regression suite and all current Godot groups, convention, import and Windows bootstrap pass. No gameplay, status or historical evidence changes in harness-only delivery. Validate every changed range using the existing base checker before activating new behavior. |

Collect baseline and after metrics for a small PR, a normal feature and a protected delivery: elapsed time from ready/freeze to merge, time waiting for reviewer/owner, CI minutes, number of review rounds, and manual evidence files. Target at least 50% less review waiting/repeated work and 50% fewer manual evidence entries; targets, not guaranteed improvements. Quality and required proof coverage must not decline.

## 9. Activation, rollback and current work

The exact owner decision above accepts the proposal at `7dfcc6f39317a9ad0b3c5736a396012bc5089669` and waives independent review solely for this one policy publication. The initial policy decision is an ordinary standalone ADR, not a maintenance grant. The author verifies that the final diff is limited to this ADR and the delta from the accepted proposal is limited to recording acceptance and its activation conditions. Recheck live base/head and fresh required PR CI before merge. If the base changes, obtain renewed explicit owner authority. Publish only after both required PR workflows pass, then verify both required main workflows. Only then may sections 3 and 4 be used for eligible new work. Do not merge a PROPOSED revision, bypass branch protection, or treat this policy decision as path authorization.

Protected documentation alignment and the later technical implementation remain STRICT. Before changing any protected path, obtain a separate accepted prior-base grant with the exact scoped paths and delivery mode; validate its registration and follow the existing independent review, attestation and required PR/main CI. The new maintenance mode, evidence/CI automation and quarantine changes activate only after their own verified implementation and main CI. Older grants and pending PRs retain their original authority; no retroactive waiver. If rollout fails, stop and use the existing scoped recovery process with an owner-approved new decision; never delete history, fake green status or bypass required checks.

Until then, use ADR-0037 wherever it already applies, prepare Dash and Dodge readiness without changing their state, and finish P3-F02 under its current requirements. This proposal does not resolve PR #55 or declare P3-F02 PASS.
