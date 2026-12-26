extends HitReceiver
## Scripted time, echoes and lingering burn/shatter cannot defeat the keeper.
func apply_damage(payload: Dictionary) -> Dictionary:
	if not get_parent().exposed or EnemyStatus.is_status_damage(String(payload.get("style_event",""))):
		return {}
	return super.apply_damage(payload)
