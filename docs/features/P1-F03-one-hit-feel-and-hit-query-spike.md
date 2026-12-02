# P1-F03 — One-hit-feel and hit-query spike

- **Phase:** P1
- **Status:** BLOCKED
- **Catalog dependency:** P0-F04 PASS
- **Selected after:** P1-F01 PASS
- **Created:** 2026-12-02 ICT

## Catalog outcome

Build one disposable attack experiment with:

- startup / active / recovery;
- attack displacement;
- swept shape query;
- attack-instance ID;
- per-attack hit registry;
- target reaction;
- prototype hitstop;
- camera impulse;
- toggleable presentation.

Mandatory proof remains the catalog contract:

- 100 repeated hits without duplicate damage;
- high-speed crossing case;
- whiff versus hit distinction;
- render-rate matrix;
- logic remains correct with presentation disabled.

PASS must produce evidence sufficient for the later synthesis ADR to choose authoritative action timing, hit-query method, duplicate-hit prevention and feedback-clock direction.

## Why this is the next legal feature

P1-F03 depends only on P0-F04, which is PASS. It does not depend on P1-F02. The owner explicitly prioritized reaching the first meaningful attack/hit-feel experiment, so P1-F03 is selected as the next dependency-safe P1 feature. P1-F02 remains PLANNED and is not skipped from the phase; it is simply not execution-active yet.

## Current blocker

The full P1-F03 readiness packet has not yet been completed/reviewed:

- exact disposable paths are not locked;
- timing candidates are not yet frozen;
- swept-query geometry/layers are not yet specified;
- attack-instance/hit-registry data contract is not yet frozen;
- hitstop/camera-impulse clock ownership is not yet specified;
- stable T-cases, rollback and provenance rows are not yet defined.

No P1-F03 implementation may begin while this feature remains BLOCKED.

## Next legal action

Complete the P1-F03 spec + gate + readiness review from the catalog/gameplay/architecture contracts. Move to READY only with zero open BLOCKER/MAJOR, then implement the disposable attack spike only.
