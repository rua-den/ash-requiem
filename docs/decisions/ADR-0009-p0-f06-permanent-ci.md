# ADR-0009 — Authorize P0-F06 permanent CI and isolated failure proof

- **Status:** ACCEPTED
- **Date:** 2026-12-02
- **Owner/authority:** repository owner
- **Feature/phase:** P0-F06 / P0
- **Authorized feature:** P0-F06
- **Authorized paths:** `.github/workflows/p0-f02-bootstrap.yml`, `.github/workflows/p0-f06-ci.yml`, `.github/workflows/p0-f06-ci-qa.yml`, `docs/EXECUTION_PROTOCOL.md`
- **Supersedes:** none
- **Superseded by:** none

## Context

P0-F06 is the final P0 feature. The catalog requires permanent CI jobs for governance, headless import/tests and Windows development export smoke, retained artifacts, documented local equivalents, and hosted proof that a controlled failing test actually blocks CI.

At baseline `517b99a10122669909d1a1a977d0cfb12a33b5a1`:

- `.github/workflows/governance.yml` is already permanent and runs on pull requests and main pushes, but intentionally stops at governance/Python checks.
- `.github/workflows/p0-f02-bootstrap.yml` is a historical P0-F02 workflow with path-filtered main pushes. It proves bootstrap/export behavior but does not run on every PR/main candidate and does not represent the final minimum CI contract.
- P0-F04 already provides the controlled `AR_TEST_INCLUDE_FAILURE=1` harness fixture; P0-F06 can reuse it without changing tests or `run_checks.py`.
- P0-F05 demonstrated branch-only QA publication and exact-SHA proof without merging QA workflow files into product history.

All workflow files and `docs/EXECUTION_PROTOCOL.md` are protected after P0-F01, so an accepted ADR must exist in the implementation base.

## Options considered

### 1. Add one permanent P0-F06 runtime/build workflow, retain Governance separately, retire P0-F02 workflow

Preferred.

- Existing Governance remains the dedicated protected-range/policy check. On PRs its normal merge-ref semantics are retained; exact product-head identity is owned by the new P0-F06 runtime/build workflow.
- New permanent P0-F06 workflow runs on every PR and main push with no path filter.
- Its Linux job runs the canonical full local wrapper plus bounded bootstrap/P0-F03 regressions on verified Godot.
- Its Windows job verifies the official editor/templates, exports the development build and launches it externally.
- The old path-filtered P0-F02 workflow is removed to avoid duplicated historical CI.
- A separate QA-only workflow proves the controlled failure and never enters main.

### 2. Expand the existing P0-F02 workflow in place

Rejected. It would keep a historical feature-specific name/contract for the final project CI and make provenance of P0-F02 evidence versus P0-F06 ownership ambiguous.

### 3. Fold everything into `governance.yml`

Rejected. Governance is a fast protected-policy check. Coupling Windows export/download latency to that workflow weakens separation of responsibilities and makes the governance signal less focused.

### 4. Put an expected-red job permanently in main CI

Rejected. The catalog requires proof that a controlled failure blocks CI, not a permanently red/conditional delivery job. Negative proof belongs on an isolated QA ref.

## Decision

Authorize P0-F06 to:

1. add `.github/workflows/p0-f06-ci.yml` as the permanent runtime/build CI;
2. delete `.github/workflows/p0-f02-bootstrap.yml` after its relevant behavior is absorbed;
3. add `.github/workflows/p0-f06-ci-qa.yml` only on branch `qa/p0-f06-ci` for controlled-failure proof; it must never enter the product branch or main;
4. update only the P0-F06/local-CI section of `docs/EXECUTION_PROTOCOL.md` so local commands and hosted jobs have one durable equivalence contract.

The existing `.github/workflows/governance.yml` is explicitly **not** authorized for modification by this ADR and must remain green and unchanged.

## Permanent CI contract

### Linux headless job

- Trigger on every pull request and push to `main`, plus manual dispatch after the workflow exists on the default branch.
- Pre-merge proof comes from the `pull_request` event; it must not depend on `workflow_dispatch`, which is only available once the workflow exists on the default branch.
- Checkout and verify `github.event.pull_request.head.sha` for PRs (falling back to `github.sha` for push/dispatch) rather than relying on the synthetic PR merge ref that GitHub uses by default.
- Fetch full history so the accepted base/range can be validated.
- Use official GitHub checkout/setup-python/artifact actions only.
- Download official Godot `4.7.2-stable`, verify against the official SHA-512 list and confirm exact version `4.7.2.stable.official.ed1daf0bf`.
- Use writable isolated HOME/XDG paths.
- Run canonical `python scripts/run_checks.py --all --require-godot`, with `--base-ref` when a usable PR/push base exists.
- Reproduce bounded bootstrap and P0-F03 convention regression markers.
- Fail on any literal Godot `ERROR:` or `WARNING:` in captured Godot logs.
- Retain bounded logs for 3 days.

### Windows development-export job

- Run on every pull request and push to `main`, plus manual dispatch.
- Checkout and verify the same product target SHA.
- Download and checksum-verify the official Windows editor and matching export templates.
- Confirm exact engine version.
- Clean-import, export the existing `Windows Development` preset and launch the exported build outside the editor.
- Require both bootstrap READY markers and no Godot `ERROR:` or `WARNING:`.
- Retain the development build and logs for 3 days.

### Security/permissions

- Job token is `contents: read` only.
- No repository secrets are required.
- No third-party marketplace actions are added; official GitHub actions and direct official Godot release downloads only.
- Downloaded tools/templates remain runner-only and are never committed.

## Controlled-failure proof

Authorize `.github/workflows/p0-f06-ci-qa.yml` only on `qa/p0-f06-ci`.

It must:

- seed from the accepted P0-F06 READY base;
- pin one full frozen P0-F06 product candidate SHA;
- verify QA before→after range and product checkout SHA;
- use the same verified Godot version as permanent CI;
- run the canonical wrapper with step-local `AR_TEST_INCLUDE_FAILURE=1`;
- require governance/Python/import stages to pass;
- require wrapper exit 1 specifically because `AR_TEST_SUMMARY` contains:
  - `deterministic_smoke` PASS;
  - `intentional_failure` FAIL;
  - exactly `intentional_failure_sentinel` / `expected 7, observed 6`;
- emit `AR_P0_F06_NEGATIVE_VERIFIED` only after exact verification, then propagate exit 1;
- exit 2 without the marker on setup, mismatch, timeout, wrong failure or accidental success;
- retain the negative log for 3 days.

The aggregate QA run may be red by design. Required product PR/main workflows must be green separately.

## Publication order

1. Finish P0-F06 spec/gate/readiness review with this ADR still proposed.
2. Owner accepts ADR-0009 and designates `rua-den` as the QA workflow publisher.
3. Land the accepted ADR + READY packet as a documentation-only base and require Governance PASS.
4. Seed `qa/p0-f06-ci` at that READY base.
5. Implement the product candidate only in authorized product paths, freeze it and make it reachable on a candidate ref.
6. Publish the isolated QA workflow as a fast-forward from the accepted READY base, pinning the exact candidate.
7. Require permanent CI green on the product PR and verified expected-red QA proof.
8. Complete review/DoD, then merge with a merge commit that preserves the frozen candidate SHA and authorization history; do not squash or rebase the evidence-bound candidate. Require permanent CI + Governance green on main.

## Rollback

If the new permanent CI is flaky, unsafe or incomplete before delivery, keep P0-F06 non-PASS and repair/revert the candidate under this accepted authorization. Do not restore the legacy P0-F02 workflow as a silent fallback after P0-F06 PASS; any post-PASS CI redesign requires a new feature/ADR.

## Owner acceptance

- Decision: ACCEPTED
- Accepted by: repository owner
- Date: 2026-12-02 ICT
- Reference: owner instruction in the P0-F06 session: “mày làm luôn phần nó đi rồi làm tiếp”, following the already-published ADR-0009 readiness design and request to continue without waiting for @milo.
- QA workflow publisher: `rua-den`
- Scope note: acceptance applies only to the exact authorized paths and permanent/QA separation recorded in this ADR.
