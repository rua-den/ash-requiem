# Veyr quality loop — round 01 (2027-01-02)

## Intent and scope

Owner authorized an economical Astra-assisted pilot of the Ash Quality Loop on Veyr. Base: `4e6ab2147daa5770125df564bb3fd2e9029c1ed2`. Candidate: `424c222b97e7e2b378a47dad8afee9a837b4ce53`. The approved Veyr I packet excluded new hints; treat this as a distinct owner-authorized quality round, not an expansion of the original packet.

At the Northern Court junction after a complete Aqueduct or North Weir approach, the pre-court objective did not explain the available optional winch or where its shortcut leads. Hypothesis: state the mandatory court objective and optional return destination before engaging the first court group. No gate eligibility, combat, enemy, damage, reward, save, progression or encounter change. Do not suggest that the winch substitutes for clearing the court.

| Before | After |
|---|---|
| Enter the northern court and clear the guard | Clear the court · Optional winch: shortcut back to fork |

Two production lines in `campaign_map_route.gd`: reuse `_show("shortcut_winch")` and require uncleared `04a`, within the existing `04b` objective branch. The existing interaction, combat and later objectives retain priority. An already-cleared first court group keeps the original guard hint.

## Evidence

- Reused unchanged baseline's five focused smokes and keyboard bot traversal; no repeat of unrelated maps. Those are baseline-only receipts.
- Developer's RED: focused `veyr_pilot_shortcut_smoke` failed exactly the new A and B pre-court objective assertions (exit 1). GREEN: 1/1, 20.7 s, exit 0, zero script errors; project validation passed. The smoke covers complete/incomplete/mixed approaches, active fight, proximity prompt/interaction, already-open shortcut, cleared first court group with winch still available, persistence and existing late flow.
- Matched controlled Godot 4.8 GL compatibility / Mesa llvmpipe Linux captures, same fixture script (SHA256 `7a8b1253aaf7f074d2da74257edb458b21d60127690fa8dcb757d020dea0b3b8`), seed 1, junction position, same 1280×720 logical canvas rendered at physical 1280×720 and 1920×1080. The candidate capture was pre-commit with the same production source subsequently committed; git diff between candidate source and commit was empty. Both captures reported zero capture errors.
- Top objective rect: before x456.5 y27 w367 h24; after x419 y27 w442 h24. The matched frames and logs are included in the handoff evidence, not committed as assets.
- Fixture-assisted capture is not a human playtest. The change makes an existing gameplay choice explicit; it does not establish an increase in fun, discovery rate, combat depth or retention. The pre-existing world-space winch label intersects the character's feet. Layout remediation is deliberately separate, not bundled into this hypothesis.

## Scope and cost controls

One read-only Astra advisor, one Sol developer, one independent Astra QA. Small worker briefs, one focused implementation lane, no full campaign replays or full smoke suite. Skip subjective three-judge vote: the claim is limited to an objective information defect. Keep code and evidence reversible; owner alone pushes. No Windows export proof because the environment lacks Godot 4.8 export templates.

## Independent QA and disposition

**KEEP** — independent Astra review of exact candidate `424c222b`: no blocking issue. Both native frames at 720p/1080p show a single readable line without HUD overlap; review confirms this is a display-only change and the focused test covers both routes. The new text explains optionality and the return destination, but sacrifices explicit northern direction. The visual fixture covers branch A only; branch B is covered by the focused smoke, not a separate visual capture. No observed human navigation improvement is claimed. Existing feet/label collision remains a candidate for a separate layout round. Reviewer did not rerun the suite.

Integrated local `main` via fast-forward; `veyr_pilot_shortcut_smoke` repeated on integrated source: **PASS 1/1**, exit 0, script errors 0, 20.1 s. `python scripts/validate_project.py`: **OK**. Windows build command: exit 2 (missing 4.8.stable export templates). Final artifacts include integrated smoke/validation logs and Windows blocker receipt. No push.
