# CI-48 governance repair evidence

## 1. Identity and scope

- **Incident:** [#48](https://github.com/rua-den/ash-requiem/issues/48)
- **Prior adverse review:** [PR #49 review](https://github.com/rua-den/ash-requiem/pull/49#issuecomment-7504758480)
- **Authorization:** `docs/decisions/ADR-0035-ci48-governance-repair.md`
- **Authorization planning base:** `227bd002d3e90b2b9427c182f308f30e1f394735`
- **Authorization base:** `a577ee904570198f27e56fadc7fdd93861d133da`
- **Candidate source:** `refs/heads/codex/ci48-governance-repair`
- **Recovery delivery:** [PR #50](https://github.com/rua-den/ash-requiem/pull/50)
- **Scope:** the nine paths named by ADR-0035, one atomic maintenance candidate

## 2. Historical reproductions

The independent review reproduced four MAJOR findings against the preserved ADR-0032 bytes: a lane could claim another lane's spec/evidence, ineligible maintenance paths leaked into lane ownership, shared-ledger-only changes could move multiple feature entries, and plain `Status` was rejected for new ADRs. The original direct integration `b08debfa0ff590c81755bf841f55af72d377ef0e` remains historical evidence, including its missing-PR range failures and the original minor trailing-blank-line observation. [Original Governance failure](https://github.com/rua-den/ash-requiem/actions/runs/47879909606/attempts/1) · [Original Runtime and Windows failure](https://github.com/rua-den/ash-requiem/actions/runs/47879909303/attempts/1)

## 3. Repair contract

The candidate adds reserved spec/evidence ownership checks, filters restricted grants through the actual authorization result, rejects multi-feature ledger bookkeeping, accepts plain and bold `Status`/`Decision` forms only for ADR-0032 and later, and implements the explicitly authorized ADR-0035 solo-advisor bootstrap/future opt-in. Historical ADR semantics, protected-path checks, one-use source/base rules, CI and review-integrity gates remain enforced. The two release-gate Skill files remain byte-identical.

## 4. Test contract

Focused regressions cover explicit and glob claims over another feature's reserved paths, legitimate own evidence, eligible versus stale/wrong-base maintenance grants, mixed-lane refusal, one-entry versus split two-entry ledger updates, all four new ADR formatting combinations, unchanged historical controls, solo-advisor positive binding and denial cases, and Skill byte parity. Run `python -m unittest discover -s scripts -p 'test_governance*.py' -v` and `python scripts/validate_project.py --all` on the frozen candidate.

## 5. Post-freeze append-only receipt

This report is frozen with the candidate. Post-freeze candidate, review, owner, hosted-CI and integration receipts belong in the PR and #48 records, bound to immutable candidate/report blobs; this frozen report is not amended with evidence about its own hosted runs.
