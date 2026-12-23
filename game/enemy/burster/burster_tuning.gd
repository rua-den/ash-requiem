class_name AshBursterTuning
extends AshGruntTuning
## Tuning for the burster. Edit burster_tuning.tres, not the script defaults. The inherited grunt fields are set there
## too: windup_seconds is the fuse, attack_damage the burst, armor_seconds the last stretch of the fuse that light hits
## no longer interrupt.

@export var max_health := 35.0
## It stops and lights the fuse once the player is this close.
@export var fuse_start_range := 1.6
## Flat distance the burst reaches; the ground circle is drawn at exactly this radius.
@export var blast_radius := 2.5
## Largest height difference (player motor against the burster's feet) the burst reaches.
@export var blast_height := 2.0
## How long a burst body lingers for a True Issen already travelling to it (covers its 12 ticks).
@export var issen_grace_seconds := 0.25
## Pitch of the reused sounds for the last-ticks cue and the burst.
@export var cue_pitch := 1.6
@export var burst_pitch := 0.75
