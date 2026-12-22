extends HitReceiver
## Adapts the existing hit receipt before health changes. The owner keeps all
## state, and the shield's accepted zero-damage contact still deduplicates hits.

func apply_damage(payload: Dictionary) -> Dictionary:
	var damage: float = float(payload.get("damage", 0.0))
	if not is_finite(damage) or damage < 0.0:
		return super.apply_damage(payload)
	var owner: Node = get_parent()
	return super.apply_damage(owner.adjust_campaign_hit(payload))
