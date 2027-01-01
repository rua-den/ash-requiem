class_name AshArrowTrail
extends Node3D
## Only BowArrow calls AshArrowVisual.attach(); campaign arrows and the nocked
## arrow use its model alone. Wake and release crescent are presentation only.

const WAKE_SECONDS: float = 0.15
const WAKE_WIDTH: float = 0.10
const SNAP_SECONDS: float = 0.13
const SNAP_POINTS: int = 9
const SNAP_HALF_ANGLE: float = 1.15
const SNAP_RADIUS: float = 0.34
const ASH := Color(0.66, 0.62, 0.56)
const IVORY := Color(0.95, 0.9, 0.8)
const GOLD := Color(0.98, 0.76, 0.4)
const EMBER := Color(0.88, 0.38, 0.1)

var glow: float = 1.0
var _arrow: Node3D
var _wake: AshTrailRibbon
var _snap: AshTrailRibbon
var _clock: float = 0.0
var _idle: float = 0.0
var _started: bool = false

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_wake = AshTrailRibbon.new()
	_wake.name = "Wake"
	add_child(_wake)
	_snap = AshTrailRibbon.new()
	_snap.name = "Snap"
	add_child(_snap)

func bind(arrow: Node3D) -> void:
	_arrow = arrow

func _process(delta: float) -> void:
	if not is_instance_valid(_arrow):
		queue_free()
		return
	# A projectile can already have flown several physics steps before this
	# render callback. Never infer the release location from that later pose.
	if not _started:
		return
	_clock += delta
	# Follow the arrow as it is drawn. Its global_position only changes on a simulation tick, so above 60 FPS the
	# wake's head would sit ahead of the shaft by a different amount each frame.
	var here: Vector3 = _arrow.get_global_transform_interpolated().origin
	var moved: bool = false
	# A stuck arrow is still drawn closing the last step into what it hit; after that it stops adding samples by itself.
	var arrow: BowArrow = _arrow as BowArrow
	if arrow != null and (arrow.state == BowArrow.State.FLYING or arrow.state == BowArrow.State.STUCK):
		var before: float = _wake.dist
		_wake.push(here, here, _clock)
		moved = _wake.dist > before
	_idle = 0.0 if moved else _idle + delta
	_wake.draw(_clock, clampf(_idle / 0.06, 0.0, 1.0))
	_snap.draw(_clock, clampf((_clock - 0.03) / 0.07, 0.0, 1.0))

## Launch is captured synchronously after the arrow's spawn transform.
## Every projectile has a wake; only the first arrow owns the release crescent.
func begin_launch(origin: Vector3, forward: Vector3, show_release: bool) -> void:
	if _started:
		return
	_started = true
	var strength: float = clampf(glow - 1.0, 0.0, 1.0)
	var charged: bool = glow > 1.01
	_wake.begin(WAKE_SECONDS * (1.0 + 0.7 * strength))
	_look(_wake, WAKE_WIDTH * (1.0 + 1.2 * strength), 0.6, GOLD if charged else IVORY, 0.55 if charged else 0.0)
	if not show_release:
		return
	_snap.begin(SNAP_SECONDS)
	_look(_snap, 0.09 + 0.08 * strength, 0.2, GOLD if charged else IVORY, 0.4 if charged else 0.0)
	var flat := Vector3(forward.x, 0.0, forward.z)
	flat = flat.normalized() if flat.length_squared() > 0.0001 else Vector3.FORWARD
	var radius: float = SNAP_RADIUS * (1.0 + 0.6 * strength)
	# Fixed arc and sample ages, no gameplay RNG. Seed the ring at actual projectile release.
	# A deliberate small time spread retains all the samples even on the first render frame.
	for i: int in range(SNAP_POINTS):
		var k: float = float(i) / float(SNAP_POINTS - 1)
		var point: Vector3 = origin + flat.rotated(Vector3.UP, lerpf(-SNAP_HALF_ANGLE, SNAP_HALF_ANGLE, k)) * radius
		_snap.push(point, point, _clock + lerpf(-0.06, 0.0, k))

func _look(ribbon: AshTrailRibbon, width: float, taper: float, edge: Color, accent: float) -> void:
	var m: ShaderMaterial = ribbon.material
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
	# Only this per-instance visual seed; no global combat RNG use.
	m.set_shader_parameter(&"seed", fposmod(float(get_instance_id()) * 0.0137, 1.0))
