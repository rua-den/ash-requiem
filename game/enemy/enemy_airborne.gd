class_name AshEnemyAirborne
extends RefCounted
## The launch / juggle / land half of an enemy that can be sent airborne (grunt, elite, caster): routes a hit through the
## juggle rules of its AshAirborneBody, carries the horizontal air knock, flies one tick and keeps the ground marker.
## The enemy keeps its own state machine: it owns the AIRBORNE and GETUP states and what happens when the get-up ends.

var body: AshAirborneBody
## Horizontal drift while airborne.
var knock := Vector3.ZERO

func _init(p_body: AshAirborneBody) -> void:
	body = p_body

## Applies a hit event to the body. True when the enemy is now (or stays) in the air; the enemy then ends its attack
## and enters AIRBORNE. `eligible` says whether a grounded body may be launched.
func apply_hit(event: Dictionary, away: Vector3, eligible: bool) -> bool:
	var outcome := body.apply_event(event, eligible)
	if outcome == &"none":
		return false
	var kb := float(event.get("knockback_speed_mps", 0.0))
	if outcome == &"launched":
		knock = away * kb * 0.5
	elif outcome == &"juggled":
		knock = knock * 0.5 + away * kb * 0.15
	return true

## One AIRBORNE tick: arc, knock decay, clamped move (`move` is the enemy's `_move_clamped`), ground marker. True on the
## landing tick; the enemy then enters GETUP.
func fly(host: Node3D, delta: float, move: Callable) -> bool:
	var landed := body.step(delta)
	knock = knock.move_toward(Vector3.ZERO, body.tuning.air_knock_decay * delta)
	move.call(knock * delta)
	update_marker(host)
	if landed:
		knock = Vector3.ZERO
		AshHitSpark.spawn(host.get_parent(), host.global_position + Vector3(0, 0.15, 0), Vector3.UP, Color(0.8, 0.75, 0.7), 16, 4.0)
	return landed

## Shows the ground marker under an airborne body, hides it otherwise.
func update_marker(host: Node3D) -> void:
	if body.airborne:
		AshGroundMarker.attach(host, body.tuning).show_at(host.global_position, body.height, host.get_meta(&"veyr_ground", 0.0))
	else:
		var marker := host.get_node_or_null(AshGroundMarker.NODE_NAME) as AshGroundMarker
		if marker != null:
			marker.hide_marker()
