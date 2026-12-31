# VI · Choosing which root to cut first

[Packet and correction](../../GHAROTH_ROAD_PACKET.md) · [Focused RED and GREEN](focused.txt) · [39 route records and 64 frame hashes](runs.json) · [Fresh journey](journey.json)

At the west station, call Kagari on the four pale marks and turn straight toward the wheel. Her arrow reaches the high root while the wagon is still tethered. From the east the wheel is closer. Freeing it first starts the escape earlier. The keeper still needs all three cuts and a safe wagon.

## What changed after HOLD

The first placement at −39.5 passed the retry-capable smoke. [One running press](held.jpg) on d730a306 showed Kagari out of range. The [one-press probe](held.txt) then withheld any more commands and timed out. The focused retest reproduced a different failure after cold load, with the arrow arriving after the wheel cut. Moving the same marks to −40.65 on cf04d071 fixed both. Only the position changed. No increase to reach, damage or time available.

| Approach | U press | Launch | High cut | Wheel cut | Escape | Shell |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [Live west](road2-west-hwf-pressed.jpg) | 118 | 119 | 155 | 167 | 235 | 251 |
| [Cold west](wide2-cold-hwf-pressed.jpg) | 98 | 99 | 134 | 143 | 211 | 225 |
| [East bypass](small2-east-whf-wheel.jpg) | retriable | 148 | 180 | 99 | 167 | 255 |

Ticks from the start of the pull, Linux Godot 4.8 at fixed 60 Hz. X11 720p and 1080p gave the same timings. The live and cold runs show 12 and 9 ticks respectively between the high cut and wheel release, with the active cart clock unchanged across that interval. The east route keeps the earlier wheel release at tick 99 but opens the shell 30 ticks later than its old 225. The longer return to the marks is the cost of that choice. No idle is required.

![One running press](road2-west-hwf-pressed.jpg)
![High severed and wheel still attached](road2-west-hwf-landing.jpg)
![Wheel cut](road2-west-hwf-wheel.jpg)

[1080p west](wide2-west-hwf-landing.jpg) · [720p cold](road2-cold-hwf-landing.jpg) · [1080p east](road2-east-whf-wheel.jpg) · [Original order](road0-west-hwf-landing.jpg)

The four marks are briefly at the edge of the east entry frame and partially under Kane while crossing. Existing prompts and dialogue sometimes cover part of the wagon. The tow and roots remain visible. The wheel detaches one HUD update before the checkmark. Read the trace for timing and the frames for visibility.

## Reading the evidence

The controls (suffix 0) are from a07cd922 before the isolated VIII change. Controls and r2 use steering toward the marks with U retries. Compare routes and intent across controllers. Only road2 and wide2 west/cold plus headless one1 through one3 use a single U while running across the marks. The latter three seeds each showed 10 live and 9 cold ticks of slack. H, W and F denote the requested high, wheel and flank order. A request can precede its actual landing. The r2 east high request produced a same-tick wheel and high cut. The east wheel-first route is the earlier escape.

The alt2 records cover branch and station saves, bypass, cold resumption and defeat with Results Retry. Full clears watched six beats and entered VII. Prior I–V files stayed unchanged. The separate fresh journey reached final cold launch. All observations use simulated input.

With the same seek-and-retry policy on both headless builds, live west changed from high/wheel 152/150 to 154/163, cold from 121/113 to 123/131. East native travel to the exposed keeper increased from 15.80 to 17.66 m, largely after landing on the way to the flank. The wagon was safe at 167 on both.

Independent QA SHIP, Designer visual GO and delegated OC + Advisor GO for cf04d07100cce72dfb05cbb63b0302dee576989e. This records a delegated review. No personal owner viewing or human timing is implied.

[Mid-run resize frames](resize.jpg) on the same candidate show VI 720p to 1080p (top) and VIII 1080p to 720p (bottom). VI retained the 155/167 cut order and entered VII after all six beats. VIII reached the slab on tick 170 with full health. Prior saves stayed intact. Title focus and pointer, simulated pad Back, keyboard Escape and pause input isolation are covered separately by the canonical menu and pause smokes.
