class_name SwordTrail
extends MeshInstance3D

## Additive ribbon between the blade base and tip, sampled each render frame.
## On while the player's current attack action is in its startup tail or active window,
## then fades out over FADE_OUT_SECONDS. While the animation is frozen (hitstop) no new
## samples are pushed, so the trail simply holds its shape.

const MAX_SAMPLES := 14
const SUBDIVISIONS := 3
const FADE_OUT_SECONDS := 0.08
const LEAD_IN_SECONDS := 0.02
const MIN_SAMPLE_DELTA := 0.002
## A sample older than this is dropped, so a blade that stops (held pose, tail of a swing) never keeps a ribbon
## drawn along a path it left more than a few frames ago. Hitstop (~0.06-0.1 s) still holds the shape.
const MAX_SAMPLE_AGE := 0.12
const RIBBON_INNER := 0.45
const COLOR_LIGHT := Color(0.72, 0.9, 1.0)
const COLOR_HEAVY := Color(1.0, 0.52, 0.12)
const COLOR_DASH := Color(0.15, 0.95, 1.0)

# Selective V3 lash profile. No other swing renderer uses these parameters.
const LASH_TAIL_S: float = 0.05
const LASH_FINISH_S: float = 0.07
const LASH_MIN_SPEED: float = 3.5
const LASH_MAX_STEP_M: float = 1.6
enum LashWeight { LIGHT, FINISHER, HEAVY, DASH }
# Per weight: life share, body opacity, edge gain, erosion ember, width, erosion.
const LASH_PROFILE := {
	LashWeight.LIGHT: [0.65, 0.7, 0.75, 0.0, 0.82, 1.0],
	LashWeight.FINISHER: [0.9, 0.85, 1.0, 0.75, 1.02, 0.9],
	LashWeight.HEAVY: [1.0, 0.92, 1.1, 1.0, 1.16, 0.85],
	LashWeight.DASH: [0.75, 0.72, 0.85, 0.2, 0.9, 0.95],
}

@export var base_path: NodePath = ^"Motor/ArmRig/Forearm/Sword/BladeBase"
@export var tip_path: NodePath = ^"Motor/ArmRig/Forearm/Sword/BladeTip"

var _player: Node
var _base: Node3D
var _tip: Node3D
var _mesh := ImmediateMesh.new()
var _bases: Array[Vector3] = []
var _tips: Array[Vector3] = []
var _times: Array[float] = []
var _emitting := false
var _fade := 0.0
var _instance := -1
var _color := COLOR_LIGHT
var _style: WeaponTrailStyle
var _inner := RIBBON_INNER
var _fade_out := FADE_OUT_SECONDS
var _default_material: StandardMaterial3D
var _second: Ribbon
var _mars: AshTrailRibbon
var _mars_clock: float = 0.0
var _mars_finish: float = 1.0
var _mars_instance: int = -1
var _mars_emitting: bool = false
var _mars_prev_valid: bool = false
var _mars_tip: Vector3 = Vector3.ZERO
var _mars_motor: Vector3 = Vector3.ZERO
## Physics ticks not yet sampled. The pose only moves on a tick, and a fast display draws frames without one.
var _mars_ticks: int = 0

## Second ribbon (offhand blade / other fist); same rules, own samples.
class Ribbon extends RefCounted:
	var node: MeshInstance3D
	var mesh := ImmediateMesh.new()
	var base: Node3D
	var tip: Node3D
	var bases: Array[Vector3] = []
	var tips: Array[Vector3] = []
	var times: Array[float] = []
	var fade := 0.0
	var emitting := false
	var instance := -1

func _ready() -> void:
	# Sample after the character model mounts the weapon (it runs at priority 1000), so the ribbon follows the blade
	# that is drawn this frame instead of the previous frame's pose.
	process_priority = 2000
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_default_material = _make_material()
	material_override = _default_material
	_player = get_parent()
	_base = _player.get_node_or_null(base_path) as Node3D
	_tip = _player.get_node_or_null(tip_path) as Node3D
	visible = false

static func _make_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	return material

## Restyles the ribbon for a weapon: colours, width, fade, material and the marker nodes inside its rig.
## style/rig null = the katana defaults (Sword/BladeBase + Sword/BladeTip).
func apply_style(style: WeaponTrailStyle, rig: WeaponRig) -> void:
	_style = style
	_inner = style.width_inner if style != null else RIBBON_INNER
	_fade_out = maxf(style.fade_s, 0.01) if style != null else FADE_OUT_SECONDS
	if _player == null:
		_player = get_parent()
	_clear_samples()
	var base: Node3D = null
	var tip: Node3D = null
	if rig != null and not rig.trail_base.is_empty() and not rig.trail_tip.is_empty():
		base = rig.get_node_or_null(rig.trail_base) as Node3D
		tip = rig.get_node_or_null(rig.trail_tip) as Node3D
	if base == null or tip == null:
		base = _player.get_node_or_null(base_path) as Node3D
		tip = _player.get_node_or_null(tip_path) as Node3D
	_base = base
	_tip = tip
	if style != null and style.path_ribbon:
		if _mars == null:
			_mars = AshTrailRibbon.new()
			_mars.name = "MarsRibbon"
			add_child(_mars)
		# The parent must be visible for its GPU child, but its old fan must not draw.
		_mesh.clear_surfaces()
	material_override = style.material if style != null and style.material != null else _default_material
	var want_second := style != null and style.secondary and rig != null and not rig.trail_base_2.is_empty() and not rig.trail_tip_2.is_empty()
	if want_second:
		if _second == null:
			_second = Ribbon.new()
			_second.node = MeshInstance3D.new()
			_second.node.name = "Ribbon2"
			_second.node.top_level = true
			_second.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_second.node.mesh = _second.mesh
			_second.node.visible = false
			add_child(_second.node)
		_second.node.material_override = material_override
		_second.base = rig.get_node_or_null(rig.trail_base_2) as Node3D
		_second.tip = rig.get_node_or_null(rig.trail_tip_2) as Node3D
		_second.bases.clear()
		_second.tips.clear()
		_second.times.clear()
		_second.fade = 0.0
		_second.node.visible = false
	elif _second != null:
		_second.base = null
		_second.tip = null
		_second.bases.clear()
		_second.tips.clear()
		_second.times.clear()
		_second.node.visible = false

func _clear_samples() -> void:
	_bases.clear()
	_tips.clear()
	_times.clear()
	_fade = 0.0
	_emitting = false
	_clear_mars()
	visible = false

func is_trail_visible() -> bool:
	if _style != null and _style.path_ribbon:
		return is_instance_valid(_mars) and _mars.is_visible_in_tree()
	return visible and _fade > 0.0 and _bases.size() >= 2

func _physics_process(_delta: float) -> void:
	_mars_ticks += 1

func _process(delta: float) -> void:
	if _style != null:
		if _style.path_ribbon:
			_advance_mars(delta)
			return
		if _style.suppress_swing:
			visible = false
			return
	if _base == null or _tip == null or _player == null:
		return
	var state := _read_state()
	var emitting: bool = state.emitting
	var primary := _advance(emitting, state, delta, _bases, _tips, _times, _base, _tip, _fade, _emitting, _instance, self, _mesh)
	_fade = primary.fade
	_emitting = emitting
	_instance = state.instance
	if emitting:
		_color = state.color
	if _second != null and _second.base != null and _second.tip != null:
		var sec := _advance(emitting, state, delta, _second.bases, _second.tips, _second.times, _second.base, _second.tip, _second.fade, _second.emitting, _second.instance, _second.node, _second.mesh)
		_second.fade = sec.fade
		_second.emitting = emitting
		_second.instance = state.instance

## One ribbon step: returns {"fade": new fade}. Arrays are mutated in place.
func _advance(emitting: bool, state: Dictionary, delta: float, bases: Array[Vector3], tips: Array[Vector3], times: Array[float], base: Node3D, tip: Node3D, fade: float, was_emitting: bool, instance: int, node: MeshInstance3D, target: ImmediateMesh) -> Dictionary:
	if emitting:
		if not was_emitting or state.instance != instance:
			bases.clear()
			tips.clear()
			times.clear()
		fade = 1.0
		_push_sample(bases, tips, times, base, tip)
	else:
		fade = maxf(fade - delta / _fade_out, 0.0)
	_expire(bases, tips, times)
	if fade <= 0.0 or bases.size() < 2:
		if fade <= 0.0 and not bases.is_empty():
			bases.clear()
			tips.clear()
			times.clear()
		node.visible = false
		return {"fade": fade}
	node.visible = true
	_rebuild(bases, tips, fade, target)
	return {"fade": fade}

func _read_state() -> Dictionary:
	var result := {"emitting": false, "instance": -1, "color": _color}
	var runner: Variant = _player.get("action_runner")
	if runner == null or runner.current_action == null:
		return result
	var action: CombatAction = runner.current_action
	var elapsed := float(runner.elapsed_ticks) / 60.0
	var active_start: float = action.startup_seconds
	var active_end: float = active_start + action.active_seconds
	result.emitting = elapsed >= active_start - LEAD_IN_SECONDS and elapsed < active_end
	result.instance = runner.instance_id
	var role := WeaponDef.swing_role(action)
	var c_dash := _style.color_dash if _style != null else COLOR_DASH
	var c_heavy := _style.color_heavy if _style != null else COLOR_HEAVY
	var c_light := _style.color_light if _style != null else COLOR_LIGHT
	result.color = c_dash if role == &"dash" else c_heavy if role == &"heavy" else c_light
	return result

func _push_sample(bases: Array[Vector3], tips: Array[Vector3], times: Array[float], base: Node3D, tip: Node3D) -> void:
	var tip_pos := tip.global_position
	# Ribbon covers only the outer blade so the arc reads as a slash, not a solid fan.
	var base_pos := base.global_position.lerp(tip_pos, _inner)
	if not bases.is_empty() and bases[0].distance_to(base_pos) < MIN_SAMPLE_DELTA and tips[0].distance_to(tip_pos) < MIN_SAMPLE_DELTA:
		return
	bases.push_front(base_pos)
	tips.push_front(tip_pos)
	times.push_front(_sample_seconds())
	if bases.size() > MAX_SAMPLES:
		bases.pop_back()
		tips.pop_back()
		times.pop_back()

func _sample_seconds() -> float:
	return Time.get_ticks_usec() / 1000000.0

## Drops samples older than MAX_SAMPLE_AGE (oldest are at the back).
func _expire(bases: Array[Vector3], tips: Array[Vector3], times: Array[float]) -> void:
	var now := _sample_seconds()
	while not times.is_empty() and now - times[times.size() - 1] > MAX_SAMPLE_AGE:
		bases.pop_back()
		tips.pop_back()
		times.pop_back()

static func _spline(points: Array[Vector3], index: int, t: float) -> Vector3:
	var p1 := points[index]
	var p2 := points[index + 1]
	var p0 := points[maxi(index - 1, 0)]
	var p3 := points[mini(index + 2, points.size() - 1)]
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t)

func _rebuild(bases: Array[Vector3], tips: Array[Vector3], fade: float, target: ImmediateMesh) -> void:
	target.clear_surfaces()
	var count := bases.size()
	var steps := (count - 1) * SUBDIVISIONS
	target.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for step in steps + 1:
		var index := mini(step / SUBDIVISIONS, count - 2)
		var t := float(step - index * SUBDIVISIONS) / float(SUBDIVISIONS)
		var u := float(step) / float(steps)
		var alpha := pow(1.0 - u, 2.2) * 0.75 * fade
		target.surface_set_color(Color(_color.r, _color.g, _color.b, alpha * 0.3))
		target.surface_add_vertex(_spline(bases, index, t))
		target.surface_set_color(Color(_color.r, _color.g, _color.b, alpha))
		target.surface_add_vertex(_spline(tips, index, t))
	target.surface_end()

## The optional shader lash is independent of the old sampled fan and secondary ribbon.
## Its own pausable seconds are presentation data; combat state is only read.
func _clear_mars() -> void:
	if is_instance_valid(_mars):
		_mars.clear()
	_mars_clock = 0.0
	_mars_finish = 1.0
	_mars_instance = -1
	_mars_emitting = false
	_mars_prev_valid = false

func _advance_mars(delta: float) -> void:
	if not is_instance_valid(_mars) or not is_instance_valid(_tip) or not is_instance_valid(_player) \
			or not _tip.is_visible_in_tree() or _player.is_dead():
		_clear_mars()
		visible = false
		return
	if delta <= 0.0:
		return
	var ticks: int = _mars_ticks
	_mars_ticks = 0
	var tip: Vector3 = _tip.global_position
	var motor: Node3D = _player.get_node_or_null(^"Motor") as Node3D
	var motor_at: Vector3 = motor.global_position if motor != null else Vector3.ZERO
	if not _mars_prev_valid:
		_mars_tip = tip
		_mars_motor = motor_at
		_mars_prev_valid = true
		return
	# Keep both geometry and its local age fixed while the real melee feedback holds.
	# Refresh only the observed tip/body positions, never their actual transforms.
	var hitbox: MeleeHitbox = _player.get("melee_hitbox") as MeleeHitbox
	if hitbox != null and hitbox.is_feedback_held():
		_mars_tip = tip
		_mars_motor = motor_at
		return
	if ticks == 0:
		# Same pose as the last frame: age and draw what there is, without reading it as a stopped tip.
		if _mars.count > 0:
			_mars_clock += delta
			if not _mars_emitting:
				_mars_finish = minf(_mars_finish + delta / LASH_FINISH_S, 1.0)
			visible = _mars.draw(_mars_clock, _mars_finish)
		return
	# Time the pose actually covered since the last sample.
	var span: float = float(ticks) / float(Engine.physics_ticks_per_second)
	var runner: Variant = _player.get("action_runner")
	var action: CombatAction = runner.current_action if runner != null else null
	var want: bool = false
	if action != null:
		var elapsed: float = float(runner.elapsed_ticks) / 60.0
		want = elapsed >= action.startup_seconds - LEAD_IN_SECONDS \
			and elapsed < action.startup_seconds + action.active_seconds + LASH_TAIL_S
	var step: Vector3 = tip - _mars_tip
	var body_step: Vector3 = motor_at - _mars_motor
	var relative: float = (step - body_step).length()
	want = want and relative < LASH_MAX_STEP_M and minf(step.length(), relative) / span > LASH_MIN_SPEED
	if _mars.count == 0 and not want:
		_mars_clock = 0.0
	_mars_clock += delta
	if want and (not _mars_emitting or _mars_instance != runner.instance_id):
		_begin_mars(action, int(runner.instance_id))
		# The prior real tip sample makes the first rendered segment sit on its actual path.
		_mars.push(_mars_tip, _mars_tip, _mars_clock - span)
	_mars_emitting = want
	if want:
		_mars.push(tip, tip, _mars_clock)
		_mars_finish = 0.0
	else:
		_mars_finish = minf(_mars_finish + delta / LASH_FINISH_S, 1.0)
	_mars_tip = tip
	_mars_motor = motor_at
	# Visibility of the child is inherited even when it is top-level.
	visible = _mars.draw(_mars_clock, _mars_finish)

func _begin_mars(action: CombatAction, instance: int) -> void:
	_mars_instance = instance
	var role: StringName = WeaponDef.swing_role(action)
	var weight: LashWeight = LashWeight.LIGHT
	var edge: Color = _style.color_light
	if role == &"dash":
		weight = LashWeight.DASH
		edge = _style.color_dash
	elif role == &"heavy":
		weight = LashWeight.HEAVY
		edge = _style.color_heavy
	else:
		var weapon: WeaponDef = _player.call("active_weapon") as WeaponDef if _player.has_method("active_weapon") else null
		if WeaponDef.role_of(action) == &"finish" or (weapon != null and not weapon.light_chain.is_empty() \
				and weapon.light_chain[-1] == action.action_id):
			weight = LashWeight.FINISHER
			edge = _style.color_heavy
	var profile: Array = LASH_PROFILE[weight]
	var level: int = GameSettings.effects_level()
	var width_scale: float = float(profile[4])
	_mars.begin(_style.fade_s * float(profile[0]) * (0.85 if level == 0 else 1.1 if level == 2 else 1.0))
	var m: ShaderMaterial = _mars.material
	m.set_shader_parameter(&"path_mode", 1)
	m.set_shader_parameter(&"width_m", _style.path_width * width_scale * width_scale)
	m.set_shader_parameter(&"taper", 0.45)
	m.set_shader_parameter(&"erode", profile[5])
	m.set_shader_parameter(&"body_alpha", float(profile[1]) * 0.7 * (0.8 if level == 0 else 1.0))
	m.set_shader_parameter(&"edge_gain", float(profile[2]) * 0.72 * (0.85 if level == 0 else 1.0))
	m.set_shader_parameter(&"accent_gain", float(profile[3]) * (0.0 if level == 0 else 1.25 if level == 2 else 1.0))
	m.set_shader_parameter(&"body_color", _style.color_body)
	m.set_shader_parameter(&"accent_color", _style.color_accent)
	m.set_shader_parameter(&"edge_color", edge)
	# Local arithmetic seed: never touches the global RNG or CombatAction runner.
	m.set_shader_parameter(&"seed", fposmod(float(instance) * 0.381, 1.0))
