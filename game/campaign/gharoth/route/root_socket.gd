extends HitReceiver
## A world interaction, not an opponent. Empty receipt means no hitstop, style, HP or kill credit.
signal touched(source: StringName)
var source: StringName
var serial := -1

func apply_damage(payload: Dictionary) -> Dictionary:
	var id := int(payload.get("attack_instance", -1))
	if enabled and id > 0 and id != serial and float(payload.get("damage",0)) > 0 and payload.has("latched_direction") and not EnemyStatus.is_status_damage(String(payload.get("style_event",""))):
		serial = id
		touched.emit(source)
	return {}
