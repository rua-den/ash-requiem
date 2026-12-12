class_name AshBodyPoise
extends Node
## Whole-body presentation of a rigged hero: a smooth turn and a lean. Presentation only: it reads the motor's facing and
## velocity and the player's state label, and writes nothing but the model's `visual` node transform.
##  * The motor turns the logical facing at a fixed rate (and snaps it for aimed attacks and dodges). The visual follows with
##    a rate limit and an ease, so the body never pops; the lag is capped (AshAnimTuning.TURN_MAX_LAG_DEG) and decays faster
##    during attacks, dodges and guards so the weapon always ends up pointing where the hit goes.
##  * While moving the body leans forward with speed and rolls into turns.
## The weapon rides the hand bone, so it follows the lagging body; hitboxes use the logical facing and are unaffected.

## Yaw of the visual relative to the logical facing (radians); 0 when settled.
var yaw_lag := 0.0
var lean_roll := 0.0
var lean_pitch := 0.0
var _model: Node3D
var _visual: Node3D
var _motor: Node3D
var _player: Node
var _last_yaw := 0.0
var _have_yaw := false
var _base_scale := Vector3.ONE
var _base_yaw := 0.0

func setup(model: Node3D, visual: Node3D, player: Node) -> void:
	_model = model
	_visual = visual
	_player = player
	_motor = player.get("motor") as Node3D if player != null else null
	_base_scale = visual.scale
	_base_yaw = visual.rotation.y
	process_priority = 999 # before the model mounts weapons on the hand bone (1000)

func _process(delta: float) -> void:
	step(delta)

## One presentation step (the smoke calls this by hand).
func step(delta: float) -> void:
	if _visual == null or _motor == null or not is_instance_valid(_motor) or delta <= 0.0:
		return
	var yaw := _motor.rotation.y
	if not _have_yaw:
		_last_yaw = yaw
		_have_yaw = true
	var d := wrapf(yaw - _last_yaw, -PI, PI)
	_last_yaw = yaw
	var rate := d / delta
	var label := String(_player.call("get_state_label")) if _player != null and is_instance_valid(_player) else "idle"
	var free := label == "idle" or label == "move"
	# The visual keeps its heading when the logical facing turns: the lag grows by the turn and shrinks at a limited rate.
	yaw_lag = clampf(yaw_lag - d, -deg_to_rad(AshAnimTuning.TURN_MAX_LAG_DEG), deg_to_rad(AshAnimTuning.TURN_MAX_LAG_DEG))
	var settle := deg_to_rad(AshAnimTuning.TURN_RATE_DEG if free else AshAnimTuning.TURN_SETTLE_RATE_DEG) * delta
	yaw_lag = move_toward(yaw_lag, 0.0, settle)
	yaw_lag *= exp(-AshAnimTuning.TURN_EASE * delta * (0.35 if free else 1.0))
	if label == "dead":
		yaw_lag = move_toward(yaw_lag, 0.0, deg_to_rad(AshAnimTuning.TURN_SETTLE_RATE_DEG) * delta)
	var vel := Vector3.ZERO
	var raw: Variant = _motor.get("velocity")
	if raw is Vector3:
		vel = raw
	var speed := Vector2(vel.x, vel.z).length()
	var roll_target := 0.0
	var pitch_target := 0.0
	if label == "move":
		roll_target = clampf(-rad_to_deg(rate) * AshAnimTuning.LEAN_ROLL, -AshAnimTuning.LEAN_ROLL_MAX, AshAnimTuning.LEAN_ROLL_MAX)
		pitch_target = minf(speed * AshAnimTuning.LEAN_PITCH, AshAnimTuning.LEAN_PITCH_MAX)
	var k := 1.0 - exp(-AshAnimTuning.LEAN_EASE * delta)
	lean_roll = lerpf(lean_roll, roll_target, k)
	lean_pitch = lerpf(lean_pitch, pitch_target, k)
	# glTF faces +Z; the visual carries the extra half turn. Yaw lag, then pitch about the side axis, then roll about forward.
	_visual.basis = Basis.from_euler(Vector3(lean_pitch, _base_yaw + yaw_lag, lean_roll), EULER_ORDER_YXZ).scaled(_base_scale)
