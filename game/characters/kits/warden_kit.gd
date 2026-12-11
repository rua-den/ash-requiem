class_name WardenKit
extends CharacterKit
## Warden: no active ability. Passive "Steadfast": a perfect guard restores a little health (small, bounded).

const PERFECT_GUARD_HEAL := 4.0

var heals := 0

func _on_player_damaged(result: Dictionary) -> void:
	if String(result.get("outcome", "")) != "perfect_guard":
		return
	var healed := heal(PERFECT_GUARD_HEAL)
	heals += 1
	var m := motor()
	if m != null and healed > 0.0:
		AshDamageNumber.spawn(fx_parent(), m.global_position + Vector3(0, 1.9, 0), healed, false, Color(0.6, 0.85, 1.0))
	passive_triggered.emit("Steadfast")
