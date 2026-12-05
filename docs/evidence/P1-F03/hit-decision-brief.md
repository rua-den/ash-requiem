# P1-F03 hit decision brief

- **Product candidate:** `18656758b7d3a2d4cfc03cb2a9986dc033b58373`
- **Owner decision:** [ADR-0018](../../decisions/ADR-0018-p1-f03-hit-and-feedback.md)

| Decision | Candidate evidence |
| --- | --- |
| Fixed-step action authority | The 100/100/200 ms phase schedule and center hit at 116.667 ms produced identical authoritative transitions and events across render caps. |
| Bounded sampled sweeps | Endpoint overlap missed the 4 m crossing. The sweep detected a single logical hit using the bounded 17-point fixture. |
| Per-instance receiver identity | 100 attacks produced 100 unique instance IDs and 100 single-receiver hits. Duplicate colliders resolved to one receiver, and two distinct receivers each received a hit. |
| Participant-local hitstop | With optional feedback enabled, contact paused the local action for three physics steps. Disabling it preserved the authoritative hit result. |

The owner found the spike acceptable and noticed a slight delay in startup. The independent visual comparison passed under ADR-0019. Preserve the owner feedback as a tuning input for authored action data and use the accepted ADR for P1-F05 synthesis and later production validation. [Technical evidence](test-report.md) · [Playtest evidence](playtest-report.md)
