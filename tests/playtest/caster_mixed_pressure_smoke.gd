extends "res://tests/playtest/support/issen_arena_harness.gd"

## P6-F04: casters together with grunts, under the wave 2 and wave 3 director settings, against a player who only
## walks, with the Combat Lab caster rules on. Asserted: threats (strikes, aims and live bolts together) stay
## inside the attack-token limit, no shot starts off screen, both roles keep attacking, one bolt never resolves twice
## and no bolt outlives the group. Printed for the owner: how often a bolt and a strike threaten together.

const TICKS := 60 * 40


func _run() -> void:
	IsolatedUserConfig.begin("caster_mixed_pressure")
	for wave in [2, 3]:
		await _sample(wave)
	IsolatedUserConfig.end()
	_finish("CASTER_MIXED_PRESSURE")


func _sample(wave: int) -> void:
	await _open_arena(&"katana", 16904)
	var director: AshGruntDirector = _arena.get("director")
	director.set_wave(wave)
	director.ranged_view = _arena.get("camera_rig").is_in_logical_viewport
	_player.set("max_health", 999999.0)
	_player.set("health", 999999.0)
	var grunts: Array = []
	var casters: Array = []
	for x: float in [-3.0, 3.0]:
		grunts.append(_arena.call("spawn_enemy", &"grunt", Vector3(x, 0.0, -4.0)))
		casters.append(_arena.call("spawn_enemy", &"caster", Vector3(x * 2.0, 0.0, -8.0)))
	var outcomes := {"bolt": 0, "strike": 0}
	_player.damaged.connect(func(row: Dictionary) -> void:
		outcomes["bolt" if String(row.get("attack", "")) == "caster_bolt" else "strike"] += 1)
	var windup := {}
	var shots := 0
	var off_screen := 0
	var threat_ticks := 0
	var together := 0
	var most := 0
	var holders := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var walk := 0
	for tick in TICKS:
		if tick % 90 == 0:
			if walk != 0:
				_key(walk, false)
			walk = [KEY_W, KEY_A, KEY_S, KEY_D][rng.randi_range(0, 3)]
			_key(walk, true)
		await physics_frame
		holders = maxi(holders, director.attacker_count())
		var striking := grunts.filter(func(g: Node) -> bool: return bool(g.call("get_threat").threatening)).size()
		var aiming := 0
		for caster: AshCaster in casters:
			var now := caster.state == AshCaster.State.WINDUP
			if now:
				aiming += 1
				if not windup.get(caster, false):
					shots += 1
					if not root.get_camera_3d().is_position_in_frustum(caster.global_position + Vector3.UP):
						off_screen += 1
			windup[caster] = now
		var bolts := _arena.get_children().filter(func(c: Node) -> bool: return c is AshCasterBolt).size()
		var threats := striking + aiming + bolts
		if threats > 0:
			threat_ticks += 1
			if striking > 0 and aiming + bolts > 0:
				together += 1
		most = maxi(most, threats)
	if walk != 0:
		_key(walk, false)
	var fired: int = casters.reduce(func(sum: int, c: AshCaster) -> int: return sum + c.bolts_fired, 0)
	var strikes: int = grunts.reduce(func(sum: int, g: AshGrunt) -> int: return sum + g.attacks_started, 0)
	print("wave %d: %d bolts, %d grunt strikes, strike+bolt together %.0f%% of threatened time, most threats at once %d, shots starting off screen %d/%d, hits taken bolt %d strike %d" % [
		wave, fired, strikes, 100.0 * together / maxi(threat_ticks, 1), most, off_screen, shots, outcomes.bolt, outcomes.strike])
	_check(holders <= director.max_attackers, "wave %d: grunt attackers stay within %d (%d)" % [wave, director.max_attackers, holders])
	_check(most <= director.max_attackers, "wave %d: threats at once stay within %d (%d)" % [wave, director.max_attackers, most])
	_check(shots > 0 and off_screen == 0, "wave %d: no shot starts off screen (%d/%d)" % [wave, off_screen, shots])
	_check(fired > 0 and strikes > 0, "wave %d: casters and grunts both attack" % wave)
	_check(outcomes.bolt <= fired, "wave %d: no bolt resolves against the player twice (%d/%d)" % [wave, outcomes.bolt, fired])
	for enemy: Node in grunts + casters:
		(enemy.get_node("HitReceiver") as HitReceiver).apply_damage({"damage": 100000.0, "style_event": "probe"})
	await _frames(60 * 8)
	_check(not _arena.get_children().any(func(c: Node) -> bool: return c is AshCasterBolt) and director.attacker_count() == 0
		and (_arena.get("grunts") as Array).is_empty(), "wave %d: no bolt, token or enemy left after the group dies" % wave)
	await _close_arena()
