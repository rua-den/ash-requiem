# P3-F01 handoff

## Frozen diagnosis

P2 PASS on main `1fd5f058bbbb2ebf173c5be144da9a65cce7d22b` (PR #41, Governance 47761871287 and Windows 47761871359). P3-F01 Stage A originally authorized a light-chain lab without editing ActionRunner. The three-hit completion gate remains open.

The local diagnostic commit is `dd23127e143d1efebf99464147b3389072977e12`, tree `1817d12b2c8b5710c6d7d48d9860ca180bf233e6`. The diff is confined to the optional player binding, four light-chain resources, lab script and scene, new probe, runner registration, script sidecars and provenance. The inherited runner blob is `7633143268b58f64db00f14a4236b09c8d738112`.

- `git diff --cached --check` and `python scripts/validate_project.py --staged` passed.
- Pinned Godot 4.7.2 exact archive import, Windows debug export, and bootstrap launch passed. The canonical runner exited 1, with 12 prior groups passing and the new group failing T01/T02.
- The exported lab replayed 480 ticks with software W/J input. It accepted 10 and 12 damage at ticks 36 and 63. The tick-76 J was within the window (0.266667 s) but rejected as `one_start_per_tick`. No finisher started and health ended at 78.
- Diagnostic archive is `D:/stu/repo/ash/ash-requiem-artifacts/P3-F01-diagnostic/dd23127e143d1efebf99464147b3389072977e12`. Native trace SHA-256 `b12aa1619ec250c3f3ff6ef391652a7fdaf6d0989242706fe55b340c5a993932`; executable SHA-256 `c90c89fd2369ffa999e3d1dd441743078eba16ec13ad2b4b32bd08c4fef32402`. This run supplies failure evidence. Cadence and independent manual responsiveness have separate acceptance runs.

## Independent findings

- **BLOCKER:** The queued-start decision at tick 57 persists in presentation telemetry. ActionRunner mistakenly uses it as a current-step acceptance flag at tick 76. Only true same-step queued starts should set that flag.
- **MAJOR:** T03 must queue through the real player and remove or kill the live receiver before transition, observe the drop and no stale damage, then reset and replay, all on monotonic ticks.
- **MAJOR:** T04 must establish actual off-axis target correction with a positive hit and measurable angle. It also needs raw-facing controls for ineligible targets, single-instance latch behavior and an authoritative parity check with presentation toggled. Empty events cannot pass the positive control.

The owner accepted ADR-0029 in chat. ADR-0029 landed by itself via PR #42 on main `bf869f648a3dafaa1c4051d43a9bc43437b47903`, with exact Governance and Windows CI. Refresh Stage A on the amended scope, then delegate only the runner correction and required fixture work to Luna. Verify that same-tick duplicate protection still works, run T01–T07 on one new candidate, collect independent code and footage reviews, and require exact PR/main CI before reporting PASS. P3-F02 remains outside this session.
