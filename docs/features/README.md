# Feature Specifications

`FEATURE_CATALOG.md` defines stable scope and dependencies. This directory contains the implementation-ready contract for each feature.

## Lifecycle

1. Copy `docs/templates/FEATURE_SPEC.md`.
2. Name it `<feature-id>-<slug>.md`.
3. Resolve every placeholder.
4. Cross-check catalog, charter, gameplay contract, ADRs, architecture, tests, and provenance.
5. Review the spec.
6. Set both spec and `PROJECT_STATUS.json` to `READY` only when dependencies are `PASS`.
7. Append work-log entries throughout implementation.
8. Link final evidence and verified commit before status becomes `PASS`.

## Rules

- The catalog remains the scope ceiling. A spec may add detail or stricter proof; it may not silently add product scope or weaken catalog acceptance.
- One active feature is the default.
- A feature spec cannot cite future unaccepted ADRs as authority.
- If implementation requires materially different behavior, return to spec/ADR review before coding the difference.
- Do not duplicate full canonical contracts; link them and define feature-specific application.
- Evidence lives under `docs/evidence/<feature-id>/`, not only in the work log.

## Expected file set per completed feature

```text
docs/features/<feature-id>-<slug>.md
docs/evidence/<feature-id>/test-report.md
docs/evidence/<feature-id>/review-report.md
# plus playtest-report.md / benchmark.json when required
```

## Current feature

See `docs/PROJECT_STATUS.json`. Conversational context is not authoritative.
