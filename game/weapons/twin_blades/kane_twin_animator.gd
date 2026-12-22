class_name KaneTwinAnimator
extends SuperheroAnimator
## Kane R4 JawPinned + Ember & Rime only. One exact 60 Hz Asset Lab source
## sampled in five contiguous spans; the live runner still owns every tick.
## Source commit cd189d3987a05b9c663d0b4615b28054b538cd2c (see adjacent provenance).

const BLADE_NATIVE := &"Kane_Ember_Rime_Blade_Native"
const BAKE := preload("res://game/weapons/twin_blades/kane_ember_rime_blade_native.res")
const SOURCE_LAST_FRAME := 111.0
## Start, marked contact, end; in original 30 fps authoring frames.
const SPANS := [
	Vector3(0, 17, 22), Vector3(22, 33, 38), Vector3(38, 50, 55),
	Vector3(55, 66, 71), Vector3(71, 86, 111),
]
## Original hand-local FIT with axes converted once from the Lab
## [edge, tip, broadside] convention into the runtime whole-sword frame.
const EMBER_FIT := Transform3D(Basis(
	Vector3(0.03362334, 0.22809171, 0.97305891),
	Vector3(-0.92554956, -0.36027936, 0.11643366),
	Vector3(0.37713004, -0.90452929, 0.19899671)),
	Vector3(-0.02971368, 0.08525001, -0.00000016))
const RIME_FIT := Transform3D(Basis(
	Vector3(-0.03038293, 0.23412752, 0.97173102),
	Vector3(-0.83634178, 0.52642902, -0.15298665),
	Vector3(-0.54736588, -0.81734745, 0.17981584)),
	Vector3(0.02971393, 0.08525006, 0.00000010))

func setup(player: AnimationPlayer, owner_player: Node) -> void:
	player.get_animation_library(&"").add_animation(BLADE_NATIVE, BAKE)
	super.setup(player, owner_player)

func has_reviewed_weapon_grip() -> bool:
	if _player == null or not is_instance_valid(_player):
		return false
	var weapon := _player.call("active_weapon") as WeaponDef
	return weapon != null and weapon.id == &"twin_blades"

func reviewed_weapon_grip(left: bool) -> Transform3D:
	var frame := RIME_FIT if left else EMBER_FIT
	frame.basis = frame.basis.orthonormalized()
	return frame

func _spec_for(action_id: String) -> Array:
	if has_reviewed_weapon_grip():
		var weapon := _player.call("active_weapon") as WeaponDef
		var beat := weapon.light_chain.find(StringName(action_id))
		if beat >= 0 and beat < SPANS.size():
			var span: Vector3 = SPANS[beat] / SOURCE_LAST_FRAME
			return [String(BLADE_NATIVE), span.y, span.z, true, span.x]
	return super._spec_for(action_id)

func _drive_legs(label: String, vel: Vector3) -> void:
	var native: bool = label.begins_with("attack:") and _spec_for(label.substr(7))[0] == String(BLADE_NATIVE)
	if native and pose_layer != null:
		pose_layer.clear_leg_override()
		return
	super._drive_legs(label, vel)
