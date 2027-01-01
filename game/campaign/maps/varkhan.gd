extends AshElite
## A campaign-only Elite variant. Its scene is a separate pool key; the Lab's elites are untouched.
const KIT := preload("res://game/campaign/maps/map_two_boss.gd")
const BEAT := preload("res://game/campaign/veyr/logic/combat_tuning.tres")
const RHYTHM_SALT := 0x7A2B
const BELL_RADIUS := 4.05
const EDGE_REACH := 3.12
const CHARGE_REACH := 2.65
var nameplate: Label3D
var _rhythm: AshBossRhythm
var _gap_roll: float = 0.0 ## seconds added to this attack's recovery

func _ready() -> void:
	super._ready()
	nameplate = KIT.make_nameplate(self)
	_look.bar.position.y = 4.45
	_look.stagger_label.position.y = 2.85
	_look.armor_label.position.y = 3.05
	KIT.configure(self)

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	_rhythm = null # a retry of a seeded run rolls the same fight
	_gap_roll = 0.0
	if nameplate != null:
		nameplate.show()

func _dice() -> AshBossRhythm:
	if _rhythm == null:
		_rhythm = AshBossRhythm.new(RHYTHM_SALT)
	return _rhythm

func _close_kinds() -> Array:
	return ["sweep", "combo"]

func _pick_kind(dist: float) -> void:
	# At range, close with a rush. Up close, three-cut pressure and an avoidable bell sweep in no set order.
	if dist > LUNGE_MIN_DIST:
		_kind = "lunge"
	else:
		_kind = _dice().pick(_close_kinds())

func _approach(delta: float, dir: Vector3, dist: float) -> Vector3:
	if dist <= 3.2:
		_patience += delta * (1.0 / BEAT.varkhan_gap_scale - 1.0)
	return super._approach(delta, dir, dist)

func _begin_windup(kind: String) -> void:
	super._begin_windup(kind)
	# The opening cut only wavers; the string's held beat is its third cut.
	_roll_beat(kind != "combo")

## Stretches the windup that just began and rolls the gap that will follow it.
func _roll_beat(may_delay: bool) -> void:
	_gap_roll = _dice().ticks(-BEAT.varkhan_gap_jitter_ticks, BEAT.varkhan_gap_jitter_ticks) / 60.0
	_hold_windup(_dice().ticks(0, BEAT.varkhan_windup_jitter_ticks))
	if may_delay:
		_maybe_delay()

func _maybe_delay() -> void:
	if _dice().chance(BEAT.varkhan_delay_chance):
		_hold_windup(_dice().ticks(BEAT.varkhan_delay_min_ticks, BEAT.varkhan_delay_max_ticks))

func _hold_windup(ticks: int) -> void:
	_windup_len += ticks / 60.0
	last_windup_seconds = _windup_len

func _physics_process(delta: float) -> void:
	var was: State = state
	super._physics_process(delta)
	if was == State.LINK and state == State.WINDUP and _combo_idx == COMBO_HITS:
		_maybe_delay()
	elif was == State.RECOVERY and state == State.APPROACH:
		_patience = _dice().ticks(-BEAT.varkhan_gap_jitter_ticks, BEAT.varkhan_gap_jitter_ticks) / 60.0

## Sometimes the third cut rolls straight into the bell sweep, with its own full tell.
func _finish_active() -> void:
	if _kind != "combo" or _combo_idx < COMBO_HITS or not _dice().chance(BEAT.varkhan_followup_chance):
		super._finish_active()
		return
	_cone_tele.visible = false
	_begin_windup("sweep")
	_windup_len += BEAT.varkhan_followup_windup - SWEEP_WINDUP
	last_windup_seconds = _windup_len

func _strike_at(target: Variant, dist: float, dmg: float, reach: float, cone_dot: float, unblockable: bool) -> void:
	var actual := reach
	match _kind:
		"sweep":
			actual = BELL_RADIUS
		"combo":
			actual = EDGE_REACH
		"lunge":
			actual = CHARGE_REACH
	super._strike_at(target, dist, dmg * BEAT.varkhan_damage_multiplier, actual, cone_dot, unblockable)

func _recovery_len() -> float:
	# The long recovery after the bell sweep is a deliberate single-weapon punish window.
	return _gap(1.65 if last_kind == "sweep" else super._recovery_len() + 0.10)

func _gap(base: float) -> float:
	return base * BEAT.varkhan_gap_scale + _gap_roll

# ---- what a landed blow looks like (presentation, after the strike has resolved) --

func _begin_active(target: Variant, dist: float, dir: Vector3) -> void:
	super._begin_active(target, dist, dir)
	var fx := AshCombatFx.find(self)
	if fx == null or _kind == "lunge":
		return
	var forward := -global_transform.basis.z
	if _kind == "sweep":
		AshBossFx.bell(fx.pool, global_position, BELL_RADIUS)
	else:
		AshBossFx.cleave(fx.pool, global_position + forward * 1.9, forward, _combo_idx >= COMBO_HITS)

func _tick_active(delta: float, target: Variant, dist: float) -> Vector3:
	var rushing := _kind == "lunge" and not _lunge_hit_done
	var move := super._tick_active(delta, target, dist)
	var fx := AshCombatFx.find(self)
	if rushing and _lunge_hit_done and fx != null:
		AshBossFx.charge(fx.pool, global_position + _lunge_dir * 1.4, _lunge_dir)
	return move


func _die() -> void:
	if nameplate != null:
		nameplate.hide()
	super._die()
