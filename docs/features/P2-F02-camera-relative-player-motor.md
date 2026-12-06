# P2-F02 — Camera-relative player motor

- **Phase:** P2
- **Status:** BLOCKED
- **Depends on:** P2-F01 and accepted camera ADR-0024

## Planning handoff

Use the [catalog](../FEATURE_CATALOG.md#p2-f02--player-motor), [production boundary](../evidence/P1-F05/production-boundary.md#4-production-ownership-and-proof), [camera ADR-0024](../decisions/ADR-0024-p1-f05-camera-and-synthesis.md) and the [P2-F01 collector](P2-F01-timestamped-input-collector-and-buffer.md). Prepare separate readiness for grounded locomotion, collision-safe movement, camera-relative intent and the action-motion handoff. The motor consumes normalized intent from the collector.

[ADR-0025](../decisions/ADR-0025-p2-f01-input-parity-and-delivery.md) requires a real standard gamepad on Windows before P2-F02 can PASS. Record connection, actual movement and deadzone behavior, a mapped button press and release observed through the collector, and disconnect cleanup. Failed or unavailable hardware proof blocks P2-F02 PASS. Confirm P2-F01 integration CI and obtain independent P2-F02 readiness before motor implementation.
