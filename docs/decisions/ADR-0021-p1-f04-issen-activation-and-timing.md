# ADR-0021 — Issen activation and initial timing

- **Status:** ACCEPTED
- **Date:** 2026-12-05
- **Owner/authority:** Repository owner
- **Feature/phase:** P1-F04 / P1
- **Tested candidate:** `07b2f061d312b665eb264d840e3dace27c186f7f`
- **Supersedes accepted ADRs:** none

## Context

Combat Lab needs a deliberate neutral interception and a distinct reward for Perfect Guard. The P1-F04 spike tests these on one NPC overhead using the simulation-clock direction from ADR-0018. The supplemental 72-trial injected-input run confirmed the timing boundaries. It also found that steady attacks at ticks 8, 20 and 32 produce True Issen at all three widths. Tick 20 is rejected by ordinary commitment. At tick 32, ordinary recovery and the inclusive 200 ms interval both permit the input. The independent Advisor reproduced the sequence from the raw rows. See `docs/evidence/P1-F04/decision-brief.md`, `test-report.md` and finding `P1-F04-R01` in `review-report.md`.

## Proposed decision

1. **True Issen** requires a fresh attack press in an eligible neutral-like state and a positive number of simulation ticks remaining before contact. The initial pre-contact window is **120 ms**. Admission requires no concurrent guard and at least **200 ms** since the previous fresh attack-down. While an eligible overhead is active, a fresh attack edge rejected due to ordinary attack commitment makes that attack instance ineligible for True Issen. Ordinary offense can resume after its normal recovery. Discard this rejection state with the overhead on resolution or invalidation, and clear it on reset. A new overhead starts eligible. A single ordinary attack followed by a quiet recovery can still precede a deliberate True attempt. Held and OS repeat events do not count as fresh edges.
2. **Perfect Guard** opens within **100 ms before contact** when an eligible guard remains held through contact. It creates a one-use follow-up token for that attack instance. A distinct fresh attack press can consume that token within **200 ms of advancing action time**, with guard held or released. A pre-held attack cannot consume it. Expiry, invalidation and reset clear the token. The True-ineligibility rule has no effect on this token.
3. **Clock and feedback** retain fixed action simulation and a separate input clock. Start with **50 ms** of participant-local pause. Capture at most one eligible fresh Deflect press during the pause and evaluate it on the first advancing tick. Preserve distinct feedback for True, Perfect Guard, Deflect, ordinary guard and a miss. The engine time scale stays at baseline.

## Tradeoff and scope

The 60 Hz measurement gives 4, 7 and 9 eligible ticks at 80, 120 and 160 ms. The 120 ms starting value gives seven eligible ticks, and the measured widths establish the boundaries for the test overhead. P5 validates feel with actual enemy telegraphs. Extending ordinary commitment would delay normal attack recovery. Widening the quiet interval would also delay intentional presses during neutral recovery. The proposed per-overhead rule blocks a second attempt on that overhead after a rejected repeat, including a press that was intended just before recovery. It keeps the change inside P1-F04 and uses one bounded piece of instance state.

## Implementation, acceptance and rollback

After owner acceptance, update the P1-F04 spec/readiness evidence before the scoped change in `spikes/issen/`. On the new candidate run the same width and offset grids, the steady 5 Hz sequence at every start phase, dense repeats, one ordinary attack followed by quiet recovery, a new-overhead and reset control, and the existing Perfect Guard and Deflect boundaries. Review T01–T11, repeat the bound visual evidence and verify required CI. The spike stays disposable. Future production enemy validation belongs to P5 under its own gates. Roll back by reverting the scoped delivery and correcting the feature status. Replace any accepted decision through a superseding ADR.

## Owner acceptance

- Decision: ACCEPTED
- Accepted by: Repository owner, `rua-den`
- Date: 2026-12-05 ICT
- Commit/reference: The repository owner explicitly approved ADR-0021 revision 2 in the P1-F04 Codex task and authorized the scoped fix, retest, CI and merge when all gates pass. Approved proposal SHA-256 `faa19936f62f889e692215f26a432790c3ca63d3fbadadc7c7ab8c55163b55db`.
