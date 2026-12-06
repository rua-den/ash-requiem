# P1-F05 — Spike synthesis and production boundary

- **Phase:** P1
- **Status:** PASS
- **Dependencies:** P1-F01, P1-F02, P1-F03 and P1-F04 PASS
- **Planning base:** `a662978e5e374e7776b89d1d289a95360c5715a6` (proposal)
- **Accepted authority base:** `66191c0798d850cf1cd55c2ec5f9fe7a161e5010`
- **Gate:** [P1-F05 gate](../evidence/P1-F05/gate.json)
- **References:** [Feature catalog](../FEATURE_CATALOG.md#p1-f05--spike-synthesis-and-production-boundary), [Gameplay Contract](../GAMEPLAY_CONTRACT.md), [P1 exit gate](../ROADMAP.md#p1--risk-spikes-and-binding-decisions), [Architecture](../ARCHITECTURE.md)

## 1. Outcome and readiness

Provide one decision and implementation-boundary record usable by P2 feature authors. The record must show what each spike proved, which decisions are binding, what remains experimental, who owns each unresolved production risk and which proof closes it. This package also prepares the P1 exit evidence and the handoff to planning for the first P2 feature.

| Dependency | Verified product | Source for synthesis |
| --- | --- | --- |
| P1-F01 | `896079c5469d38f2c6a54fb0c984a401324de1ab` | [Camera evidence](../evidence/P1-F01/camera-decision-brief.md) and [gate](../evidence/P1-F01/gate.json) |
| P1-F02 | `51c0b85661a9bcf432f22a3870e23d17520f5593` | [ADR-0023](../decisions/ADR-0023-p1-f02-targeting-policy.md), [decision evidence](../evidence/P1-F02/decision-brief.md) and [gate](../evidence/P1-F02/gate.json) |
| P1-F03 | `18656758b7d3a2d4cfc03cb2a9986dc033b58373` | [ADR-0018](../decisions/ADR-0018-p1-f03-hit-and-feedback.md), [hit evidence](../evidence/P1-F03/hit-decision-brief.md) and [gate](../evidence/P1-F03/gate.json) |
| P1-F04 | `3b14a2e3216113d0081f9f4efa5b4949a867902f` | [ADR-0021](../decisions/ADR-0021-p1-f04-issen-activation-and-timing.md), [Issen evidence](../evidence/P1-F04/decision-brief.md) and [gate](../evidence/P1-F04/gate.json) |

The four witnesses are ancestors of the planning base. The validator passed on that snapshot. Both required [Governance](https://github.com/rua-den/ash-requiem/actions/runs/47585846395) and [Runtime/Windows](https://github.com/rua-den/ash-requiem/actions/runs/47585846415) main runs passed for PR #27's integration, and the open quarantine listing was empty.

During Stage A, the independent Advisor reviewed this spec, gate draft and [ADR-0024](../decisions/ADR-0024-p1-f05-camera-and-synthesis.md) on an exact snapshot. Readiness requires the approved ADR published by itself on main, successful required CI on that authority, a recheck of its exact published form and zero open BLOCKER/MAJOR. Then synchronize spec, status and gate to READY. The authority to edit project status follows the repository's ash-governance rule. The validator separately enforces legal transitions and evidence.

## 2. Scope contract

| Path | Allowed change |
| --- | --- |
| This feature spec | Readiness, scope, acceptance and final handoff |
| `docs/evidence/P1-F05/gate.json` and `docs/evidence/P1-F05/readiness-review.md` | Tracked gate and exact Stage A record |
| `docs/evidence/P1-F05/production-boundary.md` | One synthesis of the four spikes, the accepted decision set, the disposable inventory, reusable concepts and a risk-to-feature proof matrix |
| `docs/evidence/P1-F05/test-report.md` and `docs/evidence/P1-F05/review-report.md` | Candidate-bound T01–T06, independent cross-review, scope audit and DoD |
| `docs/evidence/P1/phase-gate-report.md` | Conditional at completion, canonical P1 gate with all five exact feature witnesses |
| `docs/PROJECT_STATUS.json` | Conditional on published ADR-0024. Feature readiness and P1 closure, plus bounded P2-F01 planning handoff |
| `docs/features/P2-F01-timestamped-input-collector-and-buffer.md` | Conditional at phase closure, matching BLOCKED handoff stub only |
| `docs/decisions/ADR-0024-p1-f05-camera-and-synthesis.md` | Separate owner decision and publication before the delivery range |

All other paths are outside this packet. Exclude changes to accepted ADRs, protected canonical charter/contract/catalog/architecture, engine config, CI, tooling, test scripts, production code, spike scripts/scenes, assets and manifest. Bound the result to one camera decision and one synthesis. P2 implementation, production architecture changes, any shared runtime framework, tuning beyond the evidence and all later-phase gameplay remain outside scope.

## 3. Synthesis and state ownership

Inventory every tracked file under the four spike directories as disposable evidence or reproduction material. Reuse knowledge, tested invariants and scenario designs in independently authored production components. Audit production and bootstrap references for direct and relative spike imports, including scenes, resources and project config.

Map camera framing and ground-plane basis to P2-F02/F03, selection to P2-F04, input sampling and buffering to P2-F01, authored data and action ownership to P2-F05/F06, presentation to P2-F07, hit identity/query to P2-F08, clocks to P2-F09, observation to P2-F10 and deterministic integration proof to P2-F11. The camera consumes optional framing data and supplies view data. It owns neither target selection nor action state. P2-F03 must support player-only and fixture-supplied subjects so its prerequisite ordering stays intact. Projection/LOS loss in P2-F04 must not be overridden merely to preserve framing.

Distinguish accepted constraints from experimental timings, movement, sweep density/caps and narrow fixture assumptions. Resolve normative questions with the accepted ADRs and model precedence. Assign remaining evidence work to an existing catalog feature, with failure criteria and the consequence of a failed result. Keep Perfect Guard foundation at P3-F05 and enemy-window, True, Deflect and Chain Issen validation in their respective P5 features. No owner-authorized tuning or action scope is created by a carry-forward risk.

## 4. Test plan

| Case ID | Layer | Scenario | Action | Expected result | Evidence |
| --- | --- | --- | --- | --- | --- |
| P1-F05-T01 | A | Verified inputs and authority | Reconcile four PASS gates, feature witnesses, ancestry, CI and accepted decisions | One exact decision/evidence matrix, correct artifact identities, no dependency drift | Synthesis and validator output |
| P1-F05-T02 | A/D | ADR cross-review | Check camera, targeting, hit/clock and Issen against charter, gameplay, architecture and each other. Trace ownership, risks and proof to existing features | Consistent authority, ownership and phase boundaries, no unresolved BLOCKER/MAJOR | Independent cross-review |
| P1-F05-T03 | A | Disposable boundary and provenance | Compare all tracked spike paths with the inventory and scan production/bootstrap/scene/resource/config references on the exact candidate | Every spike file classified, no runtime dependency or provenance changes | Inventory and exact-reference scan |
| P1-F05-T04 | D/F | Retain spike and P0 proof | Confirm historical P1-F03 duplicate-hit and P1-F04 anti-mash exact witnesses, then rerun locked Godot import, bootstrap/runner, P0-F03 conventions and the four canonical headless spike probes | Prior visual evidence remains bound to its source, no duplicate-hit/mash or runtime regressions, engine unchanged | Raw probe logs and historical evidence links |
| P1-F05-T05 | A | Production boundary and stage handoff | Audit requirements and unresolved risks against P2-F01–F11 and later owners. Check phase report witness ancestry and P2 planning boundary | P1 closure can name every witness. The next P2 feature is BLOCKED for its own readiness | Synthesis, phase report and scope audit |
| P1-F05-T06 | A/F | Exact delivery and review | Run full/range governance and regressions, diff/whitespace and provenance checks. Independently review exact candidate and final evidence/status diff. Verify required PR and integrated main CI | Scope PASS, all required proof and DoD complete, no open BLOCKER/MAJOR | Validator, review and CI receipt |

## 5. Manual validation

- **Manual validation:** NOT_REQUIRED
- **Manual justification:** This documentation-only synthesis creates no new interactive behavior. It cross-reviews the four accepted native playtest reports and reruns existing locked headless runtime checks.

### Performance, provenance and rollback

No runtime or asset changes are in scope. Preserve previously accepted performance evidence with the exact spike witness, without promoting prototype timings or query limits to production budgets. Required regressions use the locked toolchain and existing runners. Record hashes/paths and commands. Before delivery, abandon or replace the isolated candidate. After an integration issue, preserve historical proof, apply the governing quarantine procedure when applicable and obtain an authorized rollback/superseding ADR before modifying accepted policy or status.

## 6. Freeze, phase proof and next action

Freeze the docs synthesis candidate independently of its completion metadata. The P1-F05 test/review evidence identifies that exact candidate. For a batched P1 closure, the phase report uses a verified synthesis commit that contains all five required witness commits in its ancestry. Verify staged and committed full-range grammar before publishing. Required PR CI is an integration gate and exact integrated-main CI is required before confirming feature/phase PASS. Put P2 and P2-F01 in BLOCKED planning at handoff with their own readiness work pending.

Stage A confirmed READY on the accepted prior base. The synthesis candidate `e02fb59815809d27b564b4d87e2ed824094d48e8` completed T01–T06 and independent review with zero open BLOCKER or MAJOR findings.

See the [synthesis](../evidence/P1-F05/production-boundary.md), [test report](../evidence/P1-F05/test-report.md), [independent review](../evidence/P1-F05/review-report.md) and [P1 phase gate](../evidence/P1/phase-gate-report.md). Required PR and integrated main CI govern delivery. The bounded handoff is [P2-F01 BLOCKED for readiness](P2-F01-timestamped-input-collector-and-buffer.md).
