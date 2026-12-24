extends Node3D
## Morthis' look, read from his state and never writing it: the robed rig stretched tall, a bell for a face, long
## fingers that the strings hang from, the ward around him while they hold.

const RIG := preload("res://game/campaign/morthis/foes/models/bell_keeper.scn")

var walking := false
var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _flinch := 0.0

func _ready() -> void:
	var visual := Node3D.new()
	visual.name = "Visual"
	visual.scale = Vector3(1.75, 2.5, 1.75)
	visual.rotation.y = PI
	add_child(visual)
	var rig := RIG.instantiate() as Node3D
	visual.add_child(rig)
	_player = rig.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_skeleton = rig.find_child("Skeleton3D", true, false) as Skeleton3D

## Where the strings of slot `i` hang from: alternating hands, one finger each.
func finger_point(i: int) -> Vector3:
	var side := -1.0 if i % 2 == 0 else 1.0
	return global_transform * Vector3(side * (1.3 + 0.18 * floorf(i / 2.0)), 3.6, -0.6)

func flinch() -> void:
	_flinch = 10.0

func refuse(parent: Node, at: Vector3) -> void:
	pass

func present(boss: Node, ticks: float) -> void:
	if _player == null:
		return
	var clip := "Walk" if walking else "Idle"
	match boss.state:
		AshMorthis.State.TELL:
			clip = "Cast"
		AshMorthis.State.KNEEL, AshMorthis.State.CLOSING, AshMorthis.State.SUBDUED, AshMorthis.State.GATE:
			clip = "Kneel"
	if _player.current_animation != clip and _player.has_animation(clip):
		if clip == "Idle" or clip == "Walk":
			_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		_player.play(clip, 0.25)
