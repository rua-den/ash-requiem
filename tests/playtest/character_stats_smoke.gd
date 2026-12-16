extends SceneTree

# Character stats smoke: the player really uses each CharacterDef's numbers, ratings differ, no samurai flavor text.
#   godot --headless --path . --script res://tests/playtest/character_stats_smoke.gd

const BANNED: Array[String] = ["samurai", "ronin", "katana", "clan"]
const CFG := "user://character_stats_smoke.cfg"

var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _banned_in(text: String) -> bool:
	var lower := text.to_lower()
	for word in BANNED:
		if lower.contains(word):
			return true
	return false

func _run() -> void:
	CharacterRegistry.config_path = CFG
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var scene := load("res://game/player/player_combat.tscn") as PackedScene
	var combined: Dictionary = {}
	for def in CharacterRegistry.all():
		var player := scene.instantiate()
		root.add_child(player)
		await physics_frame
		CharacterRegistry.apply_to(player, def.id)
		var tag := String(def.id)
		_check(is_equal_approx(player.max_health, def.max_health) and is_equal_approx(player.health, def.max_health), "%s max hp" % tag)
		_check(is_equal_approx(player.motor.locomotion_speed, def.move_speed_mps), "%s move speed" % tag)
		_check(is_equal_approx(player.dodge_speed * 18.0 / 60.0, def.dodge_distance_m), "%s dodge distance" % tag)
		_check(player.dodge_invuln_ticks == def.dodge_invuln_ticks, "%s dodge i-frames" % tag)
		_check(player.dodge_max_in_window == def.dodge_charges and player._dodge_charges() == def.dodge_charges, "%s dodge charges" % tag)
		var weapon_ticks := player._def().perfect_guard_ticks as int if player._def() != null else 12
		_check(player._perfect_guard_ticks() == weapon_ticks + def.perfect_guard_ticks - 12, "%s perfect guard window" % tag)
		_check(is_equal_approx(player.damage_mult, def.damage_mult), "%s damage_mult" % tag)
		var opener: CombatAction = null
		for candidate in player.action_set:
			if float(candidate.payload.get(&"damage", 0.0)) > 0.0:
				opener = candidate
				break
		_check(opener != null, "%s has a damaging action" % tag)
		if opener != null:
			var scaled: CombatAction = player._scaled(opener)
			_check(is_equal_approx(float(scaled.payload[&"damage"]), float(opener.payload[&"damage"]) * def.damage_mult), "%s scaled hit damage" % tag)
		player.queue_free()
		await process_frame
		var stats := AshCharacterStats.for_character(def)
		combined[tag] = stats
		_check(not _banned_in(def.display_name + " " + def.epithet + " " + def.lore + " " + def.personality + " " + def.ability_name + " " + def.ability_text + " " + def.passive_name + " " + def.passive_text), "%s text has no banned words" % tag)
	for id in WeaponRegistry.available_ids():
		var w := WeaponRegistry.get_def(id)
		_check(not _banned_in(w.display_name + " " + w.epithet + " " + w.lore), "weapon %s text has no banned words" % String(id))
	# Ratings must differ between characters.
	for key in AshCharacterStats.RATING_KEYS:
		var seen: Dictionary = {}
		for tag in combined:
			seen[int(((combined[tag] as Dictionary)["ratings"] as Dictionary)[key])] = true
		_check(seen.size() > 1, "rating %s differs across roster" % key)
	for id: StringName in CharacterRegistry.ids():
		var stats: Dictionary = combined[String(id)]
		_check(is_equal_approx(float(stats["damage_mult"]), CharacterRegistry.get_def(id).damage_mult), "%s stats expose authored damage_mult" % id)
	for tag in combined:
		var r: Dictionary = (combined[tag] as Dictionary)["ratings"]
		print("RATINGS ", tag, " ", str(r))
	print("CHARACTER_STATS_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
