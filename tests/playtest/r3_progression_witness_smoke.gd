extends SmokeBase
## Cold owner-format fixtures and native admission, not an organically cleared campaign.
const Prefix := preload("res://tests/playtest/support/r3_story_prefix_fixture.gd")
const Gate := preload("res://game/campaign/throne/logic/seal_gate.gd")
const ChapterStyle := preload("res://game/style/chapter/chapter_style.gd")
const Corruption := preload("res://game/progression/corruption/corruption.gd")
const ARENA := preload("res://game/playtest/playtest_arena.tscn")
const SEED := 61
const WEAPONS: Array[StringName] = [&"katana", &"gauntlets", &"twin_blades", &"chain_whip", &"bow"]
const UNLOCK_AT: Array[int] = [0, 1, 3, 5, 7]
const B_AT: Array[int] = [2, 4, 99, 6, 8]
const BOUNDARIES: Array[int] = [0, 59, 60, 179, 180, 449, 450]

var _prefix := Prefix.new()
var _stem := ""
var _files: Array[String] = []
var _saved: Dictionary = {}
var _arena: Node3D
var _player: Node3D
var _casts: Array[StringName] = []
var _denials: Array[String] = []

func _run() -> void:
	_isolate()
	_check(not _prefix.setup(-1, "invalid") and not _prefix.setup(9, "invalid") and _prefix.paths.is_empty(), "out-of-range prefix refuses without touching owners")
	for count: int in range(9):
		_prefix_row(count)
	_guard_records()
	_ladders()
	await _native()
	_restore()
	_finish("R3_PROGRESSION_WITNESS_SMOKE")

func _isolate() -> void:
	_stem = "user://r3-witness-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	_saved = {"mastery":AshWeaponMastery.save_path, "choice":AshStoryArsenal.choice_path,
		"style":ChapterStyle.save_path, "corruption":Corruption.save_path, "records":RunRecords.config_path,
		"logs":PlaytestLogger.log_dir, "throne":ThroneChapter.save_path,
		"mode":PlaytestSession.mode, "endless":PlaytestSession.endless, "tutorial":PlaytestSession.tutorial,
		"intro":PlaytestSession.intro_seen, "seed":PlaytestSession.fixed_seed,
		"challenge":PlaytestSession.challenge_setup_pending, "chapter":CampaignBook.chapter, "vows":VowRun.ids()}
	IsolatedUserConfig.begin("r3_progression_witness")
	AshWeaponMastery.save_path = _stem + "-mastery.cfg"
	AshStoryArsenal.choice_path = _stem + "-choice.cfg"
	ChapterStyle.save_path = _stem + "-style.cfg"
	Corruption.save_path = _stem + "-corruption.cfg"
	RunRecords.config_path = _stem + "-records.cfg"
	ThroneChapter.save_path = _stem + "-throne.cfg"
	PlaytestLogger.log_dir = _stem + "-logs"
	_files = [SkillProfile.config_path, InputSettings.config_path, CharacterRegistry.config_path, WeaponRegistry.config_path,
		AshWeaponMastery.save_path, AshStoryArsenal.choice_path, ChapterStyle.save_path, Corruption.save_path, RunRecords.config_path, ThroneChapter.save_path]
	InputSettings.reset_to_defaults()
	GameSettings.set_difficulty(&"normal")
	_check(CharacterRegistry.select(&"ronin"), "isolated Kane")
	VowRun.set_picked([])
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.tutorial = false
	PlaytestSession.endless = false
	PlaytestSession.intro_seen = true
	PlaytestSession.challenge_setup_pending = false
	PlaytestSession.fixed_seed = SEED
	AshR2TrainingSession.clear()
	SkillRuntime.profile = null
	AshWeaponPower.invalidate()

func _restore() -> void:
	_prefix.close()
	for path: String in _files:
		_remove(path)
	# Logger output is isolated scratch; remove only its own log directory's files.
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

func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func _hash() -> Array[String]:
	var out: Array[String] = []
	for path: String in _prefix.paths + _files:
		out.append(FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "missing")
	return out

func _reset_read_caches() -> void:
	SkillRuntime.profile = null
	AshWeaponPower.invalidate()

func _expected_weapons(count: int) -> Array[StringName]:
	var unlocked: Array[StringName] = []
	for i: int in WEAPONS.size():
		if count >= UNLOCK_AT[i]:
			unlocked.append(WEAPONS[i])
	return unlocked

func _prefix_row(count: int) -> void:
	_check(_prefix.setup(count, "stage"), "validated owner-format prefix %d" % count)
	if _prefix.paths.is_empty():
		return
	_reset_read_caches()
	var before := _hash()
	var verdict := Gate.inspect()
	var earned := verdict.earned
	var unlocked := AshStoryArsenal.unlocked_weapons(earned)
	var expected := _expected_weapons(count)
	var defaults: Array[StringName] = [WEAPONS[0]]
	if expected.size() > 1:
		defaults.append(expected.back())
	_check(earned == Gate.IDS.slice(0,count) and verdict.missing == Gate.IDS.slice(count), "exact earned prefix and missing suffix %d" % count)
	_check(verdict.pending.is_empty() and verdict.unavailable.is_empty() and verdict.unreadable.is_empty() and not verdict.malformed and verdict.ready() == (count == 8), "valid prefix verdict %d" % count)
	_check(unlocked == expected and AshStoryArsenal.loadout().ids() == defaults, "unlocked weapons and newest default slot %d" % count)
	var states: Dictionary = {}
	for i: int in WEAPONS.size():
		var id: StringName = WEAPONS[i]
		var b: bool = count >= B_AT[i]
		var power := AshWeaponPower.state(id)
		var skills := AshSkillSet.for_weapon(WeaponRegistry.get_def(id))
		_check(AshWeaponPower.story_skill_b(id) == b and power.skill_b == b and AshWeaponPower.xp_of(id) == 0, "B gate and zero mastery %d %s" % [count,id])
		_check(not power.a_plus and not power.b_plus and power.damage_mult == 1.0 and power.cooldown_mult == 1.0, "no power at fresh prefix")
		states[id] = {"admitted":id in unlocked, "a":skills.a.id, "b":skills.b.id, "b_unlocked":power.skill_b, "xp":0, "upgrade":0, "power":power}
	var after := _hash()
	_check(before == after, "cold Gate/loadout/power inspection changes no file %d" % count)
	for future: StringName in [&"chain_whip",&"bow"]:
		if not future in unlocked:
			_check(AshStoryArsenal.save_choice([future] as Array[StringName], earned) == OK and not future in AshStoryArsenal.loadout().ids(), "future weapon cannot enter actual Story loadout")
			_check(not FileAccess.file_exists(AshStoryArsenal.choice_path), "locked-only choice falls back without a choice file")
	print("R3_PROGRESSION_GATE ",JSON.stringify({"grade":"owner_format_prefix_fixture","prefix":count,"seed":SEED,
		"seals":earned,"missing":verdict.missing,"unlocked":unlocked,"slots":defaults,"states":states,"hash_unchanged":before == after}))
	_prefix.close()

func _guard_records() -> void:
	_check(_prefix.setup(0, "refusal"), "empty isolated prefix for rejected files")
	if _prefix.paths.is_empty():
		return
	# Parseable but future owner schema; and a bad current-schema state. Neither can become an entitlement.
	for schema: int in [99,1]:
		var cfg := ConfigFile.new()
		cfg.set_value("campaign","schema",schema)
		cfg.set_value("campaign","revision","Veyr R03")
		cfg.set_value("campaign","state",{"entitlements":{Gate.IDS[0]:true}})
		_check(cfg.save(_prefix.paths[0]) == OK, "write isolated rejected fixture")
		_reset_read_caches()
		var before := _hash()
		var verdict := Gate.inspect()
		_check(verdict.earned.is_empty() and verdict.unreadable.has(Gate.IDS[0]) and not verdict.ready(), "future/corrupt owner refuses false seal")
		_check(AshStoryArsenal.loadout().ids() == [&"katana"] and before == _hash(), "rejected record remains byte-identical; no unlock")
		print("R3_PROGRESSION_GATE ",JSON.stringify({"grade":"refused_owner_fixture","schema":schema,"earned":verdict.earned,
			"unreadable":verdict.unreadable,"hash_unchanged":before == _hash()}))
	_remove(_prefix.paths[0])
	var choice := ConfigFile.new()
	choice.set_value("story_arsenal","version",99)
	choice.set_value("story_arsenal","slots",["bow"])
	_check(choice.save(AshStoryArsenal.choice_path) == OK, "future isolated story choice fixture")
	var before := _hash()
	_check(AshStoryArsenal.loadout().ids() == [&"katana"] and AshStoryArsenal.save_choice([&"katana"] as Array[StringName],[]) == ERR_UNAVAILABLE and before == _hash(),
		"future choice refused, bytes preserved")
	_remove(AshStoryArsenal.choice_path)
	_prefix.close()

func _ladders() -> void:
	_check(_prefix.setup(8, "mastery"), "all-eight validated owner-format ladder fixture")
	if _prefix.paths.is_empty():
		return
	var profile := SkillProfile.new()
	profile.cinders = 720
	for id: StringName in [&"katana",&"twin_blades"]:
		_check(profile.upgrade(id) == "" and profile.upgrade(id) == "" and profile.weapon_level(id) == 2, "paid existing upgrade levels %s" % id)
	_check(profile.cinders == 0 and profile.save() == OK, "two paid 120+240 upgrade ladders saved")
	for xp: int in BOUNDARIES:
		_remove(AshWeaponMastery.save_path)
		var mastery := AshWeaponMastery.load_saved()
		mastery.add(&"katana",xp)
		mastery.add(&"twin_blades",xp)
		_check(mastery.save() == OK, "actual mastery boundary save")
		_reset_read_caches()
		var before := _hash()
		var rank := 3 if xp >= 450 else (2 if xp >= 180 else (1 if xp >= 60 else 0))
		for id: StringName in [&"katana",&"twin_blades"]:
			var twin: bool = id == &"twin_blades"
			var p := AshWeaponPower.state(id)
			var a_plus: bool = rank >= (2 if twin else 1)
			var b_plus: bool = rank >= (3 if twin else 2)
			var cd: float = 0.68 if not twin and rank == 3 else 0.85
			var def := AshSkillSet.for_weapon(WeaponRegistry.get_def(id))
			var a_mult: float = float(p.damage_mult) * (def.a.plus_damage_mult if a_plus else 1.0)
			var b_mult: float = float(p.damage_mult) * (def.b.plus_damage_mult if b_plus else 1.0)
			_check(AshWeaponPower.xp_of(id) == xp and AshWeaponPower.rank_of(id) == rank and p.skill_b == (not twin or rank >= 1), "cold XP/rank/B boundary %s %d" % [id,xp])
			_check(p.a_plus == a_plus and p.b_plus == b_plus and is_equal_approx(p.damage_mult,1.1) and is_equal_approx(p.cooldown_mult,cd), "plus/upgrade/CD boundary")
			_check(is_equal_approx(a_mult,1.375 if a_plus else 1.1) and is_equal_approx(b_mult,1.375 if b_plus else 1.1), "authored + damage × paid weapon upgrade")
			_check(SkillRuntime.current_profile().weapon_level(id) == 2 and before == _hash(), "cold paid upgrade and byte-preserving read")
			print("R3_PROGRESSION_GATE ",JSON.stringify({"grade":"mastery_boundary_fixture","prefix":8,"seed":SEED,"weapon":id,"xp":xp,"rank":rank,
				"upgrade":2,"power":p,"skill_a_damage_mult":a_mult,"skill_b_damage_mult":b_mult,"hash_unchanged":before == _hash()}))
	_remove(AshWeaponMastery.save_path)
	_remove(SkillProfile.config_path)
	_reset_read_caches()
	_prefix.close()

func _open(scene: PackedScene) -> bool:
	seed(SEED)
	_arena = scene.instantiate() as Node3D
	root.add_child(_arena)
	current_scene = _arena
	await _frames(14)
	_player = _arena.player
	input_target = _player
	_check(_arena.ready_ok and _player != null, "actual native arena ready")
	if _player == null or not _arena.ready_ok:
		return false
	_casts.clear()
	_denials.clear()
	_player.skill_used.connect(func(_index: int, skill: AshSkillDef)->void: _casts.append(skill.id))
	_player.skill_denied.connect(func(index: int, reason: String)->void: _denials.append("%d:%s" % [index,reason]))
	return true

func _close_arena() -> void:
	input_target = null
	_arena.queue_free()
	await _frames(5)
	_player = null

func _kit(id: StringName, b_open: bool) -> void:
	var def := AshSkillSet.for_weapon(WeaponRegistry.get_def(id))
	var hud: Array = _player.skills.hud_state()
	_check(_player.active_weapon().id == id and _player.skills.skill(0).id == def.a.id and _player.skills.skill(1).id == def.b.id,
		"actual native original A/B, no alternate")
	_check(_player.action_runner.has_action(def.a.action.action_id) and _player.action_runner.has_action(def.b.action.action_id), "native runner owns both authored actions")
	_check(_player.skills.unlocked(0) and _player.skills.unlocked(1) == b_open and hud.size() == 2 and not hud[0].locked and hud[1].locked == not b_open,
		"native HUD and runtime actual B availability")
	var visible_hud: Array = _arena.hud.skill_slots.data
	_check(visible_hud.size() == 2 and visible_hud[0].name == hud[0].name and visible_hud[1].name == hud[1].name
		and visible_hud[1].locked == not b_open, "actual arena HUD widget matches original skills and lock")
	_check(not AshR2TrainingSession.active_for_player(_player), "ordinary session is not the R2 prototype")

func _native() -> void:
	_check(_prefix.setup(5,"native_vi"), "prior I–V only: validated Chapter VI admission fixture")
	if _prefix.paths.is_empty():
		return
	var profile := SkillProfile.new()
	profile.cinders = 30
	_check(profile.unlock(&"vigil_steady_guard",&"",SkillTree.shared()) == "" and profile.unlock(&"vigil_ember_skin",&"a",SkillTree.shared()) == "" and profile.save() == OK, "paid existing +2 post-hit invulnerability passive fixture")
	_reset_read_caches()
	var base_hp: float = CharacterRegistry.get_def(&"ronin").max_health
	var base_invuln: int = CharacterRegistry.get_def(&"ronin").post_hit_invuln_ticks
	var base_guard: float = WeaponRegistry.get_def(&"katana").guard_walk_factor
	_check(WeaponRegistry.save_loadout([&"katana",&"chain_whip"]), "ordinary PLAY loadout fixture")
	var earlier_hash := _hash().slice(0,5)
	_check(GharothChapter.unlocked() and GharothChapter.resume() == OK, "actual Chapter VI admission from validated prefix")
	CampaignBook.chapter = GharothChapter.ID
	_check(Gate.inspect().earned == Gate.IDS.slice(0,5), "native resume grants no future seal")
	if await _open(load(GharothChapter.MAP) as PackedScene):
		_check(_player.weapon_loadout.ids() == [&"katana",&"chain_whip"] and not SkillRuntime.active() and is_equal_approx(_player.max_health,base_hp) and _player.post_hit_invuln_ticks == base_invuln
			and is_equal_approx(_player.active_weapon().guard_walk_factor,base_guard),
			"actual VI Story loadout, no hidden passive")
		_kit(&"katana",true)
		_tap(KEY_TAB)
		await _frames(14)
		_kit(&"chain_whip",false)
		_tap(KEY_P)
		await _frames(6)
		_check(_denials.has("1:locked") and _casts.is_empty() and _player.skills.cooldown_left_ticks(1) == 0, "actual locked Mars B input denied, no cast or CD")
		_tap(KEY_SEMICOLON)
		await _frames(18)
		_check(_casts == [_player.skills.skill(0).id] and _player.skills.cooldown_left_ticks(0) > 0, "actual legal Mars A input casts original")
		print("R3_PROGRESSION_GATE ",JSON.stringify({"grade":"native_story_admission_fixture","prefix":5,"seed":SEED,
			"slots":_player.weapon_loadout.ids(),"active":_player.active_weapon().id,"states":_player.skills.hud_state(),"casts":_casts,"denials":_denials,"max_hp":_player.max_health,"post_hit_invuln_ticks":_player.post_hit_invuln_ticks,"guard_walk_factor":_player.active_weapon().guard_walk_factor,"passive":SkillRuntime.active()}))
	await _close_arena()
	_check(earlier_hash == _hash().slice(0,5) and Gate.inspect().earned == Gate.IDS.slice(0,5), "native VI entry keeps earned prefix bytes and grants no next seal")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	_reset_read_caches()
	if await _open(ARENA):
		_kit(&"katana",true)
		_check(SkillRuntime.active() and is_equal_approx(_player.max_health,base_hp) and _player.post_hit_invuln_ticks == base_invuln+2
			and is_equal_approx(_player.active_weapon().guard_walk_factor,base_guard+0.05), "ordinary PLAY applies actual paid passive")
		_tap(KEY_TAB)
		await _frames(14)
		_kit(&"chain_whip",true)
		_tap(KEY_P)
		await _frames(18)
		_check(_casts == [_player.skills.skill(1).id] and _player.skills.cooldown_left_ticks(1) > 0, "ordinary PLAY native Mars B actual original cast")
		print("R3_PROGRESSION_GATE ",JSON.stringify({"grade":"native_ordinary_play_fixture","prefix":5,"seed":SEED,
			"slots":_player.weapon_loadout.ids(),"active":_player.active_weapon().id,"states":_player.skills.hud_state(),"casts":_casts,"denials":_denials,"max_hp":_player.max_health,"post_hit_invuln_ticks":_player.post_hit_invuln_ticks,"guard_walk_factor":_player.active_weapon().guard_walk_factor,"passive":SkillRuntime.active()}))
	await _close_arena()
	_prefix.close()
