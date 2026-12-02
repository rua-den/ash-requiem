# P0-F06 — CI and Windows export smoke

- **Phase:** P0
- **Status:** BLOCKED
- **Catalog dependency:** P0-F02, P0-F04, P0-F05
- **Updated:** 2026-12-02 ICT

## Catalog contract

Deliver CI jobs for governance, headless import/tests and Windows development export smoke, define artifact retention, and document local equivalents. Mandatory proof includes all jobs passing on the verified commit and a controlled failing test that blocks CI. PASS requires main to receive the same minimum checks expected locally.

## Current handoff

P0-F05 closes without implementing P0-F06. Existing P0-F02/P0-F04 workflows are regression inputs only and do not constitute a P0-F06 readiness decision.

## Blocker

P0-F06 does not yet have an accepted readiness packet, feature gate/test matrix, final protected-workflow scope, or owner-reviewed authorization for any new/modified protected CI path. No P0-F06 implementation may start until its own readiness/governance process establishes the exact design and authorization.

## Next legal action

Prepare and review the P0-F06 readiness packet against the catalog, current CI topology and protected-path rules. Do not modify permanent workflows as part of the P0-F05 closure.
