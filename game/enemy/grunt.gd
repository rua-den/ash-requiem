class_name AshGrunt
extends AshTargetCandidate

signal died(grunt)
signal attack_telegraphed(grunt, windup_seconds)
signal hit_taken(grunt, event: Dictionary)

const ATTACK_RANGE := 1.8
const ARMOR_COLOR := AshEnemyBodyPresenter.ARMOR_COLOR
const PUNCH_SECONDS := AshEnemyBodyPresenter.PUNCH_SECONDS
const YANK_DISTANCE := 1.2

enum State { APPROACH, CIRCLE, CLOSE, WINDUP, ACTIVE, RECOVERY, HITSTUN, STAGGER, DEAD, LINK, AIRBORNE, GETUP }

## All grunt/elite numbers live in grunt_tuning.tres (declared first: later member initialisers read it).
@export var tuning: AshGruntTuning = preload("res://game/enemy/grunt_tuning.tres")

@onready var model: AshEnemyModel = get_node_or_null("Body/Model") as AshEnemyModel
@onready var telegraph: Node3D = $Telegraph
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var receiver: HitReceiver = $HitReceiver

var state: State = State.APPROACH
## Walk speed factor; the arena sets it from the Hastened Dead Vow (1.0 = authored speed).
var speed_mult := 1.0
## A Lab-only target still receives all hits, reactions and physics, but never initiates an attack.
var practice_dummy := false
var last_attack_result := ""
var attacks_started := 0
var attacks_landed := 0
var _player: Node
var _director: AshGruntDirector
var _arena_radius := 12.0
var _timer := 0.0
var _knock_velocity := Vector3.ZERO
var _r2_reave_motion: AshR2ReaveMotion
var _has_token := false
var _close_time := 0.0
var _death_time := 0.0
var _strafe_sign := 1.0
var _windup_len := tuning.windup_seconds
var _strike_idx := 1
var _is_string := false
var last_windup_seconds := tuning.windup_seconds
var last_was_punish := false
var last_was_string := false
var status: EnemyStatus
## Launch / juggle / get-up state (aerial combat). Elites only enter it through a posture break.
var air := AshAirborneBody.new()
var _airborne := AshEnemyAirborne.new(air)
var _yank_time := 0.0
var _yank_vec := Vector3.ZERO
## Flinching hits in a row, the time since the last one, and what is left of the brace they earn (tuning).
var _flinch_count := 0
var _flinch_gap := 0.0
var _brace_left := 0.0
## Set by AshEnemyPool: called instead of queue_free() when the death dissolve finishes.
var recycler := Callable()
var _hurt_layer := 0
## Presentation half of the body: materials, tint/flash/punch timers, labels, bar, dissolve and sag.
var _look := AshEnemyBodyPresenter.new()
## Read-only views kept for tests and the audio director (they read these names off the enemy).
var _mats: Array:
	get:
		return _look.mats
var _all_mats: Array:
	get:
		return _look.all_mats
var _armor_flash: float:
	get:
		return _look.armor_flash
var _body_rest_scale: Vector3:
	get:
		return _look.body_rest_scale

func setup(player: Node, director: AshGruntDirector, p_stable_id: int, arena_radius: float) -> void:
	_player = player
	_director = director
	stable_id = p_stable_id
	_arena_radius = arena_radius
	_strafe_sign = 1.0 if p_stable_id % 2 == 0 else -1.0
	if receiver != null:
		receiver.receiver_id = p_stable_id

func _ready() -> void:
	if receiver != null:
		receiver.team_id = 2
		AshDifficulty.scale_receiver(receiver)
		if receiver.receiver_id <= 0:
			receiver.receiver_id = stable_id
		receiver.enable_reactions()
	if hurtbox != null:
		_hurt_layer = hurtbox.collision_layer
	_look.collect_scene_materials(self, model)
	status = EnemyStatus.attach(self)
	_build_bar()
	if telegraph != null:
		telegraph.visible = false
	_look.stagger_label = _look.make_label(self, "STAGGER", 96, 24, Color(0.35, 0.65, 1.0), Color(0.0, 0.05, 0.3), 2.6)
	_look.armor_label = _look.make_label(self, "ARMOR", 74, 18, Color(0.85, 0.9, 1.0), Color(0.1, 0.12, 0.18), 3.0)
	_look.armor_label.pixel_size = 0.007
	_look.armor_label.render_priority = 9

func _build_bar() -> void:
	var bar := AshEnemyBar.new()
	bar.name = "HealthBar"
	bar.position = Vector3(0, tuning.bar_height, 0)
	add_child(bar)
	bar.configure(1.3, 0.2, false, false)
	_look.bar = bar

func _update_hp_bar() -> void:
	_look.update_health(receiver)

func is_dead() -> bool:
	return state == State.DEAD

## Threat snapshot for the player (perfect-guard / issen timing).
func get_threat() -> Dictionary:
	var out := {"threatening": false, "seconds_to_strike": -1.0, "in_cue": false, "unblockable": false, "position": global_position}
	var secs := -1.0
	if state == State.WINDUP:
		secs = maxf(_windup_len - _timer, 0.0)
		out["in_cue"] = secs <= tuning.cue_seconds
	elif state == State.LINK:
		secs = maxf(tuning.string_link_seconds - _timer, 0.0) + _string_windup()
	elif state == State.ACTIVE and _is_string and _strike_idx == 1:
		secs = maxf(tuning.active_seconds - _timer, 0.0) + tuning.string_link_seconds + _string_windup()
	if secs >= 0.0:
		out["threatening"] = true
		out["seconds_to_strike"] = secs
	return out

## Issen (counter-slash) hit. kind "true" or "deflect"; payload {damage, posture}. Always interrupts.
func receive_issen(kind: String, payload: Dictionary) -> Dictionary:
	if receiver != null and receiver.has_pending_reactions():
		receiver.drain_reactions(_on_hit)
	if state == State.DEAD or receiver == null:
		return {"killed": false, "posture_broken": false}
	var ev := {"damage": float(payload.get("damage", 0.0)), "style_event": "issen_" + kind, "hitstun_seconds": 0.6, "knockback_speed_mps": tuning.heavy_knockback}
	if receiver.apply_damage(ev).is_empty():
		return {"killed": false, "posture_broken": false}
	receiver.drain_reactions(_on_hit)
	return {"killed": receiver.health <= 0.0, "posture_broken": false}

## Read-only snapshot for the model animator: {phase, attack, progress (windup 0..1), hits, getup_left}.
func presentation_info() -> Dictionary:
	var phase := "idle"
	var progress := 0.0
	match state:
		State.WINDUP:
			phase = "windup"
			progress = clampf(_timer / maxf(_windup_len, 0.001), 0.0, 1.0)
		State.ACTIVE:
			phase = "active"
		State.LINK:
			phase = "link"
		State.RECOVERY:
			phase = "recovery"
		State.HITSTUN:
			phase = "hitstun"
		State.STAGGER:
			phase = "stagger"
		State.AIRBORNE:
			phase = "airborne"
		State.GETUP:
			phase = "getup"
		State.DEAD:
			phase = "dead"
	return {"phase": phase, "attack": _attack_tag(), "progress": progress, "hits": receiver.hit_count if receiver != null else 0, "getup_left": air.getup_left}

## Which attack the model should play (clip choice only).
func _attack_tag() -> String:
	return "strike_%d" % _strike_idx

func get_state_label() -> String:
	if state == State.WINDUP:
		if _strike_idx == 2:
			return "windup2"
		if _in_armor():
			return "windup_armor"
	elif state == State.ACTIVE and _strike_idx == 2:
		return "active2"
	return String(State.keys()[state]).to_lower()

func _in_armor() -> bool:
	return state == State.WINDUP and _timer >= _windup_len - _armor_len()

func _armor_len() -> float:
	return tuning.armor_seconds if _strike_idx == 1 else tuning.cue_seconds

func stagger(seconds: float) -> void:
	if _r2_reave_motion != null:
		_r2_reave_motion.clear()
	if state == State.DEAD:
		return
	_end_attack()
	_end_brace()
	_look.flash = 0.0
	if air.airborne:
		# Knocked out of the air: the fall and the knockdown get-up are the stun. Only the air states move the body down.
		state = State.AIRBORNE
		air.force_fall()
		return
	state = State.STAGGER
	_timer = maxf(seconds, 0.0)

func _player_position() -> Variant:
	if _player == null or not is_instance_valid(_player):
		return null
	var motor: Node = _player.get_node_or_null("Motor")
	if motor == null and "motor" in _player:
		motor = _player.get("motor")
	if motor == null or not (motor is Node3D):
		return null
	var foot := (motor as Node3D).global_position
	if has_meta(&"veyr_ground") and absf(foot.y - float(get_meta(&"veyr_ground"))) > 3.5:
		return null
	return foot

func _end_attack() -> void:
	if _has_token and is_instance_valid(_director):
		_director.release_token(self)
	_has_token = false
	_close_time = 0.0
	_strike_idx = 1
	_is_string = false
	if telegraph != null:
		telegraph.visible = false
	if state == State.DEAD:
		_look.rest_pose()

## Shared head of the tick, in this order: death tick, the hit-count edge (reacts on the hit frame even while hitstop
## holds the enemy), hitstop hold, chill scale on the delta, look timers, airborne timers and the airborne tick.
## Returns the status-scaled delta to continue with, or -1.0 when the tick was already handled.
func _step_prologue(raw_delta: float) -> float:
	if state == State.DEAD:
		_tick_death(raw_delta)
		return -1.0
	if receiver != null and receiver.has_pending_reactions():
		receiver.drain_reactions(_on_hit)
		if state == State.DEAD:
			return -1.0
	if receiver != null and receiver.is_feedback_held():
		_look.decay(raw_delta)
		_present_tick()
		return -1.0
	var delta := raw_delta
	if status != null:
		delta *= status.speed_scale() # chill slows movement and windup timers alike
	_look.decay(_look_decay_delta(raw_delta, delta))
	air.tick_timers(delta)
	_flinch_gap += delta
	_brace_left = maxf(_brace_left - delta, 0.0)
	if state == State.AIRBORNE or state == State.GETUP:
		_tick_air(delta)
		_present_tick()
		return -1.0
	return delta

## Which delta the flash, punch and armor timers count down by outside hitstop (the grunt slows them with chill).
func _look_decay_delta(_raw_delta: float, scaled_delta: float) -> float:
	return scaled_delta

## End of a tick that returned early: push the look (the elite also refreshes its bar).
func _present_tick() -> void:
	_apply_visuals()

func _physics_process(delta: float) -> void:
	if _r2_reave_motion != null and state != State.HITSTUN:
		_r2_reave_motion.clear()
	delta = _step_prologue(delta)
	if delta < 0.0:
		return
	var target: Variant = _player_position()
	var player_dead: bool = _player != null and _player.has_method("is_dead") and _player.is_dead()
	var pos := global_position
	var to_player := Vector3.ZERO
	var dist := INF
	if target != null:
		to_player = Vector3((target as Vector3).x - pos.x, 0.0, (target as Vector3).z - pos.z)
		dist = to_player.length()
	var dir := to_player / dist if dist > 0.0001 and dist < INF else Vector3.ZERO
	var move := Vector3.ZERO
	match state:
		State.APPROACH, State.CIRCLE, State.CLOSE:
			if practice_dummy or target == null or player_dead:
				_end_attack()
				state = State.CIRCLE
			else:
				move = _locomotion(delta, dir, dist) * _walk_scale()
			_face(dir, delta)
		State.WINDUP:
			if _timer < _windup_len * 0.5:
				_face(dir, delta)
			_timer += delta
			_update_telegraph(_timer / _windup_len)
			if _timer >= _windup_len:
				state = State.ACTIVE
				_timer = 0.0
				_brace_left = 0.0 # the blow it braced for is out
				if telegraph != null and telegraph.has_method("set_strike"):
					telegraph.set_strike()
				_strike(target, dist)
		State.ACTIVE:
			_timer += delta
			if _timer >= tuning.active_seconds:
				_timer = 0.0
				if telegraph != null:
					telegraph.visible = false
				if _is_string and _strike_idx == 1:
					state = State.LINK
				else:
					state = State.RECOVERY
		State.LINK:
			_face(dir, delta)
			_timer += delta
			if _timer >= tuning.string_link_seconds:
				_strike_idx = 2
				_windup_len = _string_windup()
				last_windup_seconds = _windup_len
				state = State.WINDUP
				_timer = 0.0
				_update_telegraph(0.0)
				attack_telegraphed.emit(self, _windup_len)
		State.RECOVERY:
			_timer += delta
			if _timer >= AshDifficulty.recovery(tuning.recovery_seconds):
				_end_attack()
				state = State.CIRCLE
		State.HITSTUN, State.STAGGER:
			_timer -= delta
			if _timer <= 0.0:
				state = State.CIRCLE
	if state == State.HITSTUN and _r2_reave_motion != null and _r2_reave_motion.active():
		_move_clamped(_r2_reave_motion.step(self)) # displacement, not velocity
		_apply_visuals()
		return
	if _r2_reave_motion != null and state != State.HITSTUN:
		_r2_reave_motion.clear()
	if state == State.HITSTUN:
		move += _knock_velocity
		_knock_velocity = _knock_velocity.move_toward(Vector3.ZERO, 12.0 * delta)
	if _yank_time > 0.0:
		move += _yank_step(delta)
	elif not practice_dummy:
		move += _separation()
	_move_clamped(move * delta)
	_apply_visuals()

func _locomotion(delta: float, dir: Vector3, dist: float) -> Vector3:
	var move := Vector3.ZERO
	if state == State.APPROACH:
		move = dir * tuning.approach_speed
		if dist <= tuning.engage_range:
			state = State.CIRCLE
	elif state == State.CIRCLE:
		if dist > tuning.engage_range + 1.0:
			state = State.APPROACH
		else:
			var tangent := Vector3(-dir.z, 0.0, dir.x) * _strafe_sign
			move = tangent * tuning.circle_speed
			if dist < tuning.circle_range - 0.3:
				move -= dir * tuning.circle_speed
			elif dist > tuning.circle_range + 0.3:
				move += dir * tuning.circle_speed
			if _director == null or _director.request_token(self):
				_has_token = _director != null
				state = State.CLOSE
				_close_time = 0.0
	elif state == State.CLOSE:
		_close_time += delta
		if dist > tuning.close_range:
			move = dir * tuning.approach_speed
		var string_next: bool = _director != null and _director.get_wave() >= 2 and (attacks_started + 1 + stable_id) % 2 == 0
		var punish := dist <= tuning.attack_start_range and _player_is_committed(dist)
		var windup := AshDifficulty.windup(tuning.punish_windup_seconds if punish else tuning.windup_seconds)
		# In range but another blow is due at the same moment: hold here and start a beat later.
		if dist <= tuning.attack_start_range and _slot_free(_planned_blows(windup, string_next)):
			state = State.WINDUP
			_timer = 0.0
			attacks_started += 1
			_strike_idx = 1
			_is_string = string_next
			last_was_string = _is_string
			last_was_punish = punish
			_windup_len = windup
			last_windup_seconds = _windup_len
			_update_telegraph(0.0)
			attack_telegraphed.emit(self, _windup_len)
		elif _close_time > tuning.close_timeout:
			_end_attack()
			state = State.CIRCLE
	return move

## Walk factor: the Vow's and the difficulty's.
func _walk_scale() -> float:
	return speed_mult * AshDifficulty.enemy_move_speed()

## The wind-up of a string's second blow.
func _string_windup() -> float:
	return AshDifficulty.windup(tuning.string_windup_seconds)

## A held swing: lengthens the wind-up under way, scaled like the wind-up itself.
func _extend_windup(seconds: float) -> void:
	_windup_len += AshDifficulty.windup_extra(seconds)
	last_windup_seconds = _windup_len

## Seconds from a windup of this length starting now to each blow it brings.
func _planned_blows(windup: float, is_string: bool) -> Array[float]:
	var out: Array[float] = [windup]
	if is_string:
		out.append(windup + tuning.active_seconds + tuning.string_link_seconds + _string_windup())
	return out

## Seconds until each blow this body is already committed to (the director spaces attack turns by these).
func committed_blows() -> Array[float]:
	var out: Array[float] = []
	var second := tuning.string_link_seconds + _string_windup()
	match state:
		State.WINDUP:
			out = _planned_blows(_windup_len - _timer, _is_string and _strike_idx == 1)
		State.ACTIVE:
			if _is_string and _strike_idx == 1:
				out = [tuning.active_seconds - _timer + second]
		State.LINK:
			out = [second - _timer]
	return out

func _slot_free(blows: Array[float]) -> bool:
	return _director == null or _director.strike_slot_free(self, blows)

## Only the plain grunt braces (subclasses have their own answers), and only when it could attack.
func _can_brace() -> bool:
	return tuning.brace_after_hits > 0 and get_script() == AshGrunt and not practice_dummy \
		and (_director == null or _director.max_attackers > 0)

func _count_flinch() -> void:
	if not _can_brace():
		return
	_flinch_count = _flinch_count + 1 if _flinch_gap <= tuning.flinch_reset_seconds else 1
	_flinch_gap = 0.0
	if _flinch_count >= tuning.brace_after_hits:
		_flinch_count = 0
		_brace_left = tuning.brace_seconds
		if _director != null:
			_director.end_cooldown(self)

func _end_brace() -> void:
	_flinch_count = 0
	_brace_left = 0.0

func _player_is_committed(dist: float) -> bool:
	if _player == null or dist > tuning.punish_range:
		return false
	if _player.has_method("get_state_label"):
		var lbl := String(_player.get_state_label())
		if lbl.begins_with("attack:") or lbl == "dodge":
			return true
	if _player.has_method("get_feedback_state"):
		var fs: Dictionary = _player.get_feedback_state()
		if bool(fs.get("committed", false)):
			return true
		if fs.has("dodge_charges") and int(fs["dodge_charges"]) <= 0:
			return true
	return false

func _face(dir: Vector3, delta: float) -> void:
	AshEnemyMotion.face(self, dir, delta, tuning.turn_rate)

func _player_dodging_through() -> bool:
	if _player == null or not _player.has_method("get_state_label") or not _player.has_method("get_feedback_state"):
		return false
	return String(_player.get_state_label()) == "dodge" and bool(_player.get_feedback_state().get("invulnerable", false))

## Normal strike footprint. Dodge-through slack affects outcome reporting, not the threat area.
func strike_contains(target_position: Vector3) -> bool:
	var to_target: Vector3 = _flat_strike_offset(target_position)
	return to_target.length() <= ATTACK_RANGE and _strike_in_front(to_target)


func _flat_strike_offset(target_position: Vector3) -> Vector3:
	var origin: Vector3 = global_position
	return Vector3(target_position.x - origin.x, 0.0, target_position.z - origin.z)


func _strike_in_front(to_target: Vector3) -> bool:
	var front: Vector3 = -global_transform.basis.z
	front.y = 0.0
	return to_target.length_squared() <= 0.0001 or front.normalized().dot(to_target.normalized()) >= tuning.attack_cone_dot


func _strike(target: Variant, dist: float) -> void:
	last_attack_result = "miss"
	if target == null or not _strike_in_front(_flat_strike_offset(target as Vector3)):
		return
	if dist > ATTACK_RANGE:
		# A dodge that carries the player out of reach still counts as a dodged strike (outcome "dodge"),
		# but only when the strike was aimed at them (player in front).
		if dist <= ATTACK_RANGE + tuning.dodge_through_slack and _player_dodging_through() and _player.has_method("receive_enemy_attack"):
			last_attack_result = String(_player.receive_enemy_attack({"damage": tuning.attack_damage, "attacker_position": global_position, "attacker_id": stable_id, "attack": "grunt_" + get_state_label()}))
		return
	if not _player.has_method("receive_enemy_attack"):
		return
	var result := String(_player.receive_enemy_attack({"damage": tuning.attack_damage, "attacker_position": global_position, "attacker_id": stable_id, "attack": "grunt_" + get_state_label()}))
	last_attack_result = result
	if result == "hit":
		attacks_landed += 1
	elif result == "perfect_guard":
		stagger(tuning.perfect_guard_stagger)

func _on_hit(event: Dictionary) -> void:
	var style := String(event.get("style_event", ""))
	if EnemyStatus.is_status_damage(style):
		_on_status_damage(event)
		return
	if _r2_reave_motion != null:
		_r2_reave_motion.clear() # a different combat hit interrupts old alignment
	var issen := style.begins_with("issen")
	var big := style.contains("heavy") or style.contains("dash_attack") or issen
	var matchup := AshResistances.settle(self, receiver, event, _player)
	if (_in_armor() or _brace_left > 0.0) and not issen and style.contains("light") and not big:
		var braced := _brace_left > 0.0
		_on_armored_hit(event, matchup)
		if braced and state != State.DEAD and status != null:
			status.on_hit(event) # a brace only stops the flinch: burn, chill and shatter still take
		return
	_end_attack()
	_brace_left = 0.0
	var impact: bool = AshEnemyBodyPresenter.emphasizes_hit(style, receiver.reaction_is_fatal())
	if not issen:
		_look.play_hit_flash(impact)
	var strong_fx: bool = big or impact
	var away := Vector3.ZERO
	var target: Variant = _player_position()
	if target != null:
		away = global_position - (target as Vector3)
		away.y = 0.0
	if away.length_squared() < 0.0001:
		away = global_transform.basis.z
	away = away.normalized()
	_look.punch = PUNCH_SECONDS
	_look.punch_amount = 0.45 if big else 0.28
	var fx_parent := get_parent()
	var hit_pos := global_position + Vector3(0, 1.1, 0)
	var dead := receiver.reaction_is_fatal()
	if not issen:
		AshHitTier.spawn_spark(fx_parent, hit_pos, away, Color(1.0, 0.6, 0.15) if strong_fx else Color(1.0, 0.9, 0.4), style, strong_fx, 20)
	AshDamageNumber.spawn(fx_parent, global_position + Vector3(0, 2.2, 0), float(event.get("damage", 0.0)) * matchup, strong_fx, AshResistances.cue_color(matchup, Color(1, 1, 1, 1) if issen else Color(0, 0, 0, 0)), false, AshResistances.cue_word(matchup))
	_update_hp_bar()
	hit_taken.emit(self, event)
	if dead:
		if issen:
			_look.clear_defeated_issen_cue()
		_die()
		return
	if status != null:
		status.on_hit(event)
	if _air_hit(event, away):
		_end_brace()
		return
	_count_flinch()
	var stun := float(event.get("hitstun_seconds", 0.0))
	if stun <= 0.0:
		stun = tuning.default_hitstun
	var kb := float(event.get("knockback_speed_mps", 0.0))
	if kb <= 0.0:
		kb = tuning.default_knockback
	if style.contains("dash_attack"):
		kb = maxf(kb, tuning.dash_knockback)
	elif style.contains("heavy"):
		kb = maxf(kb, tuning.heavy_knockback)
	_knock_velocity = away * kb
	if EnemyStatus.profile_for(event).has("grapple"):
		_knock_velocity = Vector3.ZERO # pulled by the chain, not knocked away
	if event.has("r2_reave_goal"):
		if _r2_reave_motion == null:
			_r2_reave_motion = AshR2ReaveMotion.new()
		var trial: AshR2ReaveTuning = AshR2ReaveMotion.TUNING
		if _r2_reave_motion.start(self, event, trial.max_distance_m, trial.motion_ticks):
			_knock_velocity = Vector3.ZERO
	state = State.HITSTUN
	_timer = stun

# ---- aerial (launch / juggle / land / get-up) -------------------------------

func is_airborne() -> bool:
	return state == State.AIRBORNE

func air_height() -> float:
	return air.height

## Grunts launch freely; the elite overrides this with its posture break.
func _can_be_launched() -> bool:
	return state != State.DEAD

## State entered when the get-up window ends.
func _air_exit() -> void:
	state = State.CIRCLE

## Routes a hit through the juggle rules. True when the body is now (or stays) in the air.
func _air_hit(event: Dictionary, away: Vector3) -> bool:
	var was_airborne := air.airborne
	if not _airborne.apply_hit(event, away, _can_be_launched()):
		return false
	if not was_airborne:
		receiver.confirm_lift(event)
		_look.soften_lift_flash()
	_end_attack()
	state = State.AIRBORNE
	_timer = 0.0
	return true

## This tick's share of a chain-whip pull, as a velocity.
func _yank_step(delta: float) -> Vector3:
	var yank_dt := minf(delta, _yank_time)
	_yank_time -= yank_dt
	if _yank_time < 0.0001:
		_yank_time = 0.0
	return _yank_vec / tuning.yank_seconds * (yank_dt / maxf(delta, 0.0001))

func _tick_air(delta: float) -> void:
	if _yank_time > 0.0:
		_move_clamped(_yank_step(delta) * delta)
	if state == State.AIRBORNE:
		if _airborne.fly(self, delta, _move_clamped):
			state = State.GETUP
	elif air.getup_left <= 0.0:
		_air_exit()
		_airborne.update_marker(self)
	else:
		_move_clamped(Vector3.ZERO)
		_airborne.update_marker(self)

## Burn ticks and shatter damage: numbers and death only, no flinch, knockback or posture-break multiplier.
func _on_status_damage(event: Dictionary) -> void:
	var style := String(event.get("style_event", ""))
	var shatter := style == EnemyStatus.SHATTER_STYLE
	AshDamageNumber.spawn(get_parent(), global_position + Vector3(0, 2.2, 0), float(event.get("damage", 0.0)), shatter, Color(0.7, 0.92, 1.0, 1) if shatter else Color(1.0, 0.5, 0.15, 1), shatter)
	if shatter and has_method("add_posture"):
		call("add_posture", float(event.get("posture_gain", 0.0)))
	if receiver.reaction_is_fatal():
		_die()

func get_status() -> Dictionary:
	return status.get_status() if status != null else {"burn_s": 0.0, "chill_s": 0.0, "slow": 0.0}

## Chain-whip grapple. Returns the response the puller should play: &"yank" (this enemy moves itself
## to YANK_DISTANCE in front of the puller) or &"anchor" (the puller moves instead).
func grapple_response(puller: Node3D, event: Dictionary) -> StringName:
	if state == State.DEAD or puller == null:
		return &"none"
	var anchor: Vector3 = _puller_position(puller)
	var dir := global_position - anchor
	dir.y = 0.0
	var latched: Variant = event.get("latched_direction", null)
	if latched is Vector3 and (latched as Vector3).length_squared() > 0.0001:
		dir = latched
		dir.y = 0.0
	if dir.length_squared() < 0.0001:
		dir = -global_transform.basis.z
	dir = dir.normalized()
	var pull_m := float(EnemyStatus.profile_for(event).get("grapple", {}).get("pull_m", YANK_DISTANCE))
	var goal := anchor + dir * pull_m
	goal.y = 0.0
	var step := goal - global_position
	step.y = 0.0
	_end_attack()
	_end_brace()
	_yank_vec = step
	_yank_time = tuning.yank_seconds
	if air.airborne:
		# Pulled across the air: the air states alone bring the body down.
		_airborne.knock = Vector3.ZERO
		_knock_velocity = Vector3.ZERO
		return &"yank"
	state = State.HITSTUN
	_timer = maxf(_timer, tuning.yank_stun)
	_knock_velocity = Vector3.ZERO
	return &"yank"

func _puller_position(puller: Node3D) -> Vector3:
	var motor := puller.get_node_or_null("Motor") as Node3D
	return (motor if motor != null else puller).global_position

func _on_armored_hit(event: Dictionary, matchup := 1.0) -> void:
	_look.armor_flash = 0.25
	_look.armor_soft = _brace_left > 0.0
	_look.flash = 0.0
	var fx_parent := get_parent()
	AshHitSpark.spawn(fx_parent, global_position + Vector3(0, 1.1, 0), Vector3.UP, Color(0.75, 0.82, 0.95), 14, 5.0)
	AshDamageNumber.spawn(fx_parent, global_position + Vector3(0, 2.2, 0), float(event.get("damage", 0.0)) * matchup, false, AshResistances.cue_color(matchup, ARMOR_COLOR), false, AshResistances.cue_word(matchup))
	_update_hp_bar()
	hit_taken.emit(self, event)
	if receiver.reaction_is_fatal():
		_die()

func _die() -> void:
	if _r2_reave_motion != null:
		_r2_reave_motion.clear()
	state = State.DEAD
	alive = false
	_death_time = 0.0
	_end_attack()
	if status != null:
		status.clear()
	AshBurst.spawn(get_parent(), global_position)
	if _look.bar != null:
		_look.bar.set_dead()
	if _director != null:
		_director.unregister(self)
	AshEnemyLifecycle.disable_hurtbox_for_death(hurtbox)
	died.emit(self)

func _tick_death(delta: float) -> void:
	_death_time = AshEnemyMotion.tick_death(self, air, _airborne, _look, recycler, _death_time, tuning.death_seconds, model == null, delta)

## Returns a finished/parked enemy to its freshly built state so the pool can hand it out again
## without rebuilding ~50 nodes (spawn hitch). Subclasses extend this; call super first.
func reset_for_reuse() -> void:
	if _r2_reave_motion != null:
		_r2_reave_motion.clear()
	practice_dummy = false
	state = State.APPROACH
	alive = true
	last_attack_result = ""
	attacks_started = 0
	attacks_landed = 0
	last_windup_seconds = tuning.windup_seconds
	last_was_punish = false
	last_was_string = false
	_timer = 0.0
	_knock_velocity = Vector3.ZERO
	_has_token = false
	_close_time = 0.0
	_death_time = 0.0
	_windup_len = tuning.windup_seconds
	_strike_idx = 1
	_is_string = false
	_yank_time = 0.0
	_yank_vec = Vector3.ZERO
	_end_brace()
	_flinch_gap = 0.0
	air.reset()
	_airborne.knock = Vector3.ZERO
	_airborne.update_marker(self)
	AshEnemyLifecycle.reset_shared(self, receiver, hurtbox, _hurt_layer, telegraph)
	_look.reset()
	if model != null:
		model.reset_pose()
	if status != null:
		status.reset()

## Hides and disables a dormant pooled enemy (no processing, no rendering, no hits).
func park() -> void:
	if _r2_reave_motion != null:
		_r2_reave_motion.clear()
	# A living enemy handed to the recycler (arena despawn_enemy, _remove_fallen) must not keep the attack token.
	_end_attack()
	if is_instance_valid(_director):
		_director.unregister(self)
	state = State.DEAD
	alive = false
	AshEnemyLifecycle.park(self, hurtbox)

## Wakes a parked enemy at pos (call after reset_for_reuse).
func unpark(pos: Vector3) -> void:
	AshEnemyLifecycle.unpark(self, pos)

func _separation() -> Vector3:
	var push := Vector3.ZERO
	var parent := get_parent()
	if parent == null:
		return push
	for sibling in parent.get_children():
		if sibling == self or not (sibling is AshGrunt) or (sibling as AshGrunt).state == State.DEAD:
			continue
		var off := global_position - (sibling as Node3D).global_position
		off.y = 0.0
		var d := off.length()
		if d < tuning.separation_radius:
			if d < 0.0001:
				off = Vector3(1.0 if stable_id < (sibling as AshGrunt).stable_id else -1.0, 0.0, 0.0)
				d = 1.0
			push += off / d * (tuning.separation_radius - d) * 3.0
	return push

func _move_clamped(step: Vector3) -> void:
	AshEnemyMotion.move_clamped(self, step, air.height, _arena_radius)

## Windup hook for presentation and audio in specialized enemies.
func _update_telegraph(_progress: float) -> void:
	pass

## Whether the timing window has opened.
func _cue_lit() -> bool:
	return maxf(_windup_len - _timer, 0.0) <= tuning.cue_seconds

## The part of an attack a body gesture is in.
func _gesture_phase() -> StringName:
	match state:
		State.WINDUP:
			return &"windup"
		State.ACTIVE:
			return &"active"
		State.LINK:
			return &"link"
		State.RECOVERY:
			return &"recovery"
	return &""

func _apply_visuals() -> void:
	if _look.mats.is_empty():
		return
	var tint := Color(1, 1, 1)
	var tint_w := 0.0
	var glow := Color(0, 0, 0)
	var energy := 0.0
	match state:
		State.STAGGER:
			tint = Color(0.3, 0.5, 1.0)
			tint_w = 1.0
			glow = Color(0.2, 0.5, 1.0)
			energy = 2.5
		State.HITSTUN:
			tint = Color(1, 1, 1)
			tint_w = AshEnemyBodyPresenter.HITSTUN_TINT
		State.AIRBORNE:
			tint = Color(0.7, 0.85, 1.0)
			tint_w = 0.45
			glow = Color(0.5, 0.75, 1.0)
			energy = AshEnemyBodyPresenter.airborne_glow(status)
		State.GETUP:
			tint = Color(0.8, 0.8, 0.85)
			tint_w = 0.3
	_look.gesture(StringName(_attack_tag()), _gesture_phase(), _timer, _windup_len)
	_look.apply(tint, tint_w, glow, energy, status, state == State.STAGGER)
