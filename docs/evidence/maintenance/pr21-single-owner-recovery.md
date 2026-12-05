# PR #21 single-owner recovery evidence

**Status** — Candidate evidence assembled for incident #22. Independent review, owner attestation, required recovery CI, integration and clearance are pending.

## Identity and authority

| Item | Git identity |
| --- | --- |
| Original PR #21 base | `ab7dac833690c72c1437ee64aeff53aaa265f981` |
| Original product candidate | `c37869ff5383b049ad83e362c26213bf04246f19` |
| Failed integration | `034bbb5372bf98932186082d9476a7649db06e11` |
| Shared product tree | `25bf79eef3fa44537944fb262407a46ee23591d9` |
| Recovery authority and publication | ADR-0017 was accepted on `62f4a13612a906dd2caad8bec449fbbd30870f71`, blob `754ddaf56dfdbddd7ca43ab613bd276471198f13`. This publication is the only permitted parent for the evidence candidate. |
| Recovery scope | This report is the single authorized path. The original PR's 35 paths are the set to requalify. |

Both original push runs rejected the missing distinct-account reviewer and owner attestations. The validation requires those records to predate integration. [Incident #22](https://github.com/rua-den/ash-requiem/issues/22) · [Original Governance run](https://github.com/rua-den/ash-requiem/actions/runs/47490133822/attempts/1) · [Original runtime run](https://github.com/rua-den/ash-requiem/actions/runs/47490133796/attempts/1)

Owner acceptance, full-tree/staged/range validation, and both required push workflows are recorded for the single-file ADR-0017 publication. The unused ADR-0016 recovery source is retired. [Owner record](https://github.com/rua-den/ash-requiem/pull/24#issuecomment-7437442579) · [Retirement record](https://github.com/rua-den/ash-requiem/issues/22#issuecomment-7437454167) · [Governance](https://github.com/rua-den/ash-requiem/actions/runs/47516298518) · [Runtime and Windows](https://github.com/rua-den/ash-requiem/actions/runs/47516298464)

## Diagnostic evidence on the original product

Codex ran these checks on 2026-12-05 ICT. Native Windows 11 build 26300 ran Python 3.14.3 with `PYTHONUTF8=1` inherited by subprocesses. WSL Ubuntu ran Python 3.14.4. The working source was pinned to the original product SHA.

| Check | Command or basis | Result |
| --- | --- | --- |
| Native full-tree governance | `python scripts/validate_project.py --all` | Exit 0 |
| Native Python regressions | `python -m unittest discover -s scripts -p "test_*.py" -v` | 114/114, including the inherited empty Git configuration fixture |
| Skill archives | `python scripts/governance_skills.py --export --ref <original-product-sha> --output-dir <empty-dir>` | Two exports each on Windows and Linux. Six matching ZIPs across all four sets. The SHA-256 values are recorded in the incident. |
| Windows Godot import and runtime | Godot `4.7.2.stable.official.ed1daf0bf`, headless import, deterministic smoke, `-- --smoke-test`, P0-F03 conventions | All exited 0. Smoke passed three assertions, bootstrap emitted both READY markers, and all seven convention cases passed. |
| Original Windows export and launch | Required hosted Windows job on the integrated product tree | Successful. |

[Checksums and run details](https://github.com/rua-den/ash-requiem/issues/22#issuecomment-7433916305) · [Hosted Windows export and launch](https://github.com/rua-den/ash-requiem/actions/runs/47490133796/job/145580739194)

The 35 changed paths match the exact authorization in ADR-0015. The product candidate has the authorized base as its only parent. The original merge preserves the candidate tree, and the ADR-0017 publication changes one file. The original product diff passed the whitespace check.

A separate read-only reviewer audited the four last findings on the original candidate. Six targeted tests passed. They covered rendered Findings headings and counts, unique canonical Skill sections, substantive manual observations and concrete artifact references, and test IDs derived from the declared matrix. The reviewer found no confirmed defect in those fixes. Trusted hosted event data was unavailable for the original maintenance range in the local session. The separate read-only audit leaves the GitHub approval gate open.

For S06, a disposable checkout of the exact product SHA ran `python scripts/run_checks.py --all --require-godot` with `PYTHONUTF8=1`, locked `GODOT_BIN` and `AR_TEST_INCLUDE_FAILURE=1`. Governance, 114/114 Python regressions, Godot headless import and deterministic smoke passed. The one intentional Godot failure emitted `intentional_failure_sentinel`, and the wrapper returned the expected exit 1. The raw log SHA-256 is `d76c7a77f0a2372a5cbec76a1249019c1954b82e00a3a56622c6269dfe73dd57`.

For S07, Claude Code read ADR-0015 §6 and the release Skill and exercised eleven disposable release decisions. It permitted ordinary release only for independently proven unchanged-SHA infrastructure recovery with matching receipts and owner clearance. It permitted separately authorized narrow recovery work during the pause. It stopped for missing or unreadable incidents, unknown cause, missing clearance or prior-base authority, stale review, failed repair CI and invalid closure. These are procedure fixtures. The real incident stays open.

| Audit case | Observed on the original product |
| --- | --- |
| S01 and S02 | The pinned startup packet resolves P1-F03 as tracked READY with P0-F04 PASS. P1-F02 remains PLANNED, and issue #22 blocks ordinary work. The stale P1 summary prose still describes the earlier readiness block. |
| S03 and S04 | Separate in-memory changes rejected P1-F03 readiness when P0-F04 was set to REVIEW, P2 READY before P1 PASS, and P1 PASS with P1-F03 incomplete. |
| S05 and S08 | Full-suite tests covered valid completion, missing case ID, mismatched forward identities, unrelated manual or DoD links, and manual evidence coverage and observations. |
| S09 | The Claude Code, Codex CLI and ChatGPT handoff scenarios produced blocked-state handoffs with exact-ref recovery instructions. |
| S10 | The native suite covered Skill inventory, adapters, archive controls, legacy evidence replay, forward grammar, and review-integrity fixtures. Live review integrity must be observed on the recovery PR. |
| S11 | The project charter's one-production-weapon limit rules out a proposed second weapon during P1. |
| S12 | PR #16 has one issue comment on T09 and no submitted reviews or inline review threads. Its T09 render-rate proof still requires actual cap configurations and cadence. The current probe fails independently of that gap. |

## Native Skill client matrix

Tests used six explicit inputs, six realistic project prompts, six near misses, and direct file reads. Prompts used simulated scenarios and the immutable original product checkout. CLI JSONL artifacts are held outside the repo. The owner signed in to an eligible ChatGPT workspace and returned browser control for the workspace acceptance run.

| Client | Explicit invocation | Intended and near-miss routing | Fallback |
| --- | --- | --- | --- |
| Codex CLI 0.173.0-alpha.4.1 | Six `$ash-…` runs completed with procedure-specific answers. | Six intended prompts and six near misses completed. The tested JSON event stream did not provide conclusive implicit Skill selection telemetry. | CLI read-only shell policy denied the fallback read. Six exact-ref path reads in Codex desktop succeeded, and this session applied the procedures in the investigation. |
| Claude Code 2.1.337 | The client listed all six Skills and produced procedure-specific answers in all six `/ash-…` runs. | Recorded Skill calls for QA, release and handoff. The feature-readiness scenario called governance. No Skill call was recorded for the remaining two intended scenarios or any of the six near misses. | All six independent Read tool calls returned the requested file and informed the corresponding answer. |
| ChatGPT web workspace, Chat mode, Medium | The upload dialog reported **Skill uploaded** for each exact archive. All six appeared under Installed. Each explicit invocation selected the installed Skill from the `@` menu and verified its chip before submission. | All six intended prompts yielded the expected procedural outcome. All six unrelated prompts returned unrelated answers. The visible response UI did not provide conclusive activation telemetry, so these are response results, with actual implicit selection unconfirmed. | All six independent exact-file prompts returned the pinned original commit and procedure observations, with visible GitHub source citations. The responses applied the retrieved file to the corresponding fixture. |

The six archives were the Windows export set for `c37869ff5383b049ad83e362c26213bf04246f19`. Their SHA-256 values matched the recorded four-set parity result again immediately before upload. The scan presented no review or blocked result. The workspace run created 24 isolated fixture chats and submitted no project mutations. The private evidence index contains the conversation locators and observed output excerpts. Its SHA-256 is `4a2f1a15fe26e5a912f26dcd34411822bd992b9334c991461ddeb70e21cc22bb`. The full responses remain in those workspace conversations.

| Skill | Explicit scenario and observed outcome | Near-miss response | Exact-file result |
| --- | --- | --- | --- |
| `ash-governance` | An integrated CI failure with unknown cause requires quarantine and investigation. | Explained the general meaning of governance through a football club. | Identified the ADR-0015 §6 procedure step and cited the pinned source. |
| `ash-feature-development` | Missing READY blocks implementation. Prepare the readiness packet. | Explained code-controlled CharacterBody versus physics-controlled RigidBody. | Identified the bounded implementation step and applied the READY prerequisite. |
| `ash-quality-assurance` | FPS labels alone provide insufficient QA evidence. Measure actual cadence and retain human validation. | Converted 16.67 ms to 0.01667 s. | Identified feature fixtures and prescribed real render-rate and manual evidence. |
| `ash-independent-review` | The builder's assessment cannot satisfy independent review. | Rewrote the standalone editor sentence. | Identified the implementation review step and required separate exact-candidate evaluation. |
| `ash-release-gate` | An edited approval blocks merge despite green checks. | Distinguished the general meanings of release and publication. | Identified the grant identity step and required a fresh review and owner attestation. |
| `ash-handoff` | Preserve the quarantine and pass source-backed refs and evidence to the recipient. | Wrote two sentences returning a borrowed book. | Identified quarantine discovery and specified the minimum reproducible handoff. |

## Outstanding verification and release

The independent AI Advisor must reconcile S01–S12 against the cited evidence, inspect the original 35-path change and the frozen recovery report, and bind its findings and verdict to the base, head, tree and report blob. Preserve the genuine session record. The owner then verifies the independent output and posts a separate approval. Verify both actual PR workflows after both records, recheck identities and hashes before merging, and verify both main runs and the integration receipt. The owner separately clears #22 after inspecting the receipt. PR #16 remains draft at `35b05fff54bae1675fecd9bf6fe6ba1311a463fb` during recovery.
