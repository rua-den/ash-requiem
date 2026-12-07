class_name Hurtbox
extends Area3D

@export var receiver_path := NodePath("../HitReceiver")
@export var enabled := true

func get_hit_receiver() -> HitReceiver:
	if not enabled:
		return null
	var receiver := get_node_or_null(receiver_path) as HitReceiver
	if receiver == null or not receiver.enabled:
		return null
	return receiver
