# P6 — Style, feedback, second enemy and performance: phase-gate report (started 2026-12-18)

**Verdict: REVIEW (evidence compiled 2026-12-18, owner steps pending).** Rules and settings are covered by smokes; the full-combat tuning notes (P6-F06), the reference-hardware performance gate and any readability-with-effects judgement are not done. Not a PASS. Full suite 99/99 on 2026-12-18 (`python scripts/run_smokes.py --jobs 4`); Windows build on Godot 4.8 exported and launched (`build/AshRequiem-0.8.3-win64.zip`, 211 MB exe, headless launch exit 0).

Revision: `main` `b211a5d`.

## Exit-gate checklist (docs/ROADMAP.md)

| Gate item | State | Basis |
|---|---|---|
| Repeated safe actions cannot optimally sustain high style | PARTIAL | `style_smoke`: repeated move scores below varied, novelty drops but respects its floor, idle decay after grace, inactivity drops rank, damage resets combo. No scripted "repeat the safest move for N minutes" run against the rank ceiling. |
| Issen contributes strongly without rewarding passive waiting | NOT PROVEN | `style_smoke` shows precision outscores a plain hit and Issen adds weight, but no test or session compares waiting vs active play. |
| Effects preserve telegraph and target readability | NOT PROVEN | `readability_smoke` (telegraph "!" vs lock ring vs HP bar, damage-number separation, guard pose) and `enemy_fx_smoke` run with effects on; no eyes-on review with effects High. |
| Second enemy creates a new spatial decision | PARTIAL | Ash Caster is built (`caster_smoke`: backs off when close, closes in when far, telegraph, bolt dodge/guard/Perfect Guard, passes under an airborne player, pooled). No role-comparison review; the owner logs contain **no caster events** (the logger records grunt/elite events only), so owner exposure is unproven. |
| Reference build meets frame-time and stability gate | NOT PROVEN | Owner Editor sessions: 60 FPS median in the 2026-12-17 Lab runs, 41 FPS median and GPU 22 ms in the Endless session, hitches of 55 to 120 ms in several 2026-12-16 sessions (`worst_frame_ms`). No accepted reference-hardware benchmark and no packaged-exe run on 4.8. |
| Full regression green with presentation enabled and disabled | PARTIAL | Suite 99/99 (effects Normal). `feedback_smoke` covers effects Low/High scaling; there is no suite pass with all presentation switched off. |

## Per-feature evidence

| Feature | Automated smokes (assertions read) | Owner sessions (logs) | Not covered / needs owner |
|---|---|---|---|
| P6-F01 style model | `style_smoke`: config tables, per-event weights, kill/Issen/precision bonus, rank thresholds and names, variety/pressure/novelty, combo window, explain text names factors | style rank is only visible via Results (rank A and B in the two 2026-12-17 Lab wins, from `docs/STATUS.md`); the JSONL has no style events | deterministic replay of an event sequence is only in `tests/integration/deterministic_smoke`; not re-run here. Replay baseline hash not re-run on 4.8 |
| P6-F02 decay and anti-exploit | `style_smoke` (decay grace, idle bottom-out, inactivity drops rank, damage penalty and reset, novelty repeat penalty) | none | repeated-move script against top rank, passive-Issen waiting underperforms, farming protection |
| P6-F03 presentation | `feedback_smoke` (rumble per event, off, persistence, flash scaling by effects level), `audio_smoke` (streams, buses, stems, voice pool and rate limit), `trail_order_smoke`, `enemy_fx_smoke` (sparks, pooled reuse, death ash), `afterimage_smoke`, `readability_smoke` damage numbers | none measured | mechanics-with-effects-off run, licensing check beyond `asset_manifest.csv`, felt force/clarity by owner, real rumble on a pad (deferred) |
| P6-F04 second enemy | `caster_smoke` (above); `encounter_smoke` asserts the Lab spawns 9 grunts, 2 casters, 1 elite | no caster events logged | role-comparison review, mixed-group review, off-screen behaviour (no off-screen rule test exists, carried from P3) |
| P6-F05 readability, performance, options | `options_smoke` (shake, effects, damage numbers, rumble persist; shake 0 keeps camera still), `display_smoke` (persistence, resolution, render scale, max FPS), `show_fps_smoke`, `perf_enemy_pool_smoke` (no allocation on spawn, node count flat over 12 cycles, median spawn < 5 ms), `hud_redraw_smoke`, `hud_hints_smoke` | 12 sessions of FPS samples (see gate table); no reference-hardware capture | accepted frame-time budget and worst-case mixed encounter capture on the 4.8 build; 100% render-scale sharpness after the 4.8 change is unconfirmed by eye (STATUS) |
| P6-F06 tuning gate | all of the above | none | frozen tuning set, written combat playtest script, notes for ground/air/precision/souls/style/mixed/performance/reset. **Cannot be closed from automated tests.** |

## Owner manual steps still needed (P6)

- [ ] Run Combat Lab three times on the 4.8 packaged exe; record rank, clear time, damage taken, FPS (Show FPS on) and any hitch. Repeat once with Effects Low and once High.
- [ ] Try to farm rank: repeat one safe move for a full wave, then play varied; record the rank reached each way (expected: varied wins).
- [ ] Fight the caster alone, then with grunts and the elite; write one line on the decision it forces (positioning, timing) that the grunt does not.
- [ ] With effects High, check you can still read telegraphs and the locked target; note any moment you could not.
- [ ] Write the P6-F06 tuning notes (one paragraph per pillar: ground, air, precision, souls, style, mixed enemy, performance, reset) and freeze the numbers.

## State bookkeeping

No state change (validator rejects `REVIEW`; scripts are outside this lane). P6-F06 stays `PLANNED`.
