class_name AshEnemyBar
extends Node3D
## Billboard enemy bars (HP with damage-lag chip segment, optional posture row below).
## Each row is one unshaded quad using ash_bar.gdshader (billboards itself, ignores depth).
## Lives outside "Body" so the body material override never touches it.

const BAR_SHADER := preload("res://game/vfx/shaders/ash_bar.gdshader")
const LAYOUT_GROUP: StringName = &"ash_enemy_bars"
const IDLE_HIDE_SECONDS := 3.0
const FADE_SPEED := 4.0
const CHIP_DELAY := 0.35
const CHIP_SPEED := 0.6
const HP_COLOR := Color(0.78, 0.06, 0.1)
const POSTURE_COLOR := Color(1.0, 0.72, 0.16)
const POSTURE_FLASH_AT := 0.8

var always_visible := false
var _hp_mat: ShaderMaterial
var _posture_mat: ShaderMaterial
var _hp_ratio := 1.0
var _chip := 1.0
var _chip_hold := 0.0
var _posture_ratio := 0.0
var _broken := false
var _shown := false
var _idle := 0.0
var _alpha := 0.0
var _dead := false
var _clock := 0.0
var _rows: Array[MeshInstance3D] = []

## width/height in metres. with_posture adds the ember-gold posture row beneath the HP row.
func configure(width: float, height: float, p_always_visible: bool, with_posture: bool) -> void:
	always_visible = p_always_visible
	add_to_group(LAYOUT_GROUP)
	_hp_mat = _add_row(width, height, 0.0, HP_COLOR)
	if with_posture:
		_posture_mat = _add_row(width * 0.86, height * 0.8, -(height * 0.5 + height * 0.8 * 0.5 + 0.03), POSTURE_COLOR)
		_sp(_posture_mat, "fill", 0.0)
		_sp(_posture_mat, "chip", 0.0)
	_alpha = 1.0 if always_visible else 0.0
	_shown = always_visible
	_push()

func _add_row(width: float, height: float, y: float, color: Color) -> ShaderMaterial:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(width, height)
	mi.mesh = q
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = BAR_SHADER
	m.render_priority = 20
	m.set_shader_parameter("aspect", width / height)
	m.set_shader_parameter("fill_color", color)
	mi.material_override = m
	add_child(mi)
	_rows.append(mi)
	return m

## Reserve both rows in the billboard plane even if a hit has yet to reveal them.
func append_layout_bounds(bounds: Array[Rect2], right: Vector3, up: Vector3) -> void:
	var host := get_parent() as Node3D
	if _dead or (host != null and (not host.is_visible_in_tree() or host.is_queued_for_deletion())):
		return
	for row: MeshInstance3D in _rows:
		var center := Vector2(row.global_position.dot(right), row.global_position.dot(up))
		var size: Vector2 = (row.mesh as QuadMesh).size
		bounds.append(Rect2(center - size * 0.5, size))

static func _sp(m: ShaderMaterial, key: StringName, v: Variant) -> void:
	m.set_shader_parameter(key, v)

## Ratio 0..1. Call after every hit; reveals grunt bars and restarts the idle fade timer.
func set_health(ratio: float, from_damage := true) -> void:
	var r := clampf(ratio, 0.0, 1.0)
	if from_damage and r < _hp_ratio:
		_chip_hold = CHIP_DELAY
		_shown = true
		_idle = 0.0
	_hp_ratio = r
	_chip = maxf(_chip, _hp_ratio)

func set_posture(ratio: float, broken: bool) -> void:
	_posture_ratio = clampf(ratio, 0.0, 1.0)
	_broken = broken

## Back to the freshly configured look (full HP, hidden unless always_visible) for a recycled enemy.
func reset() -> void:
	_dead = false
	_hp_ratio = 1.0
	_chip = 1.0
	_chip_hold = 0.0
	_posture_ratio = 0.0
	_broken = false
	_idle = 0.0
	_shown = always_visible
	_alpha = 1.0 if always_visible else 0.0
	_push()

func set_dead() -> void:
	_dead = true

func is_shown() -> bool:
	return _alpha > 0.01 and not _dead

func get_alpha() -> float:
	return _alpha

func _process(delta: float) -> void:
	_clock += delta
	if _chip_hold > 0.0:
		_chip_hold -= delta
	elif _chip > _hp_ratio:
		_chip = maxf(_hp_ratio, _chip - CHIP_SPEED * delta)
	var target := 0.0
	if not _dead:
		if always_visible:
			target = 1.0
		elif _shown:
			_idle += delta
			target = 1.0 if _idle < IDLE_HIDE_SECONDS else 0.0
	_alpha = move_toward(_alpha, target, FADE_SPEED * delta)
	_push()

func _push() -> void:
	if _hp_mat == null:
		return
	visible = _alpha > 0.005
	_sp(_hp_mat, &"fill", _hp_ratio)
	_sp(_hp_mat, &"chip", _chip)
	_sp(_hp_mat, &"alpha", _alpha)
	if _posture_mat != null:
		var f := _posture_ratio
		_sp(_posture_mat, &"fill", f)
		_sp(_posture_mat, &"chip", f)
		_sp(_posture_mat, &"alpha", _alpha)
		var pulse := 0.5 + 0.5 * sin(_clock * 14.0)
		var flash := 0.0
		var glow := 0.0
		var col := POSTURE_COLOR
		if _broken:
			glow = 0.6 + 0.4 * pulse
			flash = 0.7 + 0.3 * pulse
			col = Color(1.0, 0.92, 0.55)
		elif f >= POSTURE_FLASH_AT:
			flash = pulse
			glow = 0.35 * pulse
		_sp(_posture_mat, &"fill_color", col)
		_sp(_posture_mat, &"flash", flash)
		_sp(_posture_mat, &"glow", glow)
