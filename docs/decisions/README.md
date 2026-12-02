# Architecture and Product Decision Records

ADRs record protected product, workflow, architecture, toolchain, and licensing decisions.

## Status

- `PROPOSED`: not authoritative.
- `ACCEPTED`: owner-approved and authoritative.
- `REJECTED`: considered but not chosen.
- `SUPERSEDED`: retained unchanged; a newer ADR replaces it.
- `DEPRECATED`: retained unchanged but no longer applicable.

## Acceptance record

An accepted ADR includes:

- `Status: ACCEPTED`;
- `Decision: ACCEPTED`;
- non-placeholder `Accepted by` or `Accepted/rejected by` owner record;
- date and evidence/reference.

After P0-F01 PASS, file content alone is not enough to authorize a protected change in the same push.

## Protected-change authorization

An ADR intended to authorize protected file changes additionally declares:

```text
- **Authorized feature:** Px-Fyy
- **Authorized paths:** `exact/path`; `narrow/glob/**`
```

The ADR must already exist and be accepted in the **base commit of the push or staged change**. An ADR added or accepted in the same push cannot authorize that push. This forces an owner-visible checkpoint.

Accepted ADR files are immutable after the bootstrap. Correct or supersede them with a new ADR; do not edit history.

## When mandatory

Use an ADR for:

- product goal/non-goal changes;
- phase/feature removal, reordering, deferral, or material scope boundary;
- engine/renderer/physics decision;
- camera, targeting, Issen, combat clock, hit query, or hitstop architecture;
- global-state policy;
- protected workflow/test/review weakening;
- third-party policy exception;
- post-P7 scope unlock.

An AI may draft/recommend an ADR. It may not invent owner approval.
