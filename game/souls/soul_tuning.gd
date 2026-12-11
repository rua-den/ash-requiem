class_name AshSoulTuning
extends Resource
## Tuning for souls and manual absorption (P5-F06). All durations are sim ticks (60/s).

## Soul value by enemy kind.
@export var grunt_value := 1
@export var elite_value := 3
## How long a dropped soul waits before it fades.
@export var lifetime_ticks := 480
## Souls past this count drop the oldest first (cleanup bound).
@export var max_live_souls := 12
## Short wind-up after the press. The player is rooted only for this long; a hit during it cancels the absorb.
@export var absorb_startup_ticks := 18
## Speed of a soul pulled toward the player, in m/s. Farther souls take proportionally longer to arrive.
@export var soul_flight_speed := 11.0
## Shortest flight so even a soul at the player's feet visibly travels (ticks).
@export var min_flight_ticks := 14
## Sideways bow of the flight path as a fraction of the distance (0 = straight line).
@export var flight_curve := 0.35
## Health restored per soul value, credited when the soul arrives.
@export var heal_per_value := 6.0
## Hard cap on health restored by one absorb (all souls pulled by one press together).
@export var max_heal_per_absorb := 15.0
## Extra ticks a soul lives when its enemy was chain-pulled before it died (Gravechain). 0 = no bonus.
@export var chain_pull_soul_lifetime_ticks := 0
## Pyre Ledger: bonus HP healed once per wave when an absorbed soul came from an Issen kill. 0 = rule off.
@export var issen_kill_soul_heal := 0.0
## Absorb reach in metres (flat distance). 0 = unlimited (every soul on the field), today's behaviour.
@export var absorb_range_m := 0.0
## Most souls one absorb pulls, nearest first. 0 = unlimited.
@export var max_souls_per_absorb := 0

## Finite base the skill tree starts from once a node touches absorb reach or count (the default stays unlimited).
## SkillApplier sets these on its tuning COPY before the node effects, so Open Hand / Greater Hold work relative to them.
const TREE_BASE_ABSORB_RANGE_M := 8.0
const TREE_BASE_MAX_SOULS_PER_ABSORB := 3
