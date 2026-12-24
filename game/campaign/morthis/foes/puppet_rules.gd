extends RefCounted
## Which hits cut a string (Morthis plan 2.1): every Issen, every heavy, the launcher, the air finisher and the slam.
## Light hits, dash attacks, burn and shatter never do. Read from the hit event's style_event, which every weapon
## action authors.

const CUT_STYLES := [&"launcher_hit", &"air_finisher_hit", &"slam_hit"]

static func is_cutting(event: Dictionary) -> bool:
	var style := String(event.get("style_event", ""))
	if style.begins_with("issen"):
		return true
	return style.contains("heavy") or CUT_STYLES.has(StringName(style))
