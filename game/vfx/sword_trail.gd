class_name SwordTrail
extends MeshInstance3D

## Weapon trails of the player: one ribbon per blade or limb, drawn by vfx/shaders/blade_trail.gdshader.
## Each render frame only records a sample into a ring buffer; a static strip mesh is bent onto the path on the GPU.
## A stroke runs while the current attack is around its active window, follows through for TAIL_OUT seconds and then
## erodes from the tail. While the animation is frozen (hitstop) the trail's clock slows, so it holds its shape.
## Presentation only: reads the action runner, writes nothing.

const LEAD_IN_SECONDS := 0.02
## The arc keeps following the blade this long after the hit window closes.
const TAIL_OUT_SECONDS := 0.05
## Seconds the ragged nose takes to form once a stroke has ended.
const FINISH_SECONDS := 0.07
## A fist or whip tip draws a wake only while it moves this fast (m/s, the body's own travel taken out).
const PATH_MIN_SPEED := 3.5
## A wake step longer than this is a limb being re-posed, not a swing; drawing it would leave a straight beam.
const PATH_MAX_STEP_M := 1.6
## While the swing is held by hitstop the trail clock runs slow, so the shape holds with the blade.
const HOLD_RATE := 0.25
enum Weight { LIGHT, FINISHER, HEAVY, DASH }
## Per weight: life (share of the style's fade_s), body alpha, edge gain, ember gain, width, erosion strength,
## how far the body warms toward the edge colour.
const PROFILE := {
	Weight.LIGHT: [0.65, 0.7, 0.75, 0.0, 0.82, 1.0, 0.0],
	Weight.FINISHER: [0.9, 0.85, 1.0, 0.75, 1.02, 0.9, 0.24],
	Weight.HEAVY: [1.0, 0.92, 1.1, 1.0, 1.16, 0.85, 0.34],
	Weight.DASH: [0.75, 0.72, 0.85, 0.2, 0.9, 0.95, 0.0],
}

@export var base_path: NodePath = ^"Motor/ArmRig/Forearm/Sword/BladeBase"
@export var tip_path: NodePath = ^"Motor/ArmRig/Forearm/Sword/BladeTip"

var _player: Node
var _motor: Node3D
var _base: Node3D
var _tip: Node3D
var _style: WeaponTrailStyle
var _default_style := WeaponTrailStyle.new()
var _ribbons: Array[Ribbon] = []
var _used := 0
## The offhand blade's ribbon (null for single weapons).
var _second: Ribbon
var _clock := 0.0
var _motor_at := Vector3.ZERO
var _window := false
var _instance := -1
var _weight := Weight.LIGHT
var _edge := Color.WHITE

class Ribbon extends RefCounted:
	var node: AshTrailRibbon
	var base: Node3D
	var tip: Node3D
	var secondary := false
	var finish := 1.0
	var emitting := false
	var instance := -1
	var at := Vector3.ZERO

	func clear() -> void:
		emitting = false
		instance = -1
		node.clear()

func _ready() -> void:
	# Sample after the character model mounts the weapon (it runs at priority 1000), so the ribbon follows the blade
	# that is drawn this frame instead of the previous frame's pose.
	process_priority = 2000
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_player = get_parent()
	_motor = _player.get_node_or_null(^"Motor") as Node3D
	apply_style(null, null)

## The material the VFX warmup compiles.
static func _make_material() -> ShaderMaterial:
	return AshTrailRibbon.make_material()

## Restyles the trails for a weapon: shape, colours and the marker nodes inside its rig.
## style/rig null = the katana defaults (Sword/BladeBase + Sword/BladeTip).
func apply_style(style: WeaponTrailStyle, rig: WeaponRig) -> void:
	_style = style
	if _player == null:
		_player = get_parent()
		_motor = _player.get_node_or_null(^"Motor") as Node3D
	var look := style if style != null else _default_style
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
	_used = 0
	_second = null
	if look.mode != WeaponTrailStyle.Mode.NONE:
		_bind(base, tip, false)
		if look.secondary and rig != null and not rig.trail_base_2.is_empty() and not rig.trail_tip_2.is_empty():
			_second = _bind(rig.get_node_or_null(rig.trail_base_2) as Node3D, rig.get_node_or_null(rig.trail_tip_2) as Node3D, true)
		if rig != null:
			_bind_extra(rig, look.mode)
	for i in _ribbons.size():
		_ribbons[i].clear()
		if i >= _used:
			_ribbons[i].base = null
			_ribbons[i].tip = null
	_window = false
	visible = false

func _bind_extra(rig: WeaponRig, mode: WeaponTrailStyle.Mode) -> void:
	for i in rig.trail_extra.size():
		var point := rig.get_node_or_null(rig.trail_extra[i]) as Node3D
		if point == null:
			continue
		if mode == WeaponTrailStyle.Mode.STRIKE:
			_bind(point, point, false)
		elif mode == WeaponTrailStyle.Mode.BLADE:
			var base := point.get_node_or_null(^"TrailBase") as Node3D
			var tip := point.get_node_or_null(^"TrailTip") as Node3D
			if base != null and tip != null:
				_bind(base, tip, i % 2 == 1)

func _bind(base: Node3D, tip: Node3D, secondary: bool) -> Ribbon:
	if _used >= _ribbons.size():
		var made := Ribbon.new()
		made.node = AshTrailRibbon.new()
		made.node.name = "Ribbon%d" % _ribbons.size()
		add_child(made.node)
		_ribbons.append(made)
	var ribbon := _ribbons[_used]
	_used += 1
	ribbon.base = base
	ribbon.tip = tip
	ribbon.secondary = secondary
	return ribbon

func is_trail_visible() -> bool:
	for i in _used:
		if _ribbons[i].node.visible:
			return true
	return false

func _process(delta: float) -> void:
	if _player == null or _used == 0 or delta <= 0.0:
		return
	_read_state()
	var motor_at := _motor.global_position if _motor != null else Vector3.ZERO
	var body_step := motor_at - _motor_at
	_motor_at = motor_at
	var live := false
	for i in _used:
		live = live or _ribbons[i].node.count > 0
	if not live:
		_clock = 0.0 # keeps the sample times small, so they stay precise as 32-bit floats
		if not _window:
			visible = false
			return
	var hitbox := _player.get("melee_hitbox") as MeleeHitbox
	var held := live and hitbox != null and hitbox.is_feedback_held()
	_clock += delta * (HOLD_RATE if held else 1.0)
	var any := false
	for i in _used:
		any = _advance(_ribbons[i], delta, body_step) or any
	visible = any

func _read_state() -> void:
	_window = false
	var runner: Variant = _player.get("action_runner")
	if runner == null or runner.current_action == null:
		return
	var action: CombatAction = runner.current_action
	var elapsed := float(runner.elapsed_ticks) / 60.0
	var start: float = action.startup_seconds
	if elapsed < start - LEAD_IN_SECONDS or elapsed >= start + action.active_seconds + TAIL_OUT_SECONDS:
		return
	_window = true
	if runner.instance_id == _instance:
		return
	_instance = runner.instance_id
	var look := _style if _style != null else _default_style
	var role := WeaponDef.swing_role(action)
	_edge = look.color_light
	_weight = Weight.LIGHT
	if role == &"dash":
		_edge = look.color_dash
		_weight = Weight.DASH
	elif role == &"heavy":
		_edge = look.color_heavy
		_weight = Weight.HEAVY
	elif _is_finisher(action):
		_edge = look.color_heavy
		_weight = Weight.FINISHER

## The last hit of the equipped weapon's light chain.
func _is_finisher(action: CombatAction) -> bool:
	if WeaponDef.role_of(action) == &"finish":
		return true
	var weapon: WeaponDef = _player.call("active_weapon") as WeaponDef if _player.has_method("active_weapon") else null
	return weapon != null and not weapon.light_chain.is_empty() and weapon.light_chain[weapon.light_chain.size() - 1] == action.action_id

## Sets the uniforms that only change with a new stroke.
func _begin_stroke(ribbon: Ribbon) -> void:
	var look := _style if _style != null else _default_style
	var profile: Array = PROFILE[_weight]
	var level := GameSettings.effects_level()
	var width_scale: float = profile[4]
	ribbon.instance = _instance
	ribbon.node.begin(look.fade_s * float(profile[0]) * (0.85 if level == 0 else 1.1 if level == 2 else 1.0))
	var m := ribbon.node.material
	var sweep := look.mode == WeaponTrailStyle.Mode.BLADE
	m.set_shader_parameter(&"path_mode", 0 if sweep else 1)
	m.set_shader_parameter(&"cover", clampf((1.0 - look.width_inner) * width_scale, 0.1, 0.95))
	m.set_shader_parameter(&"width_m", look.path_width * width_scale * width_scale)
	m.set_shader_parameter(&"taper", 0.55 if sweep else 0.45)
	m.set_shader_parameter(&"erode", profile[5])
	# A wake behind a limb or lash is thinner air than a blade's sweep.
	var body_share := 1.0 if sweep else 0.7
	m.set_shader_parameter(&"body_alpha", float(profile[1]) * body_share * (0.8 if level == 0 else 1.0))
	m.set_shader_parameter(&"edge_gain", float(profile[2]) * (1.0 if sweep else 0.72) * (0.85 if level == 0 else 1.0))
	m.set_shader_parameter(&"accent_gain", float(profile[3]) * (0.0 if level == 0 else 1.25 if level == 2 else 1.0))
	var body := look.color_secondary_body if ribbon.secondary else look.color_body
	if not ribbon.secondary and sweep:
		body = body.lerp(_edge.darkened(0.3), float(profile[6]))
	m.set_shader_parameter(&"body_color", body)
	m.set_shader_parameter(&"accent_color", look.color_secondary_accent if ribbon.secondary else look.color_accent)
	m.set_shader_parameter(&"edge_color", _edge.lerp(look.color_secondary_accent, 0.35) if ribbon.secondary else _edge)
	m.set_shader_parameter(&"seed", fposmod(float(_instance) * 0.381 + (0.5 if ribbon.secondary else 0.0), 1.0))

## A path wake starts behind where the limb was a frame ago, so even a two-frame jab has a length.
func _seed_wake(ribbon: Ribbon, tip: Vector3, delta: float, body_step: Vector3) -> void:
	var look := _style if _style != null else _default_style
	var back := (ribbon.at + body_step - tip).normalized() * look.path_reach
	if not back.is_zero_approx():
		ribbon.node.push(ribbon.at + back, ribbon.at + back, _clock - delta * 1.8)
	ribbon.node.push(ribbon.at, ribbon.at, _clock - delta * 0.9)

## One ribbon step. Returns true while it is drawn.
func _advance(ribbon: Ribbon, delta: float, body_step: Vector3) -> bool:
	if ribbon.tip == null or ribbon.base == null or not is_instance_valid(ribbon.tip) or not is_instance_valid(ribbon.base):
		ribbon.clear()
		return false
	var tip := ribbon.tip.global_position
	var sweep := _style == null or _style.mode == WeaponTrailStyle.Mode.BLADE
	var want := _window and ribbon.tip.is_visible_in_tree()
	if want and not sweep:
		# A lash or limb only leaves a wake while it really moves: in the world (a planted foot under a lunging body
		# does not) and relative to the body (a fist carried along by a dash does not).
		var step := tip - ribbon.at
		var moved := (step - body_step).length()
		want = moved < PATH_MAX_STEP_M and minf(step.length(), moved) / delta > PATH_MIN_SPEED
	if want and (not ribbon.emitting or ribbon.instance != _instance):
		_begin_stroke(ribbon)
		if not sweep:
			_seed_wake(ribbon, tip, delta, body_step)
	ribbon.emitting = want
	if want:
		var base := ribbon.base.global_position
		var edge := tip
		if sweep:
			edge = base + (tip - base) * (_style.reach if _style != null else _default_style.reach)
		ribbon.node.push(edge, base, _clock)
		ribbon.finish = 0.0
	else:
		ribbon.finish = minf(ribbon.finish + delta / FINISH_SECONDS, 1.0)
	ribbon.at = tip
	return ribbon.node.draw(_clock, ribbon.finish)
