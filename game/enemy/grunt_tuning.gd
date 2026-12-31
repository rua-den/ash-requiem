class_name AshGruntTuning
extends Resource
## Tuning for the Ash Grunt and the Elite built on it. Edit grunt_tuning.tres, not the script defaults.

@export var approach_speed := 2.6
@export var circle_speed := 1.6
@export var engage_range := 3.0
@export var circle_range := 2.6
@export var attack_start_range := 1.6
@export var close_range := 1.4
@export var dodge_through_slack := 1.5 ## extra reach for registering a dodged strike
@export var attack_cone_dot := 0.342 ## cos(70 deg)
@export var windup_seconds := 0.7
@export var cue_seconds := 0.2 ## final "about to hit" window (perfect-guard cue)
@export var active_seconds := 0.1
@export var recovery_seconds := 0.6
@export var attack_damage := 20.0
@export var armor_seconds := 0.25 ## final windup window: light hits do not interrupt
@export var string_link_seconds := 0.15
@export var string_windup_seconds := 0.35
@export var punish_windup_seconds := 0.5
@export var punish_range := 2.5
@export var perfect_guard_stagger := 1.2
@export var default_hitstun := 0.35
@export var default_knockback := 3.0
@export var heavy_knockback := 5.0
@export var dash_knockback := 5.5
@export var separation_radius := 1.2
@export var death_seconds := 0.8
@export var bar_height := 2.2
@export var close_timeout := 3.0
@export var turn_rate := 10.0
@export var yank_seconds := 0.2
@export var yank_stun := 0.45
## Counterplay for a grunt held in flinch: this many flinching hits in a row make it brace. 0 = never.
@export var brace_after_hits := 0
## Seconds without a flinch that start the count over.
@export var flinch_reset_seconds := 1.0
## While braced, light hits still damage but no longer stop it, so its next attack gets out. Heavy, launch and the
## rest still interrupt.
@export var brace_seconds := 1.4
