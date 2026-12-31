# VI · Cold guard return · native gameplay review (partial)

**Follow-up:** the [first-uncovered supplemental gallery](first-visible/README.md) closes the visual evidence HOLD stated below, including matched repaired gameplay and real pause/resize parity. These earlier partial-capture results are retained as their own historical record.

**Exact integrated capture:** `6ae6809c612f46ec0fea3e6884b0e10d4691a782`, tree `c524c11236c949ebeeb991b26f11ee1a7755cf2f`. RED control `f57b6267195f8b91f36fcd244a733ded307a8e9b`, tree `18f4762b0c1a979807c585e1e99e6ff5a4e4af04` ([checkout pins](candidate-tree.txt), [RED](red-tree.txt)). [Hosted run 52944976214](https://github.com/rua-den/ash-requiem/actions/runs/52944976214), 31 December 2026. Native test session log names span runner-clock 10:08:19–10:14:35. Linux Xvfb / Godot 4.8 stable `6b1d9928d` / OpenGL Compatibility / Mesa llvmpipe, fixed 100% render scale, sampled draw on actual gameplay, not a movie or a performance measurement. No personal owner viewing recorded.

The downloaded artifact was 90,745,607 bytes, SHA-256 `570856ea46f4b2b9450ebf21cf98b1173b0d8d661afdfa25c9d9a1c97bf7c8c0`, ZIP CRC verified. [All 60 original PNG hashes and native dimensions](frame-hashes.txt) independently rechecked 60/60. Exactly 30 captures were the loading cover (including every `00-entry` and all repaired-at-t0 views); the other 30 were visible gameplay. The gallery retains 12 selected gameplay PNGs encoded as WebP quality 84, with original native dimensions; no crop, retouch, redraw, or inferred frame. [Selected image and source SHA/size/event manifest](gallery.json). The full artifact is not committed. No private save/profile files are included.

## Actual return: optional fight and ration station

| Moment | Actual 720p | Actual 1080p |
| --- | --- | --- |
| Two guards on the open road; ordinary physical tell at t45, HP120 | [Tell](return-720-tell.webp) | [Tell](return-1080-tell.webp) |
| First authentic payment (guard1), t207; sampled t208, Foes2→1, HP80 | [Contact/credit](return-720-first-paid.webp) | — |
| Second payment (guard0), t339; sampled t340, both credits, no remaining live guard | [Cleared](return-720-cleared.webp) | — |
| Repair earned M8_STATION at t401; fresh ration read t451, original bowl/sack/stretcher and caption | [Read](return-720-read.webp) | [Read](return-1080-read.webp) |
| Later quiet shelf at t511, paused actual resize and return to original size | [Restored 720p](return-restored-720.webp) | [Resized from 720p](return-resize-1080.webp) |

Both stock Vesper seed-3 runs leave the ration shelf read once, bits0→2→3, actual two paid IDs, HP120→80, no active cart, boss or earned seal. The former optional path has ordinary enemy motion, attack poses, hit/health/soul feedback and checkpoint/read feedback. The existing repair/bypass objective, controls badge and readable subtitle remain distinct; the old trunk partially occludes Kagari on a shelf pose. Initial guards are already registered in the t0 state receipt, but the first *uncovered* image is not in this artifact. [720p receipt](receipts/candidate-720-return0/out.json) · [1080p receipt](receipts/candidate-1080-return0/out.json).

## Direct alternative remains open

| Route | Actual 720p | Actual 1080p |
| --- | --- | --- |
| East bypass, t95 | [Restored 720p](east-720-settled.webp) | [Paused resize to 1080p](east-1080-alternate.webp) |
| West via fresh repair, t128 | [Paused resize to 720p](west-720-alternate.webp) | [Restored 1080p](west-1080-settled.webp) |

Both guard bodies trail Kane, who reaches the live meadow objective before fighting; the actual cart and tether are readable once the new meadow visuals settle. The original `20-meadow` frames precede the cart's visual settling, so this table uses the settled paused resize/restored frames from the same gameplay tick. All direct captures hit the real activation gate with HP120, bits0, zero new runtime kills, active second cart and boss shell still closed. West legitimately changes CP to M8_STATION; east keeps M8_GROVE. The west subtitle partially overlaps a trailing guard, not the route/hero/bridge; no HUD-to-HUD clipping. This is a scoped meadow-entry check, not a claim these particular direct screenshots show a full chapter clear. [East 720p](receipts/candidate-720-east0/out.json) · [East 1080p](receipts/candidate-1080-east0/out.json) · [West 720p](receipts/candidate-720-west0/out.json) · [West 1080p](receipts/candidate-1080-west0/out.json).

## Technical evidence and remaining visual gate

The job earned a fresh I–V using [I/II](prefix-I-II.txt) and [III–V](prefix-III-V.txt), then made [authentic first-cart/repair preparations](prep/). Same earned slot bytes supplied the independent RED and GREEN focus controls in isolated test homes. The [raw exit ledger](exits.txt) shows 14/14 candidate positive processes, both expected RED focus0 failures (only restoration check), both repaired RED direct controls PASS. [Raw compact receipts and run logs](receipts/) include actual input, initial guard sets 0/1/2/3, paid/HP and route events, resolution and paused-state checks. Guard IDs, credit/save bytes and paths match at both resolutions. Repaired direct controls match actual technical initial and terminal states; their images are pixel-identical at each size but show the same loading cover, so they are **not** evidence of visible repaired gameplay parity. The direct/optional action captures resize between actual 1280×720 and 1920×1080, paused, and restore without changing position, age, HP or route state. Engine [version](engine.txt), [renderer](glxinfo.txt) and [RED observer SHA](red-observer-sha.txt) recorded.

**Delegated Designer: GO for the visible sampled gameplay (return, direct meadow entry, 720p/1080p resize). Full scoped visual gate HOLD** until matched first-uncovered actual frames establish the unrepaired entry guard set and repaired gameplay parity. The t0 images in this artifact cannot establish that no visible spawn pops after the cover. Do not label this gallery owner art approval: VI's wider environmental polish remains separately HOLD. Simulated key inputs only; no human comprehension, physical controller/Windows execution, device FPS, campaign timing or Stage E acceptance claim. No new model, art, text, attack overlay or camera change was needed for this bounded guard restoration.
