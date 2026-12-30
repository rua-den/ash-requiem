# Throne · Giving the withdrawal order

Exact candidate `ccbf0aa46f532a47761cf2e08fca97c12c4ff786`, Linux Godot 4.8. The officer still waits for a grounded player facing the ranks. A held interaction shows the original action. The current binding appears when the player can give a fresh order. The same rule applies during a failed save and its cooldown.

| Real VI road | Report | Already held | Ready | Write failed | Ready again | Departure |
| --- | --- | --- | --- | --- | --- | --- |
| West, 720p | [Repaired](west-wrong.jpg) | [Held](west-held.jpg) | [Released](west-ready.jpg) | [Failure](west-failed.jpg) | [Retry](west-rearmed.jpg) | [Bearers](west-withdraw-105.jpg) |
| East, 1080p | [Washout](east-wrong.jpg) | [Held](east-held.jpg) | [Released](east-ready.jpg) | [Failure](east-failed.jpg) | [Retry](east-rearmed.jpg) | [Bearers](east-withdraw-105.jpg) |

[Controls](../../THRONE_PILOT_PACKET.md) · [Native journey traces](routes.json) · [Matched input and save comparison](comparison.json) · [Focused test](focused.txt)

## What changed

Both runs entered VII with an earned VI road state, earned VII and VIII, crossed the eight grooves and reached the occupied city, both boss forms, the local ward and the crown. A cold crown alone kept the order pending. Both routes exercised wrong facing, held input through the turn and a separate fresh press. The private write-failure runs began on separate copies of the earned crown. The failure left the Cradle closed and required another confirmation.

Comparisons use main 9818bb55 runtime as control. All four paired traces match apart from the prompt text on hold and failure. The eight predecessor files and pending Throne save are byte-identical to their controls. Both resolutions record one order at 274 in ordinary runs and one at 317 on retry. Matched held and failure frames differ only at the top-center prompt. The action shifts slightly as the keyed phrase recenters. The existing failure banner brightens during its fade. No changes to the briefing, order checks, procession or ending.

## Verification

- The focused smoke uses isolated fixtures. Seven assertions failed before the change and all 31 passed after, including pause, remap, simulated pad, cancel and failed-write recovery.
- [Repaired road](west-ending.txt) and [washout](east-ending.txt) each used separate watch and cold-title processes from the corresponding real pending save. Five plates, 4.5 seconds of silent apples, eight owners and nine unchanged chapter files at cold title.
- A separate [15-process journey](fresh-journey.json) from a new profile reached FINAL_VERIFIED on this exact revision. The receipt lists known optional third-party model import errors. No extra seal, automatic order or alternative ending.
- Independent QA SHIP. Designer, OC and Advisor gave delegated GO for this prompt. No personal owner viewing recorded. Gameplay input was simulated. Windows export on Linux passed ZIP integrity checks. Windows execution, physical hardware, human comprehension and campaign duration remain open.

Canonical Linux PASS, **265/265** in 966 seconds with two workers. All 3,716 tracked inputs matched before import. Only generated import sidecars differed after the suite. Windows ZIP SHA-256 `feaf642b64546075c9d10dfd14f2dc8070363c2a3622fa19653bfd7a68f80c1c`.
