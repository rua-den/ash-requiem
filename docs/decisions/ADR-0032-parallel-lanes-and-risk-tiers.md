# ADR-0032 — Bounded parallel feature lanes, risk tiers and governance consolidation

- **Status:** ACCEPTED
- **Date:** 2026-12-07
- **Owner/authority:** repository owner
- **Feature/phase:** governance maintenance during P3 (active feature P3-F02, READY at the planning base)
- **Supersedes:** none (amends EXECUTION_PROTOCOL §1 and AGENTS.md "One feature, one scope contract" through the authorized paths below)
- **Superseded by:** none
- **Authorization kind:** maintenance
- **Authorized feature:** P3-F02
- **Authorized paths:** `AGENTS.md`; `CLAUDE.md`; `docs/INDEX.md`; `docs/CODEX_PROJECT_INSTRUCTION.md`; `docs/EXECUTION_PROTOCOL.md`; `docs/FEATURE_WORKFLOW.md`; `docs/GOVERNANCE_ENFORCEMENT.md`; `docs/REVIEW_PROTOCOL.md`; `docs/templates/FEATURE_GATE.json`; `docs/templates/FEATURE_SPEC.md`; `scripts/governance_config.py`; `scripts/governance_status.py`; `scripts/governance_history.py`; `scripts/governance_gate.py`; `scripts/test_governance.py`; `scripts/test_governance_hardening.py`; `docs/PROJECT_STATUS.json`
- **Authorized repository:** 1479629739
- **Authorized source ref:** refs/heads/codex/governance-parallel-lanes-impl
- **Authorized destination ref:** refs/heads/main
- **Authorization planning base:** 5c6180d3ea057d76396cf9b9824f32842b185254


## Context and problem

P0–P2 and P3-F01 are PASS. The process has protected the goal well. Nothing outside the charter has been built, and spike isolation, provenance and gate identity hold. The cost is now out of proportion to the drift risk:

- Production game code is about 2k lines, while the docs hold about 16k lines of Markdown, the governance scripts about 6k lines of Python, and there are 31 ADRs.
- Only one feature may be execution-active. The prose allows owner-authorized parallel work (EXECUTION_PROTOCOL.md §1), but `scripts/governance_status.py` rejects more than one active feature and keeps a single scalar `active_feature`. The exception can never be used.
- The dependency graph in `scripts/governance_config.py` already allows P3-F02, P3-F03 and P3-F04 to start today. They are serialized only by process.
- A presentation-only change to a PASS feature needs a maintenance ADR. ADR-0030 then had to be republished as ADR-0031 only because the parser rejects `- **Decision:** ACCEPTED` in bold.
- The same rule paragraphs are copied verbatim into AGENTS.md, CLAUDE.md, INDEX.md and EXECUTION_PROTOCOL.md. Startup asks for about 13 documents, and the read-order and authority lists disagree with each other. Agents skim or run out of context, and that is itself a drift risk.

The owner wants parallel delivery without loosening the protection against goal drift.

## Constraints

- Goal lock `AR-CLV1`, the charter, the gameplay contract, the roadmap, the feature catalog and the dependency graph do not change.
- Phase order does not change. No feature of phase N+1 starts before phase N is PASS.
- The provenance, spike isolation, accepted-ADR immutability and prior-base authorization rules for protected paths stay as they are.
- The six repository Skills (ADR-0015 regime) are out of scope. Any wording that conflicts with this ADR is corrected by a later, separate Skill-maintenance ADR. Until then, this ADR prevails for lane rules only.

## Decision drivers

1. Zero tolerance for goal or phase drift (owner priority).
2. Throughput: independent features in the same phase should not wait on each other.
3. Machine enforcement over prose: every new freedom gets a matching validator rule.
4. Smaller instruction surface for agents.

## Options considered

### Option A — Keep serial execution, only trim the docs

Lowest risk, no throughput gain. Rejected because the owner asked for parallel work.

### Option B — Unbounded parallel features across phases

Maximum throughput, but this is exactly how drift enters: later-phase systems get built early and the phase gates lose their meaning. Rejected.

### Option C — Bounded lanes inside the active phase, with machine-checked path ownership (selected)

Parallel work stays inside the current phase and the dependency graph, under a hard cap and with non-overlapping owned paths. Shared hub files are claimed by one lane at a time, and integration stays serial.

### Option D — Split PROJECT_STATUS.json into per-feature files

This removes merge conflicts on the status file, but every status/history loader would have to be rewritten. It is deferred: per-entry ownership (rule 4 below) is enough for three lanes. It can be revisited by a new ADR if conflicts become costly.

## Decision

### 1. Lanes

1. Replace the scalar `active_feature` with `active_features`, a list. `active_phase` remains, and every listed feature must belong to it. During migration the validator accepts the old scalar as a one-item list.
2. Hard cap: `MAX_PARALLEL_LANES = 3`, defined in `scripts/governance_config.py` (protected). `PROJECT_STATUS.json` may hold `max_parallel_lanes`, but only to lower the cap. The validator uses the smaller of the two values.
3. Every listed feature must have all its dependencies PASS, a READY gate, and zero open readiness BLOCKER/MAJOR, exactly as one active feature does today.
4. Each active feature declares `owned_paths` (exact paths or narrow globs) in its gate.json. The validator rejects:
   - owned paths that overlap between active features;
   - a lane's changed files that fall outside its `owned_paths`, plus the shared files it holds by claim, plus its own `docs/features/<id>*`, `docs/evidence/<id>/**` and its own `PROJECT_STATUS.json` feature entry.
5. Shared hub files are listed in `SHARED_HUB_FILES` in `scripts/governance_config.py` (protected). The initial list:
   - `game/player/player.gd`
   - `game/combat/action_runner.gd`
   - `game/player/player_motor.gd`
   - `game/player/player_input.gd`
   - `tests/test_runner.gd`
   - `project.godot`

   A lane may edit a hub file only while it holds the claim, recorded as `hub_claims` in its gate.json. At most one active lane holds each hub file. A claim is released when the lane integrates or returns to PLANNED. `docs/asset_manifest.csv` is append-only and needs no claim.
6. Starting a second or third lane requires an owner start record in that feature's gate (`lane_start.approved_by`, date, reference). An agent may not create it on the owner's behalf.
7. Integration stays serial: one feature merges to `main` at a time, through its own branch and PR. Every other lane then rebases onto the new `main`, re-freezes, and reruns its full required tests and regressions before review. Evidence must name the post-rebase candidate SHA, so existing gate identity rules are unchanged.
8. Maintenance and feature grants resolve against `active_features` instead of the single scalar. A grant still authorizes only changes delivered by its own named feature's lane. It never widens another lane's paths.

### 2. Risk tiers

| Tier | Applies to | Gate |
| --- | --- | --- |
| **L — presentation/data patch** | Changing only presentation or tuning data (`.tres` animation/visual resources, lab scene presentation, placeholder visuals) of an already-PASS feature, inside that feature's original spec paths, while authoritative timing, hit, motor, input and action data stay unchanged | No ADR. A short patch record under `docs/evidence/<feature-id>/patches/`; the feature's existing deterministic replay must produce authoritative (non-render) state identical to the last PASS baseline at every tick of every required render cap; independent visual review; required CI. Any authoritative difference, or any path outside the original spec, makes it Tier F. |
| **F — feature** | Any new behaviour or code under `game/`, `tests/`, or any authoritative data | The current DoR/Stage A, DoD/Stage B, gate.json and CI rules, unchanged |
| **G — governance/goal** | Protected paths | Prior-base owner-accepted ADR, unchanged |

Tier L ends the ADR-0030/0031 pattern. It is safe because the deterministic replay proves that combat behaviour did not move.

### 3. ADR parsing

`adr_text_is_accepted` accepts both `- Decision: ACCEPTED` and `- **Decision:** ACCEPTED`, and both bold and plain `Status`. Owner-record and immutability rules are unchanged. Formatting alone must never invalidate an owner decision again.

### 4. Document consolidation (no semantic change beyond §1–§3)

- AGENTS.md becomes the single short entry point. CLAUDE.md and CODEX_PROJECT_INSTRUCTION.md point to it instead of repeating it.
- The CI-quarantine paragraph and the Skills paragraph exist once, in GOVERNANCE_ENFORCEMENT.md, and are linked from everywhere else.
- One startup read set in INDEX.md:
  - charter
  - gameplay contract
  - PROJECT_STATUS.json
  - FEATURE_WORKFLOW.md
  - the active spec, gate.json and its ADRs
  - other documents only when the task touches their topic
- One authority order, in AGENTS.md. The others link to it.
- EXECUTION_PROTOCOL.md keeps the state machine, delivery and lane rules. The DoD list lives only in FEATURE_WORKFLOW.md.
- The 10-item pre-edit report is required for Tier F/G work, not for Tier L or read-only sessions.

### 5. Invariants that stay mandatory and machine-checked

- goal lock text, ID and revision;
- feature and phase ID sets, the dependency graph, and the phase barrier;
- gate identity: candidate = tested = reviewed commit, required test IDs ⊆ passed test IDs, open BLOCKER/MAJOR = 0;
- prior-base ADR for protected paths, and accepted-ADR immutability;
- spike isolation, provenance and asset manifest;
- new: the lane cap, owned-path non-overlap, the out-of-lane-change check and hub-file single claim.

## Consequences

### Positive

- Up to three P3 features can progress at once (for example P3-F02 heavy, P3-F03 dash attack, P3-F04 dodge), and later P6-F04 alongside P6-F01–F03.
- Presentation fixes stop consuming ADRs.
- The agent startup cost drops sharply and there is a single source for each rule.

### Negative/tradeoffs

- Rebase and retest cost for lanes that integrate later.
- Hub-file claims can serialize lanes that all need `player.gd`. Specs should prefer new files and one-line registrations in hubs.
- The governance code grows slightly (lane checks) before it can shrink.

### Risks and mitigations

- **Semantic drift that path checks cannot see.** Stage A/B independent review is unchanged, and the phase gate (P3-F08) still reviews cohesion across all lanes.
- **The owner becomes a bottleneck for lane starts.** That is intended. The cap and start records are the owner's throttle.
- **Status-file merge conflicts.** Each lane edits only its own feature entry. The integrator resolves `active_features` serially.

## Affected scope

- Canonical documents: the authorized paths above.
- Feature IDs: none change outcome, dependency or scope. P3-F02 remains BLOCKED until its own blockers clear.
- Code/data paths: governance scripts and templates only. No `game/`, `spikes/` or `tests/` gameplay change.
- Third-party/provenance: none.

## Migration/implementation plan

1. Owner reviews this proposal, edits it if needed, sets acceptance fields, and publishes this ADR alone as a sole-parent commit on the planning base on `main`.
2. Verify that `grants_at_ref` registers this grant and that both required main workflows pass on that commit.
3. On `refs/heads/codex/governance-parallel-lanes-impl`, from that new base, prepare one atomic commit with §1–§4 and governance tests:
   - lane cap;
   - path overlap;
   - out-of-lane change;
   - hub double claim;
   - bold Decision acceptance;
   - Tier L acceptance: changes to a PASS feature's own spec paths with a recorded patch, and rejection otherwise;
   - legacy scalar migration.
4. Independent review of the full diff against this ADR and §5. Then PR, required CI and owner attestation as for any maintenance delivery.
5. Until step 4 integrates, the single-active-feature rule remains in force.

## Validation plan

- Positive and negative governance tests for every new rule in §1–§3.
- `python scripts/validate_project.py --all` and `python scripts/run_checks.py --all --require-godot` pass on the candidate.
- A dry-run status with three READY P3 features and disjoint `owned_paths` validates. Overlapping paths, a fourth lane, a phase-P4 feature or a double hub claim each fail.

## Rollback or supersession

A new ADR restores `MAX_PARALLEL_LANES = 1`. The owner may also lower `max_parallel_lanes` to 1 in status at any time without an ADR. Lane metadata is additive and can be ignored once the cap is 1.

## Owner acceptance

- Decision: ACCEPTED
- Accepted by: Repository owner, who wrote "chấp nhận ADR-0032" in the ASH REQUIEM Claude Code session on 2026-12-07 ICT.
- Date: 2026-12-07
- Commit/reference: Proposal reviewed at `e724cac` (parent `2f079796b52fa6f9a7b9842624345ea160ad06d9`), with self-review fixes to the Tier L replay identity, grant lane binding and Tier L tests.
- Notes: Before publication, the source ref was mechanically corrected to the `refs/heads/codex/` namespace that the validator requires. The first draft used planning base `2f079796b52fa6f9a7b9842624345ea160ad06d9`, but `main` advanced to `5c6180d3ea057d76396cf9b9824f32842b185254` (P3-F02 Stage A) before that draft was published. In the same session the repository owner then wrote "Chấp nhận ADR-0032 với planning base 5c6180d", accepting this redraft. Only the planning base and the P3-F02 READY note changed; the decision text is unchanged. The drafting agent did not independently verify the accepting user's repository-owner identity.
