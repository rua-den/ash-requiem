class_name AshGardenTarget
extends RefCounted
## What a Garden rule reads from Kane. Attacks go through the player's own receive_enemy_attack, so guard, Perfect
## Guard, dodge i-frames and Issen answer them exactly as they answer any enemy.

static func motor_of(player: Variant) -> Node3D:
	if not is_instance_valid(player):
		return null
	var motor: Variant = (player as Node).get("motor")
	return motor as Node3D if motor is Node3D else null

## Height of Kane's feet above the given floor (0 while standing on it).
static func feet_height(motor: Node3D, floor_y: float) -> float:
	return motor.global_position.y - AshPlayerAerial.STAND_HEIGHT - floor_y

## `attacker` is named only while it can still be deflected; a gone owner leaves a plain hit, as with caster bolts.
static func strike(player: Node, damage: float, from: Vector3, attacker: Variant, attacker_id: int, tag: String, projectile := false) -> String:
	var attack := {"damage": damage, "attacker_position": from, "attack": tag, "projectile": projectile}
	if attacker_id > 0:
		attack["attacker_id"] = attacker_id
		var live: Node = attacker as Node if is_instance_valid(attacker) else null
		if live != null and player.has_method("is_current_deflect_owner") and not player.call("is_current_deflect_owner", live, attacker_id):
			live = null
		attack["attacker"] = live
	return String(player.call("receive_enemy_attack", attack))
