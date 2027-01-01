extends SmokeBase
## Native bounded bot observations; no forced boss state, HP or Demon Energy.
const Prefix := preload("res://tests/playtest/support/r3_story_prefix_fixture.gd")
const Gate := preload("res://game/campaign/throne/logic/seal_gate.gd")
const Corruption := preload("res://game/progression/corruption/corruption.gd")
const ChapterStyle := preload("res://game/style/chapter/chapter_style.gd")
const SEEDS: Array[int] = [27,61,21]
const BOSS_BUDGET := 900
const ROAD_BUDGET := 900

var _prefix := Prefix.new()
var _saved: Dictionary = {}
var _stem := ""
var _isolated: Array[String] = []
var _arena: Node3D
var _player: Node3D
var _held: Dictionary = {}
var _tick := 0
var _seed := 0
var _last_dodge := -100
var _last_attack := -100
var _last_absorb := -100
var _attack_index := 0
var _meter_last := 0.0
var _meter_peak := 0.0
var _first_full := -1
var _ultimate_starts := 0
var _ultimate_presses := 0
var _absorbed := 0
var _dropped := 0
var _absorb_presses := 0
var _actual_loss := 0.0
var _defence: Dictionary = {}
var _receipts: Array[Dictionary] = []
var _beat: Dictionary = {}
var _beats: Array[Dictionary] = []
var _openings := 0
var _watched: Dictionary = {}
var _source := ""

func _run() -> void:
	_isolate()
	for selected_seed: int in SEEDS:
		await _rematch(selected_seed)
	for level: int in [0,1]:
		await _road(level)
	_restore()
	_finish("R3_BOSS_RHYTHM_SMOKE")

func _isolate() -> void:
	_stem = "user://r3-rhythm-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	_saved = {"mastery":AshWeaponMastery.save_path,"style":ChapterStyle.save_path,"corruption":Corruption.save_path,
		"choice":AshStoryArsenal.choice_path,"records":RunRecords.config_path,"logs":PlaytestLogger.log_dir,
		"throne":ThroneChapter.save_path,"mode":PlaytestSession.mode,"tutorial":PlaytestSession.tutorial,
		"endless":PlaytestSession.endless,"intro":PlaytestSession.intro_seen,"seed":PlaytestSession.fixed_seed,
		"chapter":CampaignBook.chapter,"vows":VowRun.ids()}
	IsolatedUserConfig.begin("r3_boss_rhythm")
	AshWeaponMastery.save_path = _stem+"-mastery.cfg"
	ChapterStyle.save_path = _stem+"-style.cfg"
	Corruption.save_path = _stem+"-corruption.cfg"
	AshStoryArsenal.choice_path = _stem+"-choice.cfg"
	RunRecords.config_path = _stem+"-records.cfg"
	ThroneChapter.save_path = _stem+"-throne.cfg"
	PlaytestLogger.log_dir = _stem+"-logs"
	_isolated = [AshWeaponMastery.save_path,ChapterStyle.save_path,Corruption.save_path,AshStoryArsenal.choice_path,
		RunRecords.config_path,ThroneChapter.save_path]
	InputSettings.reset_to_defaults()
	GameSettings.set_difficulty(&"normal")
	_check(CharacterRegistry.select(&"ronin"),"isolated Kane")
	VowRun.set_picked([])
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false
	AshR2TrainingSession.clear()

func _wipe_case() -> void:
	for path: String in _isolated:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	if FileAccess.file_exists(SkillProfile.config_path):
		DirAccess.remove_absolute(SkillProfile.config_path)
	SkillRuntime.profile = null
	AshWeaponPower.invalidate()

func _restore() -> void:
	_prefix.close()
	_wipe_case()
	for file: String in DirAccess.get_files_at(PlaytestLogger.log_dir):
		DirAccess.remove_absolute(PlaytestLogger.log_dir.path_join(file))
	DirAccess.remove_absolute(PlaytestLogger.log_dir)
	AshWeaponMastery.save_path = _saved.mastery
	ChapterStyle.save_path = _saved.style
	Corruption.save_path = _saved.corruption
	AshStoryArsenal.choice_path = _saved.choice
	RunRecords.config_path = _saved.records
	ThroneChapter.save_path = _saved.throne
	PlaytestLogger.log_dir = _saved.logs
	PlaytestSession.mode = _saved.mode
	PlaytestSession.tutorial = _saved.tutorial
	PlaytestSession.endless = _saved.endless
	PlaytestSession.intro_seen = _saved.intro
	PlaytestSession.fixed_seed = _saved.seed
	CampaignBook.chapter = _saved.chapter
	VowRun.set_picked(_saved.vows)
	IsolatedUserConfig.end()
	AshWeaponPower.invalidate()

func _hash() -> Array[String]:
	var paths: Array[String] = _prefix.paths + _isolated
	paths.append(SkillProfile.config_path)
	var result: Array[String] = []
	for path: String in paths:
		result.append(FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "missing")
	return result

func _key_real(code: Key, down: bool) -> void:
	if _held.get(code,false) == down:
		return
	_held[code] = down
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _press(code: Key) -> void:
	_key_real(code,true)
	_key_real(code,false)

func _steer(world: Vector3) -> void:
	var dir := world.normalized()
	var x := dir.dot(_player.camera_right)
	var y := dir.dot(_player.camera_back)
	for pair: Array in [[KEY_D,x>0.38],[KEY_A,x< -0.38],[KEY_S,y>0.38],[KEY_W,y< -0.38]]:
		_key_real(pair[0],pair[1])

func _release() -> void:
	for code: Variant in _held.keys():
		_key_real(code,false)
	_held.clear()

func _off(body: Node3D) -> Vector3:
	return (body.global_position - _player.motor.global_position)*Vector3(1,0,1)

func _reset_observations(selected_seed: int, source: String) -> void:
	_seed = selected_seed
	_source = source
	_tick = 0
	_last_dodge = -100
	_last_attack = -100
	_last_absorb = -100
	_attack_index = 0
	_meter_last = 0.0
	_meter_peak = 0.0
	_first_full = -1
	_ultimate_starts = 0
	_ultimate_presses = 0
	_absorbed = 0
	_dropped = 0
	_absorb_presses = 0
	_actual_loss = 0.0
	_defence.clear()
	_receipts.clear()
	_beat.clear()
	_beats.clear()
	_openings = 0
	_watched.clear()

func _ready_arena() -> bool:
	for frame: int in 600:
		await process_frame
		if current_scene != null and current_scene.get("ready_ok") == true:
			_arena = current_scene as Node3D
			break
	_check(is_instance_valid(_arena) and _arena.ready_ok,"native campaign arena ready")
	if not is_instance_valid(_arena) or not _arena.ready_ok:
		return false
	_player = _arena.player
	_check(_player.weapon_loadout.ids() == [&"katana"] and _player.get_meta("character_id") == &"ronin"
		and _player.skills.skill(0).id == AshSkillSet.for_weapon(WeaponRegistry.get_def(&"katana")).a.id,
		"Kane Vesper only, original skill")
	_check(_player.demon_energy.value == 0.0,"native meter starts empty")
	_player.damaged.connect(func(e: Dictionary)->void:
		var result: String = e.outcome
		_defence[result] = int(_defence.get(result,0))+1
		_actual_loss += float(e.damage)
		_receipts.append({"tick":_tick,"type":"incoming","outcome":result,"damage":e.damage,"raw":e.raw_damage,"attack":e.attack}))
	_player.issen_performed.connect(func(kind: String,_target: Node)->void:
		_meter_event("issen_"+kind,{}))
	_player.ultimate_started.connect(func()->void:
		_ultimate_starts += 1
		_meter_event("ultimate_spend",{}))
	_arena.souls.soul_dropped.connect(func(_id: int,_value: int,_enemy: int,_live: int)->void:
		_dropped += 1)
	_arena.souls.absorbed.connect(func(count: int,heal: float)->void:
		_absorbed += count
		_meter_event("absorbed",{"count":count,"heal":heal}))
	await _frames(10)
	return true

func _close(retain_prefix: bool=false) -> void:
	_release()
	input_target = null
	if is_instance_valid(_arena):
		_arena.queue_free()
	for frame: int in 5:
		await process_frame
	paused = false
	Engine.time_scale = 1.0
	_arena = null
	_player = null
	CampaignBook.reset()
	if not retain_prefix:
		_prefix.close()

func _watch(body: AshGrunt) -> void:
	if _watched.has(body.stable_id):
		return
	_watched[body.stable_id] = true
	# Native pooled bodies retain signal connections across different life IDs.
	if not body.hit_taken.is_connected(_hit_taken):
		body.hit_taken.connect(_hit_taken)

func _hit_taken(body: Node,event: Dictionary) -> void:
	var style: String = String(event.get("style_event",""))
	var loss: float = float(event.get("health_before",0.0))-float(event.get("health_after",0.0))
	var info := {"target":body.get("stable_id"),"move":style,"loss":loss,"instance":event.get("attack_instance",0),
		"target_state":body.get_state_label()}
	# The Issen signal, not the receiver hit, is the actual Style/Demon source.
	if style.begins_with("issen") or EnemyStatus.is_status_damage(style):
		_receipts.append({"tick":_tick,"type":"receipt","data":info})
	else:
		_meter_event("hit",info)

func _meter_event(source: String,info: Dictionary) -> void:
	var value: float = _player.demon_energy.value
	var rows: Array[Dictionary] = _arena.style_meter.breakdown()
	var row: Dictionary = rows.back() if not rows.is_empty() else {}
	var relevant: bool = (source == "hit" and row.get("event","") == "hit" and row.get("move","") == info.get("move","")) or row.get("event","") == source
	var receipt := {"tick":_tick,"type":"meter","source":source,"before":_meter_last,"after":value,"delta":value-_meter_last,"data":info,
		"style":row if relevant else {}}
	_receipts.append(receipt)
	# Verify the actual credited increment against the public authored gain rule.
	var expected: float = 0.0
	var energy: AshDemonEnergy = _player.demon_energy
	if source == "absorbed":
		expected = minf(float(info.count)*energy.tuning.energy_per_soul*energy.gain_scale,energy.tuning.max_energy-_meter_last)
		_check(is_equal_approx(value-_meter_last,expected),"real soul receipt matches actual gain scale")
	elif source == "ultimate_spend":
		_check(is_equal_approx(_meter_last,energy.tuning.max_energy) and is_zero_approx(value),"natural full meter spent by actual Ultimate")
	elif relevant:
		if float(row.get("issen",1.0)) >= 1.0 and (source != "hit" or float(row.get("novelty",1.0)) >= energy.tuning.min_novelty) and not String(row.get("move","")).begins_with("ultimate"):
			expected = minf(float(row.delta)*energy.tuning.energy_per_style_point*energy.gain_scale,energy.tuning.max_energy-_meter_last)
		_check(is_equal_approx(value-_meter_last,expected),"actual Style novelty/Issen gain receipt follows tuning")
	_meter_last = value
	_meter_peak = maxf(_meter_peak,value)
	if _player.demon_energy.is_full() and _first_full < 0:
		_first_full = _tick

func _sample_meter() -> void:
	var value: float = _player.demon_energy.value
	if not is_equal_approx(value,_meter_last):
		_meter_event("frame_delta",{})
	_meter_peak = maxf(_meter_peak,value)
	if _player.demon_energy.is_full() and _first_full < 0:
		_first_full = _tick

func _fight(body: AshGrunt, only_recovery: bool) -> void:
	var off := _off(body)
	var threat: Dictionary = body.get_threat()
	var imminent: bool = threat.get("threatening",false) and float(threat.get("seconds_to_strike",9.0)) < 0.16
	var block: bool = imminent and not threat.get("unblockable",false)
	_key_real(KEY_L,block)
	if imminent and not block and _tick-_last_dodge > 30:
		_steer(-off)
		_press(KEY_F)
		_last_dodge = _tick
		return
	var recover: bool = body.state == AshGrunt.State.RECOVERY
	_steer(off if off.length()>1.55 or _player.motor.facing.dot(off.normalized())<0.5 else Vector3.ZERO)
	if imminent or not _player.is_neutral() or off.length()>2.35 or _tick-_last_attack<14:
		return
	if not recover and only_recovery:
		return
	if _player.demon_energy.is_full() and recover and _player.motor.is_on_floor():
		_receipts.append({"tick":_tick,"type":"input","key":"V","target_state":body.get_state_label(),
			"meter":_player.demon_energy.value,"range":off.length()})
		_press(KEY_V)
		_ultimate_presses += 1
	else:
		# Varied ordinary legal input; no attack forced into action runner.
		var key: Key = KEY_K if _attack_index%3==1 else KEY_J
		_receipts.append({"tick":_tick,"type":"input","key":"K" if key==KEY_K else "J",
			"target_state":body.get_state_label(),"range":off.length()})
		_press(key)
		_attack_index += 1
	_last_attack = _tick

func _record_beat(boss: AshElite,old_state: int) -> void:
	var now: int = boss.state
	var changed: bool = now != old_state
	var threat: Dictionary = boss.get_threat()
	if changed and now == AshGrunt.State.WINDUP:
		if not _beat.is_empty():
			_finish_beat(boss,"next_windup")
		var index: int = boss.get("_combo_idx")
		var kind: String = boss.get("_kind")
		var seconds: float = boss.last_windup_seconds
		var third: bool = kind=="combo" and index==AshElite.COMBO_HITS
		var held: bool = third and seconds>AshDifficulty.windup(AshElite.COMBO_LINK_WINDUP)+1.0/60.0
		_beat = {"seed":_seed,"kind":kind,"combo_index":index,"held_third":held,"windup_tick":_tick,
			"authored_seconds":seconds,"threat_initial":threat.get("seconds_to_strike",-1.0),"cue_tick":-1,"active_tick":-1,"next":"","next_tick":-1}
	if not _beat.is_empty() and now == AshGrunt.State.WINDUP and threat.get("in_cue",false) and _beat.cue_tick<0:
		_beat.cue_tick = _tick
	if changed and now == AshGrunt.State.ACTIVE and not _beat.is_empty():
		_beat.active_tick = _tick
		_beat.actual_windup_ticks = _tick-int(_beat.windup_tick)
	if changed and now in [AshGrunt.State.LINK,AshGrunt.State.RECOVERY,AshGrunt.State.STAGGER,AshGrunt.State.DEAD] and not _beat.is_empty():
		if now==AshGrunt.State.RECOVERY:
			_openings+=1
		_finish_beat(boss,boss.get_state_label())

func _finish_beat(boss: AshElite,reason: String) -> void:
	_beat.next = reason
	_beat.next_tick = _tick
	_beat.attack_result = boss.last_attack_result
	_beat.next_state = str(AshGrunt.State.find_key(boss.state))
	_beats.append(_beat.duplicate(true))
	print("R3_BOSS_BEAT ",JSON.stringify(_beat))
	_beat.clear()

func _rematch(selected_seed: int) -> void:
	_wipe_case()
	_check(_prefix.setup(1,"rematch"),"validated Seal I rematch entitlement fixture")
	if _prefix.paths.is_empty(): return
	_check(BossRematch.beaten().has(VeyrChapter.ID) and AshStoryArsenal.save_choice([&"katana"] as Array[StringName],Gate.inspect().earned) == OK,"actual rematch available, Vesper-only choice")
	_reset_observations(selected_seed,"native_rematch")
	PlaytestSession.fixed_seed = selected_seed
	seed(selected_seed)
	var before := _hash()
	BossRematch.start(self,VeyrChapter.ID)
	if not await _ready_arena():
		await _close()
		return
	_check(BossRematch.active() and _arena._corruption==null and _player.demon_energy.gain_scale==1.0,"rematch no Corruption, normal Demon gain")
	var route: Variant = _arena._campaign_route
	var target: Vector3 = route.layout.point("06")+Vector3(0,0,-1.5)
	var boss: AshElite
	for frame: int in 900:
		if is_instance_valid(route.field.boss):
			boss = route.field.boss as AshElite
			break
		_steer((target-_player.motor.global_position)*Vector3(1,0,1))
		await physics_frame
	_steer(Vector3.ZERO)
	_check(is_instance_valid(boss) and boss.is_physics_processing(),"real map boss trigger reached, AI live")
	if not is_instance_valid(boss):
		await _close()
		return
	_watch(boss)
	var hp: float = boss.receiver.health
	var hp0: float = _player.health
	var old: int = -1
	for frame: int in BOSS_BUDGET:
		_tick = frame
		if not is_instance_valid(boss) or _arena.finished or _player.is_dead():
			break
		_record_beat(boss,old)
		old = boss.state
		_fight(boss,true)
		await physics_frame
		_sample_meter()
	if not _beat.is_empty() and is_instance_valid(boss):
		_finish_beat(boss,"bounded_end")
	var remaining: float = boss.receiver.health if is_instance_valid(boss) else 0.0
	var held_seen: int = _beats.filter(func(b: Dictionary)->bool:return b.held_third).size()
	_summary({"boss_hp_before":hp,"boss_hp_after":remaining,"player_hp_before":hp0,
		"beat_count":_beats.size(),"recovery_openings":_openings,"held_third_count":held_seen,
		"held_evidence":"OBSERVED" if held_seen>0 else "NOT_OBSERVED",
		"ordinary_third_count":_beats.filter(func(b: Dictionary)->bool:return b.kind=="combo" and b.combo_index==3 and not b.held_third).size(),
		"corruption":"not_applied_rematch","hash_unchanged":before==_hash()})
	_check(before==_hash(),"native rematch changes no protected file")
	await _close(true)
	_check(before==_hash(),"native rematch exit also changes no protected file")
	_prefix.close()

func _road(level: int) -> void:
	_wipe_case()
	_check(_prefix.setup(0,"road"),"isolated Veyr no prior seal fixture")
	if _prefix.paths.is_empty(): return
	_reset_observations(61,"native_saved_veyr_level_%d"%level)
	PlaytestSession.fixed_seed = 61
	seed(61)
	BossRematch.leave()
	CampaignBook.chapter = VeyrChapter.ID
	_check(VeyrChapter.resume() and VeyrChapter.run.complete_opening(),"actual persistent Veyr checkpoint admission")
	var store: RefCounted = Corruption.load_saved()
	store.join(VeyrChapter.run.run_id)
	if level>0:
		# Explicit validated SAVED corruption level, not a claim of a real death.
		store.add_death()
	_check(store.flush()==OK and Corruption.load_saved().level==level,"validated isolated saved corruption level")
	change_scene_to_file(VeyrChapter.MAP_ONE_SCENE)
	if not await _ready_arena():
		await _close()
		return
	var expected_scale: float = 1.0+level*Corruption.rules.demon_gain_per_level
	_check(_arena._corruption!=null and _arena._corruption.level==level and is_equal_approx(_player.demon_energy.gain_scale,expected_scale),"actual persistent arena applies selected saved level")
	var hp: float = _player.health
	var route: Variant = _arena._campaign_route
	for frame: int in ROAD_BUDGET:
		_tick = frame
		if _player.is_dead() or _arena.finished:
			break
		var enemy: AshGrunt = null
		for candidate: Node in _arena.grunts:
			if candidate is AshGrunt and not candidate.is_dead():
				_watch(candidate)
				if enemy==null or _off(candidate).length()<_off(enemy).length():
					enemy=candidate
		# A real pickup is the supply. Never create or directly absorb one.
		var souls: Array[Dictionary] = _arena.souls.rules.souls
		var grounded: bool = souls.any(func(s: Dictionary)->bool:return int(s.arrive_tick)<0)
		if enemy!=null:
			_key_real(KEY_C,false)
			_fight(enemy,false)
		elif grounded and _tick-_last_absorb>45 and _player.is_neutral():
			_steer(Vector3.ZERO)
			_press(KEY_C)
			_last_absorb=_tick
			_absorb_presses+=1
		elif not souls.is_empty():
			_steer(Vector3.ZERO)
		else:
			_key_real(KEY_L,false)
			if route.run.cleared_groups.get("01a",false) and route.run.cleared_groups.get("01b",false):
				break
			var group: String = "01b" if route.run.cleared_groups.get("01a",false) else "01a"
			var target: Vector3 = route.layout.point(group)+Vector3(0,0,-1.5)
			_steer((target-_player.motor.global_position)*Vector3(1,0,1))
		await physics_frame
		_sample_meter()
	_summary({"saved_corruption_fixture":level,"player_hp_before":hp,"cleared_01a":route.run.cleared_groups.get("01a",false),
		"cleared_01b":route.run.cleared_groups.get("01b",false),"absorb_evidence":"OBSERVED" if _absorbed>0 else "NOT_OBSERVED"})
	await _close()

func _summary(extra: Dictionary) -> void:
	var row := {"grade":"native_input_bot","source":_source,"seed":_seed,"ticks":_tick,
		"meter_peak":_meter_peak,"meter_final":_player.demon_energy.value,"gain_scale":_player.demon_energy.gain_scale,
		"first_full_tick":_first_full,"full_evidence":"OBSERVED" if _first_full>=0 else "NOT_OBSERVED",
		"ultimate_presses":_ultimate_presses,"ultimate_starts":_ultimate_starts,"souls_dropped":_dropped,"souls_absorbed":_absorbed,
		"absorb_presses":_absorb_presses,"damage_taken":_actual_loss,"defence":_defence,"player_hp":_player.health,
		"outcome":"player_death" if _player.is_dead() else ("finished" if _arena.finished else "bounded"),"receipts":_receipts,
		"visual":"NOT_RUN","human_feel":"NOT_RUN"}
	row.merge(extra,true)
	print("R3_BOSS_RHYTHM ",JSON.stringify(row))
	_check(_meter_peak<=_player.demon_energy.tuning.max_energy and _ultimate_starts<=_ultimate_presses,"natural meter bound and lawful Ultimate input")
