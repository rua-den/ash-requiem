# P0-F05 — Provenance enforcement hardening

- **Phase:** P0
- **Status:** PASS
- **Planning baseline:** `b95a304d9ade45bf1b170d7853f07003fe2d6c16`
- **Formal dependency:** P0-F01 PASS
- **Available verification baseline:** P0-F02, P0-F03 and P0-F04 PASS. Their existing checks are regression inputs.
- **Referenced ADRs:** ADR-0001 and ADR-0004. [ADR-0008](../decisions/ADR-0008-p0-f05-provenance-validator-and-qa.md) is ACCEPTED.
- **Gate:** [P0-F05 gate](../evidence/P0-F05/gate.json)
- **Readiness review:** [Draft assessment and baseline probes](../evidence/P0-F05/readiness-review.md)
- **Builder:** OpenAI GPT-5.6 Sol
- **Reviewer:** Advisor self-review against canonical governance and ADR-0007 precedent; explicitly not an independent external reviewer.
- **Updated:** 2026-12-02 ICT

## 1. Outcome and catalog contract

The existing governance entry points accept the documented project-owned bootstrap and reject unsafe asset or source intake on the tree they validate. The result is observable through exit status and specific diagnostics in the existing JSON report. The catalog requires missing license metadata to be rejected locally and in CI and the project-owned primitive to pass. The existing manifest, ledger, notice and [Third-Party Policy](../THIRD_PARTY_POLICY.md) remain the authorities for data and policy. Mechanical agreement is evidence for review. The checker cannot establish authorship, interpret custom terms or grant legal approval.

## 2. Definition of Ready

- [x] P0-F01 PASS. Working Godot/bootstrap, conventions and local harness regressions are available.
- [x] Baseline gaps were reproduced using a disposable synthetic tree.
- [x] Proposed path contract, snapshot rules, proof matrix, provenance boundaries and next-feature handoff are recorded.
- [x] Owner accepted ADR-0008 for the exact protected paths and designated `rua-den` as workflow-write publisher for the isolated QA ref.
- [x] Final readiness review closes remaining findings and synchronizes this spec, gate and status to READY.

## 3. Scope Contract

| Path | Class | Bounded purpose |
| --- | --- | --- |
| `scripts/validate_project.py` | Protected, requires ADR-0008 | Route existing `--all`, `--staged` and `--base-ref` to the correct provenance snapshot. Keep CLI and exit/JSON contracts. |
| `scripts/governance_status.py` | Protected, requires ADR-0008 | Retire the old disk-only asset scan after the canonical command uses the hardened check. Scope is limited to the provenance handoff. |
| `scripts/governance_history.py` | Protected, requires ADR-0008 | Invoke provenance in the existing commit walk against matching ref contents. Keep the unrelated status, protected-path and commit policies. |
| `scripts/governance_provenance.py` | Protected, requires ADR-0008 | One standard-library module for provenance rules and snapshot I/O. |
| `scripts/test_governance.py` | Protected, requires ADR-0008 | Migrate the existing asset-rejection regression to the hardened check without weakening its assertions. |
| `scripts/test_governance_provenance.py` | Protected, requires ADR-0008 | Focused regressions and the disposable negative CI driver, discovered by the existing suite. |
| `docs/asset_manifest.csv`, `docs/provenance.md` | Allowed metadata | Register the real project-owned baseline and document the active intake record format. Keep the CSV schema and historical research records. |
| `THIRD_PARTY_NOTICES.md` | Conditional metadata | Machine-readable record convention only if needed. The product contains no new import and keeps its research-only notice text. |
| `docs/features/P0-F05-provenance-enforcement.md`, `docs/evidence/P0-F05/`, `docs/PROJECT_STATUS.json` | Allowed documentation and evidence | Feature-local readiness, tests, operational proof, review, gate and status. |
| `docs/features/P0-F06-ci-and-windows-export-smoke.md` | Conditional closure | New minimal catalog-based BLOCKED stub if no existing spec. No P0-F06 implementation or gate in this closure. |
| `.github/workflows/p0-f05-provenance-qa.yml` | Protected, QA-only under ADR-0008 | One temporary two-job workflow, only on `qa/p0-f05-provenance`. |

Budget one checker module, one focused test/proof module, one QA workflow and feature-local records. Existing `scripts/run_checks.py`, hooks, governance policy, protected policy documents, permanent workflows, Godot settings, scenes, exports, prior fixture code and gameplay are outside this scope. No new media, external code, license exceptions, source acquisition UI, license scanner service, or permanent CI from P0-F06. Synthetic fixtures are generated in isolated temporary repositories and never tracked as imported product files.

## 4. Snapshot and enforcement design

1. **Working tree.** `--all` checks tracked paths plus non-ignored additions. An archive without Git metadata can use the existing full-tree entry point by checking present regular files and excluding known generated directories. Index and history modes require Git and fail if the selected snapshot cannot be read. The Git inventory uses NUL-separated paths and must include tracked scanned material even inside an ordinarily ignored directory.
2. **Index.** `--staged` reads provenance inputs and source/asset evidence from the index. An unstaged manifest, ledger, notice or header repair cannot make an invalid staged snapshot pass. Existing status/history behavior outside provenance is unchanged.
3. **Range.** Hook the provenance check into the existing per-commit walk. A post-activation commit with unsafe material fails even if a later commit removes it. Activate in the same first product commit that ships the checker and registers the pre-existing project-owned baseline. Document the prior historical boundary so older pre-feature snapshots do not require retroactive baseline records. Initialize activation from the range base or the first scanner commit in the range. A subsequent missing scanner/ledger does not disable checks. Product commits before activation during this feature are documentation-only. The final head snapshot is always checked.
4. **Intake scope.** Survey configured asset extensions, Godot/text source extensions `.gd`, `.gdshader`, `.gdshaderinc`, `.tscn`, `.tres`, `.cs`, `.gdextension`, and the existing tool-source extensions `.py`, `.ps1` and `.sh`. Survey every material file under the declared intake roots `external/`, `third_party/` and `addons/`. Explicit active manifest records classify this scoped material. Register the existing scoped first-party files, including the original primitive scene at `bootstrap/main.tscn` and its script. A path prefix alone never grants first-party provenance. Review still owns the truth of declarations and material outside supported classifications.
5. **Paths and removals.** Canonicalize repository-relative paths and check unique row IDs and paths. Reject traversal, absolute paths, unsupported aliases and scoped symlinks/submodules, before reading external content. A local proof document must be safely inside and present in the selected snapshot. Missing active files and present REJECTED/REMOVED files fail. Preserve ignored generated paths as local exceptions only while untracked.
6. **Reporting.** Preserve `validate_project.py` exit 0/1 and its existing `--json` shape. For provenance failures include a stable reason code and affected path or record ID. Candidate CI must match exact intended codes and report exit status. Run with no network and bounded reads of the metadata and applicable source headers. Cache or reuse snapshots only if the implementation needs it to keep a normal governance run practical.

## 5. License and record contract

- A project-owned row explicitly declares `PROJECT_OWNED` and identifies its creator, type and destination. Use a narrative ledger record for the nontrivial bootstrap primitive. Existing first-party files need no third-party notice.
- Active approved intake requires exact source path or URL, author, pinned version, identifiable allowed license and its proof, affirmative commercial/modification rights for the intended use, and explicit attribution/notice treatment. Unknown, missing, conflicting, NC, prohibited ND and review-required terms fail closed. Verify canonical standard license labels against the existing policy. Human-reviewed custom or disputed terms are outside this initial machine allowance. This draft grants no rights or exception.
- For direct code intake, use the stable manifest ID to join the active ledger record, exact local path, origin/upstream file, version, license, proof, modification description, retained notice and supported-format source header. Use the existing ledger format plus an explicit manifest-ID link for active intake. Historical research-only records have no corresponding active files and remain narrative. The notice section is bound to the same ID and contains the required actual text, not a blank heading.
- Detect missing or conflicting values across the records. A declaration from a fixture or a passed check proves consistency only, not the legal sufficiency of a new source. All examples in test code are original synthetic records and files.

The initial diagnostic families are `PROV_LICENSE_MISSING`, `PROV_LICENSE_UNKNOWN`, `PROV_PROOF_MISSING`, `PROV_LICENSE_RESTRICTED`, `PROV_LICENSE_REVIEW_REQUIRED`, `PROV_UNREGISTERED_ASSET`, `PROV_UNREGISTERED_SOURCE`, `PROV_HEADER_MISMATCH`, `PROV_LEDGER_MISMATCH`, `PROV_NOTICE_MISMATCH`, `PROV_RECORD_DUPLICATE`, `PROV_RECORD_INVALID`, `PROV_PATH_INVALID`, `PROV_ACTIVE_MISSING`, `PROV_INACTIVE_PRESENT` and `PROV_SNAPSHOT_UNREADABLE`. Assert code plus path or ID. A single mutation may have a small declared set of related errors. Undeclared errors invalidate the proof.

## 6. Proof matrix

| Case | Layer | Setup and action | Expected result and evidence |
| --- | --- | --- | --- |
| P0-F05-T01 | A/F | Run canonical governance on clean candidate with the real bootstrap scene/script and baseline first-party entries. | Exit 0, matched manifest/ledger and no active external notice obligations. Record paths and results. |
| P0-F05-T02 | A/B | Generate a fully documented synthetic permitted asset and synthetic MIT-compatible source inside a disposable repo. Run the real validator. | Exit 0, exact IDs and source/notice agreement. No real third-party payload enters product history. |
| P0-F05-T03 | A/B | Vary missing or unknown license metadata and missing proof independently, including positive rights flags with an unknown license. | Each canonical invocation exits 1 and reports its intended path and diagnostic. |
| P0-F05-T04 | A/B | Exercise NC despite an affirmative commercial flag, prohibited ND, and review-required license with no authorized approval route. | Real validator exits 1 for the intended rights/terms reason in each case. |
| P0-F05-T05 | A/B | Add an unregistered asset and direct source, then vary missing or conflicting source header, ledger and notice records against a known-good fixture. | Each unsafe variant exits 1. Status and path matches require the correct manifest ID. |
| P0-F05-T06 | A/B | Exercise duplicate IDs/paths, malformed metadata, outside-root traversal, scoped tracked symlink, and tracked material under an ignored path. Stage a Git symlink mode fixture to make the control portable. | Exact intended diagnostics, deterministic result, and no outside-root read. |
| P0-F05-T07 | A/F | Stage invalid provenance, repair only the working copy, and run `--staged`. In a temp Git range introduce unsafe material after activation and remove it in a later commit. | Index check and range check each exit 1 for the actual unsafe snapshot. Corrected staged state and a clean alternative range exit 0. |
| P0-F05-T08 | A/F | Leave a file referenced by a REJECTED or REMOVED row, then remove it and review references/derivatives in the disposable tree. | Present file fails. Clean removal passes the final snapshot check and preserves its inactive records. The earlier unsafe commit still fails a range containing it. |
| P0-F05-T09 | F | Push the authorized QA revision after validating its actual range. Run default governance and the isolated negative driver on the same pinned source SHA. | GitHub success for clean candidate and actual failed negative job with verified per-case canonical exits and diagnostics. Job URLs, raw logs and artifacts retained. |
| P0-F05-T10 | A/F | Validate protected path and gated P0-F06 handoff cases. Rerun P0-F02 bootstrap, P0-F03 convention validator and P0-F04 default wrapper on pinned Godot. | Expected governance results, both bootstrap markers, convention T01–T07 and harness PASS. Audit full diffs and stable required test IDs. |

Canonical local commands are `python scripts/validate_project.py --all --json`, `python scripts/validate_project.py --staged --json`, `python scripts/validate_project.py --base-ref <base> --json` and `python scripts/run_checks.py --governance-only --base-ref <base>`. For the Godot regression use the official verified `4.7.2.stable.official.ed1daf0bf` executable, `--headless --path . -- --smoke-test`, `--headless --path . --script res://tests/p0_f03/validate_conventions.gd`, and `python scripts/run_checks.py --all --require-godot`. Expect both bootstrap markers, `AR_P0_F03_AUTOMATED_SUMMARY PASS cases=7` and one passing default harness summary.

## 7. Hosted and operational proof

Use the exact candidate on `codex/p0-f05-candidate` and the separate `qa/p0-f05-provenance` workflow after owner acceptance. Verify the remote product SHA. Seed QA from the accepted READY base, then validate the actual QA before→after range before a fast-forward that changes only its authorized workflow. See ADR-0008 for the two job contracts and evidence.

The negative driver creates independent disposable Git snapshots of the candidate and injects original synthetic controls. It runs the actual canonical validation subprocess for every negative case and verifies the expected exit and code/path pair without unrelated errors. Use real exit-1 rejection cases for T03–T08, including the invalid half of the removal test and the index/range checks. Also verify their clean controls locally. The hosted driver exits 1 only for a verified set of negative controls and emits its marker. An infrastructure or assertion mismatch exits 2 and omits the verified marker. Product PR and main Governance must be green separately. No gameplay playtest applies. The operator must reproduce positive, reject and removal behavior and cross-check actual CI logs.

## 8. Evidence, rollback and handoff

- Completion requires the exact code SHA in the gate and feature status, `docs/evidence/P0-F05/test-report.md`, `docs/evidence/P0-F05/operational-smoke-report.md` and `docs/evidence/P0-F05/review-report.md`. Record local commands, exits and diagnostics, the verified hosted pair, scope/provenance, architecture, fix/retest and the universal DoD. The expected red QA result belongs in test evidence. Gate `remote_ci` belongs to required product delivery.
- Before delivery, revert or repair the scanner, baseline records and tests as a coherent candidate and rerun P0-F02/F03/F04. Propagate any unresolved failure honestly. For actual contamination, follow the existing policy's stop-distribution, remove-and-review sequence. Never hide an unsafe past snapshot through later cleanup or by rewriting review evidence.
- Deliver a protected implementation-plus-baseline-records candidate commit with P0-F05 active. Follow it with a separate documentation-only completion commit. They can be delivered together after the accepted ADR is already in the common push base. The current status selects the authorization on each commit, so a commit switching active feature to P0-F06 cannot also carry protected P0-F05 changes. Closure marks P0-F05 PASS only with a valid completion gate. In that documentation-only commit select P0-F06 as active BLOCKED, with an exact path and blocker for its own incomplete readiness. Record the matching PLANNED-to-BLOCKED status in the minimal P0-F06 spec. P0-F06 permanent CI remains in its own scope.

## 9. Next legal action

Review ADR-0008 and the proposed intake/CI proof boundaries. After owner acceptance, record the accepted authorization in a prior docs-only base, complete readiness review, and synchronize spec, status and gate to READY before changing any validator, fixture or workflow.


## 10. Implementation work log — 2026-12-02

Implementation begins from accepted READY base `27d972ab7cc85d6e0035c39e9db77bd5dd1557f9`, where ADR-0008 is already owner-accepted and `rua-den` is the designated QA publisher.

The implementation adds one standard-library provenance module, routes the existing all/staged/range validators through matching snapshots, retires the old disk-only manifest scan, extends the existing history walk after provenance activation, migrates the legacy asset rejection test, and adds focused synthetic regression/QA coverage. The same commit registers the existing scoped project-owned source baseline in `docs/asset_manifest.csv` and adds first-party ledger records.

No third-party payload, policy exception, gameplay file, Godot setting, permanent CI workflow, plugin, or external scanner dependency is introduced. The isolated QA workflow remains a later separate branch-only proof under ADR-0008 and must not enter product history.


## 11. Candidate freeze and hosted proof — 2026-12-02

Product candidate `88b11f1c6e084a1ce011a6512f5970ded9dd2d24` is frozen for acceptance testing. Product Governance run 46876204704 passed. Isolated QA revision `2c00acd556694b394ec614ef78392adbac187c74` pinned this exact SHA: clean job succeeded; negative job failed by design only after all planned controls and `AR_P0_F05_NEGATIVE_VERIFIED` passed. Canonical positive controls for approved intake, repaired staged state and clean range also passed.

T01–T09 are recorded in `docs/evidence/P0-F05/test-report.md`. T10 remains pending on a verified Godot environment. The feature is TESTING, not PASS; the expected-red QA run is evidence and never substitutes for required green product delivery CI.


## 12. Worktree/index review fix and refreeze — 2026-12-02

Advisor accepted @milo's source-review finding that the first implementation used index mode/existence for tracked entries during working-tree validation. Candidate `569d7d03775bd5066a3dbf8004b153eb735f0e5b` fixes this by deriving tracked working-tree presence and file type from the actual filesystem while retaining the index snapshot independently.

The final QA run 46876808968 proves unstaged tracked deletion is `PROV_ACTIVE_MISSING` under `--all` while `--staged` remains clean, and unstaged regular→symlink mutation is `PROV_PATH_INVALID` under `--all` while the index retains its regular-file view. Product Governance reran successfully with 30 tests. T01–T09 are PASS; T10 remains pending.


## 13. Final record-contract tightening and refreeze — 2026-12-02

Advisor semantic review identified two fail-closed details already required by §5 but not mechanically explicit: an APPROVED source reference must be an http(s) URL or a present canonical repository path, and commercial/modification/attribution treatment must use explicit boolean values. Candidate `5b6aea213b9362afe0674ad7d564c74b62b997fe` implements these validations and adds canonical negative controls.

Product Governance run 46877534670 passed on the exact candidate. Final isolated QA run 46877619597 pins the same SHA: clean job succeeds and the expected-red job verifies the complete matrix, including invalid source-reference and attribution-treatment cases, before emitting `AR_P0_F05_NEGATIVE_VERIFIED`. T01–T09 remain PASS. T10 and final review/DoD remain pending.


## 14. Independent cold-review invalidation — 2026-12-02

A fresh cold review invalidated candidate `5b6aea213b9362afe0674ad7d564c74b62b997fe` before closure. Reproduced fail-closed gaps were: project-owned records accepting missing kind/unknown feature IDs, provenance metadata symlinks being followed from the working tree, local proof/source symlink modes not being rejected, notice-required licenses being able to declare no notice, notice sections with no actual notice text, prefix-colliding manifest IDs, ambiguous source versions, and incomplete/conflicting active ledger fields.

The fix hardens only ADR-0008-authorized provenance code/tests. It rejects unsafe metadata/proof modes before reads, requires stable IDs and pinned-looking versions, validates project-owned baseline metadata/ledger binding, enforces known notice obligations, requires actual notice body text, and strengthens manifest↔ledger consistency. The previous candidate and all prior T01–T10 evidence are superseded; the full matrix must rerun on a new frozen SHA.


## 15. Fail-closed candidate refreeze — 2026-12-02

Candidate `4d7b38ba9ed16328ee1eecba17f09e8f6f0e857f` closes the independently reproduced fail-closed gaps and is frozen for a complete acceptance rerun. Product Governance run 46884901849 passed on this exact SHA with canonical validation and 35 Python regression tests.

All prior candidate test claims are superseded. The isolated provenance QA pair, canonical positive/negative controls, strict Godot T10, scope audit, final review and DoD must be regenerated against this exact candidate before PASS.


## 16. Completion — 2026-12-02

Final candidate `4d7b38ba9ed16328ee1eecba17f09e8f6f0e857f` passes P0-F05-T01 through T10, Product Governance, the marker-verified hosted negative matrix, strict verified-Godot regression, full scope audit and DoD. Review has zero open BLOCKER/MAJOR/MINOR. P0-F05 is PASS.

The closure commit is documentation-only and hands active execution to P0-F06 as BLOCKED. It does not add or modify any P0-F06 permanent workflow.
