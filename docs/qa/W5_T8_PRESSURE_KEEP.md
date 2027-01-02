# W5 T8 Kagari pressure experiment — KEEP original timing

**Decision:** Do not merge the candidate. Scoped tests pass, but the predeclared actual-route pressure gate failed. Owner's “boss feels too easy” remains open for a separate fair anti-rush design. This is a synthetic Linux bot comparison, not human or Windows hardware play.

## Evidence and causal trace

Baseline actual campaign Normal (seed 1) and Rematch Normal (seed 2), unguarded attack-spam, both defeated Kagari in 23.3s with 87.8/120 HP remaining: one 13.8 arrow and one 18.4 burst. Stationary unguarded actual route (seed 3) died in 15.7s after seven sweeps. Thus the boss can threaten a player and actual arrows deal damage; T7 separately addresses held vs flying presentation.

Cautious bot on actual campaign seed 2 and rematch seed 1 maintained distance and extended the two longest P2 quiet intervals to 129/127 physics frames (2.15/2.12s); there were no extant arrows or zone during these intervals. Causal observer verified **held_arrows** was the unchanged selected attack, with 6m boss movement across 120 simulated reposition ticks. At 84 ticks, distances were 3.77/3.63m; eventual release distances 2.91/3.65m. Press-mode reached only 2.08/1.76m at that boundary; a blanket cap would alter too-close behavior.

## Tested candidate and gate

Only shorten the held-arrow reposition budget to 84 when distance is within existing `arc_start_range_m` 3.6 and `ranged_max_m` 9.0; otherwise retain 120. No low-arc chase, Still Zone, gate/recovery, 54/60/18 arrow cadence, HP, damage, or difficulty-specific AI change. Exact candidate `d77ab98be97ad209f7151687ead6953d32f43c47` / tree `7c5d33d0b39851fb8ba2dc2c479ddbd5a5aedf73`. Genuine boundary RED 3/21 (expected Normal/Story/Hard eligible 84-tick start); GREEN 21/21 and validator PASS. Hosted exact product blobs plus observer: 6/6 scoped smokes, zero script errors.

| Actual Normal route | Baseline | Candidate |
|---|---:|---:|
| Campaign cautious P2 max quiet | 129 frames | 117 frames (**FAIL ≤96**) |
| Rematch cautious P2 max quiet | 127 frames | 110 frames (**FAIL ≤96**) |
| Campaign cautious clear | 52.1s / 101.6 HP | 92.1s / 101.6 HP |
| Rematch cautious clear | 55.1s / 120 HP | 60.7s / 101.6 HP |
| Both unguarded press runs | 23.3s / 87.8 HP | identical |

One later campaign quiet episode reached 91 frames, but campaign's long episode remained at 117 because actual distance at tick 84 was 3.305m (below safe threshold); rematch's state fluctuated around the threshold until tick 103. The candidate also lost both cautious Deflect witnesses: arrow expiries/wall contacts rose in the longer campaign run. These observations do not prove a range-caused whiff or sufficient pressure benefit. Story/Hard controls remain answerable by guard/Issen and punish windows. Do not lower safe distance merely to meet a timing statistic; do not interpret projectile counts as collision errors or a longer clear as necessarily harder combat.

## Next direction

Keep T7's honest ghost/pre-release vs armed-flight cue and proven flying contact compatibility. Separately design an answer to indiscriminate rush inside the intentional low-arc safe pocket: e.g. a distinct short-range burst/follow-up with readable tell and dodge/guard/precision answer plus punish window, rather than inflating global HP/damage or secretly damaging held arrows. Require owner-approved combat design, matched bot rush/cautious/defensive/stationary seeds, actual campaign and Rematch, readable real-camera captures, and a fair human-play acceptance gate. Existing boss logic is retained.

Evidence: [baseline](https://github.com/rua-den/ash-requiem/actions/runs/53250666939) artifact 18445968321; [causal](https://github.com/rua-den/ash-requiem/actions/runs/53251019231) artifact 18447320256; [candidate](https://github.com/rua-den/ash-requiem/actions/runs/53251506400) artifact 18447470699. Permanent synthetic JSON rows: [w5-t8-pressure-observations.json](./w5-t8-pressure-observations.json). The candidate branch is retained for audit only; no product/main publication. Metrics are physics-frame observations, not real FPS; sampled projectile launch records do not separately count every later Still Zone rim release, nor are release gaps equivalent to no pressure.
