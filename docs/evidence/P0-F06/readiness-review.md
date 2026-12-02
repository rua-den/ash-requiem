# P0-F06 Readiness Review

- **Feature:** P0-F06 — CI and Windows export smoke
- **Review stage:** READINESS
- **Review type:** SELF-REVIEW / Advisor cold review (owner explicitly requested continuation without waiting for @milo)
- **Baseline:** `517b99a10122669909d1a1a977d0cfb12a33b5a1`
- **Date:** 2026-12-02 ICT
- **Catalog dependency:** P0-F02, P0-F04, P0-F05 — all PASS
- **Spec:** `docs/features/P0-F06-ci-and-windows-export-smoke.md`
- **ADR:** ADR-0009 ACCEPTED

## Readiness question

Is P0-F06 bounded tightly enough to turn the already-proven P0 tools into permanent PR/main CI, prove a controlled failure, retire historical duplicate CI, and document local equivalents without starting gameplay, changing project settings, weakening Governance, or introducing external project material?

## Baseline findings

At `517b99a10122669909d1a1a977d0cfb12a33b5a1`:

- main Governance run `46885918230` is PASS;
- only two product workflows exist: `governance.yml` and path-filtered `p0-f02-bootstrap.yml`;
- recent main commits generally run only Governance because the historical bootstrap workflow is path-filtered;
- P0-F04 intentional failure fixture already exists and is opt-in through `AR_TEST_INCLUDE_FAILURE=1`;
- P0-F05 final strict T10 demonstrated the official Godot 4.7.2 runtime and writable HOME/XDG approach without Godot errors/warnings.

## Scope/readiness audit

- Dependencies: **PASS**.
- Catalog outcome and PASS condition: **fully mapped**.
- Product workflow ownership: **explicit**.
- Permanent versus QA-only history: **separated**.
- Exact protected paths: **declared in ADR-0009**.
- Existing Governance: **explicitly unchanged**; its PR run intentionally validates GitHub's merge ref, complementary to exact-head validation in P0-F06 CI.
- Engine/version/download integrity: **locked**.
- PR/main target-SHA semantics: **defined**; PR jobs explicitly checkout `github.event.pull_request.head.sha`, while GitHub's default `pull_request` `GITHUB_SHA` is the synthetic merge ref.
- Linux and Windows jobs: **defined**.
- Artifact retention: **3 days, bounded**.
- Local equivalents: **defined and assigned to Execution Protocol**.
- Negative proof: **exact fixture, expected JSON/assertion, marker and exit behavior defined**.
- Stable tests: **P0-F06-T01 through T08**.
- Operational validation: **defined**.
- Rollback: **defined**.
- Pre-merge manual dispatch dependency: **absent**; new-workflow proof is via the PR event because `workflow_dispatch` is only usable after the workflow exists on the default branch.
- Candidate-preserving delivery: **required merge commit; squash/rebase forbidden for the evidence-bound candidate**.
- P1 implementation: **explicitly forbidden**.

## Findings

### P0-F06-R01 — protected CI authorization

- **Severity:** MAJOR
- **Stage:** READINESS
- **Area:** scope / governance
- **Location:** ADR-0009
- **Resolution:** owner explicitly instructed the agent to take over the @milo review and continue with the already-published ADR-0009 design. ADR-0009 is now ACCEPTED for only the listed paths; `rua-den` is the QA publisher.
- **Status:** VERIFIED

### P0-F06-R02 — reviewer independence

- **Severity:** NOTE
- **Stage:** READINESS
- **Area:** review
- **Resolution:** preferred independent @milo review did not arrive. The owner explicitly asked the current agent to perform that review and continue. The replacement review is therefore labeled SELF-REVIEW rather than misrepresented as independent.
- **Status:** CLOSED NOTE

### Cold-review result

The second pass specifically challenged PR merge-ref versus exact-head semantics, manual-dispatch availability for a new workflow, merge strategy/candidate identity, removal of the P0-F02 historical workflow, failure-marker false positives, artifact/security scope and product-versus-QA history. The packet was tightened so:

- unchanged Governance owns merge-ref/policy integration;
- P0-F06 CI owns exact PR-head identity and main-push identity;
- pre-merge proof uses the PR event, not workflow dispatch;
- the evidence-bound candidate must be delivered by merge commit, never squash/rebase;
- expected-red proof is isolated and marker-gated.

No additional BLOCKER or MAJOR remains.

## Open counts

- BLOCKER: 0
- MAJOR: 0
- MINOR: 0
- NOTE: 0

## Readiness verdict

**READY**

The packet is dependency-safe, scope-locked, testable, rollback-defined, and protected-path authorization is owner-accepted. Implementation may begin only after this accepted READY packet is present in the implementation base and Governance is green.

## Exact next legal action

Land this documentation-only READY base, verify Governance PASS, seed `qa/p0-f06-ci` from that base, then implement only ADR-0009-authorized paths.
