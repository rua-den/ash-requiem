# P2-F05 Stage A

## First independent review

- **Reviewer:** `/root/f05_stage_a`
- **Base:** `1185f41380c935dc5c98182d684cec096ae0a41b`
- **Reviewed draft:** `2be9b650f71ef22e0925b6e370e2734fd0ab2442`
- **Verdict:** CHANGES_REQUIRED
- **Scope audit:** Spec and three evidence paths only. No product code. Local governance tree and range checks passed.

| Finding | Severity | Resolution and status |
| --- | --- | --- |
| P2-F05-R01 | MAJOR | The first draft left targeting, payload, tags, curve, enums, binding context and T01/T06 expectations underspecified. The replacement defines field types, legal values, context API, diagnostic order and concrete positive/negative coverage. FIXED_PENDING_RETEST by the same reviewer on the replacement SHA. |

## Re-review of `9faa044856e396df6cffd9fabdf09aa8ae2ebefe`

The same independent reviewer returned CHANGES_REQUIRED. R01 remained open for the serialized payload shape and precise Godot tangent predicate. The next revision adds a single payload dictionary with seven required fields, specifies the two neighboring tangent-mode checks, and adds matching acceptance cases. Fix verification is pending.

## Final Stage A re-review

- **Reviewer:** `/root/f05_stage_a`
- **Reviewed draft:** `d9e246f15b9e4704278a90d50dc6433b78e75d29`
- **Readiness verdict:** READY
- **Open BLOCKER count:** 0
- **Open MAJOR count:** 0
- **Scope audit:** PASS. The exact four-file diff is documentation only.
- **P2-F05-R01:** VERIFIED. Payload schema, neighboring tangent modes and positive/negative tests now have precise oracles. The reviewer confirmed deterministic diagnostics and no unresolved readiness findings.
- **Verification:** Governance tree and range validation and Git diff check passed. The pinned Windows Godot editor and installed x64 debug templates match the official SHA512-verified archives. The exact main source exported, launched and emitted both bootstrap markers.
