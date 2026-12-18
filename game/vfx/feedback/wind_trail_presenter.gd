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
		var trail := _make_trail()
		add_child(trail)
		trails.append(trail)

func _make_trail() -> Trail3D:
	var trail := Trail3D.new()
	trail.emitting = false
	trail.limit_mode = Trail3D.LIMIT_MODE_LIFETIME
	trail.lifetime = tuning.lifetime
	trail.width = tuning.width
	trail.material_mode = MATERIAL_ADDITIVE
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Wind: it swells quickly behind the body and thins to nothing at the tail.
	var taper := Curve.new()
	taper.add_point(Vector2(0.0, 0.0))
	taper.add_point(Vector2(0.2, 1.0))
	taper.add_point(Vector2(1.0, 0.0))
	trail.width_curve = taper
	var fade := Gradient.new()
	fade.set_color(0, Color(tuning.tint.r, tuning.tint.g, tuning.tint.b, 0.0))
	fade.add_point(0.25, Color(tuning.tint.r, tuning.tint.g, tuning.tint.b, tuning.alpha))
	fade.set_color(fade.get_point_count() - 1, Color(tuning.tint.r, tuning.tint.g, tuning.tint.b, 0.0))
	trail.color_gradient = fade
	return trail

func _physics_process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var label := String(player.call("get_state_label")) if player.has_method("get_state_label") else ""
	var moving := label == "dodge" or label == DASH_LABEL
	if moving and not active:
		_begin()
	elif not moving and active:
		_end()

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
	var feet := body.global_position - Vector3(0.0, 0.9 if motor != null else 0.0, 0.0)
	for i in trails.size():
		var height := tuning.heights[i] if i < tuning.heights.size() else 1.0
		var side := tuning.sides[i] if i < tuning.sides.size() else 0.0
		trails[i].global_position = feet + Vector3(0.0, height, 0.0) + right * side
