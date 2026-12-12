extends SceneTree

# Enemy parity trace: deterministic, seeded per-tick trace of grunt, elite and caster behaviour. Run it on a baseline
# checkout and on a candidate checkout and diff the output: any difference is a behaviour change. It reads only
# public APIs, public fields and the scene tree (material uniforms are read from the MeshInstance3D nodes), so the
# same file runs on trees with a different enemy internal layout.
#   godot --headless --fixed-fps 60 --path . --script res://tests/tools/diagnostics/enemy_parity_trace.gd -- [seed=1] [ticks=1800] [arena_ticks=2400] [only=script,fuzz,despawn,arena] [trace=<file>]
# Segments (each prints PARITY_SEGMENT <label> hash=<sha256> rows=<n>; PARITY_TOTAL covers every segment printed):
#   script   scripted scenarios: grunt token acquire/release through hitstun, stagger, death, launch, statuses, grapple,
#            hitstop, issen; elite posture break, execution, combo/sweep/lunge; caster bolt timing; pooled second life.
#   fuzz     seeded random hits (every weapon style family, statuses, launch/juggle/spike, hitstop, stagger, issen,
#            grapple) on a pooled grunt/elite/caster roster with a walking fake player; pooled death and reuse.
#   despawn  enemies recycled by the pool callable while alive (what the arena does for despawn_enemy and
#            _remove_fallen). Known to change when the attack-token leak is fixed; every other segment must not.
#   arena    the real PLAY arena with a fixed seed, a key-fuzzed real player (loadout by seed) and assist hits.
# Per tick and enemy the row holds state, position, rotation, health, hit count, hitstop, token, airborne, posture,
# threat, status, telegraph/label/marker visibility, body scale and a material uniform digest; signals, enemy attack
# payloads and caster bolts are logged as events. A coverage line shows which features ran.

const GRUNT := preload("res://game/enemy/grunt.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")
const CASTER := preload("res://game/enemy/caster/caster.tscn")
const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
const MAT_PARAMS: Array[StringName] = [&"albedo", &"hit_glow", &"hit_energy", &"dissolve"]
const KEYS := {"W": 87, "A": 65, "S": 83, "D": 68, "J": 74, "K": 75, "F": 70, "L": 76, "SPACE": 32, "TAB": 4194306, "O": 79, "I": 73}
const KEY_NAMES: Array = ["W", "A", "S", "D", "J", "K", "F", "L", "SPACE", "TAB", "O", "I"]
const LOADOUTS: Array = [
	[&"katana", &"bow"],
	[&"twin_blades", &"gauntlets"],
	[&"chain_whip", &"katana"],
	[&"bow", &"twin_blades"],
]
const HIT_EVENTS: Array = [
	{"damage": 6.0, "style_event": "light_1"},
	{"damage": 7.0, "style_event": "light_3_finish", "knockback_speed_mps": 4.0},
	{"damage": 14.0, "style_event": "heavy_1", "hitstun_seconds": 0.5, "knockback_speed_mps": 6.0},
	{"damage": 10.0, "style_event": "dash_attack"},
	{"damage": 5.0, "style_event": "gauntlets_light_1_hit"},
	{"damage": 12.0, "style_event": "gauntlets_heavy_dive_hit"},
	{"damage": 4.0, "style_event": "twin_blades_light_1_hit"},
	{"damage": 4.0, "style_event": "twin_blades_light_2_hit"},
	{"damage": 9.0, "style_event": "twin_blades_heavy_orbit_hit"},
	{"damage": 6.0, "style_event": "chain_whip_heavy_grapple_hit"},
	{"damage": 8.0, "style_event": "chain_whip_heavy_spin_hit"},
	{"damage": 7.0, "style_event": "bow_arrow_hit", "knockback_speed_mps": 2.0},
	{"damage": 5.0, "style_event": "launcher_hit", "launch_velocity_mps": Vector3(0, 9, 0), "knockback_speed_mps": 1.0},
	{"damage": 4.0, "style_event": "air_light_1_hit", "launch_velocity_mps": Vector3(0, 0, 0)},
	{"damage": 6.0, "style_event": "air_finisher_hit", "launch_velocity_mps": Vector3(0, -16, 0)},
	{"damage": 3.0, "style_event": "light_1", "posture_gain": 60.0},
]
const RESULTS: Array = ["hit", "hit", "perfect_guard", "dodge", "block", "miss"]
const LABELS: Array = ["idle", "attack:light_1", "dodge", "guard", "recovery"]

class FakePlayer extends Node3D:
	var motor := Node3D.new()
	var result := "hit"
	var label := "idle"
	var dead := false
	var committed := false
	var invulnerable := false
	var charges := 2
	var log_cb := Callable()
	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)
	func receive_enemy_attack(payload: Dictionary) -> String:
		if log_cb.is_valid():
			log_cb.call(payload, result)
		return result
	func is_dead() -> bool:
		return dead
	func get_state_label() -> String:
		return label
	func get_feedback_state() -> Dictionary:
		return {"committed": committed, "invulnerable": invulnerable, "dodge_charges": charges}

var _rng := RandomNumberGenerator.new()
var _lines: PackedStringArray = PackedStringArray()
var _all_text: PackedStringArray = PackedStringArray()
var _totals: PackedStringArray = PackedStringArray()
var _coverage: Dictionary = {}
var _t := 0
var _rig: Node3D
var _fp: FakePlayer
var _dir: AshGruntDirector
var _pool: AshEnemyPool
var _enemies: Array = []
var _wired: Dictionary = {}
var _lives: Dictionary = {}
var _next_id := 100
var _trace_path := ""
var _down: Dictionary = {}
var _player: Node3D

func _initialize() -> void:
	call_deferred("_run")

func _arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.trim_prefix(name + "=")
	return fallback

func _cover(name: String, n := 1) -> void:
	_coverage[name] = int(_coverage.get(name, 0)) + n

func _ev(name: String, payload: String) -> void:
	_lines.append("E t=%d %s %s" % [_t, name, payload])
	_cover("ev:" + name)

func _v3(v: Vector3) -> String:
	return "%.5f,%.5f,%.5f" % [v.x, v.y, v.z]

# ------------------------------------------------------------------ rig

func _begin_segment(label: String, seed_value: int) -> void:
	seed(seed_value)
	_rng.seed = seed_value
	_lines = PackedStringArray()
	_lines.append("# segment %s seed=%d" % [label, seed_value])
	_t = 0
	_player = null
	_enemies.clear()
	_wired.clear()
	_lives.clear()
	_next_id = 100

func _end_segment(label: String) -> void:
	# Global RNG consumption by render-frame effects (sparks, numbers) varies with wall-clock frame pacing: informational only.
	print("PARITY_INFO %s grng=%d" % [label, randi()])
	var text := "\n".join(_lines)
	var hash := text.sha256_text()
	print("PARITY_SEGMENT %s hash=%s rows=%d" % [label, hash, _lines.size()])
	_totals.append("%s:%s" % [label, hash])
	_all_text.append(text)

func _make_rig(wave: int) -> void:
	_rig = Node3D.new()
	root.add_child(_rig)
	_fp = FakePlayer.new()
	_rig.add_child(_fp)
	_fp.log_cb = func(p: Dictionary, res: String) -> void:
		_ev("attack", "%s %s id=%d dmg=%.1f ub=%s at=%s res=%s" % [String(p.get("attack", "")), _v3(p.get("attacker_position", Vector3.ZERO)), int(p.get("attacker_id", 0)), float(p.get("damage", 0.0)), str(p.get("unblockable", false)), "", res])
	_dir = AshGruntDirector.new()
	_rig.add_child(_dir)
	_dir.set_wave(wave)
	_pool = AshEnemyPool.new(_rig)
	_pool.prewarm(GRUNT, 3)
	_pool.prewarm(ELITE, 1)
	_pool.prewarm(CASTER, 1)

func _drop_rig() -> void:
	if _rig != null and is_instance_valid(_rig):
		_rig.queue_free()
	_rig = null
	await physics_frame
	await physics_frame

func _kind(e: Node) -> String:
	if e is AshElite:
		return "elite"
	if e is AshCaster:
		return "caster"
	return "grunt"

func _sname(e: Node) -> String:
	var s := int(e.get("state"))
	if e is AshCaster:
		return String(AshCaster.State.keys()[s])
	return String(AshGrunt.State.keys()[s])

func _track(e: Node, d: AshGruntDirector) -> void:
	var key := e.get_instance_id()
	if _wired.has(key):
		return
	_wired[key] = true
	_enemies.append(e)
	var idx := _enemies.size() - 1
	e.connect("died", func(_x: Variant) -> void: _ev("died", "n%d id=%d" % [idx, int(e.get("stable_id"))]))
	e.connect("attack_telegraphed", func(_x: Variant, secs: float) -> void: _ev("telegraph", "n%d %.4f" % [idx, secs]))
	e.connect("hit_taken", func(_x: Variant, ev: Dictionary) -> void: _ev("hit_taken", "n%d %s %.3f" % [idx, String(ev.get("style_event", "")), float(ev.get("damage", 0.0))]))

func _spawn(scene: PackedScene, pos: Vector3) -> Node:
	var e: Node = _pool.acquire(scene)
	_track(e, _dir)
	var n := _enemies.find(e)
	_lives[n] = int(_lives.get(n, 0)) + 1
	if int(_lives[n]) > 1:
		_cover("second_life")
	e.call("unpark", pos)
	_next_id += 1
	e.call("setup", _fp, _dir, _next_id, 12.0)
	e.set("speed_mult", 1.0)
	_ev("spawn", "n%d %s id=%d life=%d at=%s" % [n, _kind(e), _next_id, int(_lives[n]), _v3(pos)])
	return e

func _hit(e: Node, ev: Dictionary) -> void:
	(e.get_node("HitReceiver") as HitReceiver).apply_damage(ev)
	_ev("hit_in", "n%d %s" % [_enemies.find(e), String(ev.get("style_event", ""))])

func _mat_digest(e: Node) -> String:
	var parts := PackedStringArray()
	for n in e.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var mats: Array = []
		if mi.material_override != null:
			mats.append(mi.material_override)
		elif mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				mats.append(mi.get_surface_override_material(s))
		for m in mats:
			if m is ShaderMaterial:
				var sm := m as ShaderMaterial
				var bits := PackedStringArray()
				for p in MAT_PARAMS:
					var v: Variant = sm.get_shader_parameter(p)
					bits.append(("%.4f" % float(v)) if (v is float or v is int) else str(v))
				parts.append(",".join(bits))
	return "%d:%s" % [parts.size(), "|".join(parts).sha256_text().substr(0, 12)]

func _first_mat(e: Node) -> String:
	for n in e.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.material_override is ShaderMaterial:
			var sm := mi.material_override as ShaderMaterial
			return "a=%s g=%s en=%s d=%s" % [str(sm.get_shader_parameter(&"albedo")), str(sm.get_shader_parameter(&"hit_glow")), str(sm.get_shader_parameter(&"hit_energy")), str(sm.get_shader_parameter(&"dissolve"))]
	return "a=-"

func _row(label: String, e: Node, d: AshGruntDirector, idx: int) -> String:
	var rec := e.get_node("HitReceiver") as HitReceiver
	var thr: Dictionary = e.call("get_threat")
	var pres: Dictionary = e.call("presentation_info")
	var tele := e.get_node_or_null("Telegraph")
	var sweep := e.get_node_or_null("SweepTelegraph")
	var marker := e.get_node_or_null(AshGroundMarker.NODE_NAME)
	var body := e.get_node_or_null("Body") as Node3D
	var labels := ""
	for c in e.get_children():
		if c is Label3D:
			labels += "1" if (c as Label3D).visible else "0"
	var st: Dictionary = e.call("get_status")
	var posture := "%.3f" % float(e.get("posture")) if "posture" in e else "-"
	var row := "%s n%d %s id=%d st=%s/%d lab=%s p=%s ry=%.5f hp=%.3f hc=%d hold=%d tok=%s att=%d air=%s h=%.5f al=%s vis=%s pm=%d post=%s thr=%s/%.4f/%s/%s ph=%s/%s/%.4f/%d/%.4f res=%s as=%s/%s w=%s/%s/%s sm=%s ar=%s/%s/%s/%s/%s" % [
		label, idx, _kind(e), int(e.get("stable_id")), _sname(e), int(e.get("state")), String(e.call("get_state_label")),
		_v3((e as Node3D).position), (e as Node3D).rotation.y, rec.health, rec.hit_count, rec.feedback_remaining_ticks(),
		str(d.has_token(e)) if d != null else "-", d.attacker_count() if d != null else -1,
		str(e.call("is_airborne")), float(e.call("air_height")), str(e.get("alive")), str((e as Node3D).visible), int(e.process_mode), posture,
		str(thr.get("threatening")), float(thr.get("seconds_to_strike", 0.0)), str(thr.get("in_cue")), str(thr.get("unblockable")),
		String(pres.get("phase", "")), String(pres.get("attack", "")), float(pres.get("progress", 0.0)), int(pres.get("hits", 0)), float(pres.get("getup_left", 0.0)),
		str(e.get("last_attack_result")), str(e.get("attacks_started")), str(e.get("attacks_landed")),
		str(e.get("last_windup_seconds")), str(e.get("last_was_punish")), str(e.get("last_was_string")),
		str(st), str(tele.visible) if tele != null else "-", str(sweep.visible) if sweep != null else "-",
		str((marker as Node3D).visible) if marker != null else "-", str(body.scale) if body != null else "-", labels]
	return row + " m=" + _mat_digest(e) + " " + _first_mat(e)

func _snap(label: String, d: AshGruntDirector, list: Array) -> void:
	for i in list.size():
		var e: Variant = list[i]
		if e != null and is_instance_valid(e):
			_lines.append(_row(label, e as Node, d, i))
			_cover("state:%s:%s" % [_kind(e as Node), _sname(e as Node)])
			if d != null and d.has_token(e):
				_cover("token_held")
			if bool((e as Node).call("is_airborne")):
				_cover("airborne_ticks")
	if d != null:
		_lines.append("%s D att=%d wave=%d" % [label, d.attacker_count(), d.get_wave()])
	_bolts(label)

func _bolts(label: String) -> void:
	var parents: Array = [_rig] if _rig != null else []
	if _player != null and is_instance_valid(_player):
		parents.append(_player.get_parent())
	for p in parents:
		if p == null:
			continue
		for c in p.get_children():
			if c is AshCasterBolt:
				var b := c as AshCasterBolt
				_lines.append("%s B %s v=%s life=%.4f res=%s" % [label, _v3(b.global_position), _v3(b.velocity), b.life, b.last_result])
				_cover("bolt_ticks")

func _step(label: String, n := 1) -> void:
	for i in n:
		await physics_frame
		_t += 1
		_snap(label, _dir, _enemies)

func _until(label: String, e: Node, state_name: String, max_ticks: int) -> bool:
	for i in max_ticks:
		if _sname(e) == state_name:
			return true
		await _step(label)
	return _sname(e) == state_name

func _until_token(label: String, e: Node, max_ticks: int) -> bool:
	for i in max_ticks:
		if _dir.has_token(e):
			return true
		await _step(label)
	return _dir.has_token(e)

func _until_parked(label: String, e: Node, max_ticks: int) -> bool:
	for i in max_ticks:
		if not (e as Node3D).visible:
			return true
		await _step(label)
	return not (e as Node3D).visible

func _until_state_not(label: String, e: Node, state_name: String, max_ticks: int) -> void:
	for i in max_ticks:
		if _sname(e) != state_name:
			return
		await _step(label)

# ------------------------------------------------------------------ scripted scenarios

func _scenario_script() -> void:
	_begin_segment("script", 5150)
	_make_rig(2)
	var L := "script"
	_fp.motor.global_position = Vector3.ZERO
	# Grunt life 1: token -> hit in windup (token released), token again -> stagger, token again -> death while holding.
	var g: Node = _spawn(GRUNT, Vector3(6, 0, 0))
	await _until_token(L, g, 800)
	await _until(L, g, "WINDUP", 400)
	await _step(L, 5)
	_hit(g, {"damage": 5.0, "style_event": "light_1"})
	await _step(L, 40)
	await _until_token(L, g, 800)
	await _until(L, g, "ACTIVE", 600)
	await _step(L, 2)
	g.call("stagger", 1.0)
	await _step(L, 90)
	await _until_token(L, g, 800)
	await _step(L, 20)
	_hit(g, {"damage": 99999.0, "style_event": "heavy_1"})
	await _step(L, 3)
	await _until_parked(L, g, 200)
	await _step(L, 10)
	# Grunt life 2 (same node): hitstop, launch/juggle/spike, statuses, grapple, issen, perfect guard.
	_fp.result = "perfect_guard"
	g = _spawn(GRUNT, Vector3(3, 0, 1))
	await _until(L, g, "WINDUP", 800)
	await _until(L, g, "ACTIVE", 200)
	await _step(L, 3)
	_fp.result = "hit"
	await _until_token(L, g, 800)
	await _until(L, g, "WINDUP", 400)
	(g.get_node("HitReceiver") as HitReceiver).request_feedback(0.25)
	_hit(g, {"damage": 4.0, "style_event": "light_1"})
	await _step(L, 30)
	_hit(g, HIT_EVENTS[12])
	await _step(L, 20)
	_hit(g, HIT_EVENTS[13])
	await _step(L, 20)
	_hit(g, HIT_EVENTS[14])
	await _step(L, 160)
	_hit(g, HIT_EVENTS[6])
	await _step(L, 30)
	_hit(g, HIT_EVENTS[7])
	await _step(L, 30)
	g.get("status").call("apply_burn", 5.0, 2.0)
	g.get("status").call("apply_chill", 0.4, 2.0)
	await _step(L, 150)
	g.get("status").call("shatter")
	await _step(L, 5)
	g.call("grapple_response", _fp, {"latched_direction": Vector3(1, 0, 0)})
	await _step(L, 40)
	g.call("receive_issen", "true", {"damage": 20.0})
	await _step(L, 40)
	_hit(g, {"damage": 99999.0, "style_event": "air_light_1_hit"})
	await _until_parked(L, g, 200)
	# Grunt life 3: launched into death mid-air.
	g = _spawn(GRUNT, Vector3(4, 0, 0))
	await _step(L, 10)
	_hit(g, HIT_EVENTS[12])
	await _step(L, 12)
	_hit(g, {"damage": 99999.0, "style_event": "air_light_1_hit"})
	await _until_parked(L, g, 200)
	# Elite: posture break, launch while broken, execution, combo / sweep / lunge, second lives.
	_dir.reset()
	var el: Node = _spawn(ELITE, Vector3(3, 0, 0))
	await _until_token(L, el, 800)
	await _until(L, el, "WINDUP", 400)
	await _step(L, 10)
	_hit(el, HIT_EVENTS[0])
	await _step(L, 20)
	await _until(L, el, "ACTIVE", 400)
	await _until(L, el, "LINK", 100)
	_hit(el, HIT_EVENTS[15])
	await _step(L, 2)
	_hit(el, HIT_EVENTS[15])
	await _step(L, 2)
	await _step(L, 30)
	_hit(el, HIT_EVENTS[12])
	await _step(L, 30)
	_hit(el, HIT_EVENTS[14])
	await _step(L, 200)
	_hit(el, HIT_EVENTS[15])
	await _step(L, 2)
	_hit(el, HIT_EVENTS[15])
	await _step(L, 2)
	await _step(L, 20)
	el.call("receive_issen", "true", {"damage": 10.0})
	await _step(L, 60)
	el.call("add_posture", 30.0)
	el.call("grapple_response", _fp, {})
	await _step(L, 60)
	_hit(el, {"damage": 99999.0, "style_event": "heavy_1"})
	await _until_parked(L, el, 200)
	_dir.reset()
	el = _spawn(ELITE, Vector3(3, 0, 0)) # id parity gives a sweep
	await _until_token(L, el, 800)
	await _until(L, el, "ACTIVE", 800)
	await _step(L, 120)
	_hit(el, {"damage": 99999.0, "style_event": "light_1"})
	await _until_parked(L, el, 200)
	_dir.reset()
	_fp.motor.global_position = Vector3(-8, 0, 0)
	el = _spawn(ELITE, Vector3(1, 0, 0)) # far player: lunge
	await _until_token(L, el, 800)
	await _until(L, el, "ACTIVE", 800)
	await _step(L, 150)
	_hit(el, {"damage": 99999.0, "style_event": "heavy_1"})
	await _until_parked(L, el, 200)
	# Caster: bolt timing, hit in windup, launch, hitstop, statuses, second life.
	_fp.motor.global_position = Vector3.ZERO
	var c: Node = _spawn(CASTER, Vector3(6, 0, 0))
	await _until(L, c, "WINDUP", 800)
	await _step(L, 12)
	_hit(c, HIT_EVENTS[0])
	await _step(L, 60)
	await _until(L, c, "WINDUP", 800)
	await _until(L, c, "ACTIVE", 200)
	await _step(L, 200)
	_hit(c, HIT_EVENTS[12])
	await _step(L, 12)
	_hit(c, HIT_EVENTS[14])
	await _step(L, 160)
	c.get("status").call("apply_burn", 5.0, 1.5)
	c.get("status").call("apply_chill", 0.4, 1.5)
	await _step(L, 120)
	(c.get_node("HitReceiver") as HitReceiver).request_feedback(0.2)
	_hit(c, HIT_EVENTS[3])
	await _step(L, 30)
	c.call("grapple_response", _fp, {"latched_direction": Vector3(1, 0, 0)})
	await _step(L, 40)
	c.call("receive_issen", "deflect", {"damage": 15.0})
	await _step(L, 40)
	c.call("stagger", 0.8)
	await _step(L, 70)
	_hit(c, {"damage": 99999.0, "style_event": "heavy_1"})
	await _until_parked(L, c, 200)
	c = _spawn(CASTER, Vector3(5, 0, 2))
	await _until(L, c, "ACTIVE", 800)
	await _step(L, 100)
	_hit(c, {"damage": 99999.0, "style_event": "light_1"})
	await _until_parked(L, c, 200)
	await _drop_rig()
	_end_segment("script")

func _scenario_despawn() -> void:
	_begin_segment("despawn", 7070)
	_make_rig(1)
	var L := "despawn"
	_fp.motor.global_position = Vector3.ZERO
	var g: Node = _spawn(GRUNT, Vector3(3, 0, 0))
	var g2: Node = _spawn(GRUNT, Vector3(-3, 0, 1))
	await _until_token(L, g, 800)
	await _step(L, 5)
	# What the arena does for despawn_enemy / _remove_fallen: hand the live enemy to its recycler.
	(g.get("recycler") as Callable).call(g)
	_ev("despawned", "n0 holder_count=%d" % _dir.attacker_count())
	await _step(L, 400)
	var el: Node = _spawn(ELITE, Vector3(3, 0, 0))
	await _until_token(L, el, 1200)
	(el.get("recycler") as Callable).call(el)
	_ev("despawned", "elite holder_count=%d" % _dir.attacker_count())
	await _step(L, 400)
	g = _spawn(GRUNT, Vector3(3, 0, 0))
	await _step(L, 400)
	_hit(g2, {"damage": 99999.0, "style_event": "light_1"})
	_hit(g, {"damage": 99999.0, "style_event": "light_1"})
	await _step(L, 120)
	await _drop_rig()
	_end_segment("despawn")

# ------------------------------------------------------------------ fuzz

func _scenario_fuzz(seed_value: int, ticks: int) -> void:
	var L := "fuzz%d" % seed_value
	_begin_segment(L, seed_value * 7919 + 13)
	_make_rig(1 + seed_value % 3)
	var slots: Array = []
	slots.append([GRUNT, 1])
	slots.append([GRUNT, 2])
	slots.append([GRUNT, 3])
	slots.append([ELITE, 4])
	slots.append([CASTER, 5])
	for s in slots:
		_spawn(s[0], Vector3(_rng.randf_range(-8, 8), 0, _rng.randf_range(-8, 8)))
	var target := Vector3.ZERO
	for tick in ticks:
		# Fake player walks between seeded waypoints and changes its labels and attack results.
		if tick % 90 == 0:
			target = Vector3(_rng.randf_range(-6, 6), 0, _rng.randf_range(-6, 6))
		var pp: Vector3 = _fp.motor.global_position
		var to_t := target - pp
		if to_t.length() > 0.05:
			_fp.motor.global_position = pp + to_t.normalized() * minf(4.0 / 60.0, to_t.length())
		if tick % 40 == 0:
			_fp.label = LABELS[_rng.randi() % LABELS.size()]
			_fp.result = RESULTS[_rng.randi() % RESULTS.size()]
			_fp.invulnerable = _rng.randf() < 0.3
			_fp.committed = _rng.randf() < 0.3
			_fp.charges = _rng.randi() % 3
			_fp.dead = _rng.randf() < 0.04
		if tick % 600 == 0:
			_dir.set_wave(1 + _rng.randi() % 3)
		var live: Array = []
		for e in _enemies:
			if (e as Node3D).visible and _sname(e) != "DEAD":
				live.append(e)
		if not live.is_empty():
			if _rng.randf() < 0.07:
				var tgt: Node = live[_rng.randi() % live.size()]
				var ev: Dictionary = (HIT_EVENTS[_rng.randi() % HIT_EVENTS.size()] as Dictionary).duplicate()
				ev["damage"] = float(ev["damage"]) * _rng.randf_range(0.6, 1.6)
				_hit(tgt, ev)
				if _rng.randf() < 0.4:
					(tgt.get_node("HitReceiver") as HitReceiver).request_feedback(_rng.randf_range(0.04, 0.15))
			if _rng.randf() < 0.012:
				(live[_rng.randi() % live.size()] as Node).call("stagger", _rng.randf_range(0.3, 1.5))
			if _rng.randf() < 0.006:
				(live[_rng.randi() % live.size()] as Node).call("receive_issen", "true" if _rng.randf() < 0.5 else "deflect", {"damage": 25.0, "posture": 45.0})
			if _rng.randf() < 0.01:
				(live[_rng.randi() % live.size()] as Node).call("grapple_response", _fp, {"latched_direction": Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1))})
			if _rng.randf() < 0.015:
				var sn: Node = live[_rng.randi() % live.size()]
				var status: Variant = sn.get("status")
				if status != null:
					if _rng.randf() < 0.5:
						status.call("apply_burn", 5.0, _rng.randf_range(0.5, 3.0))
					else:
						status.call("apply_chill", 0.4, _rng.randf_range(0.5, 3.0))
			if _rng.randf() < 0.004:
				var sh: Variant = (live[_rng.randi() % live.size()] as Node).get("status")
				if sh != null:
					sh.call("shatter")
			if tick % 150 == 149:
				_hit(live[_rng.randi() % live.size()], {"damage": 99999.0, "style_event": "heavy_1"})
		# Respawn parked slots (the pool hands back the same node: second life).
		for e in _enemies.duplicate():
			if not (e as Node3D).visible and _rng.randf() < 0.05:
				var scene: PackedScene = GRUNT
				if e is AshElite:
					scene = ELITE
				elif e is AshCaster:
					scene = CASTER
				_spawn(scene, Vector3(_rng.randf_range(-9, 9), 0, _rng.randf_range(-9, 9)))
		await _step(L)
	await _drop_rig()
	_end_segment(L)

# ------------------------------------------------------------------ arena

func _key(name: String, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = int(KEYS[name]) as Key
	event.keycode = int(KEYS[name]) as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)
	_down[name] = pressed

func _scenario_arena(seed_value: int, ticks: int) -> void:
	var L := "arena%d" % seed_value
	_begin_segment(L, seed_value * 104729 + 3)
	IsolatedUserConfig.begin("enemy_parity")
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = seed_value
	var arena: Node = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	_rig = null
	await physics_frame
	await physics_frame
	_player = arena.player
	var ids: Array = LOADOUTS[seed_value % LOADOUTS.size()]
	var loadout := WeaponLoadout.new()
	var defs: Array[WeaponDef] = []
	for id in ids:
		defs.append(WeaponRegistry.get_def(id))
	loadout.slots = defs
	_player.set_loadout(loadout)
	_down.clear()
	var listed: Array = []
	for tick in ticks:
		if _rng.randf() < 0.14:
			var name: String = KEY_NAMES[_rng.randi() % KEY_NAMES.size()]
			if _rng.randf() < 0.35:
				name = ["J", "K", "J", "L", "F", "W", "A", "S", "D"][_rng.randi() % 9]
			var is_down: bool = bool(_down.get(name, false))
			if is_down or _rng.randf() < 0.55:
				_key(name, not is_down)
			else:
				_key(name, true)
				if name != "K" and name != "L":
					_key(name, false)
		if float(_player.get("health")) < 40.0 and not _player.is_dead():
			_player.set("health", float(_player.get("max_health")))
		var gs: Array = arena.grunts
		if tick % 60 == 30 and not gs.is_empty():
			var tgt: Variant = gs[_rng.randi() % gs.size()]
			if is_instance_valid(tgt) and _sname(tgt as Node) != "DEAD":
				var ev: Dictionary = (HIT_EVENTS[_rng.randi() % HIT_EVENTS.size()] as Dictionary).duplicate()
				ev["damage"] = float(ev["damage"]) * 5.0
				_hit(tgt as Node, ev)
		if tick % 240 == 239 and not gs.is_empty():
			var victim: Variant = gs[_rng.randi() % gs.size()]
			if is_instance_valid(victim) and _sname(victim as Node) != "DEAD":
				_hit(victim as Node, {"damage": 99999.0, "style_event": "heavy_1"})
		await physics_frame
		_t += 1
		listed = []
		for g in arena.grunts:
			if is_instance_valid(g):
				_track(g as Node, arena.director)
				listed.append(g)
		var pm: Vector3 = _player.motor.global_position
		_lines.append("%s P %s hp=%.2f st=%s wave=%d kills=%d" % [L, _v3(pm), float(_player.get("health")), _player.get_state_label(), int(arena.get("wave")), int(arena.get("kills"))])
		# Row index is the stable tracking index of the enemy so a pooled node keeps its column.
		for g in listed:
			_lines.append(_row(L, g as Node, arena.director, _enemies.find(g)))
			_cover("state:%s:%s" % [_kind(g as Node), _sname(g as Node)])
			if arena.director.has_token(g):
				_cover("token_held")
			if bool((g as Node).call("is_airborne")):
				_cover("airborne_ticks")
		_lines.append("%s D att=%d" % [L, arena.director.attacker_count()])
		_bolts(L)
	for name in _down.keys():
		if bool(_down[name]):
			_key(name, false)
	arena.queue_free()
	await physics_frame
	await physics_frame
	_player = null
	IsolatedUserConfig.end()
	PlaytestSession.fixed_seed = -1
	_end_segment(L)

# ------------------------------------------------------------------ main

func _run() -> void:
	var seed_value := int(_arg("seed", "1"))
	var ticks := int(_arg("ticks", "1800"))
	var arena_ticks := int(_arg("arena_ticks", "2400"))
	var only := String(_arg("only", "script,fuzz,despawn,arena")).split(",")
	_trace_path = _arg("trace", "")
	if "script" in only:
		await _scenario_script()
	if "fuzz" in only:
		await _scenario_fuzz(seed_value, ticks)
	if "despawn" in only:
		await _scenario_despawn()
	if "arena" in only:
		await _scenario_arena(seed_value, arena_ticks)
	var cov := PackedStringArray()
	var keys: Array = _coverage.keys()
	keys.sort()
	for k in keys:
		cov.append("%s=%d" % [k, _coverage[k]])
	print("PARITY_COVERAGE ", " ".join(cov))
	print("PARITY_TOTAL hash=%s segments=%d" % ["|".join(_totals).sha256_text(), _totals.size()])
	if _trace_path != "":
		var file := FileAccess.open(_trace_path, FileAccess.WRITE)
		if file != null:
			file.store_string("\n".join(_all_text))
			file.close()
	quit(0)
