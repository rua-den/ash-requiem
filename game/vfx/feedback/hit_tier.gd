class_name AshHitTier
extends RefCounted
## Presentation tier of an accepted hit, read from its style_event. Every feedback path (enemy flash and spark,
## rumble, shake) asks here, so a chain ender feels the same everywhere. Never read by combat rules.

const FINISHER_SPARKS := 40 # also the camera shake: AshHitSpark shakes by its particle count
const FINISHER_SPARK_SPEED := 9.5
const FINISHER_SPARK_SIZE := 0.17


## Chain enders are named `*_finish_hit`; the aerial one `air_finisher_hit`.
static func is_finisher(style: String) -> bool:
	return style.ends_with("_finish_hit") or style.contains("finisher")


## The impact spark of one hit: finisher, strong (heavy and the like) or routine with `routine_amount` particles.
static func spawn_spark(parent: Node, pos: Vector3, away: Vector3, color: Color, style: String, strong: bool, routine_amount: int) -> void:
	if is_finisher(style):
		AshHitSpark.spawn(parent, pos, away, color, FINISHER_SPARKS, FINISHER_SPARK_SPEED, FINISHER_SPARK_SIZE)
	elif strong:
		AshHitSpark.spawn(parent, pos, away, color, 36, 8.0, 0.14)
	else:
		AshHitSpark.spawn(parent, pos, away, color, routine_amount, 6.0, 0.09)
