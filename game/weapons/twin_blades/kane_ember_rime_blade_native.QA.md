# Blade Native in-game verification

The game diagnostics below use Godot 4.8 stable from the pinned project. No action, hitbox, motor, damage, save or guard
animation was changed. The reviewed grip socket applies to the Kane Twin pair in all
states; other skins keep the existing sockets.

- First active poses from real keyboard input: J1/J2/J3/J4/J5 at native source frames
  17/33/50/66/86. All 195 imported tracks resolve to the exact 65 live bones.
- At first active, the blade and forearm projected into the model's front plane
  are 0.00° apart (right J3) and 0.18° apart (left J4). These are front-plane
  results only, not a game-scale animation or all-angle clearance claim.
- Actual live collision A/B against one stationary Hurtbox on merged baseline
  `5b014cf` vs prototype `2097fdf`: one J5 event, tick 9, window 0, target
  501, 11 damage, HP 200→189. Full event payload matched including hitstop.
  190 action/phase/tick/receiver samples matched
  `88f0325fd7bbf8d33788de1015d76d799a9da6b9b8e14a65fae5e877e0702dd2`.
- Earlier Lab revision `191b4ae` failed the Kane Twin J3 test: .966 signed
  edge lead, but only one active tick met the existing motion minimum.
  No validation changed and no phase warp was retained. The retouched Lab
  revision `cd189d3` uses the same clock and original guardrails; isolated
  live route: 4/4 moving active samples, .954 signed edge lead (requires ≥3
  moving samples and >.35), at most .04° whole-grip slip, 0.001 mm worst
  hilt/palm deviation and 0.153 mm worst Ember vertex/tip difference.
- The isolated regression and its prior baseline have the same 220-sample
  action/phase/tick/motor digest `82030e8ca69d7674202dde8ef2b3553e285ed63655011e14fa1b89c3249d0048`.
- Lab: 445 samples, nine overlapping conservative bounds tested against the
  two actual weapon meshes, no pair intersection. Not an exhaustive living
  character, cloth or game-runtime collision check.
