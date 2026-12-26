extends Node3D
## Every form has the same silhouette and swing; none stores boss vitality locally.
const Native := preload("res://game/enemy/models/baked/guard.scn")
const Socket := preload("res://game/campaign/nocthar/boss/shade_socket.gd")
const Floor := preload("res://game/campaign/nocthar/route/vault_floor.gd")
const Look := preload("res://game/campaign/nocthar/art/nocthar_look.gd")
var motion: AnimationPlayer
var socket := Socket.new()
var print_mark := Node3D.new()
var scatter := Node3D.new()
var _puff := 0.0
var _plant := 0.0
var chips: Array[MeshInstance3D] = []
func configure(index: int,contact: Callable) -> void:
	var rig := Native.instantiate() as Node3D
	rig.name = "Rig"
	rig.rotation.y = PI
	add_child(rig)
	motion = rig.find_child("AnimationPlayer",true,false)
	motion.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	motion.play("Idle")
	motion.seek(0.28,true)
	motion.advance(0.0)
	Look.dress(self)
	if index >= 0:
		socket.name = "HitReceiver"
		socket.team_id = 2
		socket.receiver_id = 92001+index
		socket.slot = index
		socket.physical = contact
		add_child(socket)
		var area := Hurtbox.new()
		area.collision_layer = 16
		area.collision_mask = 0
		add_child(area)
		area.position.y = 0.92
		var col := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.height = 1.70
		capsule.radius = 0.50
		col.shape = capsule
		area.add_child(col)
	else:
		# A presentation-only lamp walker has no collision area or receiver.
		socket.free()
		socket = null
	add_child(print_mark)
	print_mark.top_level = true
	Floor.heel_marks(print_mark)
	for i in 4:
		chips.append(Floor.box(print_mark,Vector3.ZERO,Vector3(0.086,0.078,0.10),Color("d1b99b")))
	print_mark.hide()
	add_child(scatter)
	for i in 4: Floor.box(scatter,Vector3(cos(i*1.6)*0.33,0.20,sin(i*1.6)*0.33),Vector3(0.11,0.08,0.11),Color("c3beb0"))
	scatter.hide()

func relight(plant: bool) -> void:
	show()
	if socket != null: socket.enabled = true
	print_mark.global_transform = global_transform
	_plant = 0
	print_mark.visible = plant
func dark() -> void:
	if socket != null: socket.enabled = false
	print_mark.hide()
	hide()
func emphasize(on: bool) -> void:
	print_mark.scale = Vector3(1.3,1.15,1.33) if on else Vector3.ONE
func miss() -> void:
	_puff = 19
	scatter.show()
func step(ticks: float) -> void:
	if print_mark.visible:
		_plant = minf(1.0,_plant+ticks/24.0)
		for i in chips.size():
			var sign_x := 1.0 if i%2 else -1.0
			chips[i].position = Vector3(sign_x*(0.12+_plant*(0.20+0.045*i)),0.07+sin(_plant*PI)*0.07,0.25+0.14*i)
	if _puff > 0:
		_puff -= ticks
		scatter.scale = Vector3.ONE*(1+(19-_puff)/19.0)
		if _puff <= 0: scatter.hide()
func pose(clip: String,fraction: float) -> void:
	if motion.current_animation != clip: motion.play(clip)
	motion.seek(motion.get_animation(clip).length*clampf(fraction,0,1),true)
	motion.advance(0.0)
