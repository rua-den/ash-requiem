# Governance Enforcement Contract

**Status:** canonical enforcement contract

This document defines which feature gates are machine-checked, which remain human review duties, and how protected changes are authorized after the governance bootstrap.

## 1. Machine-readable feature gate

Every feature at `READY` or later must reference:

```text
docs/evidence/<feature-id>/gate.json
```

The gate follows `docs/templates/FEATURE_GATE.json` and contains:

- feature/spec identity;
- readiness verdict and readiness report;
- planned and passed test case IDs;
- manual validation verdict;
- candidate commit;
- scope-audit verdict;
- implementation-review verdict and open finding counts;
- Definition of Done verdict;
- remote-CI state.

Markdown reports contain the detailed reasoning. The JSON gate provides the verdicts and identity links that the validator can verify.

## 2. READY enforcement

`READY` or any later execution state requires:

- a gate file exists;
- feature and spec identity match `PROJECT_STATUS.json`;
- readiness verdict is `READY`;
- readiness report exists and declares `READY`;
- open readiness BLOCKER and MAJOR counts are zero;
- every stable test ID written in the feature spec is present in the gate’s required test list;
- dependencies are already `PASS`.

This does not automate semantic readiness judgment. A reviewer still decides whether the outcome, scope, tests, and DoD are good enough.

## 3. PASS enforcement

Feature `PASS` additionally requires:

- a valid candidate commit SHA;
- `PROJECT_STATUS.json.verified_commit` equals that candidate;
- test verdict `PASS`;
- every required case appears in the passed-case set;
- test report exists, identifies the candidate, and declares PASS;
- required manual validation is PASS, or explicitly `NOT_REQUIRED` with a reason for non-player-facing features;
- scope audit is PASS and identifies the candidate;
- implementation review is PASS, identifies the candidate, and has zero open BLOCKER/MAJOR findings;
- DoD verdict is COMPLETE;
- all referenced reports exist and are linked from project status;
- remote CI is either `PENDING_AT_PUSH` or `PASS`.

`PENDING_AT_PUSH` exists because the repository cannot record the result of the CI run that has not started yet. A failed required CI run invalidates the PASS claim and requires a FIXING cycle. Branch/ruleset enforcement remains an administrative trust boundary.

## 4. Batched completion

The local workflow still executes all stages:

```text
READY → IN_PROGRESS → TESTING → REVIEW → FIXING as needed → PASS
```

Those logical stages do not need one Git commit each.

A delivered commit may transition from `READY`, `IN_PROGRESS`, `TESTING`, `REVIEW`, or `FIXING` directly to `PASS` only when its machine-readable completion gate is valid. This permits one batched delivery while preserving proof of the omitted intermediate working states in the reports and work log.

## 5. Protected changes after P0-F01

After `P0-F01` is PASS:

- protected files may change only for the current active feature;
- authorization must come from an owner-accepted ADR that already existed in the **base commit of the push or staged change**;
- an ADR added or marked accepted in the same push cannot authorize that push;
- accepted ADR files are immutable; corrections or supersession require a new ADR;
- an authorization ADR declares:

```text
- **Authorized feature:** Px-Fyy
- **Authorized paths:** `exact/path`; `narrow/glob/**`
```

This creates an owner-visible decision checkpoint before protected contracts are changed. It does not cryptographically prove who typed the approval; repository administration and owner review remain the outer trust boundary.

## 6. Protected and required material

The validator protects the product contracts, AI instructions, workflow/test/review contracts, templates, governance scripts, hooks, and CI workflows. It also requires the current canonical documents, accepted bootstrap ADRs, first implementation specs, and gate template to exist.

Deleting a protected file is treated the same as editing it.

## 7. Remote range validation

CI validates every commit from the push/PR base to `HEAD`:

- status/dependency correctness at each commit;
- legal or gate-backed batced transitions;
- protected-file authorization;
- accepted-ADR immutability;
- commit-message policy;
- final-tree required files, provenance, and spike isolation;
- governance regression tests.

A later commit cannot hide an invalid earlier commit in the same push.

## 8. Manual gates that remain mandatory

The validator does not understand player experience or arbitrary code semantics. Builder and reviewer must still perform:

- complete diff versus allowed/conditional/forbidden paths;
- semantic detection of future-phase work hidden under an allowed path;
- evidence-backed DoD audit rather than checkbox theater;
- gameplay feel, camera comfort, readability, fairness, and tuning judgment;
- license/source review beyond manifest field presence.

Agents must never claim these checks are automated.

## 9. P0 provenance boundary

`P0-F01` owns the conservative policy, empty ledgers, research-only records, and bootstrap validation needed to prevent unsafe files before implementation.

`P0-F05` owns production hardening against the real Godot tree: project-owned asset intake, unknown-file rejection, direct-source reuse records, notice consistency, allow/reject fixtures, and proof that local/CI checks block unsafe material.

Existing policy files created during P0-F01 are foundations, not evidence that P0-F05 is already complete.
