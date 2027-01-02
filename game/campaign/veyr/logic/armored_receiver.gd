extends HitReceiver
## Adapts the existing hit receipt before health changes. The owner keeps all
## state, and the shield's accepted zero-damage contact still deduplicates hits.

const LIGHT_RECOIL := 1
const HEAVY_RECOIL := 2
const BREAK_RECOIL := 3
const RECOIL_SECONDS: Array[float] = [0.0, 0.10, 0.16, 0.26]
const RECOIL_METERS: Array[float] = [0.0, 0.07, 0.16, 0.25]
const RECOIL_RADIANS: Array[float] = [0.0, 0.045, 0.11, 0.19]

var _host: AshElite
var _body: Node3D
var _rest_position: Vector3
var _rest_rotation: Vector3
var _direction: Vector3
var _recoil: int = 0
var _recoil_left: float = 0.0
var _was_staggered: bool = false

func enable_body_recoil() -> void:
	_host = get_parent() as AshElite
	_body = _host.get_node("Body") as Node3D
	_rest_position = _body.position
	_rest_rotation = _body.rotation
	_host.hit_taken.connect(_on_body_hit)
	_host.died.connect(_on_body_death)

func reset_health() -> void:
	super.reset_health()
	_was_staggered = false
	_clear_recoil()

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _body == null or not _host.alive:
		return
	if _recoil > 0 and not is_feedback_held():
		_recoil_left = maxf(_recoil_left - delta, 0.0)
		if _recoil_left == 0.0:
			_clear_recoil()
		else:
			_apply_recoil()
	if _fresh_stagger():
		_start_recoil(BREAK_RECOIL, Vector3.ZERO)

func _on_body_hit(_enemy: Node, event: Dictionary) -> void:
	var style: String = event.get("style_event", "")
	if event.get("shield_blocked", false) or EnemyStatus.is_status_damage(style) or health <= 0.0:
		return
	var strike: Vector3 = event.get("latched_direction", Vector3.ZERO)
	if _fresh_stagger():
		_start_recoil(BREAK_RECOIL, strike)
		return
	var heavy := style.contains("heavy") or style.contains("dash_attack") or AshEnemyBodyPresenter.emphasizes_hit(style, false)
	_start_recoil(HEAVY_RECOIL if heavy else LIGHT_RECOIL, strike)

func _fresh_stagger() -> bool:
	var staggered := _host.state == AshGrunt.State.STAGGER
	var fresh := staggered and not _was_staggered
	_was_staggered = staggered
	return fresh

func _start_recoil(strength: int, strike: Vector3) -> void:
	if strength < _recoil:
		return
	var local := _host.global_basis.inverse() * strike
	local.y = 0.0
	_direction = local.normalized() if not local.is_zero_approx() else Vector3.BACK
	_recoil = strength
	_recoil_left = RECOIL_SECONDS[strength]
	_apply_recoil()

func _apply_recoil() -> void:
	var remaining := _recoil_left / RECOIL_SECONDS[_recoil]
	var weight := remaining * remaining
	_body.position = _rest_position + _direction * (RECOIL_METERS[_recoil] * weight)
	var tilt := Basis(Vector3.UP.cross(_direction), RECOIL_RADIANS[_recoil] * weight)
	_body.rotation = (tilt * Basis.from_euler(_rest_rotation)).get_euler()

func _on_body_death(_enemy: Node) -> void:
	_clear_recoil()

func _clear_recoil() -> void:
	if _recoil == 0:
		return
	_recoil = 0
	_recoil_left = 0.0
	_body.position = _rest_position
	_body.rotation = _rest_rotation

func apply_damage(payload: Dictionary) -> Dictionary:
	var damage: float = float(payload.get("damage", 0.0))
	if not is_finite(damage) or damage < 0.0:
		return super.apply_damage(payload)
	var owner: Node = get_parent()
	return super.apply_damage(owner.adjust_campaign_hit(payload))
