# W5 execution ledger — 2027-01-02 ICT

Plan: [W5 owner feedback plan](2027-01-02-w5-owner-feedback-plan.md); design at ../specs/2027-01-02-w5-owner-feedback-design.md. Owner explicitly approved GO 11:09 ICT; 11:10 clarified incremental merge/push main to avoid Dot quota interruption.

## Integration ruling
- Do not delay verified lanes until all seven tasks finish. Preserve meaningful WIP checkpoints on each distinct **staging branch**, clearly label untested work. Never push untested work into main.
- Require each lane's RED/GREEN and focused tests, independent QA, then focused tests on exact candidate integrated with latest main before **non-force** merge/push; verify remote SHA/tree and record. Keep full canonical suite on final integrated revision, no unnecessary full rerun per UI-only lane, and don't wait on hosted CI for qualified lanes. If main changes concurrently, rebase/merge and rerun affected tests; no force push. 
- Root Dot reports and coordinates only; Dev/QA performs code/verification. On quota interruption, resume from main & this ledger/staged branches, do not redo already completed work. The capture QA branch is reference only.

## Current state at dispatch 11:10 ICT
Product main `674f9bfe22c71cc7f93c878542a9c00c49692e38` (docs-only atop `31591d2`). Plan branch `93a0abe9bbd9a9e463805e9de71f819102b7af32` includes design and plan; no product changes at that SHA. User's W5 played source unknown, logs pending. Do not wait for logs to handle confirmed source defects.

| Task | State | Agent / actual model, branch |
| --- | --- | --- |
| T0 | Baseline source audit complete; actual route witnesses per lane | OC + Advisor GPT-6.2 Astra Ultra; main unchanged |
| T1 | In progress | Dev E GPT-6.2 Astra High, `dev/w5-encounter-persistence-20270102` checkpoint `5d603184` verified (RED test-only, not main). Actual Veyr map 1, seed 92, retreat 8.3m on walkable ground despawns wounded guard; expected RED 1/5. Partial-kill case uses 02a (01a has one guard). |
| T3a | In progress | Dev R GPT-6.2 Astra High, `dev/w5-progression-receipt-20270102` checkpoint `dd428479` verified (RED-only, not main). Actual title→2 maps→Varkhan, save failure/success and Results repeat, 89 checks/9 expected RED, 0 script errors. |
| T2, T3b, T4–T8 | Pending | Sequence dependency and disjoint ownership; preserve full guide/readable enemy tells; no speculative terrain edits or new damaging held arrows |
| T9 | Pending | Per-lane independent QA and integration gates, final full suite |

Update named remote SHA/tree only when verified; do not infer status from a branch name. Exact model/effort in reports. Temporary scratch/owner logs/raw save excluded from main.

- T1 candidate remote `a614a332f9a88f287d506417d3ab0242099ac1ac`, exact tree `e285ae85c9b375334a7df72d7af711a5a5d5899d` reported/remote SHA verified. Dev GREEN actual Veyr three retreats, same guard and HP/ID, pursuit distance decreases 9.19→7.02m over 50 ticks; 02a partial kill and gate. Scoped tests final pending, independent QA GPT-6.2 Astra Ultra dispatched; no main change. Distinct optional_post dismissal in later optional encounter is T1b audit, not repaired by this candidate; preserve director/bypass semantics.
