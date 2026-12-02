# P0-F04 implementation review and Definition of Done

| Item | Result |
| --- | --- |
| Method | Independent lead review of the Luna 6 High implementation and QA workflow, with local and hosted proof checks |
| Readiness verdict | READY at `4319298672fdcba1954b328c11f075237326b6f6`. P0-F02 and P0-F03 remain PASS. |
| Reviewed product candidate | `363bc903c85b7ab715263e7f304b8292be850b19` |
| Reviewed QA revision | `ddb067e29638457cb481d91017bdf9cea017d689` on `qa/p0-f04-harness` |
| Scope-audit verdict | PASS |
| Overall verdict | PASS, zero open BLOCKER or MAJOR |
| DoD verdict | COMPLETE. Required product delivery Governance is tracked separately at push and merge. |

## Findings

- **P0-F04-R03 · MAJOR · VERIFIED.** The initial runner draft could call `free()` on a rejected RefCounted opt-in script, causing an engine error instead of a failure result. Luna removed that call. A disposable malformed script with no `run_fixture()` now exits 1, reports `fixture_malformed`, and emits no Godot error. The default and intentional cases were independently rerun.
- **P0-F04-R04 · MAJOR · VERIFIED.** Initial QA validation needed exact wrapper lines and actual checkout/exit output to distinguish the intentional result from combined failures. The final workflow rejects extra failed stages, verifies exact fixture membership and single failure, logs the real checkout and exit, and retains the artifacts. Both actual hosted logs prove the intended outcomes.

## Scope audit

| Path set | Review |
| --- | --- |
| `tests/test_runner.gd` | ALLOWED. Standalone SceneTree owns selection, fixture setup, cleanup, structured reporting and exit. The existing Python wrapper discovers it without modification. |
| `tests/integration/deterministic_smoke.gd`, `tests/integration/deterministic_smoke.tscn` | ALLOWED. Project-owned BoxMesh fixture with local explicit seed and three bounded steps. |
| `tests/unit/intentional_failure.gd` | ALLOWED. Original single assertion selected only by opt-in. |
| `docs/PROJECT_STATUS.json` and `docs/features/P0-F04-test-harness.md` | ALLOWED. P0-F04 completion and activation metadata. |
| `docs/evidence/P0-F04/gate.json`, `docs/evidence/P0-F04/test-report.md`, `docs/evidence/P0-F04/operational-smoke-report.md` and `docs/evidence/P0-F04/review-report.md` | ALLOWED. Feature-local evidence and completion. |
| `docs/features/P0-F05-provenance-enforcement.md` | JUSTIFIED CLOSURE-ONLY. Exactly one status line, PLANNED to BLOCKED. Status JSON selects P0-F05 and records its readiness blocker. |
| `.github/workflows/p0-f04-harness-qa.yml` | AUTHORIZED ON QA ONLY under ADR-0007 in the pre-existing base. The separately audited QA range contains this single workflow path. |

The product diff has eleven paths. The QA workflow remains on its separate branch. Production scene, bootstrap, prior tests, Godot settings, exports, governance scripts, accepted ADRs and existing workflows were preserved. No new third-party asset or library was introduced. The authorized QA runtime download checks official SHA-512 and version. No generated UIDs were included.

## DoD audit

| Requirement | Verdict |
| --- | --- |
| Dependencies and observable outcome | PASS. Existing P0-F02/P0-F03 behavior passed affected regressions. The normal wrapper returns a machine-readable passing summary and actual assertion failures cause nonzero exits. |
| Test matrix, negative isolation and restoration | PASS. All six required cases plus the malformed-fixture correction were verified on the frozen product candidate. The ordinary run selects only the deterministic fixture. |
| Operational and hosted evidence | PASS. The local operator reproduced all three modes. Hosted run uses the same full candidate in both jobs and preserves an actual expected red job. See the [test report](test-report.md) and [operational smoke](operational-smoke-report.md). |
| Architecture, cleanup and determinism | PASS. The fixture owns explicit local seeded state. Runner checks scene release and reproduced bounded results in fresh headless processes. No game process depends on the runner. |
| Performance, path scope and provenance | PASS. Bounded setup, three fixture steps and cleanup, only original test assets. The scope table records every product path and the separate authorized QA path. |
| Review, gate and handoff | PASS. Findings retested, full scope audited, completion evidence matches the candidate. P0-F05 is the next active feature in BLOCKED planning state with its original scope intact. |
| Governance and delivery CI | Local PASS. Full-tree, staged and exact range checks with the 25-test governance suite passed. The gate uses `PENDING_AT_PUSH` for required product checks. Confirm the product PR and post-merge main Governance before calling delivery complete. |

## Next legal action

After the required P0-F04 delivery checks, complete P0-F05's provenance readiness packet and record its own scope, gate and review. Evaluate any protected-path authorizations as part of that packet before implementation.
