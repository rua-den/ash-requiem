class_name KatanaRig
extends WeaponRig
## Requiem blade visual: the CC0 Quaternius claymore, dark steel with an ember rim and a heat glow toward
## the tip. Presentation only; the trail markers follow the visual blade (reach comes from the actions).

const SPEC := {
	"mesh": "res://game/weapons/third_party/quaternius_medieval_weapons/Claymore.obj",
	"grip_y": 0.75,
	"tip_y": 6.27,
	"length": 1.7,
	"roll": 0.0,
	"girth": 1.5,
	"width": 1.3,
	"thick": 1.6,
	"rim_power": 4.0,
	"pitch": 22.0,
	"edge_dark": 0.75,
	"metallic": 0.35,
	"kind_map": {"Red": &"steel", "LightRed": &"gem"},
	"gem_heat": 1.1,
	"offset": Vector3(0.08, 0.0, 0.0),
	"steel": Color(0.5, 0.56, 0.7),
	"rim": Color(1.0, 0.45, 0.12),
	"heat": Color(1.0, 0.3, 0.05),
	"heat_amount": 0.06,
	"rim_strength": 0.9,
	"accent": Color(0.34, 0.17, 0.07),
	"wood": Color(0.09, 0.05, 0.045),
}
## Art direction (revert: empty this table): a cool blade for the Warden so he does not read as the knight with the same ember sword.
const FIGHTER_BLADE := {
	&"warden": {"steel": Color(0.32, 0.46, 0.9), "rim": Color(0.35, 0.74, 1.0), "heat": Color(0.2, 0.55, 1.0)},
}
const TRAIL_BASE_FRACTION := 0.3  # of the visible blade, from the grip
const FLARE_DECAY := 4.0
const NEUTRAL_SETTLE_SECONDS := 0.10
const MIN_HORIZONTAL_AXIS_SQUARED := 0.0001

@export_range(0.0, 90.0) var neutral_elevation_degrees: float = 55.0

var model: Node3D
var _flare: float = 0.0
var _player: Node
var _character_model: SkeletalCharacterModel
var _blade_pose: Node3D
var _authored_tip_axis: Vector3
var _neutral_weight: float = 1.0
var _last_held_rotation: Quaternion = Quaternion.IDENTITY

func _ready() -> void:
	# Between the skeletal hand mount (1000) and the sword trail sampling (2000).
	process_priority = 1200
	_blade_pose = $BladePose
	var grip_offset: Vector3 = SPEC["offset"]
	_blade_pose.position = grip_offset
	model = AshWeaponModel.build(SPEC)
	model.position = -grip_offset
	_blade_pose.add_child(model)
	var authored_tip := model.get_node_or_null("Tip") as Node3D
	if authored_tip == null:
		return
	_authored_tip_axis = (authored_tip.position - grip_offset).normalized()
	var base := get_node_or_null(trail_base) as Node3D
	var tip := get_node_or_null(trail_tip) as Node3D
	if base != null:
		base.position = authored_tip.position * TRAIL_BASE_FRACTION - grip_offset
	if tip != null:
		tip.position = authored_tip.position - grip_offset

func on_equipped(player: Node) -> void:
	_player = player if player != null and player.has_method("get_state_label") else null
	_neutral_weight = 1.0
	_last_held_rotation = Quaternion.IDENTITY
	visible = true
	var tint: Dictionary = FIGHTER_BLADE.get(CharacterRegistry.resolve_id(CharacterRegistry.selected()), {})
	if not tint.is_empty() and model != null:
		_tint_blade(tint)

## Presentation only: recolours the rim / heat glow and the steel of the built model.
func _tint_blade(tint: Dictionary) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_surface_override_material(s) as ShaderMaterial
			if mat == null:
				mat = mi.mesh.surface_get_material(s) as ShaderMaterial
			if mat == null:
				continue
			mat.set_shader_parameter("rim_color", tint["rim"])
			mat.set_shader_parameter("heat_color", tint["heat"])
			if mat.get_shader_parameter("edge_dark") != null:
				mat.set_shader_parameter("albedo", tint["steel"])

func on_unequipped() -> void:
	_player = null
	_bind_model(null)
	_blade_pose.basis = Basis.IDENTITY
	_flare = 0.0
	AshWeaponModel.set_energy(self, 1.0)

func on_action(_action_id: StringName, phase: String, _elapsed: float) -> void:
	if phase == "active":
		_flare = maxf(_flare, 0.6)

func on_hit(_event: Dictionary) -> void:
	_flare = 1.4

func on_issen(_kind: String) -> void:
	_flare = 2.2

func _process(delta: float) -> void:
	if is_instance_valid(_player) and is_visible_in_tree() and not _authored_tip_axis.is_zero_approx():
		var character_model := _player.get_node_or_null("Motor/Body/CharModel") as SkeletalCharacterModel
		if character_model != _character_model:
			_bind_model(character_model)
		_pose_held_blade(delta)
	if _flare <= 0.0:
		return
	_flare = maxf(_flare - delta * FLARE_DECAY, 0.0)
	AshWeaponModel.set_energy(self, 1.0 + _flare)

func _bind_model(character_model: SkeletalCharacterModel) -> void:
	if is_instance_valid(_character_model) and is_instance_valid(_character_model.skeleton):
		if _character_model.skeleton.skeleton_updated.is_connected(_on_hand_pose_updated):
			_character_model.skeleton.skeleton_updated.disconnect(_on_hand_pose_updated)
	_character_model = character_model
	if _character_model != null and _character_model.skeleton != null:
		_character_model.skeleton.skeleton_updated.connect(_on_hand_pose_updated)

func _on_hand_pose_updated() -> void:
	# The skeletal model can update the hand again at the end of this frame.
	# Refresh the same grip correction after that mount without advancing the blend.
	if is_instance_valid(_player) and is_inside_tree() and is_visible_in_tree():
		_pose_held_blade(0.0)

## Rotate the visible blade and its trail together about the existing grip point.
## Attacks, guard and other authored poses keep their unrotated presentation basis.
func _pose_held_blade(delta: float) -> void:
	var state: String = _player.get_state_label()
	if state not in ["idle", "move", "land"]:
		_neutral_weight = 0.0
		_pose_authored(state)
		return
	_neutral_weight = minf(1.0, _neutral_weight + delta / NEUTRAL_SETTLE_SECONDS)
	var mount_basis := global_basis.orthonormalized()
	var axis := mount_basis * _authored_tip_axis
	var outward := Vector3(axis.x, 0.0, axis.z)
	if outward.length_squared() < MIN_HORIZONTAL_AXIS_SQUARED:
		outward = Vector3(mount_basis.z.x, 0.0, mount_basis.z.z)
	if outward.length_squared() < MIN_HORIZONTAL_AXIS_SQUARED:
		outward = Vector3.FORWARD
	var elevation := deg_to_rad(neutral_elevation_degrees)
	var target := outward.normalized() * cos(elevation) + Vector3.UP * sin(elevation)
	var correction := Quaternion(_authored_tip_axis, mount_basis.inverse() * target)
	_last_held_rotation = Quaternion.IDENTITY.slerp(correction, smoothstep(0.0, 1.0, _neutral_weight))
	_blade_pose.basis = Basis(_last_held_rotation)

func _pose_authored(state: String) -> void:
	# Ease out of raised hold during wind-up only. Reach the unmodified clip
	# before the first trail sample; active/recovery and guard stay authored.
	if state.begins_with("attack:") and not _last_held_rotation.is_equal_approx(Quaternion.IDENTITY):
		var runner := _player.get("action_runner") as ActionRunner
		if runner != null and runner.current_action != null:
			var windup := minf(NEUTRAL_SETTLE_SECONDS, runner.current_action.startup_seconds - SwordTrail.LEAD_IN_SECONDS)
			var elapsed := float(runner.elapsed_ticks) / ActionRunner.TICKS_PER_SECOND
			if windup > 0.0 and elapsed < windup:
				var ease := smoothstep(0.0, 1.0, elapsed / windup)
				_blade_pose.basis = Basis(_last_held_rotation.slerp(Quaternion.IDENTITY, ease))
				return
	_last_held_rotation = Quaternion.IDENTITY
	_blade_pose.basis = Basis.IDENTITY
