# P2-F05 — CombatAction resource and validator

- **Status:** READY
- **Dependency:** P1-F05 PASS at `e02fb59815809d27b564b4d87e2ed824094d48e8`.
- **Planning base:** `1185f41380c935dc5c98182d684cec096ae0a41b`.
- **Decisions:** ADR-0018 for timing and hit policy, ADR-0023 for targeting bounds, ADR-0024 for synthesis.
- **Gate:** [gate.json](../evidence/P2-F05/gate.json)

## Scope and readiness

A serialized Godot CombatAction and its deterministic validator let a future runner consume authored action data. The [catalog](../FEATURE_CATALOG.md#p2-f05--combataction-resource-and-validator) requires valid data and rejection of missing animation, reversed windows, zero active range, illegal follow-ups and undeclared multi-hit. Dependency and CI proof, the locked native toolchain, [independent Stage A](../evidence/P2-F05/readiness-review.md) and matching READY spec/status/gate satisfy DoR. Luna medium implements. The coordinator verifies and an independent reviewer examines all changed paths on the exact product and delivery SHAs.

| Path | Allowed change |
| --- | --- |
| `game/combat/combat_action.gd`, `game/combat/combat_action_validator.gd` | Passive resource and validation |
| `tests/unit/p2_f05_combat_action_probe.gd`, `tests/fixtures/p2_f05/combat_action_valid.tres` | One probe and one project-owned serialized fixture |
| `tests/test_runner.gd` | Register the fixture probe in the canonical runner |
| Matching `.uid` files for the three new scripts | Conditional on Godot generating these sidecars |
| `docs/asset_manifest.csv` | Append project-owned registrations |
| This spec, `docs/evidence/P2-F05/**`, `docs/PROJECT_STATUS.json` | Readiness, evidence and handoff |
| `docs/features/P2-F06-action-runner-and-authored-transitions.md` | Conditional BLOCKED planning stub at closure if advancing active status |

Budget is two production scripts, one fixture, one probe, one runner registration, associated sidecars and the listed documentation. All other paths are outside this feature, including player, camera, targeting, bootstrap, input map, export settings, CI, spikes and protected contracts. Action execution, attack state, live target correction, animation playback, hit detection, hitstop and authored production moves remain in their owning features. Use built-in Godot resources and no external material.

## Authored data and validation

The serialized resource exposes the following fields. Array ordering is author ordering. Names are case-sensitive StringName values. Empty or whitespace-only names count as blank.

| Fields | Godot type | Accepted values |
| --- | --- | --- |
| `action_id`, `animation_key` | `StringName` | Nonblank ID unique in the supplied set, and key present in the supplied library |
| `startup_seconds`, `active_seconds`, `recovery_seconds` | `float` | Finite seconds with positive active and a finite sum |
| `hit_windows`, `queue_windows`, `turn_windows` | `Array[Vector2]` | Each vector holds start and end. Queue and turn each have at most one interval. Hit windows are authored in ascending order |
| `follow_up_ids` | `Array[StringName]` | Unique resolvable destination IDs |
| `cancels` | `Array[Dictionary]` | Each row has exactly `destination_id: StringName` and `window: Vector2`. Missing/extra keys or wrong value types fail |
| `movement_distance_m`, `movement_curve` | `float`, `Curve` | Nonnegative finite distance. The curve may be null at zero distance. If supplied, points must satisfy the endpoint, ordering and tangent rules below |
| `target_policy`, `max_correction_degrees` | Enum/int, `float` | OPTIONAL = 0, REQUIRED = 1. Correction must be finite within [0, 15] |
| `payload` | `Dictionary` | Exactly these keys in diagnostic order: `damage`, `poise_damage`, `hitstun_seconds`, `knockback_speed_mps`, `hitstop_seconds`, `launch_velocity_mps`, `style_event`. The first five values are nonnegative finite int/float values. Launch is Vector3 with signed finite components. Style is StringName. Empty style means no event, and whitespace-only nonempty keys fail. Missing, surplus or incorrectly typed values fail at the payload field |
| `tags` | `Array[StringName]` | Any distinct nonblank descriptive keys. Empty list is legal |
| `source_constraint`, `destination_constraint` | Separate enum/int fields | Source EITHER = 0, GROUND = 1, AIR = 2. Destination PRESERVE = 0, GROUND = 1, AIR = 2 |
| `multi_hit`, `hit_reset_policy` | `bool`, enum/int | NONE = 0 and RESET_PER_WINDOW = 1. Pair and window restrictions are below |

The validator exposes `validate(actions: Array[CombatAction], animations: AnimationLibrary) -> Array[Dictionary]`. An empty input set or null library is a context error. Every diagnostic contains `action_index: int` (zero-based, -1 for context), `action_id: StringName` (empty when unavailable), `field: StringName` and a nonempty `reason: String`. An empty output means accepted. Emit context diagnostics first, then actions in input order, fields in table order and entries in each field in authored order. Duplicate action IDs are errors on their later entries, and a destination with an ambiguous ID fails reference resolution. Use `AnimationLibrary.has_animation` for exact binding lookup.

- Resolve stable nonblank action IDs and animation keys against the supplied action set and Godot AnimationLibrary. Null entries, duplicate IDs and blank/unresolved bindings fail. The animation library is validation context. Simulation never derives phase timing from a clip.
- Startup and recovery are nonnegative finite seconds. Active is positive and the total is finite. Use zero or one queue and turn interval, and lists for hit and cancel intervals. All intervals use relative seconds and half-open bounds [start, end). Endpoints are finite and strictly increasing. Hit intervals fit the active phase, are disjoint and may touch at a boundary. Other intervals fit the entire action. A boundary equal to its containing bound is legal.
- Follow-up IDs require a queue interval. Each cancel has a destination and explicit window. Blank, unknown, self and duplicate destinations within a list fail. Cycles between distinct actions and a destination shared by follow-up and cancel are legal. No implicit transition.
- A supplied movement curve has at least two finite points. Time coordinates strictly increase in [0,1], progress is nondecreasing in [0,1], and the endpoints are exactly (0,0) and (1,1). For each neighboring pair `i,i+1`, require `get_point_right_mode(i) == Curve.TANGENT_LINEAR` and `get_point_left_mode(i+1) == Curve.TANGENT_LINEAR`. The unused outer tangents are unconstrained. Positive displacement requires a curve.
- Normal single-hit actions may have multiple query windows that share the same hit identity. Multi-hit requires explicit enablement, explicit reset at each later window and at least two separated hit windows. Reset alone, enabled multi-hit with no reset, and enabled multi-hit with any touching windows fail. P2-F08 owns attack-instance registry and reset execution.
- Diagnostics include action ID or input index, field and reason. Return deterministic diagnostics without mutating input resources or storing results between calls. Index action IDs at validation time. There is no per-tick work or scene lookup. P2-F06 owns fixed-step state, P2-F07 presentation, P2-F08 hit resolution and P2-F09 local freeze.

## Test matrix

| Case ID | Acceptance | Layer | Setup/action | Expected | Evidence |
| --- | --- | --- | --- | --- | --- |
| P2-F05-T01 | Valid data | B/C | Load serialized action with startup/active/recovery, hit, queue, turn, cancel and follow-up, normalized linear curve, 15° correction, all seven payload keys with a signed launch vector, a tag and explicit source/destination. Supply an in-test destination resource and named Animation binding | Assert fixture values after deserialization, including each payload entry, and empty validation errors | Canonical runner |
| P2-F05-T02 | Identity and animation | B | Null entry, blank/duplicate ID, missing/unresolved binding | Diagnose each failure by entry and field | Canonical runner |
| P2-F05-T03 | Timing and intervals | B | Zero active, negative/non-finite duration, overflowing total, reversed/empty/non-finite interval, overlap, exact boundaries and just outside | Reject invalid data, accept exact legal boundaries and adjacent single-hit windows | Canonical runner |
| P2-F05-T04 | Transitions | B | Unknown, blank, duplicate and self references, absent queue, valid follow-up and timed cancel | Reject illegal transitions and accept declared legal routes | Canonical runner |
| P2-F05-T05 | Multi-hit | B | Several single-hit windows, reset without enablement, missing reset, single or touching windows, valid separated windows | Enforce explicit declaration and reset | Canonical runner |
| P2-F05-T06 | Data and repeatability | B | Positive distance with absent curve, invalid endpoints or decreasing progress, internal right and left tangents changed to TANGENT_FREE, invalid targeting enum, angle below zero or above 15°, missing/extra/wrong-type payload keys, negative/non-finite scalar and non-finite launch component, invalid source and destination enums, blank/duplicate tags, malformed cancel dictionary and missing validation context. Repeat invalid then valid input | Errors identify the specified fields in schema order with the same diagnostics on repeat. Valid input clears all errors and resource values remain intact | Canonical runner |
| P2-F05-T07 | Delivery regression | A/F | Run canonical checks, prior probes and input conventions, Windows Development export and bounded standalone bootstrap | Earlier behavior and validator suite pass, export launches with both READY markers and clean logs | Runtime, export, launch logs |

## Manual validation

- **Manual validation:** NOT_REQUIRED
- **Manual justification:** Serialized data and deterministic validator results are machine-verifiable. This feature adds no input experience or visual presentation. Windows export and bounded launch remain automated acceptance in T07.

## DoD, provenance and rollback

Register new project-owned source and resource files. Validate once before execution, using indexed IDs and bounded passes over authored fields. Freeze product SHA/tree and record full path/semantic audit, all case outputs, toolchain and Windows build hash, export/launch evidence. DoD requires T01–T07, the universal DoD, complete provenance, clean independent Stage B, synchronized evidence/status, green exact PR head and green resulting main SHA. Every blocking fix needs direct and affected retests and independent reverification. Before integration revert the feature locally. After integration use the repository rollback policy and block P2-F06 until its resource dependency is restored. Earlier features have no dependency on this resource.

## Handoff

[Current handoff](../evidence/P2-F05/handoff.md)
