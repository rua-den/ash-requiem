class_name AshDamageNumber
extends Label3D
## Floating billboard damage number: rises and fades over LIFETIME seconds.
## Lining numerals (shared serif with lnum). Tiers: normal (white), big (orange, heavy/broken),
## crit (bonus hits: Nokori crit, shatter, issen -> largest, bold, pops in). Simultaneous hits
## fan out with a small random offset and stack upward so they never overlap into mush.

const LIFETIME := 0.6
const CRIT_LIFETIME := 0.85
const STACK_WINDOW_MS := 160
const STACK_STEP := 0.6
const STACK_MAX := 4
const STACK_ANCHOR_RADIUS := 1.35
const SCREEN_OFFSET := 0.72
static var _bold: FontVariation
static var _last_spawn_ms := -1000
static var _stack := 0
static var _last_anchor := Vector3.INF

var _age := 0.0
var _rise := 1.6
var _life := LIFETIME
var _pop := 0.0
var _drift := 0.0

static func number_font() -> Font:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = AshUiTheme.serif()
		_bold.variation_embolden = 0.45
		_bold.opentype_features = {"lnum": 1}
	return _bold

## crit = bonus hit (largest, bold, pop). big = heavy/broken hit.
static func spawn(parent: Node, pos: Vector3, amount: float, big := false, color := Color(0, 0, 0, 0), crit := false) -> AshDamageNumber:
	if parent == null or not is_instance_valid(parent) or not GameSettings.damage_numbers_enabled():
		return null
	var now := Time.get_ticks_msec()
	if now - _last_spawn_ms <= STACK_WINDOW_MS and _last_anchor.distance_to(pos) <= STACK_ANCHOR_RADIUS:
		_stack = mini(_stack + 1, STACK_MAX)
	else:
		_stack = 0
	_last_spawn_ms = now
	_last_anchor = pos
	var n := AshDamageNumber.new()
	n.text = str(int(round(amount)))
	n.font = number_font()
	n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	n.no_depth_test = true
	n.shaded = false
	n.double_sided = true
	n.fixed_size = false
	n.render_priority = 10
	n.outline_render_priority = 9
	n.font_size = 128 if crit else (96 if big else 64)
	n.pixel_size = 0.0125 if crit else (0.014 if big else 0.01)
	n.outline_size = 32 if crit else 24
	n.modulate = Color(1.0, 0.55, 0.1) if big else Color(1.0, 1.0, 1.0)
	if crit:
		n.modulate = Color(1.0, 0.82, 0.25)
	if color.a > 0.0:
		n.modulate = color
	n.outline_modulate = Color(0.1, 0.05, 0.0, 1.0)
	if crit:
		n._rise = 2.8
		n._life = CRIT_LIFETIME
		n._pop = 0.6
	elif big:
		n._rise = 2.4
	n._drift = randf_range(-0.22, 0.22)
	parent.add_child(n)
	# Offset in camera space so the number clears the enemy silhouette and health bar in
	# every accepted camera yaw. The bounded lateral offset keeps off-center targets on screen.
	var side := 1.0 if _stack % 2 == 0 else -1.0
	var off := _camera_offset(parent, side * (SCREEN_OFFSET + 0.18 * _stack), _stack * STACK_STEP)
	n.global_position = pos + off
	return n

static func _camera_offset(parent: Node, lateral: float, vertical: float) -> Vector3:
	var camera := parent.get_viewport().get_camera_3d() if parent.get_viewport() != null else null
	if camera == null:
		return Vector3(lateral, vertical, 0.0)
	var basis := camera.global_transform.basis
	return basis.x.normalized() * lateral + basis.y.normalized() * vertical

func _process(delta: float) -> void:
	_age += delta
	var k := clampf(_age / _life, 0.0, 1.0)
	position.y += _rise * delta * (1.0 - k * 0.6)
	position.x += _drift * delta
	if _pop > 0.0:
		scale = Vector3.ONE * (1.0 + _pop * maxf(0.0, 1.0 - _age / 0.18))
	var a := 1.0 - k * k
	modulate.a = a
	outline_modulate.a = a
	if k >= 1.0:
		queue_free()
