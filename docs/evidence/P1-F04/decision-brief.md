# P1-F04 Issen timing decision

- **Candidate:** `3b14a2e3216113d0081f9f4efa5b4949a867902f`
- **Owner decision:** [ADR-0021 revision 2](../../decisions/ADR-0021-p1-f04-issen-activation-and-timing.md)

| Rule | Confirmed 60 Hz behavior |
| --- | --- |
| True Issen | Widths 80, 120 and 160 ms accept pre-contact offsets 1–4, 1–7 and 1–9 ticks. The contact tick is outside the window. The initial authored width is 120 ms. |
| Perfect Guard | The 100 ms window accepts offsets 1–6 before contact. |
| Deflect Issen | Perfect Guard grants one follow-up within 12 advancing action ticks. With the three-step local freeze, the last valid physical input in the scripted trial was 250 ms after contact. |

On `07b2f061d312b665eb264d840e3dace27c186f7f`, the independent timing check found a True award from the steady 5 Hz J cadence at ticks 8, 20 and 32 at every width. The expanded start-phase sweep reproduced the same failure in 20 of 36 runs on that old candidate. The second press was rejected by commitment. The third press still met the quiet interval once ordinary recovery ended.

ADR-0021 makes the active overhead ineligible for True after a fresh attack is rejected during ordinary commitment. A new round starts eligible. A deliberate press following one ordinary attack and quiet recovery can still intercept. Perfect Guard and its Deflect token retain their separate rules.

The fixed telegraph and scripted inputs establish timing boundaries and clarify the effect of a rejected repeat. Human timing preference and tuning against actual enemy telegraphs remain P5 validation.

[Test evidence](test-report.md) · [Rendered evidence](playtest-report.md) · [Independent review](review-report.md)
