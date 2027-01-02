extends "res://tests/playtest/support/r2_training_harness.gd"
## QA-only observer. All casts use input; capture on actual cast phase / receiver health edge.
const ITEMS := [[&"katana",1,true,1.15],[&"gauntlets",1,false,1.45],[&"twin_blades",0,true,1.5],[&"chain_whip",0,false,4.2],[&"bow",1,false,3.0]]
var output: String = OS.get_environment("W5_OUT")
var trace: Array = []
func _cover(node: Node) -> bool:
	if node is AshLoadingScreen and (node as Control).is_visible_in_tree():
		return true
	for ch: Node in node.get_children():
		if _cover(ch):
			return true
	return false
func _shot(id: String) -> void:
	_check(not _cover(root) and root.get_camera_3d() != null, "real gameplay camera, loading cover absent")
	RenderingServer.force_draw(false)
	var img: Image = root.get_texture().get_image()
	_check(img != null and img.get_size() == root.size and DisplayServer.get_name() == "X11", "native exact viewport")
	if img != null:
		_check(img.save_png(output.path_join(id + ".png")) == OK, "native screenshot " + id)
func _witness(item: Array, hit: bool) -> void:
	var weapon: StringName = item[0]
	var slot: int = int(item[1])
	var choices: Dictionary = {weapon: AshR2SkillCatalog.alternate_id(weapon)} if item[2] else {}
	await _open_prototype([weapon],choices,61,true)
	for i: int in 300:
		if not _cover(root):
			break
		await process_frame
	_check(not _cover(root), "natural loading cover retired")
	_place_player(Vector3.ZERO)
	var rec: HitReceiver
	if hit:
		var foe: Node3D = _spawn_prototype_enemy(&"elite", Vector3(0.0,0.0,-float(item[3])))
		rec = foe.get_node("HitReceiver") as HitReceiver
	await _frames(4)
	var start_hp: float = rec.health if rec != null else -1.0
	var id: String = String(_player.skills.skill(slot).id) + ("-hit" if hit else "-whiff")
	var pre := false
	var peak := false
	var events: Array = []
	var cast_id: StringName = _player.skills.skill(slot).action.action_id
	_tap(KEY_SEMICOLON if slot == 0 else KEY_P)
	for t: int in 95:
		await physics_frame
		var runner: ActionRunner = _player.action_runner
		var a: CombatAction = runner.current_action
		var tick: int = runner.elapsed_ticks
		var hp: float = rec.health if rec != null else -1.0
		var loss: bool = rec != null and hp < start_hp
		var live: bool = a != null and a.action_id == cast_id
		events.append([t, String(a.action_id) if a != null else "",tick,hp])
		if live:
			var phase: float = float(tick) / 60.0
			if not pre and phase >= a.startup_seconds * 0.62 and phase < a.startup_seconds:
				_shot(id + "-windup")
				pre = true
			if not peak and ((hit and loss) or (not hit and phase >= a.startup_seconds)):
				_shot(id + ("-impact" if hit else "-release"))
				peak = true
		if not live and pre and peak:
			break
	trace.append({"id":id,"trace":events})
	_check(pre and peak, "%s windup plus actual release/impact" % id)
	await _close_arena()
func _run() -> void:
	IsolatedUserConfig.begin("w5_visual_observer")
	InputSettings.reset_to_defaults()
	GameSettings.set_effects_level(2)
	for item: Array in ITEMS:
		for hit: bool in [false,true]:
			await _witness(item,hit)
	var file: FileAccess = FileAccess.open(output.path_join("trace.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(trace))
	file.close()
	IsolatedUserConfig.end()
	_finish("W5_NATIVE_SKILL_VFX")
