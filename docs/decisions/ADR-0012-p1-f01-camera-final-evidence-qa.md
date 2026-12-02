# ADR-0012 — Reauthorize final P1-F01 camera evidence QA after candidate repair

- **Status:** ACCEPTED
- **Date:** 2026-12-02
- **Owner/authority:** repository owner
- **Feature/phase:** P1-F01 / P1
- **Authorized feature:** P1-F01
- **Authorized path:** `.github/workflows/p1-f01-camera-qa.yml`
- **Authorized ref:** `qa/p1-f01-camera-final` only
- **Authorized product candidate:** `896079c5469d38f2c6a54fb0c984a401324de1ab`
- **Supersedes:** ADR-0011 for final acceptance evidence execution only
- **Superseded by:** none

## Context

ADR-0011 authorized isolated QA for the first frozen P1-F01 candidate. The resulting proof did its job and found two real candidate defects before merge:

1. `camera_probe.gd` failed Godot warning-as-error parsing because three yaw-delta locals inferred `Variant`;
2. after typing repair, all 56 cases executed but all eight `BOOM_SHORTEN` variants failed the locked 0.35 m occlusion buffer because the disposable blocker geometry made the minimum 5 m boom physically incompatible with the first-hit plane.

Both findings were fixed only inside the already-allowed `spikes/camera/**` scope. The repaired candidate is `896079c5469d38f2c6a54fb0c984a401324de1ab`.

Because ADR-0011 pinned the earlier candidate, its later repin attempts are retained only as diagnostic fix/retest history. Final acceptance evidence must be republished from a prior authorization base that names the repaired SHA exactly.

## Decision

Authorize one fresh QA ref, `qa/p1-f01-camera-final`, containing only `.github/workflows/p1-f01-camera-qa.yml` beyond this ADR base.

The workflow must:

1. verify its before→after range contains exactly the one authorized workflow path;
2. checkout exact candidate `896079c5469d38f2c6a54fb0c984a401324de1ab`;
3. verify official Godot `4.7.2.stable.official.ed1daf0bf` by the official SHA-512 list;
4. run `camera_probe.gd` twice in separate Godot processes;
5. require exactly 56 metric records per run;
6. require `AR_P1_F01_YAW_EXTREMES PASS negative=-12.00 positive=12.00`;
7. require `AR_P1_F01_AUTOMATED_SUMMARY PASS cases=56`;
8. require the normalized metric JSON from both processes to be byte-equivalent after parsing;
9. fail on any Godot `ERROR:` or `WARNING:` in the accepted probe logs;
10. produce matched captures for all 56 still variants at an exact 1280×720 SubViewport;
11. capture 18 S06 motion samples per base variant at 0.5 s spacing (9 s total, more than two full 4 s loops), for 144 motion frames total;
12. retain probe/capture evidence for 3 days;
13. use `contents: read` only, no secrets, and only official GitHub actions/direct official Godot downloads;
14. never merge this QA workflow into the product branch or `main`.

## Evidence interpretation

- Earlier QA runs remain diagnostic evidence of defects and fixes but cannot satisfy final T02–T09.
- Only a run based on this ADR and exact candidate `896079c5469d38f2c6a54fb0c984a401324de1ab` may close the final automated/capture proof.
- Visual review may reject individual experimental variants. A rejected variant is valid comparison evidence; the selected camera direction must have no unresolved stop-condition failure.
- The final visual reviewer must explicitly perform ORTHO→PERSPECTIVE and PERSPECTIVE→ORTHO review order and state the tradeoff, not choose by screenshot alone.
- The resulting camera direction remains a P1-F01 evidence brief; P1-F05 owns the binding production ADR set.

## Publication order

1. Land this accepted ADR and synchronized TESTING metadata as a docs-only commit on the product branch; require Governance.
2. Seed `qa/p1-f01-camera-final` from that exact docs-only commit.
3. Add the single authorized QA workflow file as one fast-forward commit.
4. Run exact-candidate probe/capture proof.
5. Record the successful run/artifact IDs in P1-F01 evidence.
6. Close P1-F01 only after review/DoD; keep the QA workflow out of product history.

## Rollback

Delete the final QA ref. Product candidate and main are unaffected.

## Owner acceptance

- Decision: ACCEPTED
- Accepted by: repository owner
- Date: 2026-12-02 ICT
- Reference: the owner instructed “quất đi” and explicitly delegated continued review/coding toward the playable attack milestone.
- QA workflow publisher: `rua-den`
- Scope note: evidence transport only; no production camera/targeting/combat/project-setting/permanent-CI expansion.
