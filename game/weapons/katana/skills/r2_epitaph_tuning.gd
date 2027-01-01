class_name AshR2EpitaphTuning
extends Resource
## Bounded transient seam; trial values remain authored data, not combat logic.
@export var lifetime_ticks: int = 120
@export var lateral_dot_max: float = 0.5
@export var posture_bonus: float = 30.0

func is_valid() -> bool:
	return lifetime_ticks > 0 and is_finite(lateral_dot_max) and lateral_dot_max >= 0.0 and lateral_dot_max < 1.0 \
		and is_finite(posture_bonus) and posture_bonus > 0.0
