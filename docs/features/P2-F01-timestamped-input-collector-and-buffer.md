# P2-F01 — Timestamped input collector and buffer

- **Phase:** P2
- **Status:** BLOCKED
- **Depends on:** P1-F05

## Planning handoff

Start from the [P1 phase gate](../evidence/P1/phase-gate-report.md), [production boundary](../evidence/P1-F05/production-boundary.md) and [feature catalog](../FEATURE_CATALOG.md#p2-f01--timestamped-input-collector-and-buffer). This stub records the blocked planning handoff authorized by [ADR-0024](../decisions/ADR-0024-p1-f05-camera-and-synthesis.md).

The catalog requires action, press/release, timestamp, device, optional direction, consumption and bounded expiry, with keyboard/gamepad parity. Readiness must define scope, architecture, tests and evidence for early and late intent, expiration, same-tick order, held versus fresh presses, deterministic behavior and collection during local hitstop. Action logic queries and consumes intent through the collector.

Confirm P1 integration CI and complete a separate P2-F01 readiness review before implementation. Retain the one-attack/dummy production boundary and the catalog prerequisite order.
