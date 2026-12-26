extends HitReceiver
func apply_damage(payload: Dictionary) -> Dictionary:
	if get_parent().yielded or EnemyStatus.is_status_damage(String(payload.get("style_event",""))): return {}
	return super.apply_damage(payload)
