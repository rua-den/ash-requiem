extends "res://game/campaign/bragor/boss/tempo_elite.gd"
## Damage travels through the normal hit receiver and receipt. Plates may react only to
## accepted hits, one plate per opening. Its final state emits subdued, not an arena kill.
signal subdued(body: Node3D)
signal plate_broken(remaining: int)
signal hammer_pinned

const RULES := preload("res://game/campaign/bragor/boss/forge_rules.tres")
const TEMPO := preload("res://game/campaign/bragor/boss/bragor_tempo.tres")
const Look := preload("res://game/campaign/bragor/art/bragor_look.gd")
const Arc := preload("res://game/campaign/veyr/logic/slam_arc.gd")
@export var smith_name := "BRAGOR"
@export var starting_plates := 3
@export var is_lord := true
var _arc: Arc
var plates_left := 3
var dents := 0
var yielded := false
var _spent := false
var _was_open := false
var _chain_secured := false
var _chain_wait := 0.0
var anvil_point := Vector3.INF
var _pinned := false
var chain: Node3D
var _caption: Label3D

func _ready() -> void:
	plates_left = starting_plates
	_arc = Arc.new()
	_arc.name = "HammerStampFan"
	_arc.forge_embers = true
	add_child(_arc)
	# The lord alone presses; the apprentice in the workshop keeps the plain lesson.
	if is_lord:
		tempo = TEMPO
		rhythm_salt = 41
	super._ready()
	chain = Node3D.new()
	chain.name = "HammerChain"
	chain.position = Vector3(0.75, 1.5, 0.2)
	add_child(chain)
	_caption = _look.make_label(self, "", 70, 18, Color("#ffd9a4"), Color("#201822"), 4.3)
	if is_lord:
		Look.dress(self)
	_show_plates()

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	plates_left = starting_plates
	dents = 0
	yielded = false
	_spent = false
	_was_open = false
	_chain_secured = false
	_pinned = false
	_chain_wait = 0.0
	anvil_point = Vector3.INF
	if _arc != null:
		_arc.hide()
	_show_plates()

func _show_plates() -> void:
	if is_lord and _caption != null:
		Look.plates(self, plates_left)
		Look.opening(self, seam_open())
	if _caption != null:
		_caption.text = "%s   ·   %d / %d" % [smith_name, plates_left, starting_plates] if plates_left > 0 else smith_name + "   ·   EXPOSED"

func seam_open() -> bool:
	return not _spent and plates_left > 0 and state in [State.RECOVERY, State.STAGGER] and not yielded

func _close_attacks() -> Array:
	return ["sweep", "combo"]

func _pick_kind(dist: float) -> void:
	if tempo != null or dist > LUNGE_MIN_DIST:
		super._pick_kind(dist)
	else:
		_kind = "sweep" if attacks_started % 2 == 0 else "combo"

## Re-seat the loosened current plate only. A broken plate can never be restored.
func re_rivet() -> bool:
	if not seam_open():
		return false
	dents = 0
	_spent = true
	_show_plates()
	return true

func chain_available() -> bool:
	return state == State.WINDUP and _kind == "sweep" and _timer >= _windup_len * RULES.chain_cue_start \
		and _chain_wait <= 0.0 and not yielded and not _chain_secured and plates_left > 0

## Interrupt only the telegraphed hammer swing. A pull does no HP or plate damage,
## never repositions Bragor and never resets the next plate during this opening.
func catch_chain() -> bool:
	if not chain_available():
		return false
	_chain_secured = true
	_chain_wait = RULES.chain_recovery_seconds
	_end_attack()
	state = State.RECOVERY
	_timer = 0.0
	return true

func _physics_process(delta: float) -> void:
	_chain_wait = maxf(_chain_wait - delta, 0.0)
	super._physics_process(delta)

func _begin_windup(kind: String) -> void:
	# The closing shell loses unfinished dents; plates already shed never return.
	dents = 0
	_spent = false
	_chain_secured = false
	_pinned = false
	super._begin_windup(kind)
	if kind == "sweep":
		var target: Variant = _player_position()
		var aim: Vector3 = _flat_strike_offset(target).normalized() if target is Vector3 else -global_basis.z
		if aim.is_zero_approx():
			aim = Vector3.FORWARD
		_arc.arm(global_position, aim, RULES.hammer_reach, _arc.camera_left(aim) * (1 if plates_left % 2 == 1 else -1))

func _begin_active(target: Variant, dist: float, dir: Vector3) -> void:
	if _kind != "sweep":
		super._begin_active(target, dist, dir)
		return
	state = State.ACTIVE
	_timer = 0.0
	_sweep_tele.set_strike()
	_arc.strike()
	last_attack_result = "miss"
	if target is Vector3 and _arc.can_strike(target):
		_strike_at(target, dist, RULES.hammer_damage if is_lord else RULES.apprentice_damage, RULES.hammer_reach, -2.0, true)
	if anvil_point.is_finite() and _arc.can_strike(anvil_point):
		_pinned = true
		_finish_active()
		hammer_pinned.emit()

func _end_attack() -> void:
	super._end_attack()
	if _arc != null:
		_arc.hide()

func _finish_active() -> void:
	super._finish_active()
	_arc.hide()

func _recovery_len() -> float:
	if _pinned:
		return RULES.pinned_seconds
	if tempo != null:
		return tempo.recovery_seconds if plates_left > 1 else tempo.last_recovery_seconds
	return RULES.recovery_seconds if plates_left > 1 else RULES.last_recovery_seconds

func _apply_visuals() -> void:
	super._apply_visuals()
	var open := seam_open()
	if open != _was_open:
		_was_open = open
		if is_lord and _caption != null:
			Look.opening(self, open)

func adjust_campaign_hit(payload: Dictionary) -> Dictionary:
	var style := String(payload.get("style_event", ""))
	var damage := float(payload.get("damage", 0.0))
	var status_tick := EnemyStatus.is_status_damage(style)
	if not yielded and not status_tick and plates_left == 0:
		return payload
	var adapted := payload.duplicate()
	adapted.damage = 0.0
	adapted["plate_contact"] = true
	var precise := style.begins_with("issen")
	var eligible := not _spent and (seam_open() or precise) and damage > 0.0 and not status_tick
	adapted["dent"] = RULES.fast_hits_per_plate if eligible and (precise or style.contains("heavy") or style.contains("slam")) else int(eligible)
	return adapted

func _on_hit(event: Dictionary) -> void:
	if not event.get("plate_contact", false):
		super._on_hit(event)
		return
	if yielded:
		return
	var hit_dents := int(event.get("dent", 0))
	if hit_dents > 0 and not _spent and plates_left > 0:
		dents += hit_dents
		if dents >= RULES.fast_hits_per_plate:
			dents = 0
			_spent = true
			plates_left -= 1
			_show_plates()
			plate_broken.emit(plates_left)
	if plates_left > 0 and hit_dents == 0 and float(event.get("damage", 0.0)) == 0 and not EnemyStatus.is_status_damage(String(event.get("style_event", ""))):
		# Allow posture as a second way to open the seam, but never grind through its HP.
		add_posture(posture_for_style(String(event.get("style_event", ""))))
	hit_taken.emit(self, event)

func _die() -> void:
	if not is_lord:
		super._die()
		return
	if yielded:
		return
	yielded = true
	alive = false
	_end_attack()
	state = State.DEAD
	receiver.enabled = false
	if _director != null:
		_director.unregister(self)
	AshEnemyLifecycle.disable_hurtbox_for_death(hurtbox)
	_show_plates()
	if _caption != null:
		_caption.text = "BRAGOR   ·   YIELDED"
	set_physics_process(false)
	subdued.emit(self)
