extends "res://tests/playtest/garden_save_base.gd"
## Can the taught attacks hit Kane in their real rooms, with their real spawns? Kane starts on the line that wakes
## the group and (stand) does nothing, (back) walks away from the attack, or (answer) gives the taught answer through
## the player's own keys. The other enemies of the group are removed, so only the attack under test is measured.
## (strike) is the bots' habit of walking up and cutting; it is only printed. Not human play.

## Ticks between the warning appearing and Kane's first step, for every moving behaviour (0.25 s).
const REACT_TICKS := 15
const ATTACK_LIMIT_TICKS := 60 * 15
const TARGETS := {
	"07a": {"script": "lancer", "tag": "lancer_thrust"},
	"07c": {"script": "burster", "tag": "burster_burst"},
	"D1": {"script": "chainbearer", "tag": "garden_low_arc"},
	"U3": {"script": "assassin", "tag": "assassin_lunge"},
}

var _arena: Node
var _route: Variant
var _run_now: Run
var _tags: Array[String] = []

func _run() -> void:
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 7
	IsolatedUserConfig.begin("garden_teach")
	PlaytestLogger.log_dir = "user://iso_garden_teach_logs"
	_setup("garden_teach")
	VeyrChapter.save_path = _veyr_path
	GardenChapter.save_path = _save_path
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	CampaignBook.chapter = GardenChapter.ID
	_check(GardenChapter.resume() == OK, "a fresh Garden run starts")

	await _load(GardenChapter.MAP_THREE_SCENE)
	_check((await _attacks("07a", "stand", 3)) > 0, "07a: the thrust hits a Kane who stands")
	_check((await _attacks("07a", "back", 3)) > 0, "07a: the thrust hits a Kane who backs away")
	_check((await _attacks("07a", "answer", 2)) == 0, "07a: a side step avoids it")
	await _attacks("07a", "strike", 1)
	_clear_all(_run_now, ["07a", "07b"])
	_check((await _attacks("07c", "stand", 1)) > 0, "07c: the blast hits a Kane who stands")

	_clear_all(_run_now, ["07c", "07d", "07e", "07f", "07g"])
	_check(_run_now.change_map(4), "on to map IV")
	await _load(GardenChapter.MAP_FOUR_SCENE)
	_clear_all(_run_now, ["08a", "08b"])
	_check((await _attacks("D1", "stand", 3)) > 0, "D1: the sweep hits a Kane who stands")
	_check((await _attacks("D1", "back", 3)) > 0, "D1: the sweep hits a Kane who backs away")
	_check((await _attacks("D1", "answer", 2)) == 0, "D1: stepping inside avoids it")
	await _attacks("D1", "strike", 1)
	_clear_all(_run_now, ["U1", "U2"])
	_check((await _attacks("U3", "stand", 3)) > 0, "U3: the lunge hits a Kane who stands")

	_veyr_untouched("the teaching attacks")
	CampaignBook.reset()
	GardenChapter.save_path = GardenChapter.Run.DEFAULT_SAVE_PATH
	VeyrChapter.save_path = VeyrChapter.Run.DEFAULT_SAVE_PATH
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	_wipe()
	IsolatedUserConfig.end()
	_finish("GARDEN_TEACH_SMOKE")

func _load(path: String) -> void:
	var old := current_scene
	change_scene_to_file(path)
	for i in 600:
		await process_frame
		if current_scene != null and current_scene != old and bool(current_scene.get("ready_ok")):
			break
	_arena = current_scene
	input_target = _arena.player
	_route = _arena.get("_campaign_route")
	_run_now = _route.run
	_arena.player.damaged.connect(func(result: Dictionary) -> void:
		if String(result.get("outcome", "")) == "hit":
			_tags.append(String(result.get("attack", "?"))))
	await _frames(3)

## Wakes the group, lets its `limit` attacks come and returns how many hit Kane. Stops at the first hit.
func _attacks(group: String, behaviour: String, limit: int) -> int:
	var motor: CharacterBody3D = _arena.player.motor
	motor.global_position = _route.layout.point(group) + Vector3(0.0, AshPlayerAerial.STAND_HEIGHT + 0.01, -0.1)
	motor.velocity = Vector3.ZERO
	motor.reset_physics_interpolation()
	for i in 10:
		if _run_now.active_group == group:
			break
		await physics_frame
	_check(_run_now.active_group == group, "%s %s: the group wakes" % [group, behaviour])
	var hits := 0
	var done := 0
	var winding := -1
	var struck := false
	var seen := ""
	var tag_count := 0
	var idle := 0
	var attacker: Node3D = null
	while done < limit and hits == 0 and idle < ATTACK_LIMIT_TICKS:
		var foe: Node3D = null
		for enemy: Node3D in _arena.grunts:
			if enemy.is_dead():
				continue
			if (enemy.get_script() as Script).resource_path.get_file().get_basename() == TARGETS[group].script:
				foe = enemy
			else:
				enemy.get_node("HitReceiver").apply_damage({"damage": 9999.0, "style_event": "light_1"})
		var state: String = foe.get_state_label() if foe != null else ""
		if winding < 0 and state.begins_with("windup"):
			attacker = foe
			winding = 0
			struck = false
			tag_count = _tags.count(TARGETS[group].tag)
			seen = "warned at %.1f m" % _flat(foe).length()
		_drive(behaviour, foe, winding, idle)
		await physics_frame
		_arena.player.health = _arena.player.max_health
		idle += 1
		if winding < 0:
			continue
		winding += 1
		var now := String(attacker.get_state_label())
		if not struck and (now == "active" or attacker.has_meta(AshBurster.SELF_BURST)):
			struck = true
			seen += ", struck at tick %d %s" % [winding, _where(attacker)]
		if not now.begins_with("windup") and now != "active":
			var hit := _tags.count(TARGETS[group].tag) > tag_count
			if not struck:
				seen += ", stopped (%s) at tick %d" % [now, winding]
			print("TEACH %s %-6s attack %d: %s -> %s" % [group, behaviour, done + 1, seen, "HIT" if hit else "no hit"])
			hits += int(hit)
			done += 1
			winding = -1
			idle = 0
			_release()
	_check(done > 0, "%s %s: an attack comes" % [group, behaviour])
	_release()
	# South of the entry line first, or the group would wake again at once.
	motor.global_position = _route.layout.point(group) + Vector3(0.0, AshPlayerAerial.STAND_HEIGHT + 0.01, 6.0)
	motor.velocity = Vector3.ZERO
	await _frames(3)
	if not _run_now.active_group.is_empty():
		_check(_run_now.active_group == group, "%s %s: walking out retains the lesson" % [group, behaviour])
		_route.field.retreat()  # Explicitly reset the sample for the next input policy.
	_check(_run_now.active_group.is_empty(), "%s %s: sample reset" % [group, behaviour])
	return hits

func _flat(foe: Node3D) -> Vector3:
	var off: Vector3 = foe.global_position - _arena.player.motor.global_position
	return Vector3(off.x, 0.0, off.z)

## Where Kane stands against the blow: along and across a lancer's lane, else the flat distance.
func _where(foe: Node3D) -> String:
	var kane: Vector3 = _arena.player.motor.global_position
	var height := kane.y - AshPlayerAerial.STAND_HEIGHT - foe.global_position.y
	if foe is AshLancer:
		var forward := -foe.global_transform.basis.z
		var off := -_flat(foe)
		return "(%.2f m ahead, %.2f m aside, height %.2f)" % [forward.dot(off), (off - forward * forward.dot(off)).length(), height]
	return "(%.2f m away, height %.2f)" % [_flat(foe).length(), height]

func _drive(behaviour: String, foe: Node3D, winding: int, idle: int) -> void:
	var dir := Vector3.ZERO
	if foe != null:
		var toward := _flat(foe)
		if behaviour == "strike":
			if toward.length() > 2.0:
				dir = toward
			elif idle % 14 == 0:
				_tap(KEY_J)
		elif winding >= REACT_TICKS:
			if behaviour == "back":
				dir = -toward
			elif behaviour == "answer" and foe is AshLancer:
				dir = Vector3(-toward.z, 0.0, toward.x)
			elif behaviour == "answer" and toward.length() > 1.4:
				dir = toward
	_steer(dir)

func _steer(world: Vector3) -> void:
	var player: Node3D = _arena.player
	var x := 0.0
	var y := 0.0
	if world.length_squared() > 0.0001:
		x = world.normalized().dot(player.camera_right)
		y = world.normalized().dot(player.camera_back)
	_key(KEY_D, x > 0.38)
	_key(KEY_A, x < -0.38)
	_key(KEY_S, y > 0.38)
	_key(KEY_W, y < -0.38)

func _release() -> void:
	_steer(Vector3.ZERO)
