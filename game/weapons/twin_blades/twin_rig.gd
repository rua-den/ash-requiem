class_name TwinRig
extends WeaponRig
## Ember & Rime rig. The same script serves the fire blade (right hand, under Sword) and the ice blade
## (left hand, under OffhandMount). Emission nodes named "Sparks" / "Mist" are CPUParticles3D whose
## rate rises while an action is active.

## CC0 Quaternius daggers (see game/weapons/third_party/): Ember is the fire blade, Rime the ice blade.
const DAGGER_DIR := "res://game/weapons/third_party/quaternius_medieval_weapons/"
const EMBER_SPEC := {
	"mesh": DAGGER_DIR + "Dagger_2.obj",
	"grip_y": 0.04,
	"tip_y": 2.43,
	"length": 0.85,
	"roll": 0.0,
	"girth": 1.6,
	"width": 1.35,
	"thick": 1.6,
	"rim_power": 4.0,
	"edge_dark": 0.6,
	"metallic": 0.35,
	"steel": Color(0.66, 0.54, 0.5),
	"rim": Color(1.0, 0.45, 0.1),
	"heat": Color(1.0, 0.3, 0.04),
	"heat_amount": 1.1,
	"rim_strength": 1.0,
	"accent": Color(0.4, 0.17, 0.05),
	"wood": Color(0.1, 0.05, 0.04),
}
const RIME_SPEC := {
	"mesh": DAGGER_DIR + "Dagger.obj",
	"grip_y": -0.08,
	"tip_y": 2.03,
	"length": 0.8,
	"roll": 0.0,
	"girth": 1.6,
	"width": 1.35,
	"thick": 1.6,
	"rim_power": 4.0,
	"edge_dark": 0.6,
	"metallic": 0.35,
	"steel": Color(0.55, 0.68, 0.8),
	"rim": Color(0.45, 0.85, 1.0),
	"heat": Color(0.4, 0.8, 1.0),
	"heat_amount": 0.9,
	"rim_strength": 1.1,
	"accent": Color(0.2, 0.3, 0.42),
	"wood": Color(0.06, 0.08, 0.12),
}
const TRAIL_BASE_X := 0.3
const ORBIT_ACTION := &"twin_blades_heavy_orbit"

var _glows: Array = []
var _flare := 0.0
var _time := 0.0
var _particles: Array[CPUParticles3D] = []
var _held_motes: Array[CPUParticles3D] = []
var _player: Node
var _model: SkeletalCharacterModel
var _held_blade: Node3D
var _authored_blade_basis := Basis.IDENTITY
const NEUTRAL_ELEVATION_DEGREES := 65.0
var _orbit: Node3D
var _orbit_active: bool = false

func _ready() -> void:
	process_priority = 1200 # The skeletal body mounts the arm chains first.
	_orbit = get_node_or_null("OrbitPivot") as Node3D
	var held_path: String = "LArm/LFore/LHand/Blade" if _orbit != null else "Blade"
	_held_blade = get_node_or_null(held_path) as Node3D
	if _held_blade != null:
		_authored_blade_basis = _held_blade.transform.basis.orthonormalized()
	for container in find_children("Blade", "Node3D", true, false):
		if not container is MeshInstance3D:
			if container == _held_blade:
				_swap_blade(_held_blade)
			else:
				_strip_solid_echo(container as Node3D)
	_glows = RigGlow.collect(self)
	for node in find_children("*", "CPUParticles3D", true, false):
		var emitter := node as CPUParticles3D
		_particles.append(emitter)
		if _held_blade != null and _held_blade.is_ancestor_of(emitter):
			emitter.scale_amount_min = 0.45
			emitter.scale_amount_max = 0.65
			emitter.emitting = false
			_held_motes.append(emitter)

## The orbit animation still draws its fiery and frosty wake around the player.
## The solid blade meshes stay in the hands throughout that move.
func _strip_solid_echo(container: Node3D) -> void:
	for child: Node in container.get_children():
		if child is MeshInstance3D and child.name not in [&"HeatShimmer", &"FrostAura"]:
			child.queue_free()

## Replaces the procedural meshes under one Blade container with the dagger model; markers and particles stay.
func _swap_blade(container: Node3D) -> void:
	var rel := String(get_path_to(container))
	var ice := rel.contains("Ice") or rel.contains("LHand")
	for child in container.get_children():
		if child is MeshInstance3D:
			container.remove_child(child)
			child.queue_free()
	var model := AshWeaponModel.build(RIME_SPEC if ice else EMBER_SPEC)
	container.add_child(model)
	var tip_x := (model.get_node("Tip") as Node3D).position.x
	for pair in [["TrailBase", TRAIL_BASE_X], ["TrailTip", tip_x], ["Sparks", tip_x * 0.5], ["Mist", tip_x * 0.5]]:
		var node := container.get_node_or_null(String(pair[0])) as Node3D
		if node != null:
			node.position.x = float(pair[1])
	for emitter in container.find_children("*", "CPUParticles3D", false, false):
		(emitter as CPUParticles3D).emission_box_extents.x = tip_x * 0.4

func on_unequipped() -> void:
	_orbit_active = false
	_player = null
	_bind_model(null)
	_flare = 0.0
	for emitter in _held_motes:
		emitter.emitting = false
	RigGlow.set_mult(_glows, 1.0)
	AshWeaponModel.set_energy(self, 0.38)

func on_equipped(player: Node) -> void:
	_player = player
	_orbit_active = false

func on_action(action_id: StringName, phase: String, _elapsed: float) -> void:
	_orbit_active = action_id == ORBIT_ACTION and phase != "neutral"
	if phase == "active":
		_flare = maxf(_flare, 0.5)
		for p in _particles:
			p.speed_scale = 1.8

func on_hit(_event: Dictionary) -> void:
	_flare = 1.2

func on_issen(_kind: String) -> void:
	_flare = 2.2

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _orbit != null:
		_orbit.visible = _orbit_active
	if _held_blade != null:
		_held_blade.visible = true
		if is_instance_valid(_player):
			var body := _player.get_node_or_null("Motor/Body/CharModel") as SkeletalCharacterModel
			if body != _model:
				_bind_model(body)
			_fit_palm()
	_time += delta
	_flare = maxf(_flare - delta * 4.0, 0.0)
	var glow := 1.0 + _flare + 0.06 * sin(_time * 6.0)
	RigGlow.set_mult(_glows, glow)
	AshWeaponModel.set_energy(self, 0.38 + _flare * 1.25)
	for emitter in _held_motes:
		emitter.emitting = _flare > 0.24
	for p in _particles:
		p.speed_scale = move_toward(p.speed_scale, 1.0, delta * 2.0)

func _bind_model(model: SkeletalCharacterModel) -> void:
	if is_instance_valid(_model) and _model.skeleton != null and _model.skeleton.skeleton_updated.is_connected(_fit_palm):
		_model.skeleton.skeleton_updated.disconnect(_fit_palm)
	_model = model
	if _model != null and _model.skeleton != null:
		_model.skeleton.skeleton_updated.connect(_fit_palm)

func _fit_palm() -> void:
	if not is_visible_in_tree() or not is_instance_valid(_held_blade) or not _held_blade.is_inside_tree() or not is_instance_valid(_model):
		return
	var left: bool = _orbit != null
	var palm: BoneAttachment3D = _model.offhand_attachment if left else _model.hand_attachment
	# The skeleton can publish its last update while the blade and attachments leave the arena.
	if is_instance_valid(palm) and palm.is_inside_tree():
		_held_blade.global_position = _model.palm_position(left)
		var neutral := true
		if is_instance_valid(_player) and _player.has_method("get_state_label"):
			var state := String(_player.call("get_state_label"))
			neutral = state in ["idle", "move", "land"]
		var held := _held_blade.transform
		if neutral:
			# Derive the neutral azimuth from the two palms, not the projected wrist
			# axis: a near-vertical wrist has no stable horizontal direction.
			# Keep the authored attack basis and rotate the blade and trail together.
			var parent := _held_blade.get_parent() as Node3D
			if parent != null:
				var parent_basis := parent.global_transform.basis.orthonormalized()
				var base := parent_basis * _authored_blade_basis
				var axis := base.x.normalized()
				var side := -1.0 if left else 1.0
				var outward := _model.global_basis.x * side
				var other: BoneAttachment3D = _model.hand_attachment if left else _model.offhand_attachment
				if is_instance_valid(other) and other.is_inside_tree():
					var separation := _model.palm_position(left) - _model.palm_position(not left)
					separation.y = 0.0
					if separation.length_squared() >= 0.0001:
						outward = separation
				outward.y = 0.0
				if outward.length_squared() < 0.0001:
					outward = Vector3.RIGHT * side
				outward = outward.normalized()
				var elevation := deg_to_rad(NEUTRAL_ELEVATION_DEGREES)
				var target := (outward * cos(elevation) + Vector3.UP * sin(elevation)).normalized()
				var correction := Quaternion(axis, target)
				held.basis = (parent_basis.inverse() * Basis(correction) * base).orthonormalized()
		else:
			held.basis = _authored_blade_basis
		_held_blade.transform = held
