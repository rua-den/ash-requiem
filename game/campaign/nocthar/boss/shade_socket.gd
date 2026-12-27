extends HitReceiver
## Receives a real overlap for one specific shape, never transfers a miss to another slot.
var physical: Callable
var slot := -1
var last_swing := -1
func apply_damage(payload: Dictionary) -> Dictionary:
	var serial := int(payload.get("attack_instance",-1))
	if not enabled or serial <= 0 or last_swing == serial or not payload.has("latched_direction") or EnemyStatus.is_status_damage(String(payload.get("style_event",""))) or not is_finite(float(payload.get("damage",0))) or float(payload.get("damage",0)) <= 0:
		return {}
	last_swing = serial
	return physical.call(slot,payload) if physical.is_valid() else {}
