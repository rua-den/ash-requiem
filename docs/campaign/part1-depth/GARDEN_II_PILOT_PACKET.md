# Garden II · East channel

OC and Advisor approve an isolated prototype against a96d972d. Release requires evidence of a meaningful decision. No personal owner viewing is recorded.

## What the current journey teaches

After Veyr, Kagari remains an opponent until rebirth. The caged arrow stays harmless. Keep U and D routes, 08c winch, the boss and four rebirth beats. In D1 the player enters the channel, D2 puts a fuse and guards beside an active still field, D3 brings back ranged pressure. Leave T06 and the optional path intact. This is an open positioning choice within D2, distinct from IV cover, VII sightlines, V echo response and I return travel.

On the fresh D route in afc28a80, wave one was gone by sample 141. The rim was still forming. The last guard spawned near (17,−59), already inside the radius. At sample 181 its position was (16.43,−58.60) with the slow active. The original field stays centered at (15,−55). Shifting the zone west would put part of the rim outside the deck.

## Bounded test

Move only the third D2 authored point in game/campaign/garden/terrain/layout.gd from (17,−59) to (19.39,−59). It remains inside the deck, about 0.94 m outside the field at spawn. No timing, AI, combat, HP, waves, warning, HUD, camera, save, assets or dialogue changes. Keep the existing close-spawn fallback. Test lease tests/playtest/garden_pilot_channel_smoke.gd and UID only.

- After the same first wave, intercept the guard outside the east edge at normal speed or draw it across the active rim at half speed. Use ordinary Vesper movement. No forced wait, dodge or added reward. The consequence is a different opening exchange, with no extra mandatory traversal.
- RED before production. Assert live actor identity and wave, grounded spawn on the terrace and rail clearance, ordinary east contact, inner slow source and cleanup, and separate near-spawn fallback. Hero, exits, existing local checkpoints and death/retry remain unchanged. Compare matched native controls on baseline and candidate, including U, D, prior save bytes, winch, rebirth and actual continuation. Capture formation, active rim, crack and approach at 720p and 1080p. Independent exact QA and full canonical before merge.
- HOLD if either demonstrated route needs a fallback or idle delay, if the difference already exists equally on baseline, or if the camera loses the guard, player or warning. Human recognition and timing remain open.

### Review of 094ee201 and corrective lease

The 19.45 point failed the terrain limit of 19.4. The tested 19.39 point passes. Matched native title runs reached first contact while active at tick 329 outside (1×), tick 315 inside (0.5×), and tick 340 outside approach on the old layout (0.5×). These used the intended spawns. Discard an earlier control that triggered fallback. **HOLD** the bare layout. The player has no visible rim by design since 5f54dec3. Honor Contract §9. Never restore hostile attack graphics.

OC and Advisor approve only a D2 wording correction in game/campaign/garden/route/garden_route.gd and the pilot smoke. Existing objective line during wave one reads “East channel   /   Watch the fuse”. In wave two when the field is ACTIVE it reads “East channel   /   The centre slows the guard”. Otherwise in wave two use “East channel   /   Clear the guard”. Check each phase, absent field, phase repetition and retry. Preserve priorities and layout. Capture real HUD and both approaches, including a longer exchange through crack. Use the existing centre and rail as spatial references. Keep all other gates above.
