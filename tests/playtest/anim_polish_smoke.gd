extends SceneTree

# Animation polish smoke: pop detector across state transitions, strike-fraction table vs the measured clips, blend
# table limits, and the presentation layers (turn smoothing, lean, breathing, flinch).
# The AnimationPlayer and the skeleton are stepped by hand (1/60 s per physics tick) so the numbers are deterministic.
#   godot --headless --path . --script res://tests/playtest/anim_polish_smoke.gd
# Pass `-- report` to print every scenario's numbers (used for before/after tables).

const KEY_W := 87
const KEY_J := 74
const KEY_F := 70
const KEY_L := 76
const KEY_SPACE := 32
const KEY_A := 65
const KEY_D := 68
const KEY_S := 83
const DT := 1.0 / 60.0
const CFG := "user://anim_polish_smoke.cfg"
const MEASURE := preload("res://tests/tools/diagnostics/measure_strike_frames.gd")
## Pop: one frame whose mean bone rotation change (rad) is both large and an isolated spike against its neighbours.
const POP_MEAN_ROT := 0.045
const POP_SPIKE_RATIO := 2.2
## Strike table fractions must sit within this of the clip's measured peak.
const STRIKE_TOLERANCE := 0.035

const GRUNT := preload("res://game/enemy/grunt.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")

class FakePlayer extends Node3D:
	var motor := Node3D.new()
	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)
	func receive_enemy_attack(_p: Dictionary) -> String:
		return "hit"
	func is_dead() -> bool:
		return false

var _failures: Array[String] = []
var _checks := 0
var _player: Node3D
var _model: SkeletalCharacterModel
var _layer: AshPoseLayer
var _enemy_model: AshEnemyModel
var _enemy: Node3D
var _fake: Node3D
var _report := false
var _nofade := false
var _last_mean := 0.0
var _log: Array = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)

func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)

func _spawn(character: StringName, loadout: Array[StringName], skin := &"") -> void:
	if _player != null and is_instance_valid(_player):
		_player.queue_free()
		await process_frame
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	_player.set_loadout(WeaponRegistry.build_loadout(loadout))
	await physics_frame
	if skin != &"":
		SkinRegistry.select(CharacterRegistry.get_def(character), skin)
	CharacterRegistry.apply_to(_player, character)
	for i in 6:
		await physics_frame
	_model = _player.get_node_or_null("Motor/Body/CharModel") as SkeletalCharacterModel
	_player.motor.global_position = Vector3(0, 0.9, 0)
	_player.motor.velocity = Vector3.ZERO
	# Hand-stepped: the AnimationPlayer, the skeleton modifiers and the body layer advance exactly one tick per frame.
	_model.animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# The pose layer is stepped by hand too (Skeleton3D.advance does not drive modifiers headless).
	_model.skeleton.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	_layer = _model.animator.pose_layer
	_layer.set_active(false)
	_model.set_process(false)
	_model.body_poise.set_process(false)

## One simulated tick: logic and animator run in the physics frame, then the hand-stepped presentation advances.
func _tick() -> void:
	await physics_frame
	var animator := _animator()
	animator.animation_player.advance(DT)
	animator.pose_layer._process_modification_with_delta(DT)
	if _enemy_model == null:
		_model.body_poise.step(DT)
		_model._mount_weapons()

func _ticks(count: int) -> void:
	for i in count:
		await _tick()

func _pose() -> Array[Quaternion]:
	var out: Array[Quaternion] = []
	for b in _skeleton().get_bone_count():
		out.append(_skeleton().get_bone_pose_rotation(b))
	return out

func _skeleton() -> Skeleton3D:
	return _enemy_model.skeleton if _enemy_model != null else _model.skeleton

func _animator() -> SkeletalAnimator:
	return _enemy_model.animator if _enemy_model != null else _model.animator

## Runs `count` ticks recording the mean and the worst single-bone rotation change per tick.
func _record(count: int) -> Array:
	# Row 0 is context only (the last frame of the previous recording) so a pop on the first frame still has a neighbour.
	var rows: Array = [{"mean": _last_mean, "worst": 0.0, "clip": "(ctx)", "pos": 0.0, "spd": 0.0}]
	var last := _pose()
	for i in count:
		await _tick()
		var now := _pose()
		var total := 0.0
		var worst := 0.0
		for b in now.size():
			var a := last[b].angle_to(now[b])
			total += a
			worst = maxf(worst, a)
		rows.append({"mean": total / maxf(now.size(), 1), "worst": worst, "clip": _animator().current_clip, "pos": _animator().animation_player.current_animation_position, "spd": _animator().animation_player.speed_scale})
		last = now
		_last_mean = rows[rows.size() - 1].mean
	return rows

## Pop analysis of a recording: largest isolated spike and the largest raw frame step.
func _analyse(rows: Array) -> Dictionary:
	var pops := 0
	var ratio_max := 0.0
	var mean_max := 0.0
	var worst_max := 0.0
	for i in range(1, rows.size()):
		var m: float = rows[i].mean
		mean_max = maxf(mean_max, m)
		worst_max = maxf(worst_max, float(rows[i].worst))
		if i + 1 >= rows.size():
			continue # an isolated spike needs a neighbour on both sides
		var neighbours := maxf(float(rows[i - 1].mean), float(rows[i + 1].mean))
		var ratio := m / maxf(neighbours, 0.006)
		if m > POP_MEAN_ROT * 0.5:
			ratio_max = maxf(ratio_max, ratio)
		if m > POP_MEAN_ROT and ratio > POP_SPIKE_RATIO:
			pops += 1
			print("  pop at frame %d: %s -> mean %.3f, neighbours %.3f" % [i, rows[i].clip, m, neighbours])
	return {"pops": pops, "ratio": ratio_max, "mean": mean_max, "worst": worst_max}

func _scenario(label: String, rows: Array) -> Dictionary:
	var a := _analyse(rows)
	if _report:
		var line := ""
		for r in rows:
			line += "%s:%.3f@%.2fx%.2f " % [String(r.clip).substr(0, 5), r.mean, r.pos, r.spd]
		_log.append("  " + line)
	_log.append("%-28s pops=%d  max_mean=%.3f rad  max_bone=%.3f rad  spike_ratio=%.2f" % [label, a.pops, a.mean, a.worst, a.ratio])
	_check(int(a.pops) == 0, "no pop: %s (mean %.3f rad, spike ratio %.2f)" % [label, a.mean, a.ratio])
	return a

func _reset_player() -> void:
	for code in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_J, KEY_F, KEY_L, KEY_SPACE]:
		_key(code, false)
	_player.reset_player()
	_player.motor.global_position = Vector3(0, 0.9, 0)
	_player.motor.velocity = Vector3.ZERO

func _transitions(tag: String) -> void:
	# idle -> run -> idle
	await _reset_player_settled()
	_key(KEY_W, true)
	await _scenario("%s idle->run" % tag, await _record(50))
	_key(KEY_W, false)
	await _scenario("%s run->idle" % tag, await _record(50))
	# run -> attack -> idle
	await _reset_player_settled()
	_key(KEY_W, true)
	await _ticks(45)
	_tap(KEY_J)
	await _scenario("%s run->attack" % tag, await _record(24))
	_key(KEY_W, false)
	await _scenario("%s attack->idle" % tag, await _record(80))
	# guard in / out
	await _reset_player_settled()
	_key(KEY_L, true)
	await _scenario("%s idle->guard" % tag, await _record(30))
	_key(KEY_L, false)
	await _scenario("%s guard->idle" % tag, await _record(30))
	# dodge while running
	await _reset_player_settled()
	_key(KEY_W, true)
	await _ticks(30)
	_tap(KEY_F)
	await _scenario("%s run->dodge" % tag, await _record(20))
	await _scenario("%s dodge->run" % tag, await _record(30))
	_key(KEY_W, false)
	# jump: start, air, land
	await _reset_player_settled()
	_tap(KEY_SPACE)
	await _scenario("%s jump start/air" % tag, await _record(40))
	await _scenario("%s air->land" % tag, await _record(60))
	# hit reaction
	await _reset_player_settled()
	_player.receive_enemy_attack({"damage": 1.0, "attacker_position": Vector3(0, 0, 4), "attacker_id": 0})
	await _scenario("%s idle->hit->idle" % tag, await _record(50))
	# death
	await _reset_player_settled()
	_player.receive_enemy_attack({"damage": 99999.0, "attacker_position": Vector3(0, 0, 4), "attacker_id": 0})
	await _scenario("%s death" % tag, await _record(60))

## Foot slide while running at constant speed: the stance (lower) foot's world velocity along the heading. 0 = planted.
## Returns {signed, abs, speed}. Signed > 0 means the foot drags forward with the body (clip plays too slowly).
func _foot_slide() -> Dictionary:
	var skeleton := _skeleton()
	var feet: Array[int] = [skeleton.find_bone("foot_l" if skeleton.find_bone("foot_l") >= 0 else "foot.l"), skeleton.find_bone("foot_r" if skeleton.find_bone("foot_r") >= 0 else "foot.r")]
	if _enemy_model == null:
		_key(KEY_W, true)
	await _ticks(70)
	var samples: Array = []
	var last_root := _enemy.global_position if _enemy != null else Vector3.ZERO
	for i in 90:
		await _tick()
		var pos: Array[Vector3] = []
		for f in feet:
			pos.append(skeleton.global_transform * skeleton.get_bone_global_pose(f).origin)
		var v := Vector3(_player.motor.velocity.x, 0.0, _player.motor.velocity.z) if _enemy_model == null else (_enemy.global_position - last_root) / DT
		last_root = _enemy.global_position if _enemy != null else Vector3.ZERO
		samples.append({"p": pos, "v": Vector3(v.x, 0.0, v.z)})
	if _enemy_model == null:
		_key(KEY_W, false)
	var low_y := 1e9
	for smp in samples:
		for p in smp.p:
			low_y = minf(low_y, p.y)
	var signed := 0.0
	var absolute := 0.0
	var n := 0
	var speed := 0.0
	for i in range(1, samples.size()):
		var heading: Vector3 = samples[i].v
		if heading.length() < 0.5:
			continue
		heading = heading.normalized()
		var low := 0 if samples[i].p[0].y < samples[i].p[1].y else 1
		var prev_p: Vector3 = samples[i - 1].p[low]
		var cur_p: Vector3 = samples[i].p[low]
		if cur_p.y > low_y + 0.045 or prev_p.y > low_y + 0.045:
			continue
		var d := (cur_p - prev_p) / DT
		signed += d.dot(heading)
		absolute += Vector3(d.x, 0.0, d.z).length()
		speed += (samples[i].v as Vector3).length()
		n += 1
	n = maxi(n, 1)
	return {"signed": signed / n, "abs": absolute / n, "speed": speed / n}

func _locomotion_checks(tag: String) -> void:
	await _reset_player_settled()
	var slide: Dictionary = await _foot_slide()
	_log.append("%-28s foot slide: signed %.2f m/s, abs %.2f m/s at %.2f m/s (%.0f%% of speed)" % [tag + " run", slide.signed, slide.abs, slide.speed, 100.0 * float(slide.abs) / maxf(float(slide.speed), 0.01)])
	_check(float(slide.abs) < 0.12 * float(slide.speed), "%s run foot slide under 12%% of speed (%.2f of %.2f m/s)" % [tag, slide.abs, slide.speed])

func _spawn_enemy(scene: PackedScene, start_z: float) -> void:
	if _enemy != null and is_instance_valid(_enemy):
		_enemy.get_parent().queue_free()
		await process_frame
	var world := Node3D.new()
	root.add_child(world)
	_fake = FakePlayer.new()
	world.add_child(_fake)
	_enemy = scene.instantiate()
	world.add_child(_enemy)
	_enemy.global_position = Vector3(0, 0, start_z)
	_enemy.call("setup", _fake, null, 900, 30.0)
	await physics_frame
	_enemy_model = _enemy.find_children("*", "AshEnemyModel", true, false)[0]
	_enemy_model.animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_enemy_model.skeleton.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	_enemy_model.animator.pose_layer.set_active(false)
	if _nofade:
		_enemy_model.animator.blend_table = {&"*": {&"*": 0.0}}

func _enemy_checks(kind: String, scene: PackedScene) -> void:
	if kind == "grunt": # the elite lunges from afar, it has no steady walk to measure
		await _spawn_enemy(scene, 14.0)
		var slide: Dictionary = await _foot_slide()
		_log.append("%-28s foot slide: signed %.2f m/s, abs %.2f m/s at %.2f m/s (%.0f%% of speed)" % [kind + " walk", slide.signed, slide.abs, slide.speed, 100.0 * float(slide.abs) / maxf(float(slide.speed), 0.01)])
		_check(float(slide.abs) < 0.2 * float(slide.speed), "%s walk foot slide under 20%% of speed (%.2f of %.2f m/s)" % [kind, slide.abs, slide.speed])
	await _spawn_enemy(scene, 14.0 if kind == "grunt" else 4.4)
	await _ticks(30)
	if kind == "grunt":
		_enemy.state = AshGrunt.State.WINDUP
		_enemy.set("_windup_len", 0.7)
		_enemy.set("_timer", 0.0)
	else:
		_enemy.call("_begin_windup", "strike_1")
	await _scenario("%s walk->windup" % kind, await _record(24))
	await _scenario("%s windup->strike" % kind, await _record(40)) # the windup times out into the strike by itself
	if kind == "grunt":
		_enemy.state = AshGrunt.State.APPROACH
	else:
		_enemy.call("_end_attack")
	await _scenario("%s strike->walk" % kind, await _record(30))
	if kind == "grunt":
		_enemy.get_node("HitReceiver").apply_damage({"damage": 1.0, "style_event": "light_1"})
		await _scenario("%s walk->hit" % kind, await _record(30))
	_enemy_model = null

static func _yaw_of(node: Node3D) -> float:
	var f := node.global_basis.z
	return atan2(f.x, f.z)

## Presentation layers on the hero: turn smoothing + lean, breathing, flinch, death easing.
func _layer_checks(tag: String) -> void:
	# Turn: run forward, then reverse. The visual's heading changes more gently than the logical facing and ends aligned.
	await _reset_player_settled()
	_key(KEY_W, true)
	await _ticks(40)
	_key(KEY_W, false)
	_key(KEY_S, true)
	var motor_prev: float = _player.motor.rotation.y
	var visual_prev := _yaw_of(_model.visual)
	var motor_peak := 0.0
	var visual_peak := 0.0
	var lag_peak := 0.0
	var roll_peak := 0.0
	for i in 45:
		await _tick()
		motor_peak = maxf(motor_peak, absf(wrapf(_player.motor.rotation.y - motor_prev, -PI, PI)))
		visual_peak = maxf(visual_peak, absf(wrapf(_yaw_of(_model.visual) - visual_prev, -PI, PI)))
		motor_prev = _player.motor.rotation.y
		visual_prev = _yaw_of(_model.visual)
		lag_peak = maxf(lag_peak, absf(_model.body_poise.yaw_lag))
		roll_peak = maxf(roll_peak, absf(_model.body_poise.lean_roll))
	_key(KEY_S, false)
	_log.append("%-28s turn: motor peak %.1f deg/tick, visual peak %.1f deg/tick, max lag %.0f deg, max roll %.1f deg" % [tag, rad_to_deg(motor_peak), rad_to_deg(visual_peak), rad_to_deg(lag_peak), rad_to_deg(roll_peak)])
	_check(lag_peak > deg_to_rad(4.0) and visual_peak <= motor_peak * 0.95, "%s visual turns softer than the logical facing (%.1f vs %.1f deg/tick)" % [tag, rad_to_deg(visual_peak), rad_to_deg(motor_peak)])
	_check(lag_peak <= deg_to_rad(AshAnimTuning.TURN_MAX_LAG_DEG) + 0.01, "%s turn lag capped" % tag)
	_check(roll_peak > deg_to_rad(1.0) and roll_peak <= AshAnimTuning.LEAN_ROLL_MAX + 0.001, "%s leans into the turn (%.1f deg)" % [tag, rad_to_deg(roll_peak)])
	await _ticks(60)
	_check(absf(_model.body_poise.yaw_lag) < 0.01, "%s visual realigns after the turn (%.3f rad)" % [tag, _model.body_poise.yaw_lag])
	# Attack while turned: the lag is gone quickly so the swing points where the hit goes.
	_key(KEY_W, true)
	await _ticks(30)
	_key(KEY_W, false)
	_key(KEY_D, true)
	await _ticks(4)
	_tap(KEY_J)
	await _ticks(14)
	_check(absf(_model.body_poise.yaw_lag) < deg_to_rad(8.0), "%s lag settles within 14 ticks of an attack (%.1f deg)" % [tag, rad_to_deg(_model.body_poise.yaw_lag)])
	_key(KEY_D, false)
	# Breathing: standing still the spine keeps moving.
	await _reset_player_settled()
	await _ticks(60)
	var spine := _skeleton().find_bone("spine_03" if _skeleton().find_bone("spine_03") >= 0 else "chest")
	var lo := 9.0
	var hi := -9.0
	for i in 240:
		await _tick()
		var pitch := _skeleton().get_bone_pose_rotation(spine).get_euler().x
		lo = minf(lo, pitch)
		hi = maxf(hi, pitch)
	_check(_layer.breath_amount() > 0.9 and hi - lo > 0.004, "%s idle breathes (spine range %.4f rad, weight %.2f)" % [tag, hi - lo, _layer.breath_amount()])
	# Flinch: a hit kicks the spine, fades well inside the hit stun, and never outlives it.
	await _reset_player_settled()
	_player.receive_enemy_attack({"damage": 1.0, "attacker_position": Vector3(0, 0, 4), "attacker_id": 0})
	var flinch_peak := 0.0
	var stun_ticks := 0
	for i in 90:
		await _tick()
		flinch_peak = maxf(flinch_peak, _layer.flinch_amount())
		if String(_player.get_state_label()) == "hitstun":
			stun_ticks += 1
	_check(flinch_peak > 0.5 and _layer.flinch_amount() < 0.01, "%s hit flinches then settles (peak %.2f, end %.3f, stun %d ticks)" % [tag, flinch_peak, _layer.flinch_amount(), stun_ticks])
	# Death eases out: the clip slows toward its last frames, never below the floor, never stalls early.
	await _reset_player_settled()
	_player.receive_enemy_attack({"damage": 99999.0, "attacker_position": Vector3(0, 0, 4), "attacker_id": 0})
	var min_speed := 9.0
	var early_min := 9.0
	for i in 140:
		await _tick()
		var speed := _animator().animation_player.speed_scale
		min_speed = minf(min_speed, speed)
		if _animator().animation_player.current_animation_position < _animator().animation_player.current_animation_length * 0.45:
			early_min = minf(early_min, speed)
	_check(min_speed < 0.8 and min_speed >= AshAnimTuning.DEATH_END_SPEED - 0.01 and early_min > 0.99, "%s death eases out (min speed %.2f, early %.2f)" % [tag, min_speed, early_min])

func _tuning_checks() -> void:
	for table in [AshAnimTuning.HERO, AshAnimTuning.ENEMY]:
		for from_kind in (table as Dictionary).keys():
			for to_kind in ((table as Dictionary)[&"*"] as Dictionary).keys() + ((table as Dictionary)[from_kind] as Dictionary).keys():
				var t := AshAnimTuning.blend_seconds(table, from_kind, to_kind)
				var hero: bool = table == AshAnimTuning.HERO
				_check(t >= (0.06 if hero else 0.05) and t <= (0.12 if hero else 0.14), "blend %s %s->%s in range (%.2f s)" % ["hero" if hero else "enemy", from_kind, to_kind, t])
				if hero and to_kind == &"attack":
					_check(t <= 0.06 + 0.0001, "hero attacks fade in at 0.06 s or less (%s->%s %.2f)" % [from_kind, to_kind, t])
	# The strike fractions in SuperheroAnimator come from the clips: re-measure each and compare.
	var model := (load("res://game/characters/models/warden_rigged.tscn") as PackedScene).instantiate() as SuperheroCharacterModel
	root.add_child(model)
	await process_frame
	model.animator.set_physics_process(false)
	var skeleton := model.skeleton
	var blade := Basis.from_euler(model.grip_rotation_degrees * (PI / 180.0)) * Vector3.RIGHT * MEASURE.BLADE_LENGTH
	for spec in [SuperheroAnimator.SWORD, SuperheroAnimator.JAB, SuperheroAnimator.CROSS, SuperheroAnimator.CAST]:
		var anim := model.animation_player.get_animation(spec[0])
		var series: Dictionary = MEASURE.speed_series(skeleton, anim, skeleton.find_bone("hand_r"), skeleton.find_bone("hand_l"), blade)
		var keys := ["tip"] if spec[0] == "Sword_Attack" else ["hand_r", "hand_l"]
		var best := 9.0
		for key in keys:
			best = minf(best, absf(MEASURE.peak_fraction(series[key], anim.length) - float(spec[1])))
		_check(best <= STRIKE_TOLERANCE, "strike fraction %s %.3f within %.3f of the measured peak (off by %.3f)" % [spec[0], spec[1], STRIKE_TOLERANCE, best])
	model.queue_free()

func _reset_player_settled() -> void:
	_reset_player()
	await _ticks(40)

func _run() -> void:
	_report = OS.get_cmdline_user_args().has("report")
	_nofade = OS.get_cmdline_user_args().has("nofade") # hard cuts: reproduces the pop the crossfades remove
	CharacterRegistry.config_path = CFG
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)

	await _spawn(&"warden", [&"katana", &"gauntlets"])
	_check(_model != null and _model.animator is SuperheroAnimator, "warden wears the Superhero animator")
	await _tuning_checks()
	await _transitions("warden")
	await _locomotion_checks("warden")
	await _layer_checks("warden")
	await _spawn(&"kagari", [&"katana", &"gauntlets"])
	_check(_model != null and _model.animator is SuperheroAnimator, "kagari wears the female Superhero body")
	if _model != null:
		await _transitions("kagari")
		await _locomotion_checks("kagari")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING # unlocks the KayKit chibi skins
	await _spawn(&"ronin", [&"katana", &"gauntlets"], &"ronin_chibi")
	_check(_model != null and not (_model.animator is SuperheroAnimator), "ronin chibi wears the KayKit body")
	if _model != null:
		await _transitions("ronin_chibi")
		await _locomotion_checks("ronin_chibi")

	await _enemy_checks("grunt", GRUNT)
	await _enemy_checks("elite", ELITE)

	for line in _log:
		print(line)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	print("ANIM_POLISH_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
