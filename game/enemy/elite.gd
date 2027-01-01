class_name AshElite
extends AshGrunt
## Elite: 300 HP, posture bar, hyper armor (flinch only), posture break -> stun + 2x damage + execution.
## Attacks: 3-hit combo, unblockable 360 sweep, gap-closer lunge. Uses one director token like a grunt.

const MAX_POSTURE := 100.0
const POSTURE_DECAY_DELAY := 2.0
const POSTURE_DECAY_PER_SECOND := 15.0
const POSTURE_LIGHT := 8.0
const POSTURE_FINISH := 12.0
const POSTURE_HEAVY := 20.0
const POSTURE_DASH := 15.0
const POSTURE_PERFECT_GUARD := 25.0
const POSTURE_ISSEN_TRUE := 40.0
const POSTURE_ISSEN_DEFLECT := 50.0
const BREAK_SECONDS := 2.5
const BREAK_DAMAGE_MULT := 2.0
const EXECUTION_DAMAGE := 150.0

const WALK_SPEED := 2.4
const REACH := 2.4
const COMBO_START_RANGE := 2.0
const COMBO_FIRST_WINDUP := 0.8
const COMBO_LINK_WINDUP := 0.35
const COMBO_LINK_GAP := 0.1
const COMBO_DAMAGE := 18.0
const COMBO_HITS := 3
const SWEEP_WINDUP := 1.1
const SWEEP_DAMAGE := 35.0
const SWEEP_RADIUS := 2.6
const LUNGE_MIN_DIST := 5.0
const LUNGE_WINDUP := 0.7
const LUNGE_DISTANCE := 4.0
const LUNGE_SPEED := 16.0
const LUNGE_DAMAGE := 22.0
const LUNGE_HIT_RANGE := 2.0
const ELITE_CUE_SECONDS := 0.2
const PATIENCE_SECONDS := 1.2
const GRAPPLE_POSTURE := 10.0

var posture := 0.0
var last_kind := ""
var _posture_idle := 0.0
var _kind := "" # "", "combo", "sweep", "lunge"
var _combo_idx := 1
var _lunge_left := 0.0
var _lunge_dir := Vector3.ZERO
var _lunge_hit_done := false
var _patience := 0.0
var _cone_tele: Node3D
var _sweep_tele: Node3D
var _broke_this_hit := false

func _init() -> void:
	_cone_tele = _make_tele("Telegraph")
	_sweep_tele = _make_tele("SweepTelegraph", true)

func _make_tele(node_name: String, unblockable := false) -> Node3D:
	var t := AshAttackTelegraph.new()
	t.unblockable = unblockable
	t.name = node_name
	t.mark_height = 4.3 # above the taller elite bar (3.15)
	t.visible = false
	add_child(t)
	return t

func _ready() -> void:
	super._ready()
	_look.stagger_label.text = "BREAK"
	_look.stagger_label.modulate = Color(1.0, 0.8, 0.2)
	_look.stagger_label.outline_modulate = Color(0.3, 0.05, 0.0)
	_look.stagger_label.position = Vector3(0, 4.15, 0)
	_look.armor_label.position = Vector3(0, 4.7, 0)

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	posture = 0.0
	last_kind = ""
	_posture_idle = 0.0
	_kind = ""
	_combo_idx = 1
	_lunge_left = 0.0
	_lunge_dir = Vector3.ZERO
	_lunge_hit_done = false
	_patience = 0.0
	_broke_this_hit = false
	telegraph = _cone_tele
	_cone_tele.visible = false
	_cone_tele.scale = Vector3.ONE
	_sweep_tele.visible = false
	_update_bar()

func _build_bar() -> void:
	var bar := AshEnemyBar.new()
	bar.name = "PostureBar" # HP + posture rows
	bar.position = Vector3(0, 3.75, 0)
	add_child(bar)
	bar.configure(2.1, 0.26, true, true)
	_look.bar = bar

func _update_bar() -> void:
	if _look.bar != null:
		_look.bar.set_posture(posture / MAX_POSTURE, state == State.STAGGER)

# ---- public contracts -------------------------------------------------------

func is_broken() -> bool:
	return state == State.STAGGER

func _attack_tag() -> String:
	return _kind if _kind == "sweep" or _kind == "lunge" else "combo_%d" % _combo_idx

func get_state_label() -> String:
	match state:
		State.DEAD:
			return "dead"
		State.STAGGER:
			return "broken"
		State.AIRBORNE:
			return "airborne"
		State.GETUP:
			return "getup"
		State.RECOVERY:
			return "recovery"
		State.WINDUP, State.ACTIVE, State.LINK:
			if _kind == "sweep":
				return "sweep"
			if _kind == "lunge":
				return "lunge"
			if _kind == "combo":
				return "windup" if (_combo_idx == 1 and state == State.WINDUP) else "combo"
	return "approach"

func get_threat() -> Dictionary:
	var out := {"threatening": false, "seconds_to_strike": -1.0, "in_cue": false, "unblockable": false, "position": global_position}
	var secs := -1.0
	if state == State.WINDUP:
		secs = maxf(_windup_len - _timer, 0.0)
	elif state == State.LINK:
		secs = maxf(COMBO_LINK_GAP - _timer, 0.0) + AshDifficulty.windup(COMBO_LINK_WINDUP)
	elif state == State.ACTIVE:
		if _kind == "lunge" and not _lunge_hit_done:
			secs = maxf(_lunge_left, 0.0) / LUNGE_SPEED
		elif _kind == "combo" and _combo_idx < COMBO_HITS:
			secs = maxf(tuning.active_seconds - _timer, 0.0) + COMBO_LINK_GAP + AshDifficulty.windup(COMBO_LINK_WINDUP)
	if secs >= 0.0:
		out["threatening"] = true
		out["seconds_to_strike"] = secs
		out["in_cue"] = secs <= ELITE_CUE_SECONDS
		out["unblockable"] = _kind == "sweep"
	return out

func receive_issen(kind: String, payload: Dictionary) -> Dictionary:
	if receiver != null and receiver.has_pending_reactions():
		receiver.drain_reactions(_on_hit)
	if state == State.DEAD or receiver == null:
		return {"killed": false, "posture_broken": false, "execution": false}
	var broken := state == State.STAGGER
	_broke_this_hit = false
	var default_posture := POSTURE_ISSEN_DEFLECT if kind == "deflect" else POSTURE_ISSEN_TRUE
	var ev := {
		"damage": EXECUTION_DAMAGE if broken else float(payload.get("damage", 0.0)),
		"style_event": "issen_execute" if broken else "issen_" + kind,
		"posture_gain": float(payload.get("posture", default_posture)),
	}
	if receiver.apply_damage(ev).is_empty():
		return {"killed": false, "posture_broken": false, "execution": false}
	receiver.drain_reactions(_on_hit)
	return {"killed": receiver.health <= 0.0, "posture_broken": broken or _broke_this_hit, "execution": broken}

## Chain-whip grapple: the elite is too heavy to yank, so the puller zips to it instead.
func grapple_response(puller: Node3D, _event: Dictionary) -> StringName:
	if state == State.DEAD or puller == null:
		return &"none"
	add_posture(GRAPPLE_POSTURE)
	return &"anchor"

func add_posture(amount: float) -> void:
	if state == State.DEAD or state == State.STAGGER or state == State.AIRBORNE or state == State.GETUP or amount <= 0.0:
		return
	posture = minf(posture + amount, MAX_POSTURE)
	_posture_idle = 0.0
	if posture >= MAX_POSTURE:
		_enter_broken()

func _enter_broken() -> void:
	_broke_this_hit = true
	_end_attack()
	posture = MAX_POSTURE
	state = State.STAGGER
	_timer = BREAK_SECONDS
	_knock_velocity = Vector3.ZERO

## Elites resist launches: only a posture-broken elite can be sent airborne.
func _can_be_launched() -> bool:
	return state == State.STAGGER

func _air_exit() -> void:
	_exit_broken()

func _exit_broken() -> void:
	posture = 0.0
	_posture_idle = 0.0
	_patience = 0.0
	state = State.APPROACH

# ---- hit handling -----------------------------------------------------------

func _on_hit(event: Dictionary) -> void:
	var style := String(event.get("style_event", ""))
	if EnemyStatus.is_status_damage(style):
		_on_status_damage(event) # burn / shatter: no break multiplier, flinch or posture-gain pipeline
		return
	var issen := style.begins_with("issen")
	var execution := style == "issen_execute"
	var big := style.contains("heavy") or style.contains("dash_attack") or issen
	var was_broken := state == State.STAGGER
	var matchup := AshResistances.settle(self, receiver, event, _player)
	var shown := float(event.get("damage", 0.0)) * matchup
	if was_broken and not execution:
		receiver.health = maxf(receiver.health - shown, 0.0)
		shown *= BREAK_DAMAGE_MULT
	if not was_broken:
		var gain := float(event.get("posture_gain", -1.0))
		if gain < 0.0:
			gain = EnemyStatus.posture_for_event(event)
		if gain < 0.0:
			gain = posture_for_style(style)
		add_posture(gain)
	var impact: bool = AshEnemyBodyPresenter.emphasizes_hit(style, receiver.reaction_is_fatal())
	if not issen:
		_look.play_hit_flash(impact)
	var strong_fx: bool = big or impact
	_look.punch = PUNCH_SECONDS
	_look.punch_amount = 0.2 if big else 0.1
	var away := Vector3.ZERO
	var target: Variant = _player_position()
	if target != null:
		away = global_position - (target as Vector3)
		away.y = 0.0
	if away.length_squared() < 0.0001:
		away = global_transform.basis.z
	away = away.normalized()
	var fx_parent := get_parent()
	var hit_pos := global_position + Vector3(0, 1.4, 0)
	if not issen:
		var gold := was_broken or impact
		AshHitTier.spawn_spark(fx_parent, hit_pos, away, Color(1.0, 0.7, 0.2) if gold else Color(1.0, 0.9, 0.5), style, strong_fx, 18)
	var num_color := Color(0, 0, 0, 0)
	if issen:
		num_color = Color(1, 1, 1, 1)
	elif was_broken:
		num_color = Color(1.0, 0.75, 0.15, 1)
	AshDamageNumber.spawn(fx_parent, global_position + Vector3(0, 3.0, 0), shown, strong_fx or was_broken, AshResistances.cue_color(matchup, num_color), false, AshResistances.cue_word(matchup))
	_update_hp_bar()
	_update_bar()
	hit_taken.emit(self, event)
	if receiver.reaction_is_fatal():
		if issen:
			_look.clear_defeated_issen_cue()
		_die()
		return
	if status != null and not execution:
		status.on_hit(event)
	if not execution and _air_hit(event, away):
		return
	if execution:
		_exit_broken()
		state = State.RECOVERY
		_timer = 0.0

## Default posture gain for a player hit with no status profile (also read by the Armory stats).
static func posture_for_style(style: String) -> float:
	if style.contains("dash"):
		return POSTURE_DASH
	if style.contains("heavy"):
		return POSTURE_HEAVY
	if style.contains("finish"):
		return POSTURE_FINISH
	return POSTURE_LIGHT

# ---- brain ------------------------------------------------------------------

func _end_attack() -> void:
	super._end_attack()
	_kind = ""
	_combo_idx = 1
	_lunge_left = 0.0
	_lunge_hit_done = false
	telegraph = _cone_tele
	_cone_tele.visible = false
	_cone_tele.scale = Vector3.ONE
	_sweep_tele.visible = false

func _in_armor() -> bool:
	return false

## The combo's remaining blows from a first one `first` seconds away, `count` of them.
func _combo_blows(first: float, count: int) -> Array[float]:
	var out: Array[float] = []
	for i in count:
		out.append(first + i * (tuning.active_seconds + COMBO_LINK_GAP + AshDifficulty.windup(COMBO_LINK_WINDUP)))
	return out

func _planned(kind: String) -> Array[float]:
	match kind:
		"sweep":
			return [AshDifficulty.windup(SWEEP_WINDUP)]
		"lunge":
			return [AshDifficulty.windup(LUNGE_WINDUP) + LUNGE_DISTANCE / LUNGE_SPEED]
	return _combo_blows(AshDifficulty.windup(COMBO_FIRST_WINDUP), COMBO_HITS)

func committed_blows() -> Array[float]:
	var out: Array[float] = []
	match state:
		State.WINDUP:
			var left := _windup_len - _timer
			if _kind == "combo":
				out = _combo_blows(left, COMBO_HITS - _combo_idx + 1)
			else:
				out = [left + (LUNGE_DISTANCE / LUNGE_SPEED if _kind == "lunge" else 0.0)]
		State.ACTIVE:
			if _kind == "lunge" and not _lunge_hit_done:
				out = [_lunge_left / LUNGE_SPEED]
			elif _kind == "combo" and _combo_idx < COMBO_HITS:
				out = _combo_blows(tuning.active_seconds - _timer + COMBO_LINK_GAP + AshDifficulty.windup(COMBO_LINK_WINDUP), COMBO_HITS - _combo_idx)
		State.LINK:
			out = _combo_blows(COMBO_LINK_GAP - _timer + AshDifficulty.windup(COMBO_LINK_WINDUP), COMBO_HITS - _combo_idx)
	return out

func _look_decay_delta(raw_delta: float, _scaled_delta: float) -> float:
	return raw_delta # the elite's flash and punch run on real time, not chill time

func _present_tick() -> void:
	_apply_visuals()
	_update_bar()

func _physics_process(delta: float) -> void:
	delta = _step_prologue(delta)
	if delta < 0.0:
		return
	if state != State.STAGGER:
		_posture_idle += delta
		if _posture_idle > POSTURE_DECAY_DELAY:
			posture = maxf(posture - POSTURE_DECAY_PER_SECOND * delta, 0.0)
	var target: Variant = _player_position()
	var player_dead: bool = _player != null and _player.has_method("is_dead") and _player.is_dead()
	var pos := global_position
	var dist := INF
	var dir := Vector3.ZERO
	if target != null:
		var to_p := Vector3((target as Vector3).x - pos.x, 0.0, (target as Vector3).z - pos.z)
		dist = to_p.length()
		if dist > 0.0001:
			dir = to_p / dist
	var move := Vector3.ZERO
	match state:
		State.APPROACH:
			if not practice_dummy and target != null and not player_dead:
				move = _approach(delta, dir, dist) * _walk_scale()
			_face(dir, delta)
		State.CLOSE:
			if practice_dummy or target == null or player_dead:
				_end_attack()
				state = State.APPROACH
			else:
				move = _close(delta, dir, dist) * _walk_scale()
				_face(dir, delta)
		State.WINDUP:
			if _kind != "sweep" and _timer < _windup_len * 0.5:
				_face(dir, delta)
			_timer += delta
			_update_telegraph(_timer / _windup_len)
			if _timer >= _windup_len:
				_begin_active(target, dist, dir)
		State.ACTIVE:
			move = _tick_active(delta, target, dist)
		State.LINK:
			_face(dir, delta)
			_timer += delta
			if _timer >= COMBO_LINK_GAP:
				_combo_idx += 1
				_windup_len = AshDifficulty.windup(COMBO_LINK_WINDUP)
				last_windup_seconds = _windup_len
				state = State.WINDUP
				_timer = 0.0
				_update_telegraph(0.0)
				attack_telegraphed.emit(self, _windup_len)
		State.RECOVERY:
			_timer += delta
			if _timer >= AshDifficulty.recovery(_recovery_len()):
				_end_attack()
				_patience = 0.0
				state = State.APPROACH
		State.STAGGER:
			_timer -= delta
			if _timer <= 0.0:
				_exit_broken()
	if not practice_dummy:
		move += _separation()
	_move_clamped(move * delta)
	_apply_visuals()
	_update_bar()

func _recovery_len() -> float:
	match last_kind:
		"sweep":
			return 1.2
		"lunge":
			return 1.0
	return 0.9

func _player_in_recovery() -> bool:
	if _player_is_committed(0.0):
		return true
	if _player != null and _player.has_method("get_state_label"):
		return String(_player.get_state_label()).contains("recovery")
	return false

func _approach(delta: float, dir: Vector3, dist: float) -> Vector3:
	var move := Vector3.ZERO
	if dist > COMBO_START_RANGE:
		move = dir * WALK_SPEED
	elif dist < 1.4:
		move = -dir * 0.8
	var wants := false
	if dist > LUNGE_MIN_DIST:
		wants = true
	elif dist <= 3.2:
		_patience += delta
		wants = _patience >= PATIENCE_SECONDS or _player_in_recovery()
	if wants and (_director == null or _director.request_token(self)):
		_has_token = _director != null
		_close_time = 0.0
		state = State.CLOSE
		_pick_kind(dist)
	return move

func _pick_kind(dist: float) -> void:
	if dist > LUNGE_MIN_DIST:
		_kind = "lunge"
	elif (attacks_started + stable_id) % 3 == 2:
		_kind = "sweep"
	else:
		_kind = "combo"

func _close(delta: float, dir: Vector3, dist: float) -> Vector3:
	_close_time += delta
	var move := Vector3.ZERO
	var in_position := false
	if _kind == "lunge":
		in_position = dist > LUNGE_MIN_DIST
		if not in_position:
			_kind = "combo" # player closed the gap: switch to melee
	if not in_position:
		if dist > COMBO_START_RANGE:
			move = dir * WALK_SPEED
		else:
			in_position = true
	if in_position and _slot_free(_planned(_kind)):
		_begin_windup(_kind)
		return Vector3.ZERO
	if _close_time > tuning.close_timeout:
		_end_attack()
		state = State.APPROACH
	return move

func _begin_windup(kind: String) -> void:
	_kind = kind
	last_kind = kind
	_combo_idx = 1
	attacks_started += 1
	state = State.WINDUP
	_timer = 0.0
	_cone_tele.scale = Vector3.ONE
	if kind == "sweep":
		telegraph = _sweep_tele
		_cone_tele.visible = false
		_windup_len = AshDifficulty.windup(SWEEP_WINDUP)
	elif kind == "lunge":
		telegraph = _cone_tele
		_cone_tele.scale = Vector3(0.6, 1.0, LUNGE_DISTANCE / REACH)
		_windup_len = AshDifficulty.windup(LUNGE_WINDUP)
	else:
		telegraph = _cone_tele
		_windup_len = AshDifficulty.windup(COMBO_FIRST_WINDUP)
	last_windup_seconds = _windup_len
	last_was_string = kind == "combo"
	last_was_punish = false
	_update_telegraph(0.0)
	attack_telegraphed.emit(self, _windup_len)

func _begin_active(target: Variant, dist: float, dir: Vector3) -> void:
	state = State.ACTIVE
	_timer = 0.0
	if telegraph != null and telegraph.has_method("set_strike"):
		telegraph.set_strike()
	match _kind:
		"combo":
			_strike_at(target, dist, COMBO_DAMAGE, REACH, tuning.attack_cone_dot, false)
		"sweep":
			_strike_at(target, dist, SWEEP_DAMAGE, SWEEP_RADIUS, -2.0, true)
		"lunge":
			_lunge_dir = dir if dir.length_squared() > 0.0001 else -global_transform.basis.z
			_lunge_left = LUNGE_DISTANCE
			_lunge_hit_done = false

func _tick_active(delta: float, target: Variant, dist: float) -> Vector3:
	if _kind == "lunge":
		if _lunge_hit_done:
			_timer += delta
			if _timer >= tuning.active_seconds:
				_finish_active()
			return Vector3.ZERO
		var step := minf(LUNGE_SPEED * delta, _lunge_left)
		_lunge_left -= step
		var stop_close := target != null and dist <= 1.3
		if _lunge_left <= 0.0001 or stop_close:
			_lunge_hit_done = true
			_timer = 0.0
			var d2 := dist
			if target != null:
				var p := global_position + _lunge_dir * step
				d2 = Vector2(p.x - (target as Vector3).x, p.z - (target as Vector3).z).length()
			_strike_at(target, d2, LUNGE_DAMAGE, LUNGE_HIT_RANGE, -2.0, false)
		return _lunge_dir * (step / maxf(delta, 0.0001))
	_timer += delta
	if _timer >= tuning.active_seconds:
		_finish_active()
	return Vector3.ZERO

func _finish_active() -> void:
	_timer = 0.0
	_cone_tele.visible = false
	_sweep_tele.visible = false
	if _kind == "combo" and _combo_idx < COMBO_HITS:
		state = State.LINK
	else:
		state = State.RECOVERY

func _strike_at(target: Variant, dist: float, dmg: float, reach: float, cone_dot: float, unblockable: bool) -> void:
	last_attack_result = "miss"
	if target == null:
		return
	if cone_dot > -1.0:
		var to_p := Vector3((target as Vector3).x - global_position.x, 0.0, (target as Vector3).z - global_position.z)
		var front := -global_transform.basis.z
		front.y = 0.0
		if to_p.length_squared() > 0.0001 and front.normalized().dot(to_p.normalized()) < cone_dot:
			return
	if dist > reach:
		# Dodged out of reach: credit the dodge only for strikes that were aimed at the player (cone check above).
		if dist > reach + tuning.dodge_through_slack or not _player_dodging_through() or not _player.has_method("receive_enemy_attack"):
			return
	if _player == null or not _player.has_method("receive_enemy_attack"):
		return
	var result := String(_player.receive_enemy_attack({"damage": dmg, "attacker_position": global_position, "attacker_id": stable_id, "unblockable": unblockable, "attack": "elite_" + get_state_label()}))
	last_attack_result = result
	if result == "hit":
		attacks_landed += 1
	elif result == "perfect_guard":
		add_posture(POSTURE_PERFECT_GUARD)

func _apply_visuals() -> void:
	super._apply_visuals()
	if state == State.STAGGER and _look.flash <= 0.0:
		for e in _look.mats:
			var m: ShaderMaterial = e["mat"]
			m.set_shader_parameter(&"hit_glow", Color(1.0, 0.8, 0.2))
			m.set_shader_parameter(&"hit_energy", 0.35)
			m.set_shader_parameter(&"albedo", (e["base"] as Color).lerp(Color(1.0, 0.8, 0.2), 0.2))
