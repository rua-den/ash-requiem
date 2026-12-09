class_name CombatAction
extends Resource

enum TargetPolicy { OPTIONAL, REQUIRED }
enum SourceConstraint { EITHER, GROUND, AIR }
enum DestinationConstraint { PRESERVE, GROUND, AIR }
enum HitResetPolicy { NONE, RESET_PER_WINDOW }

@export var action_id: StringName = &""
@export var animation_key: StringName = &""
@export var startup_seconds: float = 0.0
@export var active_seconds: float = 0.1
@export var recovery_seconds: float = 0.0
@export var hit_windows: Array[Vector2] = []
@export var queue_windows: Array[Vector2] = []
@export var turn_windows: Array[Vector2] = []
@export var follow_up_ids: Array[StringName] = []
@export var cancels: Array[Dictionary] = []
@export var movement_distance_m: float = 0.0
@export var movement_curve: Curve
@export var target_policy: TargetPolicy = TargetPolicy.OPTIONAL
@export var max_correction_degrees: float = 0.0
@export var payload: Dictionary = {
    &"damage": 0.0,
    &"poise_damage": 0.0,
    &"hitstun_seconds": 0.0,
    &"knockback_speed_mps": 0.0,
    &"hitstop_seconds": 0.0,
    &"launch_velocity_mps": Vector3.ZERO,
    &"style_event": &"",
}
@export var tags: Array[StringName] = []
@export var source_constraint: SourceConstraint = SourceConstraint.EITHER
@export var destination_constraint: DestinationConstraint = DestinationConstraint.PRESERVE
@export var multi_hit: bool = false
@export var hit_reset_policy: HitResetPolicy = HitResetPolicy.NONE

## Seconds after active ends (into recovery) before dodge/guard may cancel, when this instance landed a hit.
@export var hit_cancel_delay: float = 0.05
## Fraction of recovery that must elapse before dodge/guard may cancel a whiffed instance.
@export var whiff_cancel_fraction: float = 0.7
## False = a whiffed instance cannot be dodge/guard-cancelled at all (must finish).
@export var whiff_cancelable: bool = true
