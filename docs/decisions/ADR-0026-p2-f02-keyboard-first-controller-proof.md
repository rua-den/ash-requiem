# ADR-0026 — Keyboard-first motor proof; defer physical controller validation

- **Status:** ACCEPTED
- **Date:** 2026-12-06
- **Owner/authority:** Repository owner
- **Feature/phase:** P2-F02 / P2
- **Authorization kind:** feature
- **Authorized feature:** P2-F02
- **Authorized paths:** `docs/FEATURE_CATALOG.md`; `docs/ROADMAP.md`
- **Planning base:** `bc007a18ecd921b9e80564b3b01a4c17914e0543`
- **Supersedes:** only the physical-controller proof placement in ADR-0025 and corresponding historical placement in ADR-0006, as delimited below, upon acceptance

## Context

PR #29 integrated the verified P2-F01 device-neutral collector at the planning base. [Governance](https://github.com/rua-den/ash-requiem/actions/runs/47604149428) and [runtime/Windows](https://github.com/rua-den/ash-requiem/actions/runs/47604149493) passed. ADR-0025 preserves functional keyboard/gamepad parity and moves physical controller smoke to P2-F02. Draft [PR #30](https://github.com/rua-den/ash-requiem/pull/30), exact head `7868db07f9406696e64a0dec8224a1a16498f15d`, defines the motor scope. Independent Stage A is BLOCKED by RA01 (resource route); RA02 and RA03 are VERIFIED. No motor code or product test is claimed. Both required PR workflows for that readiness head passed.

The owner directed the project to prioritize keyboard gameplay and temporarily defer the physical controller: "tạm thời skip cái tay cầm, tao chơi bàn phím là chính cái đó interface mà, implement sau dễ, tập trung keyboard đã, cái đó dễ nhất", and then authorized preparing the change. This records the owner's direction, not exact-proposal acceptance or a finding closure.

## Proposed decision

1. Keep all fourteen named actions, current keyboard and additive gamepad mappings, existing P2-F01 collector implementation/API, device-neutral snapshots, edge semantics, 0.20 radial deadzone, source/device lifecycle, and its tested functional parity intact. Do not remove gamepad bindings, add device-specific motor branches, or implement a new input abstraction. The motor consumes the same normalized intent and retains analog magnitude, reset/focus/disconnect/fallback behavior. P2-F01 historical PASS and evidence stay unchanged.
2. Keyboard is the required physical input route for P2-F02. Keep P2-F02-T01 through T12 and T14 (13 mandatory IDs), including injected partial-stick/deadzone/connection lifecycle, device fallback, normal callback and collector/motor seam, all existing regression and scope checks, measured rendered 30/60/120 FPS at physics 60 Hz, native Windows development export/lab launch and actual five-minute physical-keyboard readability/feel observations under T12. Keep all existing numeric limits and scenarios. No physical gamepad is required to start or pass P2-F02. Do not equate synthetic, virtual or hosted-controller events with physical hardware.
3. Reserve the original P2-F02-T13 identifier for its deferred physical proof; do not reuse it for a different test, mark it PASS, or silently delete its obligation. Retain its original procedure by exact reference to [PR #30 manual plan](https://github.com/rua-den/ash-requiem/blob/7868db07f9406696e64a0dec8224a1a16498f15d/docs/evidence/P2-F02/manual-validation-plan.md#4-t13--physical-standard-gamepad-on-windows). Move that complete physical standard-controller proof to **P7-F04 — Windows build and packaging**, which already owns clean-machine keyboard/gamepad smoke. Require the actual packaged candidate and real standard controller on Windows: connection/device identity, neutral drift and partial/full cardinal/diagonal response crossing deadzone, physical mapped press/release through collector, disconnect cleanup including grounded stop and keyboard fallback, reconnect and reset controls. Record human tester, device, candidate/build, actual observations and logs/video. P7-F04 cannot PASS without this proof, and P7-F05/P7-F06/P7 depend on it. If a controller becomes available earlier, collect supplementary evidence; the release package still requires its own exact-candidate proof. No physical support/ergonomics claim before actual proof. The v1 charter, gamepad support goal, phase prerequisites, gameplay contract, and all other feature-specific proof remain unchanged.
4. During P2-F02 readiness, replace only the physical-controller resource component of RA01 with an executable native Windows keyboard/manual/capture route and measured render-rate route. Verify current tester or explicit assignment, Windows execution, keyboard availability, capture and 120 FPS capability or a separate capable render route. Prior historical Windows runs are evidence of the prior environment, not confirmation of current availability or test results. A clean-context reviewer must verify the revised route and the full readiness packet before marking READY. Actual T12 and T11 results are required on the frozen product before PASS, not at readiness. Keep RA02/RA03 resolution and preserve prior evidence. Missing resources or failing cases still block the applicable gate.

## Canonical synchronization and scope

This is a material change in proof placement only. Publish the accepted ADR alone as a direct child of the verified planning base after independent proposal review and explicit acceptance of the exact proposal. Verify both required main workflows before any protected edits.

The proposed feature-path grant authorizes only the following protected changes during P2-F02:

- `docs/FEATURE_CATALOG.md`: clarify the historical P0 proof sequencing via ADR-0006/0025/0026; retain P2-F01 logical keyboard/gamepad parity; in P2-F02 keep simulated analog/deadzone/fallback proof and physical Windows keyboard playtest, move physical controller test to P7-F04; explicitly make the complete relocated test a mandatory P7-F04 proof.
- `docs/ROADMAP.md`: clarify keyboard-first proof placement and mandatory physical gamepad validation at P7-F04 before P7 PASS. No phase/feature order or dependency changes.

After accepted publication and green main CI, refresh PR #30 onto the actual authorization base. Synchronize the existing six readiness paths (spec, gate, readiness report, manual plan, validation log, project status) with this proof placement and add a bounded deferred-proof entry to `docs/BACKLOG.md` that links P7-F04 and is explicitly a mandatory v1 acceptance obligation, not an optional post-v1 idea. Do not change prior PASS status or historical test reports. Correct the active phase/feature notes and blockers, distinguish historical P2-F01 notes from current proof placement, preserve original log identities, and record the exact reviewed revised readiness SHA. The spec and gate must enumerate the same 13 mandatory case IDs; the manual evidence grammar must require the genuine T12 result, and no T13 PASS may be recorded in P2-F02. Preserve the original T13 procedure by reference above. Do not mark READY until independent readiness confirms all remaining prerequisites.

No protected paths beyond the two listed in the header, no existing accepted ADR edits, no charter or goal changes, no governance/CI changes, no input code, motor code or future-feature implementation in the readiness package. The original PR #30 motor path ceiling, ownership, non-goals and test tolerances stay in force. After READY, implementation and completion use the ordinary scoped feature workflow, including exact independent review, native keyboard proof, all remaining tests and required PR/main CI. This ADR does not authorize modifying P2-F01 or implementing P7-F04 early.

## Alternatives and tradeoffs

- Require physical controller now: preserves the existing evidence sequence but delays the keyboard-first playable thread for an unavailable device.
- Remove controller support from v1: contradicts the charter and discards existing device-neutral work; rejected.
- Defer only physical hardware proof until the already-planned Windows packaging gate: preserves functional parity and the existing architecture, while accepting an explicit risk that physical transport/feel defects may be discovered later. Retain injected controls to limit that risk; no conditional PASS or claim that those controls prove physical ergonomics.

## Validation and rollback

Independently review the one-file proposal against the actual base, ADR-0006/0025, charter, PR #30 full scope and T01–T14 matrix, P7-F04 catalog, validator's accepted-ADR grammar and the retained dependency chain. Check that no mandatory keyboard, collision, motion, timing, rendered-rate, provenance or independent-review requirement was removed. Run unchanged canonical validation, exact staged/range checks and required CI before publishing/merging the relevant package. After standalone accepted publication and green main CI, independently review the synchronized readiness packet (including validator compatibility with the 13 IDs and manual evidence), rerun canonical checks, then record READY only on zero open BLOCKER/MAJOR with the operational route proven.

If physical input proves defective at P7-F04, keep that gate BLOCKED, preserve original evidence and obtain appropriate separately scoped authority for the smallest repair and affected retests. No post-integration rollback or historical PASS rewrite is authorized. Any further deferral or change to required device support needs a new accepted decision.

## Owner decision

- Decision: ACCEPTED
- Accepted by: Repository owner `rua-den`, in the ASH REQUIEM Codex session
- Date: 2026-12-06 ICT
- Commit/reference: Reviewed [PR #31 proposal](https://github.com/rua-den/ash-requiem/pull/31/commits/b4d144616927068a3ee64763c97629f32c4eae6d) at `b4d144616927068a3ee64763c97629f32c4eae6d`, ADR blob `3d56b5a1470220a59377e215db1a9f5dd638739c`. The owner explicitly accepted that exact proposal and authorized standalone publication on main, verification of main CI, and gated continuation of P2-F02.
- Owner direction: keyboard-first gameplay; temporarily defer physical controller proof.
