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
## Fraction of walking speed the held stick keeps during the active phase (0 = rooted, the default). Facing is not steered.
@export_range(0.0, 1.0, 0.05) var active_move_factor: float = 0.0
@export var movement_curve: Curve
## Aerial dive: angle below the horizontal the player drives along from the first active tick (90 = straight down,
## 45 = diagonal toward the facing). 0 = not a dive. The hit samples follow the same line.
@export_range(0.0, 90.0, 1.0) var dive_pitch_degrees: float = 0.0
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

## Arc-shaped hit query. arc_angle_samples <= 1 keeps the legacy single sphere (0.25m at 1.0m).
## Otherwise spheres of arc_radius are sampled at arc_distance_samples distances between
## arc_min_distance and arc_max_distance, across +/- arc_half_angle_degrees (arc_angle_samples steps).
@export var arc_angle_samples: int = 1
@export var arc_distance_samples: int = 3
@export var arc_radius: float = 0.25
@export var arc_min_distance: float = 1.0
@export var arc_max_distance: float = 1.0
@export var arc_half_angle_degrees: float = 0.0
## Arc actions only: > 0 also samples straight ahead from this distance out to the arc start, so a body touching the
## attacker is not in a blind spot. The arc start itself (where a grapple step-in stops) is unchanged.
@export var contact_reach_m: float = 0.0

## Optional explicitly authored samples per hit window. x = right, y = up (grounded samples use zero),
## positive z = forward. Both arrays empty keeps the original single sphere / arc exactly.
const MAX_WINDOW_SAMPLES := 16
const MAX_WINDOW_OFFSET_M := 4.0
@export var window_sample_offsets: Array[PackedVector3Array] = []
@export var window_sample_radii: PackedFloat32Array = PackedFloat32Array()
@export var requires_world_clear := false

func has_window_geometry() -> bool:
	return not window_sample_offsets.is_empty() or not window_sample_radii.is_empty()

## One deterministic issue shared by authoring validation and runtime. Reject the whole override,
## never silently substitute a different geometry for a malformed authored cut.
func window_geometry_issue() -> Dictionary:
	if not has_window_geometry():
		return {}
	if window_sample_offsets.size() != hit_windows.size():
		return {"field": &"window_sample_offsets", "reason": "requires one sample array per hit window"}
	if window_sample_radii.size() != hit_windows.size():
		return {"field": &"window_sample_radii", "reason": "requires one radius per hit window"}
	for index: int in hit_windows.size():
		var points := window_sample_offsets[index]
		var field := StringName("window_sample_offsets[%d]" % index)
		if points.is_empty() or points.size() > MAX_WINDOW_SAMPLES:
			return {"field": field, "reason": "requires 1 to %d samples" % MAX_WINDOW_SAMPLES}
		for point: Vector3 in points:
			if not point.is_finite() or point.y != 0.0 or point.length() > MAX_WINDOW_OFFSET_M:
				return {"field": field, "reason": "sample must be finite, planar, and within %s metres" % MAX_WINDOW_OFFSET_M}
		var radius := window_sample_radii[index]
		if not is_finite(radius) or radius <= 0.0:
			return {"field": StringName("window_sample_radii[%d]" % index), "reason": "radius must be finite and positive"}
	return {}
