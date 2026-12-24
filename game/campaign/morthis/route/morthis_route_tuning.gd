extends Resource
## Numbers of the Morthis route (morthis_route_tuning.tres). Ticks are logical 60/s, distances metres.

## Walking this far back over a group's entry line resets the group; a warning shows from `retreat_warn_m`.
@export var retreat_m := 5.0
@export var retreat_warn_m := 3.0
@export var retreat_height_m := 5.0
## A later wave never appears this close to Kane: it takes the group's furthest spawn instead.
@export var spawn_clearance_m := 2.5
@export var wave_delay_ticks := 36.0
## Pause between the boss falling and the ending.
@export var end_delay_ticks := 210.0
## How often a death whose save failed is offered again.
@export var save_retry_ticks := 60.0
## The opening arrow hangs this far short of Kane.
@export var arrow_stop_m := 1.7
## Kane this close to the two at the well hears about them.
@export var well_near_m := 7.0
## The last knot: an unmarked knot is taken as marked after this long, so the fight can never wait for ever.
@export var knot_auto_mark_ticks := 900.0
## From the mark to her line "Then let them fall.", with the fight's attacks held by the boss.
@export var knot_hesitate_ticks := 180.0
## From that line to the arrow leaving her bow.
@export var knot_shot_ticks := 60.0
## An arrow that reports nothing by then counts as landed.
@export var knot_arrow_ticks := 240.0
## Wait between her zone's offer hold and its take, set when the shared soul tuning still has none.
@export var offer_ticks := 18
