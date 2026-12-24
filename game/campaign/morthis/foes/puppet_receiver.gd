extends HitReceiver
## A strung body's health: the owner decides what a hit is worth before it lands. An empty answer is a refusal (a slack
## body ignores light hits), so the swing registers nothing.

func apply_damage(payload: Dictionary) -> Dictionary:
	var damage := float(payload.get("damage", 0.0))
	if not is_finite(damage) or damage < 0.0:
		return super.apply_damage(payload)
	var sent: Dictionary = get_parent().call("adjust_campaign_hit", payload)
	if sent.is_empty():
		return {}
	return super.apply_damage(sent)
