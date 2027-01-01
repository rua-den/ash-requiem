class_name AshWindTrailPresenter
extends Node
## Presentation only: thin wind streaks behind the body on every dodge and dash attack, built on Godot 4.8's
## native Trail3D (a few ribbon meshes, no skeleton copies and no per-frame allocation). Polls the player's
## state label (no combat writes). Usage: add as a child and call bind(player).

const TUNING_PATH := "res://game/vfx/feedback/wind_trail_tuning.tres"
const DASH_LABEL := "attack:dash_attack"
## Trail3D.material_mode: 0 default, 1 default additive, 2 custom.
const MATERIAL_ADDITIVE := 1

var tuning: AshWindTrailTuning
var player: Node3D
var trails: Array[Trail3D] = []
## True while the streaks are being drawn (read by tests).
var active := false
## Dodges and dashes that started a trail since bind (read by tests).
var started_total := 0

func _init() -> void:
	tuning = load(TUNING_PATH) as AshWindTrailTuning
	if tuning == null:
		tuning = AshWindTrailTuning.new()

func bind(p_player: Node3D) -> void:
	player = p_player
	for trail in trails:
		trail.queue_free()
	trails.clear()
	for i in tuning.trail_count:
		for layer in _layer_count():
			var trail := _make_trail(i, layer)
			add_child(trail)
			trails.append(trail)

func _layer_count() -> int:
	return maxi(mini(tuning.layer_widths.size(), tuning.layer_alphas.size()), 1)

func _make_trail(index: int, layer: int) -> Trail3D:
	var trail := Trail3D.new()
	trail.emitting = false
	# The streak is placed by hand every drawn frame. Interpolated, its first samples lie on the way from wherever it
	# last stood (the world origin at first), which showed as a bar across the tails.
	trail.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	trail.limit_mode = Trail3D.LIMIT_MODE_LIFETIME
	trail.lifetime = tuning.lifetime * (tuning.lifetime_scales[index] if index < tuning.lifetime_scales.size() else 1.0)
	var layer_width: float = tuning.layer_widths[layer] if layer < tuning.layer_widths.size() else 1.0
	trail.width = tuning.width * (tuning.width_scales[index] if index < tuning.width_scales.size() else 1.0) * layer_width
	trail.material_mode = MATERIAL_ADDITIVE
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Wind: it swells quickly behind the body and thins to nothing at the tail.
	var taper := Curve.new()
	taper.add_point(Vector2(0.0, 0.0))
	taper.add_point(Vector2(0.12, 1.0))
	taper.add_point(Vector2(0.55, 0.7))
	taper.add_point(Vector2(1.0, 0.0))
	trail.width_curve = taper
	var peak: float = tuning.alpha * (tuning.layer_alphas[layer] if layer < tuning.layer_alphas.size() else 1.0)
	var fade := Gradient.new()
	fade.set_color(0, Color(tuning.tint.r, tuning.tint.g, tuning.tint.b, 0.0))
	fade.add_point(0.25, Color(tuning.tint.r, tuning.tint.g, tuning.tint.b, peak))
	fade.set_color(fade.get_point_count() - 1, Color(tuning.tint.r, tuning.tint.g, tuning.tint.b, 0.0))
	trail.color_gradient = fade
	return trail

func _physics_process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var label := String(player.call("get_state_label")) if player.has_method("get_state_label") else ""
	var moving := label == "dodge" or label == _dash_label()
	if moving and not active:
		_begin()
	elif not moving and active:
		_end()

## The equipped weapon's dash attack, unless its rig animates the attack itself (bow: a shot, no blade or limb path).
func _dash_label() -> String:
	var weapon: WeaponDef = player.call("active_weapon") as WeaponDef if player.has_method("active_weapon") else null
	if weapon == null:
		return DASH_LABEL
	return "" if weapon.rig_drives_attack else "attack:" + String(weapon.dash_action_id)

func _process(_delta: float) -> void:
	if active:
		_follow()

## Pure-presentation trigger, also callable directly by tests.
func _begin() -> void:
	active = true
	started_total += 1
	_follow()
	for trail in trails:
		trail.emitting = true

func _end() -> void:
	active = false
	for trail in trails:
		trail.emitting = false # the live segments fade out on their own

func _follow() -> void:
	if player == null or not is_instance_valid(player):
		return
	var motor := player.get_node_or_null("Motor") as Node3D
	var body: Node3D = motor if motor != null else player
	var forward := -body.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized() if forward.length_squared() > 0.0001 else Vector3.FORWARD
	var right := forward.cross(Vector3.UP)
	# The body as it is drawn, not as the last tick left it.
	var feet := body.get_global_transform_interpolated().origin - Vector3(0.0, 0.9 if motor != null else 0.0, 0.0)
	var layers := _layer_count()
	for i in trails.size():
		var streak := i / layers
		var height := tuning.heights[streak] if streak < tuning.heights.size() else 1.0
		var side := tuning.sides[streak] if streak < tuning.sides.size() else 0.0
		trails[i].global_position = feet + Vector3(0.0, height, 0.0) + right * side
