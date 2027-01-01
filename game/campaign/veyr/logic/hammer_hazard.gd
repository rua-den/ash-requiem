extends Node3D
## Foundry channel attack. The demonstration is visual only. Each live hot
## stroke can hit the player once, inside the same rectangle it lights up.

signal demo_finished

const TUNING := preload("res://game/campaign/veyr/logic/combat_tuning.tres")
enum Phase { IDLE, WARNING, HOT, COOL }

var _player: Node
var _motor: Node3D
var _audio: Node
var _size: Vector2
var _warning: Node3D
var _hot: Node3D
var _phase: Phase = Phase.IDLE
var _ticks_left: int = 0
var _demo: bool = false
var _did_hit: bool = false

func _ready() -> void:
	_audio = get_tree().root.get_node_or_null("AudioDirector")
	set_physics_process(false)

func configure(player: Node, origin: Vector3, size: Vector2) -> void:
	_player = player
	_motor = player.get_node_or_null("Motor") as Node3D
	_size = size
	global_position = origin
	_warning = Node3D.new()
	_warning.name = "HammerWarningStripes"
	add_child(_warning)
	var amber: Color = Color("#F8BD6C")
	for sign_x: float in [-1.0, 1.0]:
		_make_box(_warning, Vector3(size.x * 0.5 * sign_x, 0.05, 0.0), Vector2(0.12, size.y), amber)
	for sign_z: float in [-1.0, 1.0]:
		_make_box(_warning, Vector3(0.0, 0.05, size.y * 0.5 * sign_z), Vector2(size.x, 0.12), amber)
	for i: int in 4:
		var line: MeshInstance3D = _make_box(_warning,
			Vector3(0.0, 0.05, size.y * (0.15 + i * 0.23 - 0.5)), Vector2(size.x * 0.8, 0.09), amber)
		line.rotation.y = -0.29
	_hot = Node3D.new()
	_hot.name = "HammerStrikeChannel"
	add_child(_hot)
	_make_box(_hot, Vector3(0.0, 0.04, 0.0), size, Color("#E75F32"))
	for i: int in 3:
		_make_box(_hot, Vector3(0.0, 0.085, size.y * (i - 1) * 0.27),
			Vector2(size.x * 0.9, 0.14), Color("#FFDB8D"))
	stop()

func _make_box(host: Node3D, pos: Vector3, size: Vector2, tint: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(size.x, 0.025, size.y)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = tint
	var patch: MeshInstance3D = MeshInstance3D.new()
	patch.mesh = mesh
	patch.material_override = material
	patch.position = pos
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(patch)
	return patch

func start_demo() -> void:
	_demo = true
	_begin_warning()
	set_physics_process(true)

func start_live() -> void:
	_demo = false
	_begin_warning()
	set_physics_process(true)

func stop() -> void:
	_phase = Phase.IDLE
	_ticks_left = 0
	if _warning != null:
		_warning.hide()
	if _hot != null:
		_hot.hide()
	set_physics_process(false)

func is_hot() -> bool:
	return _phase == Phase.HOT

func _begin_warning() -> void:
	_phase = Phase.WARNING
	_ticks_left = TUNING.demo_warning_ticks if _demo else TUNING.live_warning_ticks
	_warning.show()
	_hot.hide()
	if _audio != null:
		_audio.call("play", "unblockable_ping")

func _physics_process(_delta: float) -> void:
	if _phase == Phase.HOT and not _demo and not _did_hit:
		_try_hit()
	_ticks_left -= 1
	if _ticks_left > 0:
		return
	match _phase:
		Phase.WARNING:
			_phase = Phase.HOT
			_ticks_left = TUNING.demo_hot_ticks if _demo else TUNING.live_hot_ticks
			_warning.hide()
			_hot.show()
			_did_hit = false
			if _audio != null:
				_audio.call("play", "hit_armor_heavy")
			var fx := AshCombatFx.find(self)
			if fx != null:
				AshBossFx.forge_channel(fx.pool, global_position, global_basis.z, _size.y)
		Phase.HOT:
			_phase = Phase.COOL
			_ticks_left = TUNING.demo_cooldown_ticks if _demo else TUNING.live_cooldown_ticks
			_hot.hide()
		Phase.COOL:
			if _demo:
				stop()
				demo_finished.emit()
			else:
				_begin_warning()

func _try_hit() -> void:
	if not is_instance_valid(_motor) or not is_instance_valid(_player):
		return
	var offset: Vector3 = to_local(_motor.global_position)
	if absf(offset.x) > _size.x * 0.5 or absf(offset.z) > _size.y * 0.5:
		return
	if absf(offset.y) > TUNING.hazard_floor_tolerance or not _player.has_method("receive_enemy_attack"):
		return
	_did_hit = true
	_player.receive_enemy_attack({
		"damage": TUNING.hazard_damage, "attacker_position": global_position,
		"attacker_id": -1, "unblockable": true, "attack": "veyr_forge_hammer",
	})
