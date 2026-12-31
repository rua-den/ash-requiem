class_name AshArrowTrail
extends Node3D
## Wake of a flying arrow plus the snap of air at the release, both drawn by the weapon trail shader. Presentation
## only: follows its arrow and lingers a moment after the arrow has stopped or is gone.

const WAKE_SECONDS := 0.15
const WAKE_WIDTH := 0.1
const SNAP_SECONDS := 0.13
const SNAP_POINTS := 9
## Half of the crescent's opening, radians.
const SNAP_HALF_ANGLE := 1.15
const SNAP_RADIUS := 0.34
const ASH := Color(0.66, 0.62, 0.56)
const IVORY := Color(0.95, 0.9, 0.8)
const GOLD := Color(0.98, 0.76, 0.4)
const EMBER := Color(0.88, 0.38, 0.1)

## 1 for a light shot, above it for a charged one (wider, longer, with an ember edge).
var glow := 1.0
var _arrow: Node3D
var _wake := AshTrailRibbon.new()
var _snap := AshTrailRibbon.new()
var _clock := 0.0
var _idle := 0.0
var _started := false

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	add_child(_wake)
	add_child(_snap)

func bind(arrow: Node3D) -> void:
	_arrow = arrow

func _process(delta: float) -> void:
	_clock += delta
	var here := Vector3.ZERO
	var flying := false
	if _arrow != null and is_instance_valid(_arrow):
		here = _arrow.global_position
		if not _started:
			_begin(here, -_arrow.global_basis.z)
		var before := _wake.dist
		_wake.push(here, here, _clock)
		flying = _wake.dist > before
	_idle = 0.0 if flying else _idle + delta
	var drawn := _wake.draw(_clock, clampf(_idle / 0.06, 0.0, 1.0))
	drawn = _snap.draw(_clock, clampf((_clock - 0.03) / 0.07, 0.0, 1.0)) or drawn
	if not drawn and _idle > WAKE_SECONDS and (_arrow == null or not is_instance_valid(_arrow)):
		queue_free()

func _begin(origin: Vector3, forward: Vector3) -> void:
	_started = true
	var strength := clampf(glow - 1.0, 0.0, 1.0)
	var charged := glow > 1.01
	_wake.begin(WAKE_SECONDS * (1.0 + 0.7 * strength))
	_look(_wake, WAKE_WIDTH * (1.0 + 1.2 * strength), 0.6, GOLD if charged else IVORY, 0.55 if charged else 0.0)
	_snap.begin(SNAP_SECONDS)
	_look(_snap, 0.09 + 0.08 * strength, 0.2, GOLD if charged else IVORY, 0.4 if charged else 0.0)
	var flat := Vector3(forward.x, 0.0, forward.z)
	flat = flat.normalized() if flat.length_squared() > 0.0001 else Vector3.FORWARD
	var radius := SNAP_RADIUS * (1.0 + 0.6 * strength)
	# A crescent ahead of the bow, swept from one side to the other within a few milliseconds.
	for i in SNAP_POINTS:
		var k := float(i) / float(SNAP_POINTS - 1)
		var point := origin + flat.rotated(Vector3.UP, lerpf(-SNAP_HALF_ANGLE, SNAP_HALF_ANGLE, k)) * radius
		_snap.push(point, point, _clock + lerpf(-0.02, 0.0, k))

func _look(ribbon: AshTrailRibbon, width: float, taper: float, edge: Color, accent: float) -> void:
	var m := ribbon.material
	m.set_shader_parameter(&"path_mode", 1)
	m.set_shader_parameter(&"width_m", width)
	m.set_shader_parameter(&"taper", taper)
	m.set_shader_parameter(&"erode", 0.9)
	m.set_shader_parameter(&"body_color", ASH)
	m.set_shader_parameter(&"body_alpha", 0.6)
	m.set_shader_parameter(&"edge_color", edge)
	m.set_shader_parameter(&"edge_gain", 0.95)
	m.set_shader_parameter(&"accent_color", EMBER)
	m.set_shader_parameter(&"accent_gain", accent if GameSettings.effects_level() > 0 else 0.0)
	m.set_shader_parameter(&"seed", fposmod(float(get_instance_id()) * 0.0137, 1.0))
