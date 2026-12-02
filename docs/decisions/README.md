# Architecture and Product Decision Records

ADRs record decisions that affect protected scope, gameplay relationships, architecture boundaries, workflow, engine/dependency choices, licensing policy, or multiple downstream features.

## Status values

- `PROPOSED` — under review; not authoritative.
- `ACCEPTED` — authoritative from its acceptance commit onward.
- `REJECTED` — considered and not chosen; retained to prevent repeated debate without new evidence.
- `SUPERSEDED` — replaced by another ADR; link both directions.
- `DEPRECATED` — no longer applicable but not replaced by a single decision.

Only `ACCEPTED` ADRs authorize protected changes.

## Filename

```text
ADR-0001-short-kebab-title.md
```

Numbers are never reused.

## Required content

Every ADR includes:

- status and date;
- owner/decision authority;
- feature or phase context;
- problem and evidence;
- decision drivers;
- considered options;
- decision;
- consequences and tradeoffs;
- affected documents/code/features;
- test and migration impact;
- rollback/supersession plan;
- owner acceptance record.

Use `docs/templates/ADR.md`.

## When an ADR is mandatory

- change to `PROJECT_CHARTER.md` or v1 non-goals;
- change to a protected gameplay relationship;
- phase/feature removal, reordering, or deferral;
- camera/targeting/Issen decision after P1;
- engine version or renderer/physics change;
- authoritative combat timing, action state, hit query, or hitstop model change;
- new global state/service-locator policy;
- third-party license-policy exception;
- production dependency or architecture boundary with broad downstream effect;
- post-P7 scope unlock.

## Evidence rule

P1 decision ADRs must cite the exact spike commit and evidence report. Preference alone is not sufficient.

## Acceptance rule

An AI agent may draft and recommend an ADR. Protected scope changes require explicit repository-owner acceptance recorded in the ADR. Technical ADRs already delegated by the owner may be accepted through the formal review workflow, but may not contradict the charter.
