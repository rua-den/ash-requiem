# P0-F05 Test Report

- **Feature:** P0-F05 — Provenance enforcement hardening
- **Candidate:** `4d7b38ba9ed16328ee1eecba17f09e8f6f0e857f`
- **READY/ADR base:** `27d972ab7cc85d6e0035c39e9db77bd5dd1557f9`
- **Report status:** PASS
- **Date:** 2026-12-02
- **Builder:** OpenAI GPT-5.6 Sol
- **Hosted QA run:** https://github.com/rua-den/ash-requiem/actions/runs/46885098475

## Final candidate baseline

Candidate `4d7b38ba9ed16328ee1eecba17f09e8f6f0e857f` is the only accepted product candidate. Every earlier P0-F05 candidate is superseded.

Product Governance run [46884901849](https://github.com/rua-den/ash-requiem/actions/runs/46884901849) passed on this exact SHA with:

- canonical governance validation PASS;
- **35 Python governance/provenance regression tests PASS**;
- all cold-review regression additions PASS.

The subsequent documentation-only refreeze head also passed Governance in run [46885092076](https://github.com/rua-den/ash-requiem/actions/runs/46885092076).

## Hosted provenance proof

QA revision `17d77769431061bd63f048300a8bf6a7127fd126` pins exact candidate `4d7b38ba9ed16328ee1eecba17f09e8f6f0e857f`. Run [46885098475](https://github.com/rua-den/ash-requiem/actions/runs/46885098475) produced the required split result:

- `clean-candidate`: **SUCCESS**;
- `isolated-negative-controls`: **FAILURE by design**, after all assertions passed and `AR_P0_F05_NEGATIVE_VERIFIED` was emitted;
- clean artifact: `p0-f05-clean-46885098475`, id `15605910297`;
- negative artifact: `p0-f05-negative-46885098475`, id `15605531473`;
- T10 artifact: `p0-f05-t10-46885098475`, id `15604173327`;
- exact checkout artifact: `p0-f05-candidate-46885098475`, id `15605541483`.

The aggregate workflow conclusion is red only because the authorized negative job intentionally exits 1 after its marker. A setup/assertion mismatch exits 2 and cannot qualify.

### Positive controls

- clean candidate governance PASS;
- approved synthetic intake PASS;
- repaired staged manifest+ledger+notice state PASS;
- clean approved commit range PASS;
- index remains independent of unstaged worktree deletion/type mutation;
- exact frozen candidate checkout retained as an artifact.

### Fail-closed negative controls

Verified rejection families include:

- missing/unknown license and missing proof;
- MIT notice obligation cannot be suppressed;
- notice section without actual notice text;
- invalid source reference and non-explicit attribution treatment;
- obvious unpinned source version;
- local proof symlink and provenance metadata symlink;
- malformed project-owned record and missing bootstrap ledger binding;
- NC/ND/review-required licenses;
- unregistered asset/source;
- source-header, ledger and notice mismatch;
- duplicate/malformed IDs/records;
- path traversal, scoped symlink and tracked ignored source;
- stale staged snapshot;
- unsafe intermediate commit despite later removal;
- unstaged working-tree deletion/type mutation versus unchanged index;
- inactive record whose file remains present.

Each case produced its declared `PROV_*` diagnostic set.

## Strict T10 — affected regressions

The clean job downloaded the official Godot 4.7.2 Linux archive and SHA-512 list, verified the archive, and confirmed exact version:

`4.7.2.stable.official.ed1daf0bf`

It then used writable isolated HOME/XDG directories and ran the exact frozen candidate:

- `python scripts/validate_project.py --all --json` — PASS;
- `python scripts/validate_project.py --base-ref 27d972ab7cc85d6e0035c39e9db77bd5dd1557f9 --json` — PASS;
- `python scripts/run_checks.py --all --require-godot` — PASS;
- Python suite — **35 tests PASS**;
- P0-F04 default harness — `AR_TEST_SUMMARY` with `failed:0`, `passed:1`, `status:"PASS"`;
- bounded P0-F02 bootstrap — both `ASH_REQUIEM_BOOTSTRAP_READY` and `ASH_REQUIEM_BOOTSTRAP_FRAME_READY`;
- P0-F03 direct convention validator — T01 through T07 PASS plus `AR_P0_F03_AUTOMATED_SUMMARY PASS cases=7`.

The Godot-specific logs were explicitly scanned for literal `ERROR:` or `WARNING:`; none were present. GitHub action runtime emitted unrelated Node deprecation notices outside the Godot logs and they are not Godot diagnostics.

## Required case matrix

| Case | Result | Final evidence |
| --- | --- | --- |
| P0-F05-T01 | PASS | Exact candidate clean governance, project-owned baseline and product Governance 46884901849. |
| P0-F05-T02 | PASS | Canonical approved MIT-compatible source + permitted asset disposable intake. |
| P0-F05-T03 | PASS | Missing/unknown license, missing proof, invalid source/proof metadata fail closed. |
| P0-F05-T04 | PASS | NC/ND rejected; review-required license rejected without an approval route. |
| P0-F05-T05 | PASS | Unregistered material and header/ledger/notice mismatches rejected. |
| P0-F05-T06 | PASS | Duplicate/malformed/path/symlink/ignored-path and metadata-mode controls rejected. |
| P0-F05-T07 | PASS | Staged snapshot isolation, clean repair, unsafe historical range and clean range all behave correctly. |
| P0-F05-T08 | PASS | Inactive-present rejects, clean removal passes, unsafe earlier snapshot remains detectable. |
| P0-F05-T09 | PASS | Same pinned SHA has clean hosted success and marker-verified expected-red job. |
| P0-F05-T10 | PASS | Protected-path audit plus P0-F02/P0-F03/P0-F04 regressions on verified Godot 4.7.2, zero Godot ERROR/WARNING. |

**Passed case IDs:** P0-F05-T01, P0-F05-T02, P0-F05-T03, P0-F05-T04, P0-F05-T05, P0-F05-T06, P0-F05-T07, P0-F05-T08, P0-F05-T09, P0-F05-T10.

## Fix/retest history

1. QA corrected an over-specified duplicate expectation.
2. Staged positive repair was made atomic across manifest/ledger/notice.
3. @milo identified worktree/index presence/type coupling; it was fixed and separately proven.
4. Record-contract review tightened source references and explicit rights/attribution treatment.
5. Fresh cold review invalidated the then-current candidate after reproducing additional fail-closed gaps: project-owned metadata, metadata/proof symlinks, notice suppression/empty notice text, manifest-ID prefix collision, unpinned version metadata and incomplete/conflicting ledger fields.
6. Candidate `4d7b38ba9ed16328ee1eecba17f09e8f6f0e857f` fixed all reproduced findings. Local regression/QA and hosted Product Governance + complete QA/T10 were rerun from scratch.

No superseded candidate evidence is used for final PASS.
