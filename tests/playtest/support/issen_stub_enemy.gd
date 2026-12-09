extends AshTargetCandidate

## Test stub: static target exposing the Issen enemy contract plus a Hurtbox/HitReceiver.

var threatening := false
var in_cue := false
var unblockable := false
var seconds_to_strike := 0.2
var issen_calls: Array = []
## Status component, like real enemies, so speed-scale slows can be observed.
var status: EnemyStatus

func _ready() -> void:
	status = EnemyStatus.attach(self)
	var receiver := HitReceiver.new()
	receiver.name = "HitReceiver"
	receiver.receiver_id = stable_id
	receiver.team_id = 2
	receiver.max_health = 100000.0
	add_child(receiver)
	var hurtbox := Hurtbox.new()
	hurtbox.name = "Hurtbox"
	hurtbox.collision_layer = 16
	hurtbox.collision_mask = 0
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.5
	shape.shape = sphere
	hurtbox.add_child(shape)
	add_child(hurtbox)

func get_threat() -> Dictionary:
	return {"threatening": threatening, "seconds_to_strike": seconds_to_strike, "in_cue": in_cue, "unblockable": unblockable, "position": global_position}

func receive_issen(kind: String, payload: Dictionary) -> Dictionary:
	issen_calls.append([kind, payload])
	return {"killed": false, "posture_broken": false}
