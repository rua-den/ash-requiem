# Stage D · Garden II optional exploration baseline — KEEP

Exact baseline 8106f00c059716cda045b58737dd8760cce80e0b, Linux Godot 4.8 stable official 6b1d9928d fixed 60 input simulation, normal campaign, single Vesper, seed1. The old Garden design explicitly intended a second branch entered at the fork through the opened pool shortcut, with no reverse encounter credit. The accepted II pilot proved the D2 field prompt and both direct roads; this native control adds the mixed optional traversal without modifying the product.

Only the Veyr file was extracted from the independent, organic I–VII lineage archive at docs/campaign/endgame-r01/evidence/azrakar/independent-qa.zip (SHA 1fd2828de113e3186ed73adfda4cfd74d0d4a849c10e5dfde884b3d2335e153a). Extracted original inputs/surrender/veyr_r03.cfg SHA 98310caad40c5109531ba19704bfb7b5fb1dc4064de0c7506326e36a58d4839b, actual valid completed I, prior outro seen, no Garden file. Driver uses the actual title, physical input, stock Vesper, current campaign combat and authored ribbon paths, never forced positions/HP/chapter state. Every process verified I byte equality and each cold phase pinned its durably earned predecessor checkpoint digest.

| Phase | Native result | Time (simulated, not human) | Travel | Garden digest prefix |
|---|---|---:|---:|---|
| [Fresh III→IV fork](fork.log.txt) | real 07a–07g, exit G, 08a/08b, no branch | 5807 ticks | 290.49 m | 64452d47 |
| [Direct U](direct_u.log.txt) | U1/U2/U3, pool08c, G winch, 08d and Kagari | 134.9 s | 298.07 m | bb8dadaf |
| [Direct D](direct_d.log.txt) | D1/D2/D3, G T06 once, pool08c, G winch, 08d and Kagari | 130.2 s | 280.40 m | abc80f4d |
| [U→winch](winch.log.txt) | U1/U2/U3, actual 08c, fresh G winch t3644, no D groups/T06 | 3645 ticks | 193.49 m | 913cecc3 |
| [Cold winch→fork→D](loop.log.txt) | reverse exit blocked, central path, actual D1/D2/D3, fresh T06 | 3391 ticks | 200.04 m | 7234356d |
| [Cold T06→fountain](repeat.log.txt) | now-open reverse exit, duplicate G twice no award, 08d & 09 only | 84.1 s | 147.20 m | 80642ee2 |

Each direct route and mixed completed route watched all four rebirth plates 0–3, earned durable Seal II with Kagari reborn, and returned from actual Results to Complete chooser with explicit Replay. Both direct controls preserve only their selected branch, D direct claims one T06, U direct no T06. Mixed route retained both branches and one chest, and did not refight 08c or reverse encounters. All six completed native processes have zero deaths, falls and script errors.

**Physical discriminator:** From cold M4_POOL with 08c and winch saved at SHA 913cecc3847482b0e4a09d829665f800209fa9d181eed7b4ae0a00f77c756394, Kane approached east back entry x9.45,z−87.8855. One hundred normal +Z movement ticks brought foot to x9.6823,z−85.47005, blocked at actual closed D_exit. HP120, no active or cleared D group, exact unchanged bytes. The bot walked the original central shortcut back to the actual fork x0.149,z−24.592 at t1289 with same digest and no D credit. From there natural D1 t26.9s, D2 t38.4s, D3 t47.3s; fresh G at T06 t3390, foot x12.519,z−72.907, HP120, one entitlement, exact SHA 7234356da30536ac0afb3b0def99f381993d9ff414e9702fd361dd2b94ae745a. No 08d before cold stop.

Subsequent cold M4_POOL saw the D_exit open after earned D3. Physical traversal to the already-open T06 reliquary at x12.466,z−73.284 at t407. Two G presses and releases t412/416, t442/446; after 65 ticks both save bytes and entitlement keys identical to opening digest, one T06 and no encounter. Returned to pool, 08d and Kagari, final Garden save SHA 80642ee2e1d57eee7bd08f20f95e28def7fc8f6c96e4d014ec646c4377ecf25c.

**KEEP:** optional second route is functional, with no forced loop or reward duplicate. No new geometry/gates/rewards/mandatory content needed. No production code changes. Initial observer compilation (two explicit bool types) failed before gameplay; corrected observer generated this six-process evidence. Graphical/Windows/physical pad/human timing NOT_RUN for this baseline. Native sim durations not a 3–5h guarantee.

## Reproduce

Use a separate checkout of exact baseline. Copy [probe.gd.txt](probe.gd.txt) to .agent-work/garden-loop/probe.gd and [run.py.txt](run.py.txt) to .agent-work/garden-loop/run.py. Verify archive and extracted file digests above; extract **only** the archived I to .agent-work/garden-loop/base/godot/app_userdata/ASH REQUIEM/veyr_r03.cfg. No Garden or other save files. Mark .agent-work/.gdignore (empty file). Run python3 .agent-work/garden-loop/run.py import. The runner clones only real earned checkpoints and uses a marked isolated HOME per step. The source is archived as text so the runtime importer and canonical suite don't pick up a scratch diagnostic. The [hash manifest](SHA256SUMS.json) covers the attached raw logs and driver source, and hashes the private diagnostic JSON (not shipped). No actual profile saved in this folder.
