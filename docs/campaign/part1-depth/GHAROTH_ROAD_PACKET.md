# VI · First job on the road

OC and Advisor approve a limited trial of the Designer's west approach. The prior tow pilot made a pause readable. This trial asks whether using that pause can be a practical first move. IV is about machinery and repair pressure. VII is about checking a moving target. The wager here is when to free the wagon.

## Control and hypothesis

On the original west approach, call for the high root and immediately head toward the wheel. The seed 3 native 720p arrow arrived at 152 ticks into the pull. The wheel was already cut at 147. The cold station run had the same reversal, 122 versus 114. The existing east 1080p approach secured the wheel at 99 when taken first. Compare input sequences within a resolution and route. No human timing conclusion follows.

Try the existing four command marks near (−5.2, −39.5) instead of (−3.6, −42.2). The west approach should let Kagari shoot while Kane moves toward the wheel, so an actual arrow lands with the cart still attached. The east bypass gives an earlier wheel-first escape. A player can still swap plans, cut the flank or skip the optional ration station. All three cuts and the safe escape remain necessary. Both ways lead to the same boss and seal. The station and the later officer's report keep their current purposes.

## Lease and gate

One change to COMMAND_LEDGE in game/campaign/gharoth/logic/grove_contract.gd. A new tests/playtest/gharoth_road_priority_smoke.gd plus its UID. No edits to the route, aiming, inputs, marks, collision, tow, terrain, checkpoint, timing, HUD, story, resources or other tests. Keep 2.5 m range for Kane, 11 m for Kagari, clearance ray and actual arrow arrival. No early permission via the road flag.

TDD RED before change, then GREEN. Prove a first shot on a continuously moving west approach with real arrow, high before wheel and a positive slack window. Compare the same inputs on cold west and live west. Reject if the new line requires waiting or fails on ordinary input. On east, the nearest wheel-first choice should commit escape earlier. Compare the active pull and shell opening to wheel-first from both roads, preserving alternate flank order, local timeout, negative command, real recovery and boss. Require matched native camera at 720p and 1080p, unchanged prior saves, six watched beats, real VII, exact QA, visual review and canonical. HOLD if the marker is obscured, the old approach loses reachable alternatives or the only benefit is a shorter walk.

## Retest after the first placement

HOLD d730a306. The first test let Kane retry U until a shot started. In the actual live campaign a single press while crossing the four marks at −39.5 left Kagari outside 11 m. The strengthened focused test also caught a cold case with no attached pause. OC and Advisor approved moving only the depth of the marks to −40.65. This returns the former (−3.6, −42.2) standing point to the planar command radius. Require one press without waiting while crossing the marks in both west runs. Recheck the east wheel release and alternate orders. Keep the original range and clearance rules.
