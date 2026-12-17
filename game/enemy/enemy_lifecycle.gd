class_name AshEnemyLifecycle
extends RefCounted
## Pool lifecycle pieces shared by grunt, elite and caster: parking a dormant enemy, waking it, disabling its hurtbox on
## death and restoring the fields every reset has in common. Each enemy keeps its own `reset_for_reuse` order and its own
## state fields (state, alive, timers); this only touches the node, hurtbox, receiver and telegraph.

## Hides and disables a dormant pooled enemy (no processing, no rendering, no hits).
static func park(host: Node3D, hurtbox: Hurtbox) -> void:
	host.visible = false
	host.process_mode = Node.PROCESS_MODE_DISABLED
	if hurtbox != null:
		hurtbox.enabled = false
		hurtbox.collision_layer = 0
		hurtbox.monitorable = false

## Wakes a parked enemy at pos (after its reset).
static func unpark(host: Node3D, pos: Vector3) -> void:
	host.position = pos
	host.reset_physics_interpolation()  # a pooled teleport must not slide from its parked spot
	host.visible = true
	host.process_mode = Node.PROCESS_MODE_INHERIT

## A dying enemy stops being hittable at once (the monitorable flag changes deferred, we may be inside a physics callback).
static func disable_hurtbox_for_death(hurtbox: Hurtbox) -> void:
	if hurtbox != null:
		hurtbox.enabled = false
		hurtbox.set_deferred("monitorable", false)
		hurtbox.collision_layer = 0

## Shared part of the pooled reset: facing, receiver health, a hittable hurtbox on its authored layer, hidden telegraph.
## Returns true when a receiver was reset (the enemy then zeroes its seen-hit counter).
static func reset_shared(host: Node3D, receiver: HitReceiver, hurtbox: Hurtbox, hurt_layer: int, telegraph: Node3D) -> bool:
	host.rotation = Vector3.ZERO
	var had_receiver := receiver != null
	if had_receiver:
		receiver.reset_health()
	if hurtbox != null:
		hurtbox.enabled = true
		hurtbox.collision_layer = hurt_layer
		hurtbox.monitorable = true
	if telegraph != null:
		telegraph.visible = false
	return had_receiver
