extends AshGrunt
## The repairer must reach his ally and finish a visible stamping stroke.
## Damage interrupts him. No healing and no rebuilding a permanently shed plate.
const RULES := preload("res://game/campaign/bragor/boss/forge_rules.tres")
const Armored := preload("res://game/campaign/bragor/boss/bragor.gd")
const TEMPO := preload("res://game/campaign/bragor/boss/riveter_tempo.tres")
var smith: Armored
var _label: Label3D
var _stamp: MeshInstance3D
var _clock := 0.0
var _lockout := 0.0
var repairs := 0
var _rhythm: AshBossRhythm
var _rest := 0.0

func _ready() -> void:
	tuning = tuning.duplicate()
	tuning.attack_damage *= TEMPO.damage_scale
	tuning.recovery_seconds = TEMPO.recovery_seconds
	super._ready()
	attack_telegraphed.connect(_hold_swing)
	_rhythm = AshBossRhythm.new(42)
	_stamp = MeshInstance3D.new()
	_stamp.name = "RivetHead"
	var box := BoxMesh.new()
	box.size = Vector3(0.65, 0.21, 0.26)
	_stamp.mesh = box
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color("#efbb7c")
	_stamp.material_override = bronze
	add_child(_stamp)
	_stamp.hide()
	_label = _look.make_label(self, "RIVETER", 58, 14, Color("#ffe4a3"), Color("#27181e"), 2.8)

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	smith = null
	_clock = 0.0
	_lockout = 0.0
	repairs = 0
	_rest = 0.0
	_rhythm = AshBossRhythm.new(42)

## A held swing: sometimes the stamp hangs before it falls.
func _hold_swing(_body: Node, _seconds: float) -> void:
	if _rhythm.chance(TEMPO.hold_chance):
		_extend_windup(_rhythm.ticks(TEMPO.hold_ticks.x, TEMPO.hold_ticks.y) / 60.0)

## The rolled rest replaces the director's fixed cooldown between this body's swings.
func _end_attack() -> void:
	var swung := _has_token and is_instance_valid(_director) and state == State.RECOVERY
	super._end_attack()
	if swung:
		_director.end_cooldown(self)
		_rest = _rhythm.ticks(TEMPO.rest_ticks.x, TEMPO.rest_ticks.y) / 60.0

func _locomotion(delta: float, dir: Vector3, dist: float) -> Vector3:
	_rest = maxf(0.0, _rest - delta)
	if state == State.CIRCLE and _rest > 0.0 and dist <= tuning.engage_range + 1.0:
		return Vector3(-dir.z, 0.0, dir.x) * _strafe_sign * tuning.circle_speed
	return super._locomotion(delta, dir, dist)

func _physics_process(delta: float) -> void:
	_lockout = maxf(0.0, _lockout - delta)
	if not is_instance_valid(smith) or smith.is_dead() or smith.plates_left <= 0 or state not in [State.APPROACH, State.CLOSE] or _lockout > 0.0:
		_cancel()
		super._physics_process(delta)
		return
	# Standard prologue still resolves received hits, stun and local hitstop on this branch.
	var step := _step_prologue(delta)
	if step < 0.0 or state not in [State.APPROACH, State.CLOSE] or _lockout > 0.0:
		_cancel()
		return
	var offset := smith.global_position - global_position
	offset.y = 0.0
	if _has_token:
		_end_attack()
	state = State.APPROACH
	_face(offset.normalized(), step)
	if offset.length() > RULES.repair_reach:
		_move_clamped(offset.normalized() * tuning.approach_speed * AshDifficulty.enemy_move_speed() * step)
		_cancel()
	elif smith.seam_open():
		_label.text = "RIVETING   ·   INTERRUPT"
		_clock += step
		_stamp.show()
		var toward := (smith.global_position - global_position).normalized()
		var stroke := AshDifficulty.windup(RULES.repair_seconds) # the repair's telegraph
		var phase := clampf(_clock / stroke, 0.0, 1.0)
		_stamp.global_position = global_position.lerp(smith.global_position, phase * 0.85) + Vector3.UP * (1.1 + sin(phase * PI) * 0.9)
		if not toward.is_zero_approx():
			_stamp.rotation.y = atan2(toward.x,toward.z)
		if _clock >= stroke:
			if smith.re_rivet():
				repairs += 1
				AshHitSpark.spawn(get_parent(), smith.global_position + Vector3.UP, Vector3.UP, Color("#ffb064"), 15, 5, 0.12)
			_cancel()
	else:
		_cancel()
	_apply_visuals()

func _cancel() -> void:
	_clock = 0.0
	if _stamp != null:
		_stamp.hide()
	if _label != null:
		_label.text = "RIVETER"

func _on_hit(event: Dictionary) -> void:
	if float(event.get("damage", 0.0)) > 0:
		_lockout = RULES.repair_interrupt_seconds
		_cancel()
	super._on_hit(event)
