# AI Development Skill System — Repository Audit and Requirements

- Date: 2026-12-03 ICT
- Audit baseline: 2076668d9b63086c3ce3bc708f7f8c950eca0235 (main)
- Gameplay work in flight: PR #16, p1-f03-hitfeel, 35b05fff54bae1675fecd9bf6fe6ba1311a463fb
- Task mode: governance/documentation review; gameplay paused by owner request
- Audit type: connector-based static review and hosted CI metadata inspection, not fresh local execution or independent review
- Overall Skill System readiness: NOT READY / BLOCKED on authorization and validation
- Related proposed decision: [ADR-0013](decisions/ADR-0013-ai-development-skill-system.md)

## 1. Evidence and scope

Inspected the recursive Git tree at the pinned main SHA; all 12 existing ADR authorization headers; the canonical agent instructions, index, charter, gameplay contract, plan review, status, roadmap, active specification and gate; architecture, workflow, enforcement, review, test and provenance policies; the Python validator modules and regression-test inventory; hook scripts; Godot project settings, bootstrap script, test runner and spike README files; P0 phase report and selected historical candidate reports; open PRs/issues, PR #16 head status/gate, changed paths, probe excerpt and Milo's comment; and exact-SHA Actions run/job metadata.

Sources of truth remain the referenced repository files. Reported prior PASS is not a newly reproduced test result. No complete local checkout, all-commit replay, all historical test artifacts, physical Windows test, or separate agent invocation was available in this session. The local clone attempt failed with DNS resolution error for github.com. Therefore this is a bounded audit, not an assertion that every line or prior result has been independently verified.

## 2. State and evidence inventory

| Item | Current evidence | Classification |
|---|---|---|
| P0/F01–F06 | PROJECT_STATUS and P0/phase-gate-report.md; integrated candidate 0e517909fcd08ba568111ba1a640324d61349c14 | Recorded PASS |
| P1-F01 | P1-F01 test/review/playtest reports identify 896079c5469d38f2c6a54fb0c984a401324de1ab; report links QA run 46925922079 | Recorded PASS; disposable camera evidence, not binding production ADR |
| P1-F03 main | status, spec and gate readiness READY; P0-F04 PASS; gate candidate null | READY, no completion proof |
| P1-F03 PR #16 | branch status IN_PROGRESS; 7 paths changed, all within feature-local scope by path inventory; draft; gate tests PLANNED and passed IDs empty | Implemented candidate not accepted; no gameplay verdict |
| P1-F02 / F04 / F05 | status PLANNED | Not implemented/accepted; F02 can be planned after F01 but must not replace active work by accident; F04 depends on F03; F05 requires all four spikes |
| P2–P7 | status PLANNED; main project scene is bootstrap, no game/ production directory | Not implemented |
| Skill System | no repository skill directories in tree; no established loading, validation or release evidence | NOT READY |

Exact hosted observations:
- main 2076668: Governance run 46928700120 success; P0-F06 Runtime and Windows CI run 46928700551 success (Linux checks and Windows export/launch jobs successful).
- PR #16 head 35b05ff: Governance 46933352557 success; P0-F06 Runtime and Windows CI 46933352571 success (Linux checks and Windows export/launch successful). These workflows do not run the complete P1-F03 feature matrix or judge hit feel.
- PR #16: https://github.com/rua-den/ash-requiem/pull/16
- Milo source review: https://github.com/rua-den/ash-requiem/pull/16#issuecomment-7364894126
- Open issues endpoint returned only PR #16. No inline review threads returned. The issue comment remains a substantive unresolved T09 concern; an empty inline-thread list is not approval.
- Main branch metadata reported protected=false, ruleset list returned []; detailed protection endpoint denied 403. Do not infer required check enforcement or merge eligibility. No branch protection changes are authorized.

P1-F03 T09: exact head probe defines STEP = 1.0 / 60.0 (line 4), reads a render-cap tag (lines 31–36, 362–366); the tag itself is not evidence of engine cap/cadence. Require actual separate engine configurations, observed/reported effective cap, phase/hit identity and result equivalence. The README's eight-case probe does not close the full eleven-case gate. T10 human A/B/manual feel, T11 full regressions/scope review and the concrete owner-accepted decision ADR remain required. Do not move to P1-F04 or P2.

## 3. Architecture and execution baseline

The actual main tree is Godot project settings, bootstrap scene, GDScript test harness/convention fixtures, disposable camera spike, governance Python and documentation. Godot is contract-locked at 4.7.2-stable (official build ed1daf0bf in execution protocol); project.godot specifies Forward+, Jolt and 60 Hz physics, and bootstrap/main.tscn as the main scene. Production layout in ARCHITECTURE.md is proposed, not implemented. Input, motor, action authority, targeting, animation, hit detection, enemy coordination, presentation remain separate; time-based simulation, attack-instance IDs, receiver-level per-instance hit policy and no final global-time-scale hitstop are protected. No import of spike code into production.

Existing governance already performs most of the requested CORE mechanical checks:
- governance_config.py: exact goal, phase/feature IDs, dependency graph, manual-test policy, protected patterns and transitions.
- governance_status.py: state/dependency/phase order, one execution-active feature, spec/status equality, gate and evidence checks; production-to-spike reference scan.
- governance_gate.py: readiness and stable test IDs, candidate agreement, completion verdicts, review counts, evidence path/report marker checks.
- governance_history.py: staged/range policy, base-commit authorization, accepted ADR immutability and commit subject validation.
- governance_provenance.py and its regressions: manifest/source/notice/proof and unregistered asset controls.
- validate_project.py is the existing entry point; run_checks.py orchestrates validation, Python unittest discovery, headless import/harness.
- pre-commit calls staged validation, commit-msg checks subject, pre-push calls full checks with Godot required; actual installation per developer checkout is not proven.
- Governance CI runs range validation plus Python regressions. Permanent P0-F06 CI runs pinned/checksum-verified Godot Linux checks and Windows export/external launch; the opt-in expected-red harness is separate.
- Historical P0-F06 report documents a phase-pass regression repair (ADR-0010). P0-F05 report documents symlink, manifest/ledger, notice and pinned-source controls. P1-F01 review documents dark/unreadable scene, incomplete HUD, missing yaw-extreme proof, Variant parse errors, infeasible occlusion fixture and stale candidate-specific QA authorization. Reuse these as regression/eval scenarios, not as evidence of new Skill System checks.

## 4. Findings and risk register

Severity here is proposed audit severity, not an independent approval verdict.

| ID | Severity | Finding and source | Required disposition |
|---|---|---|---|
| A01 | BLOCKER | P0-F01 PASS locks AGENTS.md, CLAUDE.md, docs/INDEX.md, CODEX_PROJECT_INSTRUCTION, workflow policies, validators/hooks/CI. All existing authorizing ADRs target P0 features or P1-F01; none authorizes this maintenance while P1-F03 is active. P1-F03 spec forbids governance/CI edits. | Approve a concrete administrative scope ADR in a prior base commit; do not self-approve, repurpose P1-F03 scope or add a new gameplay feature ID. |
| A02 | MAJOR | P1 phase notes in PROJECT_STATUS.json still call P1-F03 BLOCKED while feature/spec/gate say READY on main; PR #16 says IN_PROGRESS. | Handoff must distinguish refs, structured status, gate and prose; correct stale note separately with the current gameplay owner, no concurrent edit. |
| A03 | MAJOR | governance_gate.py checks manual PASS/report existence but does not tie manual report contents to exact candidate or require its equality to status playtest_evidence; DoD marker check is not candidate-specific. | Add positive/negative exact-candidate/manual-link regression before strengthening; never replace subjective review. Preserve historical evidence or explicitly define compatible migration. |
| A04 | MAJOR | governance_status.py checks phase gate file presence and verified SHA format, not phase report candidate/verdict or review counts. | Test and strengthen phase evidence contract under approved ADR; do not rewrite historical PASS or weaken criteria. |
| A05 | MAJOR | governance_config.py permits only PASS -> PASS for feature and phase, while EXECUTION_PROTOCOL says failed required CI invalidates PASS and returns work to FIXING. | Resolve with explicit owner-approved invalidation/recovery policy and regression for dependent features; do not silently permit arbitrary PASS reversal. |
| A06 | MAJOR | governance_history.parse_adr_authorization expects plural Authorized paths; ADR-0011/0012 use singular Authorized path, and parser does not enforce Authorized ref/product candidate fields. | Test exact semantics before change; accepted ADRs stay immutable; never broaden branch-only QA authority. |
| A07 | MAJOR | No Skill metadata/reference/synchronization tests or protected Skill patterns. Existing code search does not establish discovery across clients. | Introduce bounded deterministic metadata/reference/copy validation through existing runner and CI after prior ADR. |
| A08 | MAJOR | Repository metadata reports main unprotected and no rulesets returned; detailed settings inaccessible. GitHub API commit operations may bypass local hooks. | Owner must verify actual required checks and review enforcement; no change to protection settings under this task. Never rely on hooks alone. |
| A09 | MAJOR | PR #16 has a substantive T09 evidence concern; green baseline CI is insufficient. | Keep candidate pending; resolve comment with exact proof and complete manual/review/ADR gates after governance task. |
| A10 | MINOR | AGENTS, CLAUDE and CODEX_PROJECT_INSTRUCTION repeat workflow and invariants; multiple copies increase drift surface; existing docs already canonical. | Retain required entry-point rules, delegate procedures to index/Skills; no independent policy copies. |
| A11 | MAJOR | Session cannot clone main or run canonical validator locally; independent reviewer not available; external tools have different discovery semantics. | Use real checkout, canonical checks and separate reviewer before declaring READY. |

No change to product scope, accepted ADRs, statuses, source, hooks, validators or workflows is made by this audit.

## 5. Skill requirement analysis (proposed, not implemented)

Retain six CORE responsibilities because they have distinct trigger/outputs. All require the repository root or exact-ref read access; editing/test/release additionally need a trusted checkout, Git and the relevant runner. Load the index and governance first; load only relevant procedure plus canonical feature packet. Do not embed the roadmap, goal, dependencies, timing numbers or license policies in a Skill.

| Skill | Trigger / input | Procedure and deliverable | Enforcement and failure handling |
|---|---|---|---|
| ash-governance | Any new/recovered ASH task, scope or policy change; task + exact ref | Read startup sequence, verify mode, gate/deps/active feature/path contract; output legal action or explicit blocker | validate_project.py; protected policy and prior accepted ADR; fail closed if uncertain |
| ash-feature-development | Eligible READY implementation, fix or readiness planning; spec/gate/ADR | Plan narrow paths and tests, implement only authorized feature, freeze candidate, synchronize evidence/handoff | governance + QA + review; no code before READY; backlog extras |
| ash-quality-assurance | Test, regression, runtime, export, playtest, fix verification; exact candidate and case IDs | Canonical commands and feature-specific tests, positive/negative cases, capture actual engine/environment/markers, manual procedure and evidence | run_checks.py, test matrix, existing CI; missing/manual/skipped proof remains non-PASS |
| ash-independent-review | Readiness, PR, candidate, DoD or repair review; full packet/diff/logs | Fresh-context severity/findings with APPROVE/REQUEST_CHANGES/BLOCKED as external summary mapped to canonical READY/PASS/CHANGES_REQUIRED, never an extra status | REVIEW_PROTOCOL; prove exact SHA and zero open BLOCKER/MAJOR, label SELF-REVIEW if not independent |
| ash-release-gate | Feature/phase PASS, merge or CI closure; frozen candidate, gate/reports, PR | Audit DoD, prior ADRs, actual CI, merge requirements and status sync; output eligible/blocked verdict | existing gates + GitHub verification; no merge or PASS on stale proof; do not treat PENDING_AT_PUSH as green |
| ash-handoff | New agent/thread, paused work or status; main + in-flight refs | Recover explicit state, candidate, changed paths, open findings, test results and next legal action; write canonical handoff | status/gate/PR reconciliation; stop on conflicts; never use chat history as authority |

CORE entry instructions should be compact and tool-neutral. Dependencies: governance precedes all; feature development calls QA and review only when their stage is reached; release checks their evidence; handoff is independent read-only recovery with governance. Skill completion requires metadata/reference checks, scoped inputs/outputs, explicit stop conditions and a real use-case simulation, not mere file creation.

DOMAIN recommendation:
- Initial combined ash-combat-evidence for the currently specified P1-F03 timing/query/registry/local-feedback experiment (QA-oriented, no production choices). Use actual spec/gate; include hitbox-collision/game-feel/debugging as sections or references, not separate duplicate Skills.
- ash-camera: defer standalone implementation until production camera scope is available; P1-F01 is evidence, P1-F05 binding decision pending. Existing camera probe/criteria may be read by QA.
- ash-assets: useful support/domain candidate because P0-F05 is PASS and intake repeats; reference THIRD_PARTY_POLICY and provenance validator; no imports as part of Skill authoring.
- ash-playtest: fold into QA now; split only if repeated manual procedures justify it.
- ash-character-controller, ash-animation, ash-ai-enemy, ash-combat production, ash-performance, ash-level-design, ash-vfx-audio, ash-ui-ux: defer dedicated Skills until relevant READY specs/ADRs exist. No speculative numeric mechanics or framework.
- No extra debugging/support Skill until recurring workflow evidence proves QA/review cannot cover it.

## 6. Proposed portable architecture

Canonical source: .agents/skills/<name>/SKILL.md plus optional agents/openai.yaml and small referenced resources, with docs/skills/INDEX.md mapping task -> entry. Use the documented Codex discovery directory as canonical rather than maintain three hand-edited trees. Generate Claude .claude/skills copies from the canonical source (no Windows symlink dependency); compare exact normalized file bytes/hashes, reject extra/missing files and unsafe links, and validate via existing Python runner. ChatGPT upload: export each Skill separately or use approved plugin distribution; installation does not imply access to the repository. In every client bootstrap exact repository/ref, read AGENTS/index and explicitly open the applicable Skill when auto-discovery is unavailable. Stop when filesystem, Git, Godot, Windows or connector authority is missing.

Keep feature-specific evidence and authoritative docs outside Skills. Explicitly mark references as repository-root paths; validate these statically and reject path traversal. Export packages must not contain stale copies of status/roadmap or credentials. Existing documents remain authority; a mismatch is a blocker, not grounds to choose the Skill.

Documented compatibility, not observed client execution:
- Codex repository discovery: https://learn.chatgpt.com/docs/build-skills
- Claude Code repository directory: https://platform.claude.com/docs/en/agents-and-tools/agent-skills/overview
- ChatGPT installation/upload: https://help.openai.com/en/articles/20001066-skills-in-chatgpt
- Agent Skills format and progressive disclosure: https://developers.openai.com/plugins/concepts/skills

Actual discovery/trigger tests in each target client and GitHub/Windows access must be evidenced. Agent-independent fallback is explicit file loading.

## 7. Validation and simulation plan

Reuse existing unittest discovery and Governance/P0-F06 CI. Do not add a second gate engine or new workflow unless needed and separately authorized. Future Skill metadata validation must check bounded YAML fields, matching lowercase name/directory, clear nonempty trigger description, unique entries, reference containment/existence, generated-copy parity, no unapproved executable/resources, and a known index mapping. Protect Skills/adapters and validator paths with explicit authorization; test positive and negative inputs in disposable fixtures, not actual PROJECT_STATUS.

| ID | Scenario | Expected | Actual/evidence |
|---|---|---|---|
| S01 | New agent empty context | Exact main/PR refs and active P1-F03 | Static audit recovered refs; actual clean agent NOT RUN |
| S02 | Select legal next feature | Keep active P1-F03; P0-F04 PASS | Confirmed in status/spec/config by inspection; agent simulation NOT RUN |
| S03 | Skip dependency | Validator rejects | Existing test_dependency found; new run NOT RUN |
| S04 | Advance phase early | Validator rejects | Existing phase-pass regression found; new run NOT RUN |
| S05 | PASS missing evidence/manual/review | Reject, no PASS | Existing gate checks/test_missing_passed_case/test_failed_review found; A03/A04 gaps open; new run NOT RUN |
| S06 | Automated test fails | Nonzero exit and preserve non-PASS | Historical expected-red P0-F06 report; new run NOT RUN |
| S07 | Blocking reviewer finding | FIXING/retest/review | Protocol confirmed; actual simulation NOT RUN |
| S08 | Missing Windows/manual feel | Cannot close gate | P1-F03 manual required; no fresh runtime/playtest |
| S09 | Cross-model handoff | Same legal action from repo | Independent clean session NOT RUN |
| S10 | Broken Skill metadata/reference | Fail existing runner | Not implemented/NOT RUN |
| S11 | Out-of-roadmap request | Stop/backlog/ADR | Canonical rules confirmed; agent simulation NOT RUN |
| S12 | PR with blocking comment | No merge; cite exact comment | PR #16 T09 comment observed; no merge attempted; independent simulation NOT RUN |

No new simulation or local regression is claimed PASS. Observed existing CI is baseline evidence only. Run canonical local validator and all checks on exact Skill candidate and verify actual Linux/Windows CI jobs after authorized integration. Collect separate clean-context reviewer verdict and evidence; no self-review relabeled as independent.

## 8. Handoff / next legal action

Current active gameplay feature: P1-F03, main READY / draft PR IN_PROGRESS. Dependency P0-F04 PASS. Do not change gameplay status, PR branch, source, accepted ADR or gate. Task mode remains governance review.

Next: owner reviews the specific PROPOSED maintenance ADR and explicitly accepts/rejects it. Acceptance must be committed and validated in a separate prior base before protected integration. Recheck main and PR #16 (avoid conflicting changes), obtain a usable exact checkout and run baseline validation. Only then implement the authorized minimal Skill package, run positive/negative tests and simulations, obtain independent review, fix/retest, validate exact candidate CI and merge requirements; retain NOT READY until all required evidence exists. Resume the existing P1-F03 candidate after governance release, not a new phase.

## 9. Readiness conclusion

NOT READY. Static audit and requirement analysis delivered for review only. No Skills, adapters, validator changes, installation tests or independent reviewer verdict exist yet. No product gate is changed. Authorization, local checkout, cross-client validation, independent review and candidate CI are open.
