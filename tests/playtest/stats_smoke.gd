extends SceneTree

# Derived stats smoke: weapon + character sheets are complete, rated 1..5 and match the source resources.
#   godot --headless --path . --script res://tests/playtest/stats_smoke.gd

var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _ratings_ok(stats: Dictionary, keys: Array, label: String) -> void:
	var ratings: Dictionary = stats.get("ratings", {})
	for key in keys:
		var ok := ratings.has(key) and int(ratings[key]) >= 1 and int(ratings[key]) <= 5
		_check(ok, "%s rating %s in 1..5" % [label, key])

func _run() -> void:
	var weapon_keys := ["id", "display_name", "epithet", "lore", "element", "damage", "light_chain", "attack_speed_ticks", "reach", "posture", "statuses", "special", "charge_levels", "ratings"]
	for id in WeaponRegistry.available_ids():
		var def := WeaponRegistry.get_def(id)
		var stats := AshWeaponStats.for_weapon(def)
		for key in weapon_keys:
			_check(stats.has(key), "%s has %s" % [id, key])
		_check(float((stats["damage"] as Dictionary)["light"]) > 0.0, "%s light damage > 0" % id)
		_check(float((stats["light_chain"] as Dictionary)["dps"]) > 0.0, "%s dps > 0" % id)
		_check(String(stats["epithet"]) != "" and String(stats["lore"]) != "", "%s has epithet and lore" % id)
		_ratings_ok(stats, AshWeaponStats.RATING_KEYS, String(id))
	var katana := WeaponRegistry.get_def(&"katana")
	var ks := AshWeaponStats.for_weapon(katana)
	var opener := katana.find_action(katana.opener_id)
	_check(is_equal_approx(float((ks["damage"] as Dictionary)["light"]), float(opener.payload[&"damage"])), "katana light damage matches resource")
	_check(int((ks["attack_speed_ticks"])) == int(round(opener.startup_seconds * 60.0)), "katana startup ticks match")

	var fake := WeaponDef.new()
	fake.id = &"fake_bow"
	fake.display_name = "Fake Bow"
	var shot := CombatAction.new()
	shot.action_id = &"fake_bow_light"
	shot.startup_seconds = 0.3
	shot.recovery_seconds = 0.2
	shot.tags = [&"light", &"projectile"]
	shot.payload = {&"damage": 12.0, &"projectile_speed_mps": 30.0, &"pierce": 2}
	fake.actions = [shot]
	fake.opener_id = shot.action_id
	fake.light_chain = [shot.action_id]
	var fs := AshWeaponStats.for_weapon(fake)
	_check(float((fs["damage"] as Dictionary)["light"]) == 12.0, "fake projectile weapon stats computed")
	_check((fs["special"] as Array).has("Pierce"), "fake projectile weapon reports pierce")
	_ratings_ok(fs, AshWeaponStats.RATING_KEYS, "fake_bow")
	_ratings_ok(AshWeaponStats.for_weapon(WeaponDef.new()), AshWeaponStats.RATING_KEYS, "empty def")
	_check(AshWeaponStats.for_weapon(null).has("ratings"), "null weapon does not crash")

	var char_keys := ["id", "display_name", "epithet", "lore", "max_health", "move_speed_mps", "dodge", "guard", "ability", "passive", "ratings"]
	for def in CharacterRegistry.all():
		var cs := AshCharacterStats.for_character(def)
		for key in char_keys:
			_check(cs.has(key), "%s has %s" % [def.id, key])
		_check(String(cs["lore"]) != "", "%s has lore" % def.id)
		_ratings_ok(cs, AshCharacterStats.RATING_KEYS, String(def.id))
	var ronin := CharacterRegistry.get_def(&"ronin")
	_check(is_equal_approx(float(AshCharacterStats.for_character(ronin)["max_health"]), ronin.max_health), "ronin max HP matches def")
	var player_scene := load("res://game/player/player.tscn") as PackedScene
	if player_scene != null:
		var probe := player_scene.instantiate()
		_check(is_equal_approx(float(probe.get("max_health")), 100.0), "player scene default max_health is the 100 fallback")
		probe.free()

	print("stats_smoke: %d checks, %d failures" % [_checks, _failures.size()])
	quit(1 if not _failures.is_empty() else 0)
