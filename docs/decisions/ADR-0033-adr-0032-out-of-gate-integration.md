# ADR-0033 — Record the out-of-gate integration of the ADR-0032 delivery

- **Status:** PROPOSED
- **Date:** 2026-12-08
- **Owner/authority:** repository owner
- **Feature/phase:** governance incident during P3 (active feature P3-F02)
- **Supersedes:** none
- **Superseded by:** none

This ADR authorizes no path. It records an incident and the owner's decision about it.

## Context and problem

ADR-0032 granted a one-use maintenance delivery:

- source `refs/heads/codex/governance-parallel-lanes-impl`;
- base `58e5c12bff3c0a54d55de58e3861fb048f253604`;
- exactly 17 paths.

GOVERNANCE_ENFORCEMENT §10 requires that delivery to reach `main` through these steps:

1. one PR from that source;
2. a human GitHub approval from a distinct account, carrying `AR_INDEPENDENT_REVIEW`;
3. an unedited owner `AR_OWNER_APPROVAL` comment;
4. required PR CI;
5. a merge commit that preserves the candidate.

That is not what happened. On 2026-12-08 the candidate `b08debfa0ff590c81755bf841f55af72d377ef0e` was pushed directly to `main` as a fast-forward from `58e5c12`:

- no PR was ever opened from the source ref;
- no independent review or owner attestation exists;
- no merge commit exists.

Both required main workflows failed on that push:

- Governance run 47879909606;
- P0-F06 Runtime and Windows CI run 47879909303.

A local reproduction of the Governance range check fails before it reaches the PR checks, with "trusted GitHub event context unavailable". On GitHub, the code path reaches the PR lookup in `maintenance_delivery`, and with no PR from the source ref it denies the range with "missing or ambiguous single-use PR". The P0-F06 log was not read: no authenticated access was available.

The push was possible because:

- `main` has no branch protection;
- on the integrating workstation, the global `core.hooksPath` overrides the repository `.githooks`, so the `pre-push` check never ran.

## Evidence about the integrated content

The drafting agent ran these checks on a clean checkout of `b08debf` on 2026-12-08:

- `python scripts/validate_project.py --all`: PASSED.
- `python scripts/run_checks.py --all --require-godot` with Godot 4.7.2 stable, Windows: PASSED. This covered:
  - governance validation;
  - 140 governance regression tests;
  - headless import/startup smoke;
  - automated Godot tests, 13 of 13 suites PASS.

Other facts about the candidate:

- Its tree is byte-identical to the candidate prepared under the ADR-0032 grant.
- It changes exactly the 17 authorized paths and has the single parent `58e5c12`.
- Its 16 code and documentation files are identical to the candidate that received an independent agent review (`e3c6ced`). Only `docs/PROJECT_STATUS.json` was rebased.

That review was an AI-agent review, not the distinct human review that §10 requires. The missing human review is the gap this ADR records.

## Decision

The repository owner accepts `b08debf` on `main` as the effective ADR-0032 delivery, and does not revert it. Reasons:

- A revert would itself change the same 17 protected paths without authority.
- It would also add a second unauthorized integration rather than repair the first.

Accordingly:

1. **The ADR-0032 grant is closed.** It is treated as consumed by `b08debf`. Its source ref `refs/heads/codex/governance-parallel-lanes-impl` must never be used again, and no PR may be opened from it.
2. **The red runs stay red.** The two failed main runs on `b08debf` stay as historical record. They are not quarantined, re-run as PASS, or cited as passing evidence. The integration receipt for ADR-0032 is "out of gate, recorded by ADR-0033".
3. **The failed gate is not waived.** Distinct human review was skipped for this delivery. This ADR does not weaken that requirement for any future delivery.
4. **ADR-0032 rules apply from here on.** The rules on `main` are those of ADR-0032 as integrated. Later pushes are validated over their own ranges from `b08debf` onward.

## Corrective actions (owner, outside this ADR)

These are recommended, not authorized here:

- Enable branch protection on `main`:
  - require the Governance and P0-F06 checks;
  - block force-pushes;
  - require a PR for any delivery that needs one.
- On each workstation, run the repository hooks:
  - set `git config core.hooksPath .githooks` locally;
  - if a global hook must also run, use a wrapper that calls both.
- Delete the spent remote branch `codex/governance-parallel-lanes-impl` once this ADR is published.

## Affected scope

- Canonical documents: none changed. This ADR is a record only.
- Feature IDs: none. P3-F02 stays READY and keeps its own gates, including the human T04 playtest.
- Code, data, third-party and provenance: none.

## Validation plan

- This ADR is published alone, as a sole-parent commit on `b08debf`.
- `python scripts/validate_project.py --all` passes on that commit.
- The next push to `main` is checked over its own range. If either required workflow fails again, investigate that failure; do not assume it comes from this incident.

## Owner acceptance

- Decision: PENDING
- Accepted by: pending
- Date: pending
- Commit/reference: pending
- Notes: Drafted by an AI agent. Only the repository owner may accept it.
