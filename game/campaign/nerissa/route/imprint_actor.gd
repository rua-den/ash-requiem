extends Node3D
## No combat owner: this is the soldier's old body, not a second player or target.
## The native guard has only Body/Eyes meshes. One hilt is attached to its actual hand.
const GUARD := preload("res://game/enemy/models/baked/guard.scn")
var motion: AnimationPlayer
var grip: BoneAttachment3D
var blade: MeshInstance3D
var _clip := "Idle"

func make(flat: bool) -> void:
	var soldier := GUARD.instantiate() as Node3D
	add_child(soldier)
	soldier.scale = Vector3(0.88,0.73,0.82) if flat else Vector3.ONE
	soldier.rotation.y = PI # imported character looks +Z; root faces gameplay -Z
	var rig := soldier.find_child("Skeleton3D",true,false) as Skeleton3D
	motion = soldier.find_child("AnimationPlayer",true,false) as AnimationPlayer
	motion.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if flat:
		for mesh in soldier.find_children("*","MeshInstance3D",true,false):
			(mesh as MeshInstance3D).material_override = AshGardenShape.material(Color("687d88"))
	grip = BoneAttachment3D.new()
	grip.name = "OldSwordGrip"
	grip.bone_name = &"hand_r"
	rig.add_child(grip)
	# The raw hand's local +Z follows the intended sword tangent. Both pommel and
	# crossguard straddle that same bone; the blade extends from the grip, never its center.
	var steel := AshGardenShape.material(Color("c5d9d9"))
	var brass := AshGardenShape.material(Color("99866c"))
	var grip_mat := AshGardenShape.material(Color("453c37"))
	blade = _piece(Vector3(0,0,0.73),Vector3(0.095,0.057,1.14),steel)
	_piece(Vector3(0,0,0.16),Vector3(0.38,0.085,0.085),brass)
	_piece(Vector3(0,0,0.006),Vector3(0.073,0.073,0.24),grip_mat)
	_piece(Vector3(0,0,-0.13),Vector3(0.11,0.10,0.075),brass)
	pose_idle()

func _piece(at: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var view := AshGardenShape.instance(box,mat)
	grip.add_child(view)
	view.position = at
	return view

func pose_idle() -> void:
	_clip = "Idle"
	motion.play(_clip)
	motion.seek(0.33,true)
	motion.advance(0.0)

func swing(heavy: bool,fraction: float) -> void:
	var next := "Sword_Finishing_Cut" if heavy else "Sword_Attack"
	if _clip != next:
		_clip = next
		motion.play(_clip)
	var anim := motion.get_animation(_clip)
	motion.seek(anim.length*clampf(fraction,0,1),true)
	motion.advance(0.0)
