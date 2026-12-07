# ADR-0031 — Republish the P3-F01 sword arc maintenance authorization

- **Status:** ACCEPTED
- Decision: ACCEPTED
- **Date:** 2026-12-07 ICT
- **Authorization kind:** maintenance
- **Authorized feature:** P3-F01
- **Authorized paths:** `game/combat/light_chain/light_chain_animations.tres`; `tests/scenarios/p3_f01_light_chain_lab.tscn`
- **Authorized repository:** 1479629739
- **Authorized source ref:** refs/heads/codex/p3-f01-sword-arc-v2
- **Authorized destination ref:** refs/heads/main
- **Authorization planning base:** 02adb9919235d29f1cb22613b4d8dc542cfb4eb4

## Context

The owner previously approved the two-file presentation scope under ADR-0030. Its published decision used Markdown emphasis where the validator requires a plain `- Decision: ACCEPTED` line. The validator did not register ADR-0030 as a grant, and the green pre-attestation Governance run emitted no maintenance receipt. PR #45 is closed unmerged. Its tested candidate remains `20b98041848b1cee77cb44e176755fb04bfd1d99`, tree `7e388e264ab3b7997ebe9d84d376d11aa9306664`. The existing ADR and PR are retained as historical records.

## Proposed decision

Publish a new accepted one-use authorization from the exact current planning base. The two allowed files and all original scope, proof, expiry and release constraints are identical to ADR-0030. The unique source ref changes because PR #45 already exists in the original branch's lifetime history. P3-F01 remains historically PASS and P3-F02 remains BLOCKED.

After independent proposal review and explicit owner acceptance, publish only this new ADR as a sole-parent main commit. Use the canonical acceptance fields and validate that `grants_at_ref` registers this ADR with the correct paths, source and actual resulting authorization base. Check both required main workflows on that commit. Then apply the reviewed two-file patch from `20b98041848b1cee77cb44e176755fb04bfd1d99` onto the new base as one commit, preserving exact presentation bytes, and confirm the only changes are the two authorized paths. Do not reuse PR #45 or its source ref.

## Proof and release

Require refreshed Stage A, exact-candidate canonical Godot, convention, governance, export/bootstrap and normal Windows lab proof. Re-run the unchanged 30/60/120 cadence and matched 480-tick combat baseline, plus fixed native footage and independent visual/code review on the new product SHA. Preserve timing, hitboxes, motor, input, actions and old evidence. Require an eligible distinct human GitHub Approve with exact-head marker, actual REST/GraphQL review integrity and a separate authenticated owner attestation. Re-run exact required PR CI, confirm the maintenance receipt, then verify exact preserving merge, main CI and main receipt. No release on an absent attestation or receipt. Keep the verified `20b98041848b1cee77cb44e176755fb04bfd1d99` Windows preview available as an unmerged artifact.

## Owner acceptance

- Accepted by: Repository owner `rua-den` in the ASH REQUIEM Codex chat on 2026-12-07 ICT.
- Reviewed proposal: `e62345e7deb1bba2148cc7017724c6a9aa575412`, tree `b4197a5158e3edcdb97a0e2ea2d6ae23ffe8207b`.
- Evidence: The owner explicitly accepted ADR-0031 at the reviewed proposal and directed standalone publication to main, with grant verification, main CI and Stage A before delegating the SwordArc patch.
