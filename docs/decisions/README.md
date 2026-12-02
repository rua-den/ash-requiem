# Architecture and Product Decision Records

ADRs record decisions affecting protected scope, gameplay relationships, architecture boundaries, workflow, engine/dependency choices, licensing policy, feature readiness/scope/DoD, or multiple downstream features.

## Current accepted ADRs

| ADR | Decision |
|---|---|
| `ADR-0001-governance-and-clean-project.md` | Clean original project, governance bootstrap, conservative third-party policy |
| `ADR-0002-batched-delivery.md` | Direct-main batched delivery; no state-only pushes |
| `ADR-0003-feature-contract-workflow.md` | Canonical Definition of Ready, Scope Contract, and Definition of Done |

## Status values

- `PROPOSED` — under review; not authoritative.
- `ACCEPTED` — authoritative from its acceptance commit onward.
- `REJECTED` — considered and not chosen; retained to prevent repeated debate without new evidence.
- `SUPERSEDED` — replaced by another ADR; link both directions.
- `DEPRECATED` — no longer applicable but not replaced by one decision.

Only `ACCEPTED` ADRs authorize protected changes.

## Filename

```text
ADR-0001-short-kebab-title.md
```

Numbers are never reused.

## Required content

Every ADR includes:

- status/date;
- owner/decision authority;
- feature/phase context;
- problem/evidence;
- decision drivers;
- considered options;
- decision;
- consequences/tradeoffs;
- affected documents/code/features;
- test/migration impact;
- rollback/supersession plan;
- owner acceptance record.

Use `docs/templates/ADR.md`.

## When an ADR is mandatory

- change to `PROJECT_CHARTER.md` or v1 non-goals;
- change to a protected gameplay relationship;
- phase/feature removal, reordering, dependency change, or deferral;
- material expansion of a feature Scope Contract;
- weakening/removal of Definition of Ready, Definition of Done, test, review, or provenance gates;
- camera/targeting/Issen production decision after P1;
- engine version or renderer/physics change;
- authoritative combat timing, action state, hit query, or hitstop model change;
- new global state/service-locator policy;
- third-party license-policy exception;
- production dependency or architecture boundary with broad downstream effect;
- post-P7 scope unlock.

Clarification or a minor implementation adjustment inside the accepted outcome/architecture boundary may update the feature spec without an ADR, but must be documented before implementation continues and acknowledged in readiness/review evidence.

## Evidence rule

P1 decision ADRs must cite exact spike candidate/commit and evidence report. Preference alone is insufficient.

## Acceptance rule

An AI agent may draft and recommend an ADR. Protected scope/process changes require explicit repository-owner acceptance recorded in the ADR. Technical ADRs already delegated by the owner may be accepted through formal review, but may not contradict the charter.
