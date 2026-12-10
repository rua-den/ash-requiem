class_name AshCasterTuning
extends Resource
## Tuning for the Ash Caster (ranged kiter). Edit caster_tuning.tres, not the script defaults.

@export_group("Movement")
@export var flee_range := 4.5 ## closer than this: back away
@export var preferred_min := 5.5
@export var preferred_max := 8.5 ## farther than this: close in
@export var approach_speed := 2.4
@export var flee_speed := 3.6
@export var strafe_speed := 1.2
@export var turn_rate := 10.0
@export var separation_radius := 1.2

@export_group("Attack")
@export var attack_max_range := 13.0
@export var first_attack_delay := 1.2
@export var cooldown_seconds := 2.2
@export var windup_seconds := 0.9
@export var cue_seconds := 0.2 ## final "about to fire" window (perfect-guard / Issen cue)
@export var aim_lock_fraction := 0.55 ## windup fraction after which the aim stops tracking
@export var active_seconds := 0.1
@export var recovery_seconds := 0.7
@export var damage := 14.0
@export var bolt_speed := 8.5 ## slow on purpose: readable and dodgeable
@export var bolt_radius := 0.55
@export var bolt_lifetime := 2.6
@export var perfect_guard_stagger := 1.2

@export_group("Body")
@export var max_health := 30.0
@export var default_hitstun := 0.4
@export var default_knockback := 3.5
@export var heavy_knockback := 5.5
@export var death_seconds := 0.8
