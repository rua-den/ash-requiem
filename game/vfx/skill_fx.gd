class_name AshSkillFx
extends Node3D
## Presentation of the weapon skills, a child of the player: a cast flash and cue, a floor ring for area skills,
## a floor streak along thrusts, dashes and the hook, an impact ring where a close heavy blow lands and a gold
## ring while the riposte stance is up.
## It reads the runner and the skill state and never writes combat state.

const BURST_SECONDS := 0.4
const STREAK_MIN_M := 2.5
const STREAK_WIDTH_M := 0.5
const IMPACT_RADIUS_M := 1.1
const GOLD := Color(1.0, 0.82, 0.4)

var _player: Node
var _reach: MeshInstance3D
var _ring: MeshInstance3D
var _streak: MeshInstance3D
var _light: OmniLight3D
var _burst_left := 0.0
var _burst_radius := 1.0
var _color := Color.WHITE
var _instance := 0
var _struck := false

func _ready() -> void:
	_player = get_parent()
	top_level = true
	_reach = _mesh(_torus(0.96, 1.0))
	_ring = _mesh(_torus(0.86, 1.0))
	var strip := BoxMesh.new()
	strip.size = Vector3(1.0, 0.02, 1.0)
	_streak = _mesh(strip)
	_light = OmniLight3D.new()
	_light.omni_range = 5.0
	_light.light_energy = 0.0
	_light.visible = false
	add_child(_light)
	_player.connect("skill_used", _on_skill_used)
	_player.connect("damaged", _on_damaged)

func _torus(inner: float, outer: float) -> TorusMesh:
	var torus := TorusMesh.new()
	torus.inner_radius = inner
	torus.outer_radius = outer
	torus.rings = 48
	torus.ring_segments = 4
	return torus

func _mesh(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	add_child(node)
	return node

func _paint(node: MeshInstance3D, color: Color, alpha: float) -> void:
	(node.material_override as StandardMaterial3D).albedo_color = Color(color, alpha * minf(GameSettings.effects_scale(), 1.0))

func _motor() -> Node3D:
	return _player.get_node_or_null("Motor") as Node3D

func _on_skill_used(_index: int, skill: AshSkillDef) -> void:
	var motor := _motor()
	if motor == null or not motor.is_inside_tree():
		return
	_color = skill.fx_color
	_struck = false
	AshHitSpark.spawn(_player.get_parent(), motor.global_position + Vector3.UP * 0.5, Vector3.UP, _color, 14, 6.0, 0.08)
	_cue(&"issen_draw")

func _on_damaged(result: Dictionary) -> void:
	var motor := _motor()
	if motor == null or not bool(result.get("riposte", false)):
		return
	_burst(1.6, GOLD)
	AshHitSpark.spawn(_player.get_parent(), motor.global_position + Vector3.UP * 0.4, motor.get("facing"), GOLD, 26, 9.0, 0.11)
	AshCombatCamera.request_shake(0.35)
	_cue(&"perfect_guard")

## `ahead` offsets the ring from the player.
func _burst(radius: float, color: Color, ahead := Vector3.ZERO) -> void:
	var motor := _motor()
	_burst_left = BURST_SECONDS
	_burst_radius = radius
	_color = color
	_ring.global_position = motor.global_position + ahead + Vector3(0.0, -0.78, 0.0)
	_light.light_color = color
	_light.global_position = motor.global_position + ahead + Vector3(0.0, 0.8, 0.0)

func _process(delta: float) -> void:
	var motor := _motor()
	if motor == null:
		return
	var skills: Variant = _player.get("skills")
	var skill: AshSkillDef = skills.casting() if skills != null else null
	var feet := motor.global_position + Vector3(0.0, -0.82, 0.0)
	_reach.visible = false
	_streak.visible = false
	if skill != null and not bool(_player.call("is_dead")):
		var runner: ActionRunner = _player.get("action_runner")
		var action: CombatAction = runner.current_action
		var elapsed := float(runner.elapsed_ticks) / ActionRunner.TICKS_PER_SECOND
		if runner.instance_id != _instance:
			_instance = runner.instance_id
			_struck = false
		var radius: float = skills.casting_radius() if action.action_id == skill.action.action_id else 0.0
		var active := elapsed >= action.startup_seconds
		if radius > 0.0:
			if not active:
				_reach.visible = true
				_reach.global_position = feet
				_reach.scale = Vector3(radius, 1.0, radius)
				_paint(_reach, skill.fx_color, 0.25 + 0.55 * elapsed / maxf(action.startup_seconds, 0.001))
			elif not _struck:
				_struck = true
				_burst(radius, skill.fx_color)
				AshCombatCamera.request_shake(0.45)
				for i in 8:
					var out := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
					AshHitSpark.spawn(_player.get_parent(), motor.global_position + out * radius * 0.7, out, skill.fx_color, 6, 7.0, 0.07)
		elif skills.parrying():
			_reach.visible = true
			_reach.global_position = feet
			_reach.scale = Vector3(1.0, 1.0, 1.0)
			_paint(_reach, GOLD, 0.9)
		elif _streak_length(action) >= STREAK_MIN_M:
			_show_streak(action, elapsed, motor, feet, skill)
		elif active and not _struck and not action.hit_windows.is_empty() and action.action_id == skill.action.action_id:
			_struck = true
			var ahead: Vector3 = motor.get("facing")
			_burst(IMPACT_RADIUS_M, skill.fx_color, ahead.normalized() * action.arc_max_distance * 0.75)
			AshCombatCamera.request_shake(0.3)
	if _burst_left > 0.0:
		_burst_left = maxf(_burst_left - delta, 0.0)
		var t := 1.0 - _burst_left / BURST_SECONDS
		var size := lerpf(0.4, _burst_radius, 1.0 - pow(1.0 - minf(t * 2.5, 1.0), 3.0))
		_ring.scale = Vector3(size, 1.0 + 2.0 * (1.0 - t), size)
		_paint(_ring, _color, 1.0 - t * t)
		_ring.visible = _burst_left > 0.0
		_light.visible = _burst_left > 0.0
		_light.light_energy = 4.0 * (1.0 - t)

## How far a thrust, dash or hook reaches along the facing; 0 for a move that has no line to show.
func _streak_length(action: CombatAction) -> float:
	if action.hit_windows.is_empty():
		return 0.0
	return maxf(action.movement_distance_m, action.arc_max_distance if action.arc_half_angle_degrees <= 30.0 else 0.0)

## A strip on the floor from the feet along the facing, as long as the move reaches.
func _show_streak(action: CombatAction, elapsed: float, motor: Node3D, feet: Vector3, skill: AshSkillDef) -> void:
	var length := _streak_length(action)
	if elapsed > action.startup_seconds + action.active_seconds + 0.1:
		return
	var facing: Vector3 = motor.get("facing")
	facing = Vector3(facing.x, 0.0, facing.z).normalized()
	var ramp := clampf(elapsed / maxf(action.startup_seconds, 0.001), 0.0, 1.0)
	_streak.visible = true
	_streak.global_transform = Transform3D(Basis.looking_at(facing, Vector3.UP) * Basis.from_scale(Vector3(STREAK_WIDTH_M, 1.0, length)), feet + facing * length * 0.5)
	_paint(_streak, skill.fx_color, 0.2 + 0.4 * ramp)

func _cue(sfx: StringName) -> void:
	var audio := get_node_or_null("/root/AudioDirector")
	if audio != null:
		audio.call("play", String(sfx))
