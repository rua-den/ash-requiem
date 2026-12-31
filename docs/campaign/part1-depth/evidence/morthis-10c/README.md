# Stage D probe: Morthis 10c already has two different outcomes

**Decision: retain all three markers.** At baseline `814f941d9a234f875ea30cfa7707db95f9183d78`, an input-driven player can reach the holder with both puppets untouched, or cut both puppets before touching the holder. Moving an actor is not justified. No production change or full-suite claim.

## Comparable native runs

Godot 4.8 Linux headless, fixed 60 physics ticks/s, seed 1, stock Vesper. A clean test HOME earned Veyr’s 17 groups, Seal I and outro (zero deaths), then Garden, Seal II and all four rebirth beats (zero deaths). Only the two earned predecessor files were copied byte-for-byte into three isolated test profiles. Each entered **real title → Campaign → Continue III** without a III file; 10a and 10b were fought, not pre-cleared. All reached 10c from M5_ENTRY at the same location (−2.12, 4.40, −32.09), HP 115. The fork used real Godot physical-key events, not direct target, damage or transform writes. No Still, Pull, heal or upgrade was used in 10c. All three reached **M5_WELL**, zero retries, preserved I/II hashes. Ticks below start on encounter activation; they are not human timing.

| Route | What happened | Clear tick | Damage taken | 10c soul credits |
|---|---|---:|---:|---|
| [Holder first](traces/holder1.json) | First hit on H at +95 (90→78); final at +291. Both puppets had taken zero hits when H fell. | 292 | 20 | .01 (H) |
| [Puppet-first JJK, guard on](traces/puppets1.json) | Hits puppets first, both fall slack; one rises. Two deflect Issens hit H; second one kills H instead of cutting both strings. A different first target alone is not proof of a different payout. | 418 | 20 | .01 (H) |
| [Puppet cuts first, Q + K](traces/cut1.json) | Held target lock, neutral-heavy on a slack puppet before it rose: .03 cut at +215, .02 at +434. H was still at full HP; first H contact +616, last +784. No Issen or Kagari command. | 785 | 14 | .03, .02, .01 |

One route clears faster for one soul credit; the other buys the two puppet credits by cutting them separately. Damage is a result of these inputs, not a difficulty or balance statistic. Credits are durable actor IDs, not verified cash payouts. Read-only observers logged hit events, post-hit HP and positions. In the JSON, `lying` is only a post-clear collection snapshot; it is **not** the count of puppets released. Use actual hit records and earned IDs.

## Reproduce

From a detached checkout of the above revision with Godot 4.8 available on Linux, use a new ignored folder (the three scripts are [here](reproduce)). No files from a user's profile are needed:

```bash
mkdir -p .agent-work/10c/editor
touch .agent-work/.gdignore
# Copy reproduce/{prefix.sh,run.sh,probe.gd} into .agent-work/10c/ first.
h="$PWD/.agent-work/10c/editor"
env HOME="$h" XDG_CONFIG_HOME="$h" XDG_DATA_HOME="$h" XDG_CACHE_HOME="$h" godot --headless --editor --import --audio-driver Dummy --max-fps 0
bash .agent-work/10c/prefix.sh
env -u DISPLAY bash .agent-work/10c/run.sh holder1 holder
env -u DISPLAY bash .agent-work/10c/run.sh puppets1 puppets
env -u DISPLAY bash .agent-work/10c/run.sh cut1 cut
```

Each run starts on a fresh III profile. [Manifest](trace-manifest.json) records the exact SHA-256 of each trace, predecessor digest, original process log digest and Git tree. Test saves are not included. Actual input through the title, paths, damage and M5_WELL checkpoint were measured. No renderer was available for a native gameplay-camera capture: X11 local sockets were denied; **visual readability NOT_RUN**. No art or fallback images. This probe ended at M5_WELL: optional W, 10e/10f, Bell Court, ending, replay, Windows, physical pad, hardware performance and human timing were not tested here. No changes to these paths or ADR-0029.
