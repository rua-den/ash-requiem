# P3-F02 — Heavy or delayed branch

- **Status:** BLOCKED
- **Dependencies:** P3-F01.
- **Blocker:** Complete and independently review P3-F02 Stage A.

The [catalog](../FEATURE_CATALOG.md#p3-f02--heavy-or-delayed-branch) establishes scope. [P3-F01 handoff](../evidence/P3-F01/handoff.md)

## Maintenance baseline

PR #46 integrated the P3-F01 SwordArc maintenance at `2f079796b52fa6f9a7b9842624345ea160ad06d9`. Both exact-main runs passed and emitted the ADR-0031 receipt for reviewed head `08481ceb340dd23439be99ca5f29cb0b481462f6`. [PR #46](https://github.com/rua-den/ash-requiem/pull/46) · [Governance](https://github.com/rua-den/ash-requiem/actions/runs/47815510425) · [Runtime and Windows](https://github.com/rua-den/ash-requiem/actions/runs/47815510352)

## Stage A proposal

Use the existing K / `heavy_attack` input to author one heavy finisher from the second grounded light action. J retains the established light continuation. Compare the heavy finisher's increased commitment and distinct damage/reaction with the normal light finisher in the same lab. Stage A should decide the half-open transition window, relative recovery and damage/reaction values, including how the existing queue behaves when a legal K competes with an already reserved J.

### Proposed scope

- Author one heavy action resource and one visibly distinct animation. Add one authored transition from `light_follow`. Use the existing input collector, action runner's authored `cancels`, hit system and animation driver.
- Use one opt-in extension of the P3-F01 Windows lab and one integration probe. Preserve the original J-only route, timing, hit geometry and footage baseline. Register any new project-owned resources in the asset manifest.
- The Stage A review must lock the exact file list, rollback, eligibility and acceptance values. A needed change to a frozen production system or an input binding must go through the applicable prior-base decision before implementation.

### Proposed proof

| Case | Scenario | Evidence to require |
| --- | --- | --- |
| P3-F02-T01 | Real grounded J/J/K and J/J/J routes on the same target | Distinct action IDs, commitment, damage and reaction. Preserve P3-F01 timings and damage on the J-only route. |
| P3-F02-T02 | K before the window, at open, on the last eligible tick and at close | Exactly one heavy start in the authored half-open window. Neutral K, holds, echo and mashing do not start the branch. |
| P3-F02-T03 | Competing J/K, an existing light reservation, target invalidation, focus interrupt and reset | Verify the chosen priority, one transition per tick, cleanup, and a clean fresh replay. |
| P3-F02-T04 | Native Windows normal lab playtest with matched input and action traces | Reviewer demonstrates intentional selection, distinct impact and readable recovery. Record which inputs were human or scripted. |
| P3-F02-T05 | Full strict suite and exact Windows export/bootstrap/lab launch | Preserve all earlier test groups and P3-F01 regression proof. |

### Stage A exit

Verify the linked maintenance delivery and its CI receipts, then finalize the scope, authored values, test matrix, manual script and evidence paths. Obtain independent readiness review with zero open BLOCKER or MAJOR before updating the spec, status and gate to READY.
