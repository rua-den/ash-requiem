class_name AshGardenKagariReceiver
extends HitReceiver
## Her health stops at the current gate: the excess of the blow that reaches it is dropped, and from that call on
## nothing is taken until she lifts `immune`, so a second hit in the same tick takes nothing either. Every damage route
## in the game (swings, shockwaves, arrows, Issen, burn and shatter) comes through apply_damage.

## The gate (or, with no gate left, zero) was reached. Emitted inside apply_damage, before the hit reaction.
signal floor_reached

## Health cannot be taken below this; 0 in the last phase.
var floor_health := 0.0
var immune := false

func apply_damage(payload: Dictionary) -> Dictionary:
	if immune:
		return {}
	var sent := payload
	var damage := float(payload.get("damage", 0.0))
	if floor_health > 0.0 and is_finite(damage) and damage > health - floor_health:
		sent = payload.duplicate(true)
		sent["damage"] = maxf(health - floor_health, 0.0)
	var event := super.apply_damage(sent)
	if not event.is_empty() and health <= floor_health:
		immune = true
		floor_reached.emit()
	return event
