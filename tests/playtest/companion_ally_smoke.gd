extends SmokeBase
## Kagari's R04 companion rules (design lock R04-01, -08, -09) in the real arena with waves off: her own low bow
## damage with no kill, no boss and no credit; the interrupt when a blow lands on her spot; the Bond tier read from
## chapter saves; and none of it in Morthis or when Kane is the companion.
##   python scripts/run_smokes.py companion_ally   (run it this way: it writes chapter saves under user://)

const Room := preload("res://game/campaign/morthis/companion/test_room.gd")
const Badge := preload("res://game/campaign/morthis/route/command_badge.gd")
const BRAGOR_BOSS := "res://game/campaign/bragor/boss/bragor.tscn"
## Well inside one bow period plus the draw and the flight, and short of a second volley.
const ONE_VOLLEY := 210
const KEY_U := 85

var _room: Node
var _she: AshCompanionKagari
var _arena: Node3D
var _player: Node3D
## The tuning the spawned companion reads.
var _tuning: AshCompanionTuning
var _saves: Array[String] = []

func _run() -> void:
	_redirect_saves()
	_room = Room.new()
	root.add_child(_room)
	await _room.ready_room
	_arena = _room.arena
	_player = _room.player
	_she = _room.companion
	_tuning = _she._r04
	input_target = _player
	await _frames(10)
	await _off_elsewhere()
	await _bow()
	await _boss_and_floor()
	await _struck()
	await _bond()
	await _kane_as_companion()
	await _switches()
	_check(_tuning.zone.active_ticks == (load(_tuning.zone.resource_path) as AshGardenZoneDef).active_ticks
		and Engine.time_scale == 1.0, "the shared zone and time_scale are left alone")
	_cleanup()
	_finish("COMPANION_ALLY")

# ---- the rules ---------------------------------------------------------------

## The Lab-like room and Morthis itself: no arrow of her own, no interrupt, no Bond, even with every seal earned.
func _off_elsewhere() -> void:
	_earn(5)
	for place: Array in [[PlaytestSession.Mode.PLAY, VeyrChapter.ID], [PlaytestSession.Mode.CAMPAIGN, MorthisChapter.ID],
			[PlaytestSession.Mode.CAMPAIGN, GardenChapter.ID]]:
		await _respawn(place[0], place[1])
		var grunt: Node3D = _room.spawn(Room.GRUNT, Vector3(0.0, 0.0, -4.0), true)
		var full: float = grunt.receiver.health
		await _frames(ONE_VOLLEY * 2)
		_check(grunt.receiver.health == full, "%s: she takes no health (%.1f / %.1f)" % [place[1], grunt.receiver.health, full])
		_check(AshCompanionKagari.card_tier == 0 and _she._zone_def() == _tuning.zone
			and _she._recharge_total() == _tuning.recharge_ticks, "%s: no Bond" % place[1])
		_check(_she.command() == "still", "%s: STILL as before" % place[1])
		await _frames(3)
		_swing_at_her()
		await _frames(2)
		_check(_she.command_state().phase == "warn", "%s: a blow on her spot breaks nothing" % place[1])
	_forget()

func _bow() -> void:
	var first: Array = await _volleys()
	var again: Array = await _volleys()
	_check(first == again, "the same start gives the same arrows (%s / %s)" % [str(first), str(again)])

## Two bodies, two periods: the nearest to Kane takes them, 6 at a time, and Kane gets nothing from it.
func _volleys() -> Array:
	await _respawn(PlaytestSession.Mode.CAMPAIGN, BragorChapter.ID)
	var near: Node3D = _room.spawn(Room.GRUNT, Vector3(0.0, 0.0, -3.0), true)
	var far: Node3D = _room.spawn(Room.GRUNT, Vector3(1.5, 0.0, -6.0), true)
	var full: float = near.receiver.health
	var far_full: float = far.receiver.health
	var credit := _credit()
	await _frames(int(_tuning.bow_period_ticks) - 10)
	_check(near.receiver.health == full, "nothing before her first period is up")
	await _frames(ONE_VOLLEY - int(_tuning.bow_period_ticks) + 10)
	var after_one: float = near.receiver.health
	_check(is_equal_approx(full - after_one, _tuning.bow_damage) and far.receiver.health == far_full,
		"one arrow, on the nearest (%.1f)" % (full - after_one))
	await _frames(int(_tuning.bow_period_ticks))
	_check(is_equal_approx(full - near.receiver.health, _tuning.bow_damage * 2.0), "the next one a period later")
	_check(_credit() == credit, "no Style, Demon Energy, souls, Mastery, kill or logged hit for Kane (%s / %s)"
		% [str(credit), str(_credit())])
	_check(near.receiver.hit_count == 0 and near.receiver.last_event.is_empty()
		and String(near.call("get_state_label")) != "hitstun", "no hit event and no flinch")
	return [near.receiver.health, far.receiver.health, _she.global_position.snappedf(0.01)]

func _boss_and_floor() -> void:
	await _respawn(PlaytestSession.Mode.CAMPAIGN, BragorChapter.ID)
	var boss: Node3D = _room.spawn(load(BRAGOR_BOSS) as PackedScene, Vector3(0.0, 0.0, -4.0), true)
	boss.set_physics_process(false)
	var full: float = boss.receiver.health
	await _frames(ONE_VOLLEY * 2)
	_check(boss.receiver.health == full, "she never shoots a boss (%.1f / %.1f)" % [boss.receiver.health, full])
	boss.set_physics_process(true)

	await _respawn(PlaytestSession.Mode.CAMPAIGN, BragorChapter.ID)
	var grunt: Node3D = _room.spawn(Room.GRUNT, Vector3(0.0, 0.0, -3.0), true)
	await _frames(5)
	grunt.receiver.health = 4.0
	var kills: int = _arena.kills
	await _frames(ONE_VOLLEY * 3)
	_check(grunt.receiver.health == _tuning.bow_min_health and not grunt.is_dead() and _arena.kills == kills,
		"her arrow leaves the last point (%.2f)" % grunt.receiver.health)

	await _respawn(PlaytestSession.Mode.CAMPAIGN, BragorChapter.ID)
	var far: Node3D = _room.spawn(Room.GRUNT, Vector3(-9.0, 0.0, 9.0), true)
	var far_full: float = far.receiver.health
	await _frames(ONE_VOLLEY)
	_check(far.receiver.health == far_full, "out of range is left alone")

func _struck() -> void:
	# A forming Still breaks, nothing is owed, and she is back after the lockout.
	await _respawn(PlaytestSession.Mode.CAMPAIGN, BragorChapter.ID)
	var health: float = _player.health
	_check(_she.command() == "still", "STILL before the blow")
	await _frames(3)
	var swinger := _swing_at_her()
	await _frames(2)
	var state: Dictionary = _she.command_state()
	_check(state.phase == "interrupted" and state.seconds_left > 0.0 and _she._zone == null and _she._recharge_left == 0.0,
		"the blow breaks the forming Still with no recharge owed (%s)" % str(state))
	_check(_she.command() == "not_ready" and _player.health == health, "no command while struck; nobody loses health")
	await _frames(int(_tuning.interrupt_ticks))
	_check(_she.command_state().phase == "still", "ready again after the lockout")
	swinger.state = AshGrunt.State.CIRCLE
	await _frames(2)
	_swing_at_her(swinger)
	await _frames(2)
	_check(_she.command_state().phase == "still", "a second blow inside the grace does not break her off")

	# A bow draw is dropped; a route's shot is not.
	await _respawn(PlaytestSession.Mode.CAMPAIGN, BragorChapter.ID)
	var mark: Node3D = _room.spawn(Room.GRUNT, Vector3(0.0, 0.0, -5.0), true)
	var full: float = mark.receiver.health
	for i in ONE_VOLLEY:
		if _she._pose == &"draw":
			break
		await physics_frame
	_swing_at_her()
	await _frames(40)
	_check(mark.receiver.health == full, "a struck draw looses nothing")

	await _respawn(PlaytestSession.Mode.CAMPAIGN, BragorChapter.ID)
	var landed: Array[Vector3] = []
	_she.arrow_landed.connect(func(at: Vector3) -> void: landed.append(at))
	_she.shoot_at(Vector3(0.0, 1.0, -6.0))
	await _frames(2)
	_swing_at_her()
	await _frames(90)
	_check(landed.size() == 1, "a route's shot still lands")

	# A caster bolt through her spot.
	await _respawn(PlaytestSession.Mode.CAMPAIGN, BragorChapter.ID)
	var caster: Node3D = _room.spawn(Room.CASTER, _she.global_position + Vector3(0.0, 0.0, -6.0), true)
	AshCasterBolt.spawn(_arena, caster, _player, _she.global_position + Vector3(0.0, 0.0, -1.0), Vector3.BACK,
		caster.tuning, 0.0)
	await _frames(40)
	_check(_she._hurt_immune_left > 0.0, "a bolt through her spot breaks her off")

func _bond() -> void:
	# [chapters cleared, tier]
	for row: Array in [[0, 0], [1, 1], [2, 1], [3, 2], [5, 3]]:
		_forget()
		_earn(row[0])
		await _respawn(PlaytestSession.Mode.CAMPAIGN, BragorChapter.ID)
		var tier: int = row[1]
		_check(AshCompanionBond.chapters_cleared() == row[0] and AshCompanionKagari.card_tier == tier,
			"%d chapters give tier %d (got %d, %d)" % [row[0], tier, AshCompanionBond.chapters_cleared(), AshCompanionKagari.card_tier])
		_check(is_equal_approx(_she._recharge_total(), _tuning.recharge_ticks * (_tuning.bond_recharge_scale if tier >= 1 else 1.0)),
			"tier %d recharge" % tier)
		_check(_she._zone_def().active_ticks == _tuning.zone.active_ticks + (_tuning.bond_still_extra_ticks if tier >= 2 else 0.0),
			"tier %d Still length" % tier)
		var grunt: Node3D = _room.spawn(Room.GRUNT, Vector3(0.0, 0.0, -3.0), true)
		var full: float = grunt.receiver.health
		await _frames(ONE_VOLLEY)
		var arrows := _tuning.bond_arrows if tier >= 3 else 1
		_check(is_equal_approx(full - grunt.receiver.health, _tuning.bow_damage * arrows),
			"tier %d looses %d arrows (%.1f)" % [tier, arrows, full - grunt.receiver.health])
	var badge := Badge.new()
	root.add_child(badge)
	badge.size = Vector2(310, 62)
	badge.set_command(_she.command_state(), "F")
	var eyebrow := badge.get_node("Speaker") as Label
	_check(eyebrow.text == "KAGARI  ·  BOND III", "her card shows the tier (%s)" % eyebrow.text)
	badge.set_command({"phase": "still"}, "Right Shoulder")  # the widest key cap leaves the least room
	var wide: float = eyebrow.get_theme_font("font").get_string_size(eyebrow.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11).x
	_check(wide <= eyebrow.size.x, "the tier is not clipped (%.0f in %.0f)" % [wide, eyebrow.size.x])
	badge.set_command({"phase": "interrupted", "seconds_left": 0.5, "ratio": 0.6, "reason": "STRUCK"}, "F")
	_check((badge.get_node("Command") as Label).text == "Interrupted", "her card says she was struck")
	badge.queue_free()
	_forget()

func _kane_as_companion() -> void:
	_earn(5)
	_player.set_meta("character_id", CharacterRegistry.DEV_FIGHTER_ID)
	await _respawn(PlaytestSession.Mode.CAMPAIGN, BragorChapter.ID)
	var grunt: Node3D = _room.spawn(Room.GRUNT, Vector3(0.0, 0.0, -3.0), true)
	var full: float = grunt.receiver.health
	await _frames(ONE_VOLLEY)
	_check(grunt.receiver.health == full and AshCompanionKagari.card_tier == 0, "Kane beside Kagari: no bow, no Bond")
	_check(_she.command() == "still", "Kane beside Kagari still commands")
	await _frames(3)
	_swing_at_her()
	await _frames(2)
	_check(_she.command_state().phase == "warn", "and is not broken off")
	_player.set_meta("character_id", CharacterRegistry.DEFAULT_ID)
	_forget()

func _switches() -> void:
	var was: Array = [_tuning.bow_enabled, _tuning.interrupt_enabled, _tuning.bond_enabled]
	_tuning.bow_enabled = false
	_tuning.interrupt_enabled = false
	_tuning.bond_enabled = false
	_earn(5)
	await _respawn(PlaytestSession.Mode.CAMPAIGN, BragorChapter.ID)
	var grunt: Node3D = _room.spawn(Room.GRUNT, Vector3(0.0, 0.0, -3.0), true)
	var full: float = grunt.receiver.health
	await _frames(ONE_VOLLEY)
	_check(grunt.receiver.health == full, "bow switched off")
	_check(AshCompanionKagari.card_tier == 0, "Bond switched off")
	_she.command()
	await _frames(3)
	_swing_at_her()
	await _frames(2)
	_check(_she.command_state().phase == "warn", "interrupt switched off")
	_tuning.bow_enabled = was[0]
	_tuning.interrupt_enabled = was[1]
	_tuning.bond_enabled = was[2]
	_forget()

# ---- helpers -----------------------------------------------------------------

## A fresh companion under the given mode and chapter, in an empty room.
func _respawn(mode: PlaytestSession.Mode, chapter: StringName) -> void:
	_she.free()
	_room.sweep()
	for child: Node in _arena.get_children():
		if child is AshGardenStillZone:
			child.free()
	_player.reset_player()
	_player.health = _player.max_health
	_arena.director.reset()
	_room.place(Vector3.ZERO)
	PlaytestSession.mode = mode
	CampaignBook.chapter = chapter
	_she = AshCompanionKagari.spawn(_arena, Vector3(-2.0, 0.0, 1.0))
	_room.companion = _she
	_arena.souls.offer_to(_she)
	await _frames(2)

## Puts a grunt in the live frames of a swing at her spot.
func _swing_at_her(grunt: Node3D = null) -> Node3D:
	if grunt == null:
		grunt = _room.spawn(Room.GRUNT, _she.global_position + Vector3(0.0, 0.0, 1.2), true)
	grunt.global_position = _she.global_position + Vector3(0.0, 0.0, 1.2)
	grunt.rotation = Vector3.ZERO  # its front is -Z
	grunt.reset_physics_interpolation()
	grunt.set("_timer", 0.0)
	grunt.set("state", AshGrunt.State.ACTIVE)
	return grunt

## Everything Kane could be paid in.
func _credit() -> Array:
	var logged: float = _arena.logger._stats.damage_dealt if _arena.logger != null else 0.0
	var xp: Array = [SkillNode.Style.EDGE, SkillNode.Style.VIGIL, SkillNode.Style.PYRE].map(
		func(style: SkillNode.Style) -> int: return _arena.mastery.run_xp(style))
	return [_arena.style_meter.points, _player.demon_energy.value, _arena.souls.rules.souls.size(), _arena.kills, xp, logged]

func _redirect_saves() -> void:
	var stem := "user://ally_smoke_%d_" % Time.get_ticks_usec()
	for name: String in ["bragor", "nerissa", "gharoth", "nocthar", "azrakar", "throne"]:
		_saves.append(stem + name + ".cfg")
	BragorChapter.save_path = _saves[0]
	NerissaChapter.save_path = _saves[1]
	GharothChapter.save_path = _saves[2]
	NoctharChapter.save_path = _saves[3]
	AzrakarChapter.save_path = _saves[4]
	ThroneChapter.save_path = _saves[5]

## Seals IV onwards for the first `count` chapters after Morthis.
func _earn(count: int) -> void:
	var chapters: Array = [BragorChapter, NerissaChapter, GharothChapter, NoctharChapter, AzrakarChapter]
	for i: int in mini(count, chapters.size()):
		var script := chapters[i] as Script
		var run: RefCounted = (script.get_script_constant_map()["Run"] as GDScript).new(_saves[i])
		run.set(&"seal", true)
		_check(bool(run.call(&"start_new")), "a seal is saved for chapter %d" % (i + 4))

func _forget() -> void:
	for path: String in _saves:
		for file: String in [path, path + ".bak", path + ".tmp"]:
			if FileAccess.file_exists(file):
				DirAccess.remove_absolute(file)

func _cleanup() -> void:
	_forget()
	CampaignBook.chapter = VeyrChapter.ID
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	BragorChapter.save_path = BragorChapter.Run.DEFAULT_SAVE_PATH
	NerissaChapter.save_path = NerissaChapter.Run.DEFAULT_SAVE_PATH
	GharothChapter.save_path = GharothChapter.Run.DEFAULT_SAVE_PATH
	NoctharChapter.save_path = NoctharChapter.Run.DEFAULT_SAVE_PATH
	AzrakarChapter.save_path = AzrakarChapter.Run.DEFAULT_SAVE_PATH
	ThroneChapter.save_path = ThroneChapter.Run.DEFAULT_SAVE_PATH
