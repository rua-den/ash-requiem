# Backlog and Parking Lot

This file stores useful ideas that are **not authorized work** for the active Combat Lab v1 scope. Adding an item here does not make it planned, approved, or dependency-safe.

## Rules

- Do not implement a backlog item while working on another feature.
- Do not prepare speculative architecture for a backlog item.
- Do not add its data fields, UI hooks, content pipeline, or dependencies “for later.”
- After P7, the owner chooses the next milestone.
- Rejected ideas remain useful evidence and should not be repeatedly reintroduced without new information.

## Deferred mandatory v1 proof

The physical standard-gamepad procedure reserved as P2-F02-T13 is now mandatory at [P7-F04](FEATURE_CATALOG.md#p7-f04--windows-build-and-packaging) under [ADR-0026](FEATURE_CATALOG.md). Run the [original controller procedure](https://github.com/rua-den/ash-requiem/blob/7868db07f9406696e64a0dec8224a1a16498f15d/docs/evidence/P2-F02/manual-validation-plan.md#4-t13--physical-standard-gamepad-on-windows) on the exact packaged Windows candidate and retain the observations, logs and recording before P7-F04 PASS. This is a v1 acceptance obligation.

## Post-v1 candidate areas

| ID | Idea | Why parked | Unlock condition |
|---|---|---|---|
| BL-001 | ~~Second production weapon and weapon switching~~ | Done: katana, gauntlets, twin blades, chain whip with switching | — |
| BL-002 | Narrative campaign, dialogue, and cinematics | Does not help prove combat identity | P7 PASS plus narrative-slice ADR |
| BL-003 | Hub or world exploration | Expands level/content scope prematurely | P7 PASS and validated product direction |
| BL-004 | Skill tree and permanent progression | Could hide weak combat behind stats | Combat identity proven; progression ADR |
| BL-005 | Loot, inventory, crafting, economy | Moves project toward loot ARPG scope | Explicit owner decision after v1 |
| BL-006 | Roguelite procedural runs/metaprogression | Requires encounter/content systems outside Combat Lab goal | Explicit post-v1 milestone |
| BL-007 | Multiplayer/co-op/PvP | Fundamentally changes authority, timing, camera, and architecture | Separate product/architecture decision |
| BL-008 | Mobile/web/console ports | Input/performance/certification distraction during core proof | Stable PC slice and port ADR |
| BL-009 | ~~Multiple playable characters~~ | Done: character select with ability kits | — |
| BL-010 | Full boss production | Elite is sufficient to prove posture/Issen v1 interaction | Accepted content milestone |
| BL-011 | Final art, voice, soundtrack, localization | Placeholder clarity is enough for mechanical proof | Production-art milestone after v1 |
| BL-012 | Reusable combat framework/plugin | Speculative generalization would slow the game | Only after multiple proven in-project use cases |

## Review leftovers, 2026-12-23 (minor, none blocks)

- Dodge rhythm rule: it also applies in the tutorial, and two evasive dodges within 1.5 s make a well-timed third press a plain dodge.
- Style loop rule: free mixing of only three moves may sometimes count as a loop (reasoned, not measured).
- **Fixed in `87655ab`, with the Style retune.** A reused enemy body keeps the previous life's farming penalty (R-5-06). Fix it together with a Style retune: alone it drops varied play to 1.10x to 1.23x of one repeated button, and the test requires 1.4x.
- **Fixed in `99eef27`.** No signal for a soul that drops or expires uncollected, or for a refused absorb press, so the playtest log cannot show them.
- **Fixed in `6f7497f`.** Display settings are written on Apply: killing the game during the 10 s countdown keeps unconfirmed values.

## Idea template

```text
ID: BL-###
Title:
Problem/opportunity:
Why it is outside current scope:
Evidence or source:
Dependencies:
Risks:
Potential unlock condition:
Owner note:
```
