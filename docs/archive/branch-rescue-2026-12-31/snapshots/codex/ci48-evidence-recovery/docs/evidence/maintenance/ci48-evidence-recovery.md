# CI incident 48 recovery evidence

## Integration and failure

- Repository: `rua-den/ash-requiem` (ID `1479629739`).
- Incident: [#48](https://github.com/rua-den/ash-requiem/issues/48).
- Original sole parent: `58e5c12bff3c0a54d55de58e3861fb048f253604`. Both required push workflows passed at this checkpoint. [Governance](https://github.com/rua-den/ash-requiem/actions/runs/47854335732) · [Runtime and Windows](https://github.com/rua-den/ash-requiem/actions/runs/47854335632).
- Original candidate and integrated SHA: `b08debfa0ff590c81755bf841f55af72d377ef0e`. Tree: `78395ab59611e338502d8bf31839c72de9d5f3cf`. The direct fast-forward preserved the candidate SHA and tree and bypassed the authorized PR route.
- Retired source: `refs/heads/codex/governance-parallel-lanes-impl`. At the recovery checkpoint it still pointed at the original integration. The all-state PR search found no delivery PR. The record has no qualifying exact-head independent GitHub approval, separate pre-merge owner attestation, post-attestation PR CI, preserving merge commit or valid delivery receipt for this source.
- Both failing jobs reported `range authorization denied: missing or ambiguous single-use PR; source must never be reused`. The Windows export and launch job passed in the original Runtime and Windows run. Preserve the two original failed run conclusions. [Governance failure](https://github.com/rua-den/ash-requiem/actions/runs/47879909606/job/146841523661) · [Linux failure](https://github.com/rua-den/ash-requiem/actions/runs/47879909303/job/146841524065) · [Windows job](https://github.com/rua-den/ash-requiem/actions/runs/47879909303/job/146841523426).
- The next push, `70c446f1dd0a18dd4ce3e6662aa87e81824c7694`, added the ADR-0033 proposal. Its green checks cover that push range. [Governance](https://github.com/rua-den/ash-requiem/actions/runs/47882944367) · [Runtime and Windows](https://github.com/rua-den/ash-requiem/actions/runs/47882944621).

## Original path and byte audit

The original diff had exactly the 17 paths listed in the [ADR-0032 authorization](https://github.com/rua-den/ash-requiem/blob/58e5c12bff3c0a54d55de58e3861fb048f253604/docs/decisions/ADR-0032-parallel-lanes-and-risk-tiers.md). The comparison of authorized and actual path sets found zero differences.

| Area | Changed paths |
| --- | --- |
| Agent and canonical process documents | `AGENTS.md`, `CLAUDE.md`, `docs/CODEX_PROJECT_INSTRUCTION.md`, `docs/EXECUTION_PROTOCOL.md`, `docs/FEATURE_WORKFLOW.md`, `docs/GOVERNANCE_ENFORCEMENT.md`, `docs/INDEX.md`, `docs/REVIEW_PROTOCOL.md` |
| Lane state and templates | `docs/PROJECT_STATUS.json`, `docs/templates/FEATURE_GATE.json`, `docs/templates/FEATURE_SPEC.md` |
| Validator and regressions | `scripts/governance_config.py`, `scripts/governance_gate.py`, `scripts/governance_history.py`, `scripts/governance_status.py`, `scripts/test_governance.py`, `scripts/test_governance_hardening.py` |

The implementation did not touch gameplay, test scenarios, bootstrap, spikes, project settings or workflows. `git diff --name-status b08debf..227bd00` showed exactly the addition of the ADR-0033 proposal and the accepted ADR-0034. This leaves the original 17-path delivery bytes unchanged at the recovery base. The original range has a trailing blank line in `docs/GOVERNANCE_ENFORCEMENT.md` reported by `git diff --check`. This evidence-only delivery retains the original bytes.

## Recovery authority and proof

- Accepted publication: [`227bd002d3e90b2b9427c182f308f30e1f394735`](https://github.com/rua-den/ash-requiem/commit/227bd002d3e90b2b9427c182f308f30e1f394735), tested tree `39c55fda43da478acf1964dcb6e10be814a60324`, ADR blob `9d3d95ad5630b1b52561d454b914c130c187a13e`, sole parent `70c446f1dd0a18dd4ce3e6662aa87e81824c7694`. The publication adds the accepted ADR alone. [Owner decision](https://github.com/rua-den/ash-requiem/issues/48#issuecomment-7504583158) · [Publication Governance](https://github.com/rua-den/ash-requiem/actions/runs/47978093531) · [Publication Runtime and Windows](https://github.com/rua-den/ash-requiem/actions/runs/47978093542).
- The proposal rehearsal passed the publication push, exact PR head, synthetic merge and integration push fixtures. The validator rejected the forced and stale-base push fixtures. Disposable checks also rejected modifications to an accepted ADR and unauthorized changes to a protected path. These are local fixtures, separate from real GitHub results.
- This report is the sole allowed path. The original governance and gameplay bytes, validators, workflows, feature status and gates are preserved. The frozen candidate identity, strict local checks, lane and hub-claim regression results, Windows evidence, independent review, exact owner approval and required post-approval CI belong in the recovery PR and #48 after freeze so the reviewed report blob stays fixed.
- The dependent path from P3-F02 through P3-F08 and phases P4–P7 remains paused with ordinary work until the owner accepts the recovery receipt. P3-F02's historical READY entry and the earlier phase PASS entries remain intact. Recovery of #48 supplies no Heavy feature test or release verdict.
