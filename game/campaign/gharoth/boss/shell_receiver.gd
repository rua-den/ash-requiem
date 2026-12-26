extends HitReceiver
## The cart and Kagari never damage the keeper. A lingering status tick cannot settle a closed shell.
func apply_damage(payload: Dictionary) -> Dictionary:
	if not get_parent().exposed or EnemyStatus.is_status_damage(String(payload.get("style_event",""))):
		return {}
	return super.apply_damage(payload)
