extends Resource
## Numbers of the Garden's route (garden_route_tuning.tres). Ticks are logical 60/s, distances metres.

## Walking this far back over a group's entry line resets the group; a warning shows from `retreat_warn_m`.
@export var retreat_m := 5.0
@export var retreat_warn_m := 3.0
## Leaving the group's floor height by this much resets it too.
@export var retreat_height_m := 5.0
## A later wave never appears this close to Kane: it takes the group's furthest spawn instead.
@export var spawn_clearance_m := 2.5
@export var wave_delay_ticks := 36.0
## group id -> floor point (x, z) its still zone is centred on.
@export var zone_spots: Dictionary[String, Vector2] = {}
## Wait before a fight's first zone. The teaching group shows its zone at once.
@export var zone_delay_ticks := 120.0
@export var teaching_group := "08a"
## Wait after a zone ends before the next one. One at a time.
@export var zone_gap_ticks := 210.0
## group id -> enemy kind letter whose first attack of each life is the lesson: a light hit does not stop it.
@export var first_attack_forced: Dictionary[String, String] = {}
## group id -> extra width east of the floor that its far door must also cover (the ledge mouth).
@export var door_extra_east: Dictionary[String, float] = {}
## Pause between the boss falling and Results or the rebirth scene.
@export var end_delay_ticks := 210.0
## How often a death whose save failed is offered again.
@export var save_retry_ticks := 60.0
