# Stage D · Bellfoundry baseline: preserve the optional vault

**Decision: KEEP.** Tested original code on `8106f00c059716cda045b58737dd8760cce80e0b`, Linux Godot 4.8 Stable headless, stock Vesper, seed1, native input. The optional K challenge earns distinct paid actor receipts and an existing real chest entitlement, can be abandoned legally, and retries neither duplicate souls nor chest reward. No proposed marker/geometry/actor/stat/timing/reward or production changes.

## Earned predecessors

[Fresh A](traces/prepA.json) and [fresh B](traces/prepB.json) each started empty isolated HOME via real title, both opening beats, both maps and their respective route (B includes actual forward bridge winch). Each fought 15 groups through 05d, 30 distinct actor credits, no vault open/K/T03/Seal I. Earned CPX (Cooled Forge); A t8706/HP46, B t9194/HP84, both zero deaths. Normal cold Continue restores the local checkpoint and player HP as usual. Each branch below used only the corresponding ordinary earned Veyr save copied byte-for-byte to a new isolated test HOME. No fixtures, direct damage, movement teleports, modified saves or archive saves.

## Direct and optional, actual Garden entry

| Input route | Native cases | Durable credited IDs | Elapsed driver ticks from CPX / travel | Ending |
|---|---|---:|---|---|
| Direct 05e, red door, Varkhan | [A](traces/directA.json), [B](traces/directB.json) | 34 | 3068 / 107.6m | Seal I, outro watched, actual Results Continue → playable Garden stage3 |
| Physical vault winch → K → T03 → leave → 05e, red door, Varkhan | [A](traces/optionalA.json), [B](traces/optionalB.json) | 37 | 4672 / 191.7m | Same I/Garden, plus durable `Veyr.VaultSoul` |

Both branch variants reproduced those exact local route ticks, distances and 29 boss hit receipts. No deaths. Native bot Vesper input is not a human difficulty, duration, art or hardware statistic.

K was activated t741 on crossing x13.083; the actual G winch interaction was reachable at (5.13,8.90,−45.94) relative to its unchanged authored center (6.5,8,−46). The first observed K roster at t743 was original two guards (HP60) and one caster (HP30), matching authored kind G, G, C. Actual hits and physical kills paid K.01 t866, K.02 t968, K.03 t1197, each real soul drop once. Fresh G at T03 reached (23.66,8.90,−42.25), durable chest/reward accepted t1483 at (23.78,8.90,−42.25), all three paid, K clear. The player walked west out again, then crossed 05e, won and acknowledged the ending. No K or T03 needed for ordinary I clear.

## Abandon, cold reentry and already-claimed chest

- [Partial A](traces/partialA.json) earned *only* K.01, actual soul drop t866. Physical west retreat began t867 from x15.61 and finished t983 at x7.911 (<8), active group empty; 31 distinct actor receipts, CPX unchanged, K not cleared, T03 and Seal absent, vault open. No additional attack/magic retreat.
- [Cold skip](traces/skipA.json) from that retained slot left K incomplete and T03 absent, reached actual Garden with 35 distinct IDs (one partial K + otherwise ordinary 34). Same direct time/distance. No forced completion.
- [Cold reentry](traces/claimA.json) loaded the exact partial file, re-entered the original K fight and physically defeated all three. K.01 t856 was registered and killed again but emitted **no** second soul drop; only K.02 t1014 and K.03 t1186 emitted new drops. At t1458 obtained T03, K clear and 33 total durable IDs, Seal absent. Runtime kills count actual bodies; they are not equivalent to newly-paid durable receipts.
- [Cold chest repeat](traces/reopenA.json) loaded genuine claim file. Walked the original vault, no K group activated/spawned. Physically pressed G by chest at t869; verified exact unchanged slot SHA `fcac5414…` at t899, same reward and chest flags. Then exited west, cleared 05e and Varkhan, 37 IDs, actual Garden. Exactly the same final Veyr slot SHA as ordinary optional A (`feeb119e…`), no additional chest or soul payout.

All 10 scoped cases completed, no script errors or defeats. Actor/event paths, exact initial and resulting save digests and raw log digests in [manifest](trace-manifest.json), no save files included. Local native renderer unavailable in earlier work; current probe headless only, visual/readability and hardware FPS NOT_RUN. No full canonical or unrelated rewards/chests/T04 tests. User's 3–5-hour duration not inferred.

## Reproduce

From immutable detached baseline with fresh isolated editor HOME, copy the two files in [reproduce](reproduce) into gitignored `.agent-work/bell/`. Use Godot 4.8 Stable. Run serial:

```bash
mkdir -p .agent-work/bell/editor; touch .agent-work/.gdignore
h="$PWD/.agent-work/bell/editor"
env HOME="$h" XDG_DATA_HOME="$h" XDG_CONFIG_HOME="$h" XDG_CACHE_HOME="$h" godot --headless --editor --import --audio-driver Dummy --max-fps 0
bash .agent-work/bell/run.sh prepA prep A
bash .agent-work/bell/run.sh directA direct A prepA
bash .agent-work/bell/run.sh optionalA optional A prepA
bash .agent-work/bell/run.sh partialA partial A prepA
bash .agent-work/bell/run.sh skipA skip-after-partial A partialA
bash .agent-work/bell/run.sh claimA claim-stop A partialA
bash .agent-work/bell/run.sh reopenA reopen A claimA
bash .agent-work/bell/run.sh prepB prep B
bash .agent-work/bell/run.sh directB direct B prepB
bash .agent-work/bell/run.sh optionalB optional B prepB
```

Observer derived from tracked `tests/tools/part1_journey/veyr_from_zero.gd`; uses its actual title/physical input and normal fight policies. During the first A prep the K-hit observer logging was not yet enabled; the prep never visits K. No input policy change from that addition.
