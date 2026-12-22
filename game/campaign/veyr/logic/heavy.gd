extends AshElite

const SlamArc := preload("res://game/campaign/veyr/logic/slam_arc.gd")
const TUNING := preload("res://game/campaign/veyr/logic/combat_tuning.tres")
const BAR_Y := 3.9

var _arc: SlamArc
var _exposure: Label3D

func _ready() -> void:
	_arc = SlamArc.new()
	_arc.name = "HammerFan"
	add_child(_arc)
	super._ready()
	_look.bar.position.y = BAR_Y
	_exposure = _look.make_label(self, "CHEST LOCK OPEN", 60, 14, Color("#FFDF8E"), Color("#321C18"), 2.8)
	_exposure.hide()

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	if _arc != null:
		_arc.hide()
	if _exposure != null:
		_exposure.hide()

func _approach(_delta: float, dir: Vector3, dist: float) -> Vector3:
	if dist > TUNING.heavy_slam_start:
		return dir * WALK_SPEED
	if _director == null or _director.request_token(self):
		_has_token = _director != null
		state = State.CLOSE
	return Vector3.ZERO

func _close(_delta: float, dir: Vector3, dist: float) -> Vector3:
	if dist > TUNING.heavy_slam_start:
		_end_attack()
		state = State.APPROACH
	else:
		var aim: Vector3 = dir if not dir.is_zero_approx() else -global_transform.basis.z
		_start_slam(aim)
	return Vector3.ZERO

func _start_slam(aim: Vector3) -> void:
	rotation.y = atan2(-aim.x, -aim.z)
	var safe_side: int = _arc.camera_left(aim) * (1 if attacks_started % 2 == 0 else -1)
	_arc.arm(global_position, aim, TUNING.heavy_slam_reach, safe_side)
	_kind = "sweep"
	last_kind = _kind
	attacks_started += 1
	_windup_len = TUNING.heavy_windup
	last_windup_seconds = _windup_len
	state = State.WINDUP
	_timer = 0.0
	telegraph = _sweep_tele
	_update_telegraph(0.0)
	attack_telegraphed.emit(self, _windup_len)

func _attack_tag() -> String:
	return "combo_1"

func _begin_active(target: Variant, dist: float, _dir: Vector3) -> void:
	state = State.ACTIVE
	_timer = 0.0
	_sweep_tele.set_strike()
	_arc.strike()
	last_attack_result = "miss"
	if target is Vector3 and _arc.can_strike(target):
		_strike_at(target, dist, TUNING.heavy_slam_damage, TUNING.heavy_slam_reach, -2.0, true)

func _finish_active() -> void:
	super._finish_active()
	_arc.hide()

func _end_attack() -> void:
	super._end_attack()
	if _arc != null:
		_arc.hide()
	if _exposure != null:
		_exposure.hide()

func _recovery_len() -> float:
	return TUNING.heavy_recovery

func _apply_visuals() -> void:
	super._apply_visuals()
	if _exposure != null:
		_exposure.visible = state == State.RECOVERY

func adjust_campaign_hit(payload: Dictionary) -> Dictionary:
	return _arc.expose_hit(payload) if state == State.RECOVERY else payload
