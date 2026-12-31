extends RefCounted
## Everything a strung body does that a living one does not, shared by the puppet grunt and the puppet lancer (which
## differ only in their living base). The body forwards its overrides here: health stops at 1, a lethal hit that does not
## cut makes it slack, it rises again, its holder or the zone change the terms, and Morthis may fling it down a lane.
## All timers count delta x 60 and hold still in hitstop.

const Sound := preload("res://game/campaign/morthis/sound.gd")
const Rules := preload("res://game/campaign/morthis/foes/puppet_rules.gd")
const ThreadLook := preload("res://game/campaign/morthis/foes/puppet_thread.gd")
const Bend := preload("res://game/campaign/morthis/foes/pose_bend.gd")
const TUNING: AshPuppetTuning = preload("res://game/campaign/morthis/foes/puppet_tuning.tres")
const SUMMON_META := &"morthis_summon"
const SLACK_TINT := Color(0.34, 0.33, 0.36)

var body: Node3D
var slack := false
## Ticks left before it stands again.
var slack_left := 0.0
var holder: Node
## (Vector3) -> bool: true where strings are loose (Kagari's zone).
var still_query := Callable()
## Plate 0730: its string cannot be cut from below; a cutting hit only makes it slack.
var uncuttable := false
## It lay down without being cut: no soul.
var let_down := false
## () -> Vector3, where the string runs to; unset, straight up.
var anchor := Callable()

var thread: ThreadLook
var _bend: Bend
var _sway := 0.0

# tug
var flung := false
var _fling_dir := Vector3.FORWARD
var _fling_from := Vector3.ZERO
var _fling_length := 0.0
var _fling_done := 0.0
var _fling_tell := 0.0
var _fling_age := 0.0
var _fling_damage := 0.0
var _fling_hit := false
var _lane: Node3D

func _init(p_body: Node3D) -> void:
	body = p_body

## Call at the end of the body's _ready.
func build() -> void:
	thread = ThreadLook.new()
	thread.name = "Thread"
	thread.strings = self
	body.add_child(thread)
	var model: AshEnemyModel = body.model
	if model != null and model.skeleton != null:
		_bend = Bend.new()
		_bend.name = "Hang"
		_bend.bends = {"spine_02": 0.16, "spine_03": 0.2, "neck_01": 0.35, "Head": 0.38}
		model.skeleton.add_child(_bend)

# ---- hits --------------------------------------------------------------------

## The receiver's question: what is this hit worth?
func adjust(payload: Dictionary) -> Dictionary:
	var health: float = body.receiver.health
	var damage := float(payload.get("damage", 0.0))
	var cut := Rules.is_cutting(payload)
	if slack and not cut:
		return {}
	var sent := payload
	if cut:
		var issen := String(payload.get("style_event", "")).begins_with("issen")
		# A living holder keeps the string taut: a standing body then only falls, and is cut where it lies.
		if slack or issen or _loose() or (damage >= health and not _holder_stands()):
			sent = payload.duplicate(true)
			sent["damage"] = maxf(health - 1.0, 0.0) if uncuttable else maxf(health, damage)
			return sent
	if damage > health - 1.0:
		sent = payload.duplicate(true)
		sent["damage"] = maxf(health - 1.0, 0.0)
	return sent

func _loose() -> bool:
	return still_query.is_valid() and bool(still_query.call(body.global_position))

## After the body has reacted to an accepted hit: down to its last point and still strung means it falls.
func after_hit(event: Dictionary) -> void:
	if body.state == AshGrunt.State.DEAD or slack or float(event.get("health_after", INF)) > 1.0:
		return
	fall()

# ---- slack and rise ----------------------------------------------------------

func fall() -> void:
	if body.state == AshGrunt.State.DEAD:
		return
	_stop_fling()
	slack = true
	slack_left = TUNING.holder_slack_ticks if _holder_stands() else TUNING.slack_ticks
	body._end_attack()
	body.state = AshGrunt.State.STAGGER
	body._timer = 0.0
	body._knock_velocity = Vector3.ZERO
	body._yank_time = 0.0
	if body.status != null:
		body.status.clear()
	if body.air.airborne:
		body.air.force_fall()
	if body._look.bar != null:
		body._look.bar.visible = false
	body.went_slack.emit(body)

func rise() -> void:
	if not slack or body.state == AshGrunt.State.DEAD:
		return
	slack = false
	slack_left = 0.0
	body.receiver.health = body.receiver.max_health * TUNING.rise_health
	if body._look.bar != null:
		body._look.bar.visible = true
	body._update_hp_bar()
	body.enabled = true
	if not body.air.airborne:
		body.state = AshGrunt.State.GETUP
		body.air.getup_left = TUNING.rise_getup_seconds
		body.air.immune_left = TUNING.rise_getup_seconds
	else:
		body.state = AshGrunt.State.AIRBORNE
	body.rose.emit(body)
	var fx := AshCombatFx.find(body)
	if fx != null:
		fx.puppet_rise(body.global_position)
	Sound.play("thread_rise")

## One tick of a slack body: it only falls (if it was in the air) and counts down.
func tick_slack(delta: float) -> void:
	var receiver: HitReceiver = body.receiver
	if receiver.has_pending_reactions():
		receiver.drain_reactions(body._on_hit)
		if body.state == AshGrunt.State.DEAD:
			return
	if receiver.is_feedback_held():
		body._look.decay(delta)
		body._apply_visuals()
		return
	body._look.decay(delta)
	_yield_aim()
	if body.air.airborne:
		if body._airborne.fly(body, delta, body._move_clamped):
			body.air.getup_left = 0.0
	else:
		body._move_clamped(Vector3.ZERO)
	slack_left -= delta * 60.0
	if slack_left <= 0.0 and not body.air.airborne:
		rise()
		return
	body._apply_visuals()

## Soft aim goes to whoever still stands: while a standing foe is close to Kane, a slack body steps out of the roster.
## A body Kane holds a hard lock on stays.
func _yield_aim() -> void:
	var foot: Variant = body._player_position()
	var yields := false
	if foot != null and body.get_parent() != null:
		for other: Node in body.get_parent().get_children():
			var candidate := other as AshTargetCandidate
			if candidate == null or candidate == body or not candidate.alive or not candidate.visible:
				continue
			if candidate.has_method("is_slack") and candidate.is_slack():
				continue
			if (candidate.global_position - (foot as Vector3)).length() <= TUNING.slack_yield_radius_m:
				yields = true
				break
	if yields and body._player != null:
		var selector: Variant = body._player.get("_target_selector")
		if selector is AshTargetSelector and (selector as AshTargetSelector).get_locked_id() == body.stable_id:
			yields = false
	body.enabled = not yields

# ---- the holder, and lying down for good -------------------------------------

func _holder_stands() -> bool:
	return is_instance_valid(holder) and holder.has_method("is_dead") and not holder.is_dead()

func set_holder(next: Node) -> void:
	if holder == next:
		return
	_drop_holder()
	holder = next
	if holder == null:
		return
	if holder.has_signal(&"died"):
		holder.connect(&"died", _on_holder_died)
	if holder.has_method("hand_point"):
		anchor = holder.hand_point

func _drop_holder() -> void:
	if is_instance_valid(holder):
		if holder.has_signal(&"died") and holder.is_connected(&"died", _on_holder_died):
			holder.disconnect(&"died", _on_holder_died)
		if holder.has_method("hand_point") and anchor == Callable(holder, &"hand_point"):
			anchor = Callable()
	holder = null

func _on_holder_died(_who: Node) -> void:
	_drop_holder()
	let_go()

## Lies down for good: the death path a self-bursting burster takes (down, no kill, no soul).
func let_go() -> void:
	if body.state == AshGrunt.State.DEAD or body.receiver == null:
		return
	let_down = true
	body.set_meta(AshBurster.SELF_BURST, true)
	body.receiver.health = 0.0
	body._die()

## The body's _die, before the shared death: the string snaps and the weapon drops.
func on_die() -> void:
	_stop_fling()
	_drop_holder()
	var was_slack := slack
	slack = false
	body.enabled = true
	if body._look.bar != null:
		body._look.bar.visible = true
	if thread != null:
		thread.snap(was_slack)

func reset() -> void:
	_stop_fling()
	_drop_holder()
	slack = false
	slack_left = 0.0
	still_query = Callable()
	uncuttable = false
	let_down = false
	anchor = Callable()
	_sway = 0.0
	body.enabled = true
	body.remove_meta(AshBurster.SELF_BURST)
	body.remove_meta(SUMMON_META)
	body.remove_meta(&"veyr_ground") # whoever spawns it sets its floor again; a stale one would hang it in the air
	if body._look.bar != null:
		body._look.bar.visible = true
	if thread != null:
		thread.reset()
	if _bend != null:
		_bend.weight = 1.0
	var model: AshEnemyModel = body.model
	if model != null:
		model.position = Vector3.ZERO

# ---- the tug -----------------------------------------------------------------

## The string goes taut and throws this body down a lane drawn toward `to`. False when it cannot fly.
func fling(to: Vector3, tell_ticks: float, damage: float) -> bool:
	if slack or flung or body.state == AshGrunt.State.DEAD or body.air.airborne:
		return false
	var way := to - body.global_position
	way.y = 0.0
	if way.length() < 0.5:
		return false
	body._end_attack()
	body.state = AshGrunt.State.CIRCLE
	flung = true
	_fling_dir = way.normalized()
	_fling_from = body.global_position
	_fling_length = minf(way.length() + TUNING.fling_overshoot_m, TUNING.fling_max_m)
	_fling_done = 0.0
	_fling_tell = tell_ticks
	_fling_age = 0.0
	_fling_damage = damage
	_fling_hit = false
	body.rotation.y = AshGardenShape.yaw_of(_fling_dir)
	_lane = _build_lane()
	body.get_parent().add_child(_lane)
	_lane.global_position = Vector3(_fling_from.x, float(body.get_meta(&"veyr_ground", 0.0)) + 0.04, _fling_from.z)
	_lane.rotation.y = body.rotation.y
	return true

func _build_lane() -> Node3D:
	var look := AshGardenShape.LOOK
	var half := TUNING.fling_half_width_m
	var lane := AshGardenShape.lane(_fling_length, half, AshGardenShape.material(Color(look.damage, look.warn_fill_alpha_from), 2))
	AshGardenShape.add_lane_border(lane, half, look.outline_width_m, AshGardenShape.material(look.damage, 3), "Edge", 0.005)
	AshGardenShape.add_lane_border(lane, half, look.hazard_rim_width_m, AshGardenShape.material(look.hazard_rim, 4), "Rim", 0.01)
	AshGardenShape.set_lane_length(lane, _fling_length)
	return lane

func _stop_fling() -> void:
	flung = false
	if is_instance_valid(_lane):
		_lane.queue_free()
	_lane = null

## Seconds until the flung body reaches Kane, or -1 when Kane is out of its lane.
func fling_seconds_to_strike() -> float:
	var foot: Variant = body._player_position()
	if not flung or _fling_hit or foot == null:
		return -1.0
	var rel := (foot as Vector3) - _fling_from
	rel.y = 0.0
	var ahead := rel.dot(_fling_dir)
	if ahead < 0.0 or ahead > _fling_length or (rel - _fling_dir * ahead).length() > TUNING.fling_half_width_m:
		return -1.0
	return maxf(_fling_tell - _fling_age, 0.0) / 60.0 + maxf(ahead - _fling_done, 0.0) / TUNING.fling_speed_mps

func tick_fling(delta: float) -> void:
	var receiver: HitReceiver = body.receiver
	if receiver.has_pending_reactions():
		receiver.drain_reactions(body._on_hit)
		if body.state == AshGrunt.State.DEAD or slack or not flung:
			return
	if receiver.is_feedback_held():
		body._look.decay(delta)
		body._apply_visuals()
		return
	body._look.decay(delta)
	body.enabled = true
	body.state = AshGrunt.State.CIRCLE
	_fling_age += delta * 60.0
	if _fling_age >= _fling_tell:
		var step := minf(TUNING.fling_speed_mps * delta, _fling_length - _fling_done)
		var before := body.global_position
		body._move_clamped(_fling_dir * step)
		var moved := body.global_position.distance_to(before)
		_fling_done += step
		_strike_along()
		if _fling_done >= _fling_length - 0.001 or moved < step * 0.25:
			_stop_fling()
			body.state = AshGrunt.State.RECOVERY
			body._timer = 0.0
	body._apply_visuals()

func _strike_along() -> void:
	var foot: Variant = body._player_position()
	var player: Node = body._player
	if _fling_hit or foot == null or player == null or not player.has_method("receive_enemy_attack"):
		return
	var rel := (foot as Vector3) - body.global_position
	rel.y = 0.0
	var ahead := rel.dot(_fling_dir)
	if absf(ahead) > 0.8 or (rel - _fling_dir * ahead).length() > TUNING.fling_half_width_m:
		return
	_fling_hit = true
	player.receive_enemy_attack({"damage": _fling_damage, "attacker_position": body.global_position - _fling_dir * 1.0,
		"attacker_id": body.stable_id, "attack": "morthis_tug"})

# ---- presentation ------------------------------------------------------------

## The hang: head down, a slow bob on the string, gone while it lies slack and eased while it winds up a blow.
func present(delta_ticks: float) -> void:
	var down: bool = slack or body.state == AshGrunt.State.DEAD or body.state == AshGrunt.State.GETUP or body.air.airborne
	_sway += delta_ticks
	if _bend != null:
		var want := 0.0 if down else (0.45 if body.state == AshGrunt.State.WINDUP or body.state == AshGrunt.State.ACTIVE else 1.0)
		_bend.weight = move_toward(_bend.weight, want, delta_ticks / 12.0)
	var model: AshEnemyModel = body.model
	if model != null:
		var lift := 0.0 if down else 0.07 + 0.05 * sin(_sway * 0.055 + float(body.stable_id))
		model.position.y = lift
		model.rotation.z = 0.0 if down else 0.05 * sin(_sway * 0.035 + float(body.stable_id) * 2.0)

func apply_slack_look() -> void:
	for e: Dictionary in body._look.mats:
		var mat: ShaderMaterial = e["mat"]
		mat.set_shader_parameter(&"albedo", (e["base"] as Color).lerp(SLACK_TINT, 0.75))
		mat.set_shader_parameter(&"hit_glow", Color.WHITE if body._look.flash > 0.0 else Color.BLACK)
		mat.set_shader_parameter(&"hit_energy", 0.4 if body._look.flash > 0.0 else 0.0)
	body._look._vis_key = []
	if body._look.stagger_label != null:
		body._look.stagger_label.visible = false
