# Stage D · A west step at the sunken tower

[Packet](../../NERISSA_TOWER_PACKET.md) · [RED and GREEN](focused.txt) · [29 runs, traces and 72 frames](runs.json) · [Fresh 15-step journey](journey.json)

In V, Kane can practice leaving the old soldier's line at the shore. At the tower, one step west now places him close enough to strike the archer as the echo ends. An east step leaves room to disengage. Both keep all three dodge charges. The return is optional. The archer starts and recovers at (−3.3, 0, −20.7) instead of (−2, 0, −21).

| Real camera, 720p | Before 5454f59c | After 5cd54de3 |
| --- | --- | --- |
| First exposure | [Tower](tower0-west-action-spawn.jpg) | [Tower](tower1-west-action-spawn.jpg) |
| Echo resolves | [West](tower0-west-action-46.jpg) | [West](tower1-west-action-46.jpg) |
| One return input | [Miss](tower0-west-action-57.jpg) | [12 damage](tower1-west-action-57.jpg) |
| Other side | [East](tower0-east-action-57.jpg) | [East](tower1-east-action-57.jpg) |
| Remain in line | [111 HP](tower0-stay-action-46.jpg) | [111 HP](tower1-stay-action-46.jpg) |
| Skip rehearsal | [Approach](tower0normal-plain-action-spawn.jpg) | [Approach](tower1normal-plain-action-spawn.jpg) |

![West exit while the echo resolves](tower1wide-west-action-46.jpg)
![The return hits at 1080p](tower1wide-west-action-57.jpg)

## What the controls establish

Linux Godot 4.8, X11 at 1280×720 and 1920×1080, normal camera, simulated physical keys from title and earned IV. West was paired at both sizes. Start a north-facing light at the approach, move left for 40 echo ticks and diagonally for the last four, release and press light once. The first attack misses on both builds. The footprint is (−1.142, −17.597). At resolution on tick 351 both west runs have the same heading, position (−3.172, −18.282), 120 HP and archer HP 55. The next light starts at 352. Existing melee aim turns the return toward the closer target on the candidate. The attack carries Kane forward. No extra walking input, target lock, dodge or companion command.

At 362 the old archer still has 55 HP, the new one 43. The focused test checks the new attack instance, one contact and zero travel on the held arrow. The arrow can still fly later. East keeps both health totals unchanged through this exchange. Staying on the original line costs Kane 9. The smoke walks forward in line and the native stay control releases movement. Both were inside the recorded span.

Starting two ticks earlier or later also gave one return hit on the candidate. The later control on the old build already landed both strikes. The change helps the measured early approach. West reached the next room on 545 versus 484. Direct travel without shore practice reached it on 364 versus 367. These are simulated ticks, with no claim about human pace or an optimal route.

## Independent reading and limits

A separate User agent read unlabelled native frames in sequence without logs or instructions about the mechanic. It identified the target and chose to approach, use a light and try a follow-up. A separate input driver approximated that policy (proxy0-reader and dhead-reader). The proxy saw damage west and open space east on the candidate but could not attribute the hit from stills. At first exposure the objective briefly grazes the archer's head on the direct approach. The echo, held arrow and companion can crowd the action. The stills bracket contact. They do not prove a projectile dodge.

In the original [baseline](dbase-play-0370.jpg), the echo took 9 HP at 362 and a subsequent [arrow](dbase-play-0414.jpg) took 12 at 409 while an outgoing damage number was still visible. The chosen light-attack replay is a separate run. The session traces distinguish these sources. The proxy is simulated, and the first-play sheet remains blank.

## Regression and scope

Full paths include the seven ending beats and real VI entry. The cold tower reload starts with no credit and a harmless first replay. Mirror checkpoint, wrong actions, optional memory, defeat and Retry, staged write failure and recovery also passed. The F1 guide preserved focus through [720p](ux-guide-1280.jpg), [1080p](ux-guide-1920.jpg) and back. Pointer Resume and simulated pad Start and Back passed. Prior I–IV saves stayed unchanged. The first launch overlapping import and an interrupted lane capture were excluded.

Independent QA SHIP on 5cd54de31224c3c9a056665bd194bd0fb38036ce. Designer visual GO and delegated OC + Advisor GO for the measured tower exchange. No personal owner review, physical device test or human timing is implied.
