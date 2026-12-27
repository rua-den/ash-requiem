# Independent Ration Station R03 QA — exact 028d62b

**Scoped Linux technical GO: 3/3 real input paths, 75 positive assertions, 0 assertion failures, 0 script errors. Whole VI graphics HOLD; no main merge, human acceptance, Windows, controller, target FPS or audible mix certification.**

Product `028d62b458a2a50c2ed1ac5101a80cd8a9ecfd39`, tree `99600680b06159b55a8c9e01ce15f6f33cef7936`, Godot 4.8 official Linux. No game edits made by QA. `loam.gdshader`, `run.gd` and `grove_floor.gd` are byte-identical to baseline `3b3f250`. No terrain workaround. Technical scope is the new optional station only. Each run physically entered the ordinary F5 Campaign → VI chooser from isolated copies of the five authenticated I–V test-only saves earned in the clean 15-process build `4c34d19` (receipt `186c167dff96848ff9ef9c9cb57b9ed391aeb8b6c73edf4302c28b52f749883c`). No owner save, fixture-authored progress, direct mechanics call, teleport, forced hit or F6. The cold case deliberately carries only an actual repair checkpoint produced in the optional run, not an uninterrupted single-path profile. All 15 predecessor-file comparisons match.

| Case | Native observation | Result |
|---|---|---|
| Optional repaired/inspect | Actual first rescue and both guards, no-road G denied outside repair radius at (-7.436,-28.964); actual repair G creates checkpoint; same edge and held repair G cannot read. Fresh out-of-range G and held G crossing denied. Fresh G at (-6.187,-29.190) shows both actual lines, exactly one each; physical repeats denied. Same HP/stats/credits/cart/cuts/flight/encounter and save bytes after waiting both lines. | 40/40; real local cart retry, 3 feeder cuts, U flight/landing, boss subdual, 6 watched beats, physical Results → VII. |
| Direct east / no road | Genuine first rescue and two guards, no repair/read, flank-first route, 3 cuts and real high-root arrow. | 14/14; real subdual, six beats → VII. |
| Cold repaired / decline | Starts durable actual M8_STATION (-3.9,-34), no optional field. Walked back into true station reach during active cart (age120), fresh G rejected, no dialogue/hint interference or save changes; genuine local failure/retry and all 3 roots. | 21/21; real subdual, six beats → VII. |

`KANE` starts at actual engine physics frame 1005, `KAGARI` at frame 1154 (149 ticks apart), normal subtitles visibly intact. The read has no persistence: actual repair checkpoint SHA `8fc6bdebaca1ccdb755f4bafc2f9665ae9d496ce2122f30294fb3170e4a81ab6` stayed identical before/after both lines. Optional/read and repaired/cold-decline final VI ACK are byte-identical (`5093055e91b6237aa9aa80a55e74f5a21e15fa7f91ff84a87eed75e4eb91abbc`), also matching the old no-read `4c34d19` native journey. Direct road=false naturally has a different record; all three handoffs yield the same VII entry hash. No new reward or save flag. Observer loop ticks in raw route logs exclude time spent inside extra physical walk/quiet-dialogue helper; they are not total play durations. Actual engine line ticks and native telemetry remain available.

## Authentic full native framebuffer evidence (Linux OpenGL llvmpipe)

Initial continuous native run was deliberately stopped (exit130) after t280 at about 4 software frames/s to protect the shared slot, **not a product failure**. It is preserved separately. The qualified optional run uses physical input and actual scene/viewport with rendering sampled only at evidence frames (render loop disabled between captures, native force_draw on the live scene); direct and cold run headless. Actual 1280×720 and 1920×1080 output images, no crop or simulated graphics. Full image WebP encodes retain native dimensions; original PNG sha256 values recorded in `receipt.json`. Known VSync unsupported and FSR1/GL compatibility warning in optional run, not gameplay/script errors. No performance inference from sampling.

- [Before repair 720](before-repair-720.webp) / [1080](before-repair-1080.webp)
- [Visible reachable prompt 720](prompt-720.webp) / [1080](prompt-1080.webp)
- [Kane's first line 720](line1-720.webp) / [1080](line1-1080.webp)
- [Kagari's second line 720](line2-720.webp) / [1080](line2-1080.webp)

Bowl and sack can be identified at normal camera, torn strap small at 720. Prompt and both caption bands actually readable. Remaining VI scene quality (noisy ground, repetitive border, dark silhouettes; existing trunk partially occludes Kagari in one pose) is independent of this scoped narrative improvement and remains HOLD. These samples are not human art approval.

[Machine receipt](receipt.json) contains exact engine/product, prior/final digest relations, image dimensions and original/coded hashes. [Raw observer, logs, telemetry and source pins](independent-native-ration.zip) contains both attempts, three qualified route logs, exact observer dependencies and SHA manifest, no save files or owner data. A separate final blank-profile and scored Lab parity check is needed after cumulative freeze; no whole-campaign claim here.
