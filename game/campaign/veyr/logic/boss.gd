extends "res://game/campaign/maps/varkhan.gd"
## Retains the Varkhan scene, rush, and bell ring. Every three close attacks
## he pins the blade and exposes the chest after a directed slam.

const SlamArc := preload("res://game/campaign/veyr/logic/slam_arc.gd")
const TUNING := preload("res://game/campaign/veyr/logic/combat_tuning.tres")
const SLAM := "veyr_slam"

var _arc: SlamArc
var _exposure: Label3D
var _close_attacks_started: int = 0

func _ready() -> void:
	_arc = SlamArc.new()
	_arc.name = "BladeFan"
	add_child(_arc)
	super._ready()
	_exposure = _look.make_label(self, "CHEST LOCK OPEN", 70, 15, Color("#FFDF8E"), Color("#321C18"), 3.0)
	_exposure.hide()

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	_close_attacks_started = 0
	if _arc != null:
		_arc.hide()
	if _exposure != null:
		_exposure.hide()

func _pick_kind(dist: float) -> void:
	if dist > LUNGE_MIN_DIST:
		_kind = "lunge"
	else:
		match _close_attacks_started % 3:
			0:
				_kind = SLAM
			1:
				_kind = "sweep"
			2:
				_kind = "combo"

func _begin_windup(kind: String) -> void:
	if kind != SLAM:
		if kind != "lunge":
			_close_attacks_started += 1
		super._begin_windup(kind)
		return
	var target: Variant = _player_position()
	var aim: Vector3 = _flat_strike_offset(target).normalized() if target is Vector3 else Vector3.ZERO
	if aim.is_zero_approx():
		aim = -global_transform.basis.z
	rotation.y = atan2(-aim.x, -aim.z)
	var safe_side: int = _arc.camera_left(aim) * (1 if _close_attacks_started % 2 == 0 else -1)
	_arc.arm(global_position, aim, TUNING.boss_slam_reach, safe_side)
	_close_attacks_started += 1
	_kind = SLAM
	last_kind = SLAM
	attacks_started += 1
	_windup_len = TUNING.boss_windup
	last_windup_seconds = _windup_len
	last_was_string = false
	last_was_punish = false
	state = State.WINDUP
	_timer = 0.0
	telegraph = _sweep_tele
	_update_telegraph(0.0)
	attack_telegraphed.emit(self, _windup_len)

func _attack_tag() -> String:
	return "combo_1" if _kind == SLAM else super._attack_tag()

func get_state_label() -> String:
	if _kind == SLAM and state in [State.WINDUP, State.ACTIVE]:
		return "blade_slam"
	return super.get_state_label()

func get_threat() -> Dictionary:
	var threat: Dictionary = super.get_threat()
	if _kind == SLAM and state == State.WINDUP:
		threat["unblockable"] = true
	return threat

func _face(dir: Vector3, delta: float) -> void:
	if _kind != SLAM or state != State.WINDUP:
		super._face(dir, delta)

func _begin_active(target: Variant, dist: float, dir: Vector3) -> void:
	if _kind != SLAM:
		super._begin_active(target, dist, dir)
		return
	state = State.ACTIVE
	_timer = 0.0
	_sweep_tele.set_strike()
	_arc.strike()
	last_attack_result = "miss"
	if target is Vector3 and _arc.can_strike(target):
		_strike_at(target, dist, TUNING.boss_slam_damage, TUNING.boss_slam_reach, -2.0, true)
	var fx := AshCombatFx.find(self)
	if fx != null:
		AshBossFx.slam(fx.pool, global_position, -global_transform.basis.z, TUNING.boss_slam_reach)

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
	return TUNING.boss_recovery if last_kind == SLAM else super._recovery_len()

func _apply_visuals() -> void:
	super._apply_visuals()
	if _exposure != null:
		_exposure.visible = _chest_exposed()

func adjust_campaign_hit(payload: Dictionary) -> Dictionary:
	return _arc.expose_hit(payload) if _chest_exposed() else payload

func _chest_exposed() -> bool:
	return state == State.RECOVERY and last_kind == SLAM
