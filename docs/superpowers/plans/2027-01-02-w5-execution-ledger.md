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

- T1 final Dev E 10/10 focused PASS, 1486 checks, 0 script errors; validator; log SHA256 `2498ea560e0e77346b42c0c8c93932e0653ae71a2908cc4de93276fa4a70d580`. Native pursuit QA run [53247206905](https://github.com/rua-den/ash-requiem/actions/runs/53247206905) separate harness, currently running. Independent QA in progress.
- T3a staging candidate `c4bf68aa82000982914af6f3dec8fc953c7735e5` verified remote SHA, exact tree `84ffc8e53a83e17f4605ded96499f53558582ecf` (local-tested bfe09ce4). Dev RED 9/89→GREEN 91/91, exact 12/12 scoped 109s, validator; output SHA256 `087e40a310a97b894dd9730693a0d052126da6c334e05fd8f132e906343d24d6`. Interface docs/W5_PROGRESSION_RECEIPT.md. Independent QA pending; no main mutation.

- **T1 published main:** `a614a332f9a88f287d506417d3ab0242099ac1ac` / `e285ae85c9b375334a7df72d7af711a5a5d5899d`, previous main `674f9bfe`, non-force fast-forward, independent remote readback. Independent QA Ultra SHIP 5/5 fresh, independent B2 21/21 actual walk down 5.803m with roster/attempt/gate retained. Native #53247206905 still separate, status not yet claimed. T2 Designer Max now GO from exact a614a332; local Veyr G/S/H demon silhouettes only (C/A already monsters, Varkhan untouched), own scene and path bindings, no shared other map assets. T3a independent QA inspecting possibly false record-receipt on stale revision, HOLD until actual repro; no main push of T3a.

- T3a `c4bf68aa` independent QA **HOLD** (12/12 fresh stock PASS, 1/4 meaningful edge RED): future-version RunRecords Lab rev4 board left unchanged by save but receipt wrongly reports D/0.05s place=1/new best/has_delta, with zero Cinders/mastery. Dev R resumed narrow TDD fix, integrating latest T1 main non-force, no new save or reward contract. T2 Designer Max active on T1 main. T4 UI Max preparing shared skill icon ID/glyphs, no heavy Godot until seat opens.

- T2 test RED checkpoint `d8e1b4d` verified remote on `dev/w5-veyr-demon-silhouette-20270102`, based on T1 main a614a332; smoke fails contract (human model/shared S/H scenes), no script error. Native baseline capture preparing before art changes.

- T3a QA repair staging `d543216ad60b8eb489dfebb0790575f678ad3fb8` verified remote SHA, tree `4f30fbb799939e3352ebb96ae5b83bf9d56d0050`, merge parent `97a35066726545dbf1aab685f832ff3ce16a8330` includes current published T1. Actual combined RED 3/97→GREEN 97/97; protected future Lab board no false record/delta or unnecessary rewrite, actual Endless still commits. RED hash e300e8741a9e50db895cad840dfc2fbf1dd8bf9e12cc18099042cca4bc6a16d3, GREEN 75e68505b349a64c7f4719cf8544369a55933ffd58c45d3c86467b1886bd1402. 13 scoped still running; re-review exact candidate pending.

- **T3a PUBLISHED main `d543216ad60b8eb489dfebb0790575f678ad3fb8`**, tree `4f30fbb799939e3352ebb96ae5b83bf9d56d0050`, expected parent main a614a332, non-force, fetch verified main equals exact tested candidate. Dev exact scoped 13/13 including T1, 116s, log hash d3f8000ebef26b3a5c9c7a59be260806ecfd1a1343744a32ecbfd7e0823abe7b; independent QA fresh edge6/6 and W5 97/97, future board identical SHA, no phantom receipt, SHIP. T3b UI Max spawned from d543216a, owns Results dedicated page; T4 UI Max now authorized local seat for skills glyphs. T2 Designer Max continues asset/capture prep; coordinate two local Godot slots. T1 native #53247206905 timeout exit124 after 1280×720 X11 actual W5_FRAME and positive pursuit, no PNG receipt; bounded QA-only retry #53248180159 queued, no product edits or native success claim.

- T4 icon RED checkpoint `1c1ba358` verified on remote `dev/w5-weapon-skill-icons-20270102`, base d543216a, 229 checks/133 expected missing glyph-ID assertions, zero script error, protected saves unchanged; implement GREEN underway. T3b ruling: existing explicit Retry/Menu/Replay/Restart direct, with optional read-only View Progression only when legitimate delta exists; campaign Next/Continue gates page then unchanged frozen route, zero delta direct. T2 actual old human silhouette 720p captured, 1080p fail-closed raster mismatch being corrected, no 1080 pass yet.

- W5 log triage when owner uploads: `session_start.source_head`/chapter/map, checkpoint/group rows and `sample.pos` narrow route; `player_fell.from/to` is precise recovery coordinate; `move_blocked` can include on_floor, collider/normal, lock state. No fall row does not rule out optical issue. For Kagari `player_damaged.attack=garden_arrow` proves received outcome/HP, not all arrow hits; absence cannot distinguish HELD/wrong height/miss/defect. Confirm actual FLYING contact before pressure tuning. Use these only when sanitized logs available, no replay demand for missing telemetry.

- T3b real Varkhan→saved Seal I→Results Continue RED one expected failure, no script errors, 8.3s (immediate route instead of receipt page); checkpoint `e999281` verified on `dev/w5-progression-screen-20270102`. Implementation underway.
