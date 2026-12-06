# P2-F01 Readiness Review

- **Feature:** P2-F01
- **Review stage:** READINESS
- **Planning base:** `af25cb29b7155331c8c601a990d3492a9332e373`
- **Date:** 2026-12-06 ICT

## Planning observations

P1 and the P1-F05 dependency passed on the exact verified main integration of [PR #28](https://github.com/rua-den/ash-requiem/pull/28#issuecomment-7448776156). Required [Governance](https://github.com/rua-den/ash-requiem/actions/runs/47590299650) and [Runtime and Windows](https://github.com/rua-den/ash-requiem/actions/runs/47590299666) jobs passed. The locked Windows Godot D3D12 runtime reported `Input.get_connected_joypads() == []`. Logical parity and the scoped physical test sequencing are defined by the proposed ADR. The native observation is an inventory result at planning time.

## Verdict

- **Prepublication readiness verdict:** BLOCKED

The independent prepublication review assesses the proposal's fitness for the owner decision. Stage A requires the accepted standalone ADR on main, required green CI and a new independent readiness verdict on the published authority before entering READY.


## Independent prepublication review

Advisor `/root/p1f02_advisor` reviewed proposal `d407554961ff02ad8fef4bee66f333517b74972b`, tree `4227f86e1ba2116841cf8523d160c439bc67b61b`, based on `af25cb29b7155331c8c601a990d3492a9332e373`. ADR-0025 blob `b69fa125748cdd73ff66997cecd6cbe7e391c514` is the exact owner-decision object. The independent finding counts are 0 BLOCKER, 0 MAJOR and 0 MINOR for submission to the owner.

The Advisor verified that the draft preserves functional parity for all fourteen actions and makes a failed or unavailable physical controller test block P2-F02 PASS. Physical evidence must cover device connection, motor/deadzone, an actual mapped button press and release observed through the collector, and disconnect cleanup. The proof transfer and scoped status/manifest authorization require explicit owner agreement.

Full, exact-range and staged project validation passed with no errors or warnings. WSL governance passed 114 tests. Locked Windows Godot import, the deterministic smoke runner and all seven P0-F03 convention cases passed on the unchanged runtime tree. Native D3D12 reported zero connected devices. All open issue pages were checked. No CI quarantine was open and historical incident #22 has an attributable owner clearance.

Stage A remains BLOCKED pending exact owner approval, standalone publication, successful required CI on the publication SHA and a fresh independent READY review against that base.

## Final Stage A on published authority

Advisor `/root/p1f02_advisor` independently verified accepted main `24809933817c76b328f48d04c0d23e4bc7c2fd57`, tree `0ef4483001e51402497c9cccd9cf0c6638617c80` and standalone delta from `af25cb29b7155331c8c601a990d3492a9332e373`. Restored spec and gate matched the reviewed packet before synchronization. P1 and P1-F05 remain PASS, the project validator and diff checks passed, and no open quarantine was found. The Windows physical controller proof remains mandatory at P2-F02 and blocks that feature's PASS if unavailable or failed.

- **Open BLOCKER count:** 0
- **Open MAJOR count:** 0
- **Readiness verdict:** READY

Exact main CI passed before this verdict. [Governance](https://github.com/rua-den/ash-requiem/actions/runs/47591186453) · [Runtime and Windows](https://github.com/rua-den/ash-requiem/actions/runs/47591186509)
