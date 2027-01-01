extends SmokeBase
## Native VI optional bypass: matched policies on an isolated validated I-V prefix fixture.
## Inputs only after native scene entry. No HP, pose, actor-state, cooldown, or save-reward injection.
const Prefix := preload("res://tests/playtest/support/r3_story_prefix_fixture.gd")
const Gate := preload("res://game/campaign/throne/logic/seal_gate.gd")
const Posts := preload("res://game/campaign/optional/posts.gd")
const ChapterStyle := preload("res://game/style/chapter/chapter_style.gd")
const Corruption := preload("res://game/progression/corruption/corruption.gd")
const MARS := &"chain_whip"
const VESPER := &"katana"
const HOOK := &"chain_whip_hook_pull"
const POINT := &"katana_single_point"
const BUDGET := 9000
const WALK: Array[Vector3] = [Vector3(0,0,-23), Vector3(3.5,0,-24.5), Vector3(4,0,-28.2)]
const OUT := Vector3(3,0,-22.5)
var _prefix := Prefix.new()
var _saved: Dictionary = {}
var _stem := ""
var _files: Array[String] = []
var _arena: Node3D
var _player: Node3D
var _post: RefCounted
var _observer: AshMasteryObserver
var _held: Dictionary = {}
var _row: Dictionary = {}
var _tick := 0
var _next_attack := 0
var _next_lock := 0
var _next_switch := 0
var _combo := 0
var _policy := ""
var _seed := 21
var _known: Dictionary = {}
var _seen_fuses: Dictionary = {}
var _seen_returns: Dictionary = {}
var _jumped_attacks: Dictionary = {}
var _hook_pending: Dictionary = {}
var _context_proved := false
var _recovery_proved := false
var _blocked_at_start := 0
var _log_path := ""
var _completed := 0

func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func _isolate() -> void:
	_stem = "user://r3-optional-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	_saved = {"mastery": AshWeaponMastery.save_path, "choice": AshStoryArsenal.choice_path,
		"style": ChapterStyle.save_path, "corruption": Corruption.save_path,
		"records": RunRecords.config_path, "throne": ThroneChapter.save_path, "logs": PlaytestLogger.log_dir,
		"mode": PlaytestSession.mode, "endless": PlaytestSession.endless, "tutorial": PlaytestSession.tutorial,
		"intro": PlaytestSession.intro_seen, "seed": PlaytestSession.fixed_seed, "chapter": CampaignBook.chapter,
		"vows": VowRun.ids(), "challenge": PlaytestSession.challenge_setup_pending}
	IsolatedUserConfig.begin("r3_optional_depth")
	AshWeaponMastery.save_path = _stem + "-mastery.cfg"
	AshStoryArsenal.choice_path = _stem + "-choice.cfg"
	ChapterStyle.save_path = _stem + "-style.cfg"
	Corruption.save_path = _stem + "-corruption.cfg"
	RunRecords.config_path = _stem + "-records.cfg"
	ThroneChapter.save_path = _stem + "-throne.cfg"
	PlaytestLogger.log_dir = _stem + "-logs"
	_files = [SkillProfile.config_path, InputSettings.config_path, CharacterRegistry.config_path, WeaponRegistry.config_path,
		AshWeaponMastery.save_path, AshStoryArsenal.choice_path, ChapterStyle.save_path, Corruption.save_path,
		RunRecords.config_path, ThroneChapter.save_path]
	InputSettings.reset_to_defaults()
	GameSettings.set_difficulty(&"normal")
	_check(CharacterRegistry.select(&"ronin"), "isolated Kane")
	VowRun.set_picked([])
	BossRematch.leave()
	AshR2TrainingSession.clear()
	_blocked_at_start = UserConfig.blocked_count

func _restore() -> void:
	_prefix.close()
	for path: String in _files:
		_remove(path)
	if DirAccess.dir_exists_absolute(PlaytestLogger.log_dir):
		for filename: String in DirAccess.get_files_at(PlaytestLogger.log_dir):
			_remove(PlaytestLogger.log_dir.path_join(filename))
		DirAccess.remove_absolute(PlaytestLogger.log_dir)
	AshWeaponMastery.save_path = _saved.mastery
	AshStoryArsenal.choice_path = _saved.choice
	ChapterStyle.save_path = _saved.style
	Corruption.save_path = _saved.corruption
	RunRecords.config_path = _saved.records
	ThroneChapter.save_path = _saved.throne
	PlaytestLogger.log_dir = _saved.logs
	PlaytestSession.mode = _saved.mode
	PlaytestSession.endless = _saved.endless
	PlaytestSession.tutorial = _saved.tutorial
	PlaytestSession.intro_seen = _saved.intro
	PlaytestSession.fixed_seed = _saved.seed
	PlaytestSession.challenge_setup_pending = _saved.challenge
	CampaignBook.chapter = _saved.chapter
	VowRun.set_picked(_saved.vows)
	IsolatedUserConfig.end()
	AshWeaponPower.invalidate()

func _hash(path: String) -> String:
	return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "missing"

func _protected_hashes() -> Dictionary:
	var out := {}
	for i: int in _prefix.paths.size():
		out["owner_%d" % i] = _hash(_prefix.paths[i])
	out["throne"] = _hash(ThroneChapter.save_path)
	out["profile"] = _hash(SkillProfile.config_path)
	out["records"] = _hash(RunRecords.config_path)
	out["story_choice"] = _hash(AshStoryArsenal.choice_path)
	out["lab_choice"] = _hash(WeaponRegistry.config_path)
	return out

func _reset_row(policy: String, seed_value: int) -> void:
	_policy = policy
	_seed = seed_value
	_tick = 0
	_next_attack = 0
	_next_lock = 0
	_next_switch = 0
	_combo = 0
	_held.clear()
	_known.clear()
	_seen_fuses.clear()
	_seen_returns.clear()
	_jumped_attacks.clear()
	_hook_pending = {}
	_context_proved = false
	_recovery_proved = false
	_row = {"grade":"native_staged_owner_prefix", "chapter":"VI", "layout":"authored", "seed":seed_value,
		"policy":policy, "source_head":PlaytestLogger._source_revision(), "seals":Gate.IDS.slice(0,5), "profile":"Kane/Normal zero mastery/upgrades at cohort start",
		"attempts":{}, "casts":[], "denied":[], "switches":[], "grapples":[], "fuses":[], "returns":[],
		"hit_rows":[], "blood_hits":{}, "issen":[], "damage":[], "souls":[], "enemy_deaths":[],
		"mastery_xp_per_hit":AshStoryArsenal.RULES.xp_per_hit,"mastery_cap_per_weapon_per_arena":AshStoryArsenal.RULES.run_xp_cap,
		"enemy_posture":null, "posture_reason":"both are grunt-derived without posture meters",
		"companion_route_arrows":0, "ally_hits":[], "wake_actors":[], "retreats":[], "ready_opportunities":0, "aim_wait_ticks":0, "fuse_interrupts":0,
		"return_punishes":0, "whiffs":0}

func _stage(policy: String, seed_value: int) -> bool:
	_reset_row(policy, seed_value)
	for path: String in [AshWeaponMastery.save_path, AshStoryArsenal.choice_path, ChapterStyle.save_path,
			Corruption.save_path, RunRecords.config_path, SkillProfile.config_path]:
		_remove(path)
	SkillRuntime.profile = null
	AshWeaponPower.invalidate()
	var fresh := SkillProfile.new()
	_check(fresh.save() == OK, "clean cohort profile")
	if not _prefix.setup(5, policy):
		_check(false, "validated I-V prefix")
		return false
	var run := GharothChapter.Run.new(_prefix.paths[5])
	var staged := run.start_new() and run.clear_demo() and run.free_first_cart() and run.claim_guard(0) and run.claim_guard(1)
	_check(staged, "stage actual VI bypass checkpoint by owner APIs")
	var verdict := Gate.inspect()
	_check(verdict.earned == Gate.IDS.slice(0,5) and verdict.missing == Gate.IDS.slice(5), "exact I-V seals, no VI")
	var slots: Array[StringName] = []
	slots.assign([VESPER] if policy == "solo" else [MARS,VESPER])
	_check(AshStoryArsenal.save_choice(slots, verdict.earned) == OK, "actual isolated story slots")
	_row["protected_before"] = _protected_hashes()
	_row["currency_before"] = fresh.cinders
	_row["paid_before"] = fresh.chapter_rewards.duplicate()
	return staged

func _open() -> bool:
	GharothChapter.run = GharothChapter.Run.new(_prefix.paths[5])
	if GharothChapter.run.load_save() != OK:
		_check(false, "cold native VI load")
		return false
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false
	PlaytestSession.intro_seen = true
	PlaytestSession.challenge_setup_pending = false
	PlaytestSession.fixed_seed = _seed
	CampaignBook.chapter = GharothChapter.ID
	seed(_seed)
	_arena = (load(GharothChapter.MAP) as PackedScene).instantiate() as Node3D
	root.add_child(_arena)
	current_scene = _arena
	_player = _arena.player
	input_target = _player
	_post = _arena._campaign_route.post
	_observer = _arena.get_node_or_null("WeaponMastery") as AshMasteryObserver
	_log_path = _arena.logger.log_path
	_check(_observer != null, "actual mastery observer")
	_player.weapon_log.connect(_weapon_log)
	_player.skill_used.connect(_skill_used)
	_player.skill_denied.connect(func(slot: int, reason: String) -> void: _row.denied.append([_tick, slot, reason]))
	_player.melee_hits_confirmed.connect(_melee_hits)
	_player.issen_performed.connect(_issen)
	_player.damaged.connect(func(event: Dictionary) -> void:
		_row.damage.append([_tick,event.get("attack",""),event.get("outcome",""),event.get("damage",0.0),event.get("health",0.0)]))
	_arena.souls.soul_dropped.connect(func(id: int, _value: int, enemy: int, _alive: int) -> void: _row.souls.append([id,enemy]))
	_arena._campaign_route.companion.arrow_landed.connect(func(_at: Vector3) -> void: _row.companion_route_arrows += 1)
	await _frames(20)
	_check(_player.active_weapon().id == (VESPER if _policy == "solo" else MARS), "actual story active weapon")
	_check(not AshR2TrainingSession.active_for_player(_player) and AshWeaponPower.story_skill_b(VESPER)
		and not AshWeaponPower.story_skill_b(MARS), "actual Story original, Mars B locked/Vesper B open")
	_check(_player.skills.skill(0).id == (&"katana_riposte" if _policy == "solo" else HOOK)
		and _player.skills.unlocked(1) == (_policy == "solo"), "native equipped A/B availability")
	_row["slots"] = _player.weapon_loadout.ids()
	_row["hp_start"] = _player.health
	_row["corruption_start"] = _arena._corruption.level
	_row["demon_scale"] = _player.demon_energy.gain_scale
	_row["unique_before"] = _arena._campaign_route.unique_kills()
	_check(_row.corruption_start == 0, "clean matched corruption")
	return true

func _close() -> void:
	_release()
	input_target = null
	_arena.queue_free()
	await _frames(4)
	_arena = null
	_player = null
	_observer = null
	_post = null
	Engine.time_scale = 1.0

func _set_key(code: int, down: bool) -> void:
	if bool(_held.get(code,false)) != down:
		_held[code] = down
		_key(code,down)

func _steer(world: Vector3) -> void:
	var dir := world.normalized()
	var x: float = dir.dot(_player.camera_right)
	var y: float = dir.dot(_player.camera_back)
	_set_key(KEY_D,x > 0.38)
	_set_key(KEY_A,x < -0.38)
	_set_key(KEY_S,y > 0.38)
	_set_key(KEY_W,y < -0.38)

func _release() -> void:
	for code: int in _held.keys():
		_set_key(code,false)
	_held.clear()

func _flat(to: Vector3) -> Vector3:
	return Vector3(to.x,0,to.z)

func _to(body: Node3D) -> Vector3:
	return _flat(body.global_position - _player.motor.global_position)

func _walk(at: Vector3, budget: int = 900) -> bool:
	_release()
	for _i: int in budget:
		var to := _flat(at - _player.motor.global_position)
		if to.length() <= 0.5:
			_release()
			return true
		if _player.is_dead():
			break
		_steer(to)
		await physics_frame
		_tick += 1
		_track()
	_release()
	return false

func _enter() -> bool:
	for at: Vector3 in WALK:
		if not await _walk(at):
			_check(false,"native walk failed at %s" % at)
			return false
		if at == WALK[1]:
			_check(_arena.grunts.is_empty(), "road wakes nobody")
	await _frames(6)
	_track()
	var pair_ok: bool = _arena.grunts.size() == 2 and _burster() != null and _chainer() != null and _arena.director.max_attackers == 2
	_check(pair_ok, "native bypass wakes real pair/two attack tokens")
	return pair_ok

func _burster() -> AshBurster:
	for body: Node in _arena.grunts:
		if is_instance_valid(body) and body is AshBurster and not body.is_dead():
			return body as AshBurster
	return null

func _chainer() -> AshChainbearer:
	for body: Node in _arena.grunts:
		if is_instance_valid(body) and body is AshChainbearer and body.has_method("is_returning") and not body.is_dead():
			return body as AshChainbearer
	return null

func _nearest() -> Node3D:
	var best: Node3D = null
	for body: Node in _arena.grunts:
		if is_instance_valid(body) and not body.is_dead() and (best == null or _to(body).length() < _to(best).length()):
			best = body
	return best

func _body(id: int) -> Node3D:
	for body: Node in _arena.grunts:
		if is_instance_valid(body) and int(body.stable_id) == id:
			return body
	return null

func _kind(body: Node) -> String:
	return "burster" if body is AshBurster else "chainer" if body is AshChainbearer else "other"

func _track() -> void:
	for body: Node in _arena.grunts:
		if not is_instance_valid(body):
			continue
		var id: int = body.stable_id
		if not _known.has(id):
			_known[id] = true
			_row.wake_actors.append({"tick":_tick,"id":id,"kind":_kind(body),"position":_vec(body.global_position),"hp":body.receiver.health})
			if not body.died.is_connected(_on_body_death):
				body.died.connect(_on_body_death)
		var key := "%d:%d" % [id,body.attacks_started]
		if body is AshBurster and body.state == AshGrunt.State.WINDUP and not _seen_fuses.has(key):
			_seen_fuses[key] = true
			_row.fuses.append({"tick":_tick,"id":id,"serial":body.attacks_started,"distance":_to(body).length(),"pos":_vec(body.global_position),
				"ready":_player.skills.cooldown_left_ticks(0)==0,"neutral":_player.is_neutral(),"grounded":_player.motor.is_on_floor()})
		if body is AshChainbearer and body.has_method("is_returning") and body.is_returning() and body.state == AshGrunt.State.RECOVERY and not _seen_returns.has(key):
			_seen_returns[key] = true
			_row.returns.append({"tick":_tick,"id":id,"serial":body.attacks_started,"distance":_to(body).length()})
	if not _hook_pending.is_empty() and _hook_pending.has("hit_tick") and not _hook_pending.has("observed"):
		var body := _body(int(_hook_pending.id))
		if _tick > int(_hook_pending.hit_tick) and is_instance_valid(body):
			_hook_pending.observed = true
			_hook_pending.after_state = body.state
			_hook_pending.after_distance = _to(body).length()
			_hook_pending.yank_time = body._yank_time
			_hook_pending.yank_vector = _vec(body._yank_vec)
			if bool(_hook_pending.get("fusing_at_hit",false)) and body.state != AshGrunt.State.WINDUP and _hook_pending.get("response","") == "yank" and not body.has_meta(&"self_burst"):
				_row.fuse_interrupts += 1
				_context_proved = true
			_row["hook_observation"] = _hook_pending.duplicate(true)

func _on_body_death(body: Node) -> void:
	# Pooled bodies get a new stable id and this one listener stays on the same Node.
	_row.enemy_deaths.append([_tick,int(body.stable_id),_kind(body),body.has_meta(&"self_burst")])

func _vec(v: Vector3) -> Array[float]:
	return [snappedf(v.x,0.01),snappedf(v.y,0.01),snappedf(v.z,0.01)]

func _weapon_log(event: String, data: Dictionary) -> void:
	if event == "weapon_switch":
		_row.switches.append({"tick":_tick,"data":data.duplicate()})
	elif event == "grapple":
		_row.grapples.append({"tick":_tick,"data":data.duplicate()})
		if not _hook_pending.is_empty() and int(data.get("target",-1)) == int(_hook_pending.id):
			_hook_pending.response = data.get("response","")

func _skill_used(slot: int, skill: AshSkillDef) -> void:
	_row.casts.append({"tick":_tick,"slot":slot,"skill":String(skill.id),"weapon":String(_player.active_weapon().id),
		"instance":_player.action_runner.instance_id,"cd":_player.skills.cooldown_left_ticks(slot)})
	if skill.id == HOOK and not _hook_pending.is_empty():
		_hook_pending.instance = _player.action_runner.instance_id

func _blood(weapon: StringName, event: Dictionary) -> void:
	if float(event.get("health_before",0)) > float(event.get("health_after",0)):
		_row.blood_hits[String(weapon)] = int(_row.blood_hits.get(String(weapon),0)) + 1

func _melee_hits(action: CombatAction, events: Array[Dictionary]) -> void:
	var weapon: StringName = _player.active_weapon().id
	for event: Dictionary in events:
		var body := _body(int(event.get("receiver_id",-1)))
		var returning: bool = is_instance_valid(body) and body.has_method("is_returning") and body.is_returning()
		var state: int = body.state if is_instance_valid(body) else -1
		_blood(weapon,event)
		_row.hit_rows.append({"tick":_tick,"weapon":String(weapon),"action":String(action.action_id),"id":event.get("receiver_id",-1),
			"kind":_kind(body),"instance":event.get("attack_instance",-1),"before":event.get("health_before",0),"after":event.get("health_after",0),
			"state":state,"returning":returning,"facing":_vec(_player.motor.facing)})
		if action.action_id == &"chain_whip_skill_hook" and not _hook_pending.is_empty() and int(event.get("receiver_id",-1)) == int(_hook_pending.id):
			_hook_pending.hit_tick = _tick
			_hook_pending.fusing_at_hit = state == AshGrunt.State.WINDUP
			_hook_pending.hp_lost = float(event.get("health_before",0)) - float(event.get("health_after",0))
		if weapon == VESPER and returning and state == AshGrunt.State.RECOVERY and float(event.get("health_before",0)) > float(event.get("health_after",0)):
			_row.return_punishes += 1
			_recovery_proved = true

func _issen(kind: String, target: Node) -> void:
	var receiver := target.get_node_or_null("HitReceiver") as HitReceiver if is_instance_valid(target) else null
	var event: Dictionary = receiver.last_event if receiver != null else {}
	_row.issen.append({"tick":_tick,"kind":kind,"target":int(target.stable_id) if is_instance_valid(target) else -1,
		"weapon":String(_player.active_weapon().id),"before":event.get("health_before",0),"after":event.get("health_after",0)})
	if String(event.get("style_event","")).begins_with("issen"):
		_blood(_player.active_weapon().id,event)

func _aim(target: Node3D) -> bool:
	if not is_instance_valid(target):
		return false
	_set_key(KEY_Q,true)
	var locked := int(_player._target_snapshot.get("locked_id",0))
	if locked == int(target.stable_id):
		return true
	if locked != 0 and _tick >= _next_lock:
		_tap(KEY_E)
		_next_lock = _tick + 12
	_row.aim_wait_ticks += 1
	_steer(_to(target))
	return false

func _press(action: String, code: int) -> void:
	_row.attempts[action] = int(_row.attempts.get(action,0)) + 1
	_tap(code)

func _hook(burster: AshBurster, contextual: bool) -> bool:
	if _player.active_weapon().id != MARS or _player.skills.cooldown_left_ticks(0) > 0 or not _player.is_neutral() or not _player.motor.is_on_floor():
		return false
	var target: Node3D = burster if contextual else _nearest()
	if not is_instance_valid(target):
		return false
	var distance := _to(target).length()
	if contextual and (burster.state != AshGrunt.State.WINDUP or burster._fuse_left() < 0.36):
		return false
	if distance > 6.0:
		_steer(_to(target))
		return false
	if not _aim(target):
		return false
	_steer(Vector3.ZERO)
	_hook_pending = {"id":target.stable_id,"tick":_tick,"distance":distance,"fuse":burster._fuse_left() if contextual else -1,
		"locked":_player._target_snapshot.get("locked_id",0),"motor":_vec(_player.motor.global_position),"target":_vec(target.global_position)}
	_row.ready_opportunities += 1
	_press("hook",KEY_SEMICOLON)
	_next_attack = _tick + 40
	return true

func _defend() -> bool:
	var coming: Node3D = null
	var secs := 0.41
	for body: Node in _arena.grunts:
		if not is_instance_valid(body) or body.is_dead():
			continue
		var threat: Dictionary = body.get_threat()
		if bool(threat.get("threatening",false)) and float(threat.get("seconds_to_strike",9)) < secs:
			coming = body
			secs = float(threat.seconds_to_strike)
	if coming == null:
		_set_key(KEY_L,false)
		return false
	_aim(coming)
	_steer(_to(coming))
	_set_key(KEY_L,true)
	return true

func _step() -> void:
	var burster := _burster()
	var chainer := _chainer()
	var target := _nearest()
	if target == null:
		_release()
		return
	var contextual := _policy in ["context","lifecycle"]
	if contextual and is_instance_valid(burster) and _hook(burster,true):
		_set_key(KEY_L,false)
		return
	# Context policy wants a real completed return, not a perfect-guard interruption.
	# After the ordinary burster is gone, withhold normal attacks while the Chainer earns its two-sweep sequence.
	if contextual and not is_instance_valid(burster) and is_instance_valid(chainer) and not _recovery_proved:
		_set_key(KEY_L,false)
		_aim(chainer)
		var second_recovery: bool = chainer.is_returning() and chainer.state == AshGrunt.State.RECOVERY
		if not second_recovery:
			if chainer.state in [AshGrunt.State.WINDUP,AshGrunt.State.ACTIVE]:
				_steer(Vector3.ZERO)
				var threat: Dictionary = chainer.get_threat()
				var attack_key := "%d:%d" % [chainer.stable_id,chainer.attacks_started]
				if bool(threat.get("threatening",false)) and float(threat.get("seconds_to_strike",9.0)) <= 0.38 \
						and _player.motor.is_on_floor() and _player.is_neutral() and not _jumped_attacks.has(attack_key):
					_jumped_attacks[attack_key] = true
					_press("evade_return_sequence",KEY_SPACE)
				return
			_steer(_to(chainer) if _to(chainer).length() > 2.0 else Vector3.ZERO)
			return
	elif _defend():
		return
	if _policy == "ready" and _hook(burster,false):
		return
	var returning: bool = is_instance_valid(chainer) and chainer.is_returning() and chainer.state == AshGrunt.State.RECOVERY
	if contextual and returning and (not is_instance_valid(burster) or _context_proved):
		if _player.active_weapon().id == MARS and bool(_player.get_feedback_state().switch_ready) and _tick >= _next_switch:
			_aim(chainer)
			_press("swap",KEY_TAB)
			_next_switch = _tick + 30
			return
		if _player.active_weapon().id == VESPER and _player.is_neutral() and _tick >= _next_attack and _to(chainer).length() <= 3.5 and _aim(chainer):
			_steer(Vector3.ZERO)
			_press("return_punish",KEY_P if _player.skills.cooldown_left_ticks(1) == 0 else KEY_J)
			_next_attack = _tick + 24
			return
	# While the burster lives, contextual Mars does not spend the ready Hook outside a fuse.
	if contextual and is_instance_valid(burster) and _player.active_weapon().id == MARS:
		target = burster
		if not _context_proved and burster.state != AshGrunt.State.WINDUP:
			_aim(burster)
			_steer(_to(burster))
			return
		if not _context_proved:
			_aim(burster)
			_steer(Vector3.ZERO)
			return
	if not _aim(target):
		return
	var to := _to(target)
	var reach := 2.0 if _player.active_weapon().id == MARS else 1.7
	if to.length() > reach:
		_steer(to)
		_combo = 0
		return
	_steer(Vector3.ZERO)
	if _tick < _next_attack or _player.is_committed():
		return
	var key := KEY_K if _combo % 3 == 2 else KEY_J
	_press("normal",key)
	_combo += 1
	_next_attack = _tick + (30 if key == KEY_K else 14)

func _hits_on(id: int) -> int:
	var count := 0
	for hit: Dictionary in _row.hit_rows:
		if int(hit.id) == id and float(hit.before) > float(hit.after):
			count += 1
	for hit: Dictionary in _row.issen:
		if int(hit.target) == id and float(hit.before) > float(hit.after):
			count += 1
	return count

func _fight(lifecycle: bool = false) -> void:
	var stepped := 0
	var retreated := false
	var renewed_id := -1
	while stepped < BUDGET and not _player.is_dead() and not _post.cleared():
		if lifecycle and not retreated and _arena.grunts.size() == 1 and _hits_on(int(_nearest().stable_id)) > 0:
			var survivor := _nearest()
			var kind := _kind(survivor)
			var hp: float = survivor.receiver.health
			var hits_before := _hits_on(int(survivor.stable_id))
			var old_id: int = survivor.stable_id
			var xp: Dictionary = _observer._earned.duplicate()
			var left := await _walk(OUT,600)
			await _frames(10)
			var gone: bool = _arena.grunts.is_empty()
			await _walk(WALK[2],600)
			await _frames(6)
			var new_body := _nearest()
			var restored: bool = is_instance_valid(new_body) and _kind(new_body) == kind and _arena.grunts.size() == 1 and is_equal_approx(new_body.receiver.health,new_body.receiver.max_health)
			renewed_id = int(new_body.stable_id) if is_instance_valid(new_body) else -1
			_row.retreats.append({"after_real_death":true,"left":left,"dismissed":gone,"survivor":kind,"hp_before":hp,
				"old_id":old_id,"new_id":renewed_id,"old_hits":hits_before,"restored":restored,"earned_before":xp})
			_check(left and gone and restored,"real kill/retreat: only living body resets")
			retreated = true
		_step()
		await physics_frame
		_tick += 1
		stepped += 1
		_track()
	_release()
	_row["fight_ticks"] = stepped
	_row["outcome"] = "clear" if _post.cleared() else "death" if _player.is_dead() else "bound"
	_row["hp_end"] = _player.health
	_row["corruption_end"] = _arena._corruption.level
	_row["unique_after"] = _arena._campaign_route.unique_kills()
	_row["live_left"] = _arena.grunts.size()
	_row["director_after"] = _arena.director.max_attackers
	_row["style"] = _arena.style_meter.snapshot()
	_row["demon"] = _player.demon_energy.value
	_row["pending"] = {"katana":_observer.pending_xp(VESPER),"chain_whip":_observer.pending_xp(MARS)}
	_row["earned"] = _observer._earned.duplicate()
	if renewed_id > 0:
		_row["renewed_blood_hits"] = _hits_on(renewed_id)
		_check(_row.renewed_blood_hits > 0,"real player blood hits repeat on survivor after retreat/re-entry")

func _finalize_row() -> void:
	var hit_instances := {}
	for row: Dictionary in _row.hit_rows:
		hit_instances["%s:%s" % [row.weapon,row.instance]] = true
	for cast: Dictionary in _row.casts:
		if not hit_instances.has("%s:%s" % [cast.weapon,cast.instance]):
			_row.whiffs += 1
	var before: Dictionary = _row.protected_before
	await _close()
	_collect_ally_hits()
	var after := _protected_hashes()
	var profile := SkillProfile.load_profile()
	var mastery := AshWeaponMastery.load_saved()
	_row["protected_after"] = after
	_row["protected_equal"] = before == after
	_row["paid_after"] = profile.chapter_rewards
	_row["currency_after"] = profile.cinders
	_row["cold_mastery"] = mastery.xp
	_row["style_save"] = _hash(ChapterStyle.save_path)
	_row["corruption_save"] = _hash(Corruption.save_path)
	_row["blocked_writes"] = UserConfig.blocked_count - _blocked_at_start
	_check(before == after and profile.cinders == _row.currency_before and profile.chapter_rewards == _row.paid_before,
		"protected owner/choice/currency/paid ledger unchanged after actual exit")
	_check(_row.unique_before == _row.unique_after and _row.souls.is_empty(), "optional combat adds no route kills or souls")
	for weapon: StringName in [VESPER,MARS]:
		var count := int(_row.blood_hits.get(String(weapon),0))
		var expected := mini(count * AshStoryArsenal.RULES.xp_per_hit,AshStoryArsenal.RULES.run_xp_cap)
		_check(mastery.xp_of(weapon) == expected and int(_row.earned.get(weapon,0)) == expected,
			"real blood hits match observer and cold XP %s (%d/%d)" % [weapon,count,mastery.xp_of(weapon)])
	_check(_row.blocked_writes == 0, "no attempts to write protected real files")
	print("R3_OPTIONAL_ROW ",JSON.stringify(_row))
	_completed += 1
	if _policy == "lifecycle":
		await _cold_repeat(mastery.xp.duplicate())
	_prefix.close()

func _collect_ally_hits() -> void:
	for line: String in FileAccess.get_file_as_string(_log_path).split("\n",false):
		var parsed: Variant = JSON.parse_string(line)
		if parsed is Dictionary and parsed.get("event") == "ally_hit":
			_row.ally_hits.append({"id":parsed.grunt,"damage":parsed.damage,"hp_after":parsed.hp_after})

## One new natural hit after a cold map reload of the same fixture (no deliberate farming).
func _cold_repeat(previous: Dictionary) -> void:
	_reset_row("cold_reentry",_seed)
	_row.profile = "same lifecycle save and actual carried mastery; no injected XP"
	var before := _protected_hashes()
	_row["previous_mastery"] = previous
	if not await _open():
		_check(false,"cold re-entry opens real map")
		return
	if await _enter():
		for _i: int in 900:
			if _player.is_dead() or not _row.blood_hits.is_empty():
				break
			_step()
			await physics_frame
			_tick += 1
			_track()
		_release()
		_row["outcome"] = "actual_hit" if not _row.blood_hits.is_empty() else "bounded_no_hit"
		_row["pending"] = {"katana":_observer.pending_xp(VESPER),"chain_whip":_observer.pending_xp(MARS)}
		_row["earned"] = _observer._earned.duplicate()
		_row["hp_end"] = _player.health
		_row["unique_after"] = _arena._campaign_route.unique_kills()
		var live_left: bool = not _player.is_dead() and await _walk(OUT,600)
		_row["left"] = live_left
		_check(_row.outcome == "actual_hit" and live_left,"cold re-entry real hit plus exit")
	await _close()
	_collect_ally_hits()
	var after := _protected_hashes()
	var cold := AshWeaponMastery.load_saved()
	_row["cold_mastery"] = cold.xp
	_row["protected_equal"] = before == after
	_row["protected_before"] = before
	_row["protected_after"] = after
	_check(before == after and _row.souls.is_empty() and _row.unique_before == _row.get("unique_after",-1),"cold hit/exit does not advance optional route/rewards")
	for weapon: StringName in [VESPER,MARS]:
		var gained := mini(int(_row.blood_hits.get(String(weapon),0)) * AshStoryArsenal.RULES.xp_per_hit,AshStoryArsenal.RULES.run_xp_cap)
		_check(cold.xp_of(weapon) == int(previous.get(weapon,0)) + gained and int(_row.get("earned",{}).get(weapon,0)) == gained,
			"cold repeat credits only actual new blood hits")
	print("R3_OPTIONAL_ROW ",JSON.stringify(_row))

func _cohort(policy: String, seed_value: int) -> void:
	if not _stage(policy,seed_value) or not await _open():
		_prefix.close()
		return
	var calm: int = _arena.director.max_attackers
	if await _enter():
		if policy == "lifecycle":
			var left := await _walk(OUT,600)
			await _frames(6)
			var dismissed: bool = _arena.grunts.is_empty() and _arena.director.max_attackers == calm
			await _walk(WALK[2],600)
			await _frames(6)
			_track()
			var pair_restored: bool = _arena.grunts.size() == 2 and _arena.director.max_attackers == 2
			_row.retreats.append({"before_fight":true,"left":left,"dismissed":dismissed,"pair":pair_restored})
			_check(left and dismissed and pair_restored,"live pair retreats and returns; director restored")
		await _fight(policy == "lifecycle")
		if policy == "solo":
			_check(_row.outcome == "clear","native solo Vesper clear")
		elif policy == "context":
			_check(_context_proved and _recovery_proved,"native contextual Hook and legal re-equipped Vesper recovery hit")
		elif policy == "lifecycle":
			_check(_row.retreats.size() >= 2 and _row.outcome == "clear","real survivor re-entry and native lifecycle clear")
		if _row.outcome == "clear":
			_check(_row.director_after == calm,"director restores original budget on actual clear")
		await _finalize_row()
	else:
		_row["outcome"] = "invalid_entry"
		print("R3_OPTIONAL_ROW ",JSON.stringify(_row))
		await _close()
		_prefix.close()

func _run() -> void:
	_isolate()
	var only := OS.get_cmdline_user_args()
	var expected := 0
	var seeds: Array[int] = [21]
	if only.is_empty():
		seeds.append(61)
	for seed_value: int in seeds:
		for policy: String in ["solo","ready","context","lifecycle"]:
			if (only.is_empty() or policy in only) and (seed_value == 21 or policy != "lifecycle"):
				expected += 1
				await _cohort(policy,seed_value)
	_check(_completed == expected and expected > 0, "all requested cohort rows completed")
	_restore()
	_finish("R3_OPTIONAL_DEPTH_SMOKE")
