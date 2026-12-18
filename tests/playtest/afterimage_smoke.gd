extends SceneTree
## Afterimage smoke: dodge spawns pooled ember ghosts (skeletal model and fallback silhouette) that fade and return to the pool.
##   godot --headless --path . --script res://tests/playtest/afterimage_smoke.gd

const KEY_F := 70

var _fail := 0

class FakePlayer extends Node3D:
	var label := "idle"
	func get_state_label() -> String:
		return label

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# --- fallback silhouette with a fake player
	var fake := FakePlayer.new()
	root.add_child(fake)
	var pres := AshAfterimagePresenter.new()
	root.add_child(pres)
	pres.bind(fake)
	var n := pres.tuning.ghost_count
	for i in 5:
		await physics_frame
	_check(pres.active_count == 0 and pres.ghosts.is_empty(), "idle: no ghosts, nothing built")
	fake.label = "dodge"
	for i in n * pres.tuning.spawn_interval_ticks + 4:
		await physics_frame
	_check(pres.spawned_total == n and pres.active_count > 0, "dodge spawns %d ghosts (spawned %d)" % [n, pres.spawned_total])
	_check(pres.ghosts.size() == n, "pool is fixed size")
	fake.label = "idle"
	var pool_ids: Array[int] = []
	for g in pres.ghosts:
		pool_ids.append(g.get_instance_id())
	var frames := int(pres.tuning.ghost_seconds * 60.0) + 12
	for i in frames:
		await process_frame
		await physics_frame
	_check(pres.active_count == 0, "ghosts fade out and return to the pool")
	var hidden := true
	for g in pres.ghosts:
		hidden = hidden and not g.visible
	_check(hidden, "pooled ghosts are hidden")
	fake.label = "attack:dash_attack"
	for i in 6:
		await physics_frame
	_check(pres.spawned_total > n, "dash attack also spawns ghosts")
	fake.label = "idle"
	for i in frames:
		await process_frame
		await physics_frame
	var same := pres.ghosts.size() == pool_ids.size()
	for i in pres.ghosts.size():
		same = same and pres.ghosts[i].get_instance_id() == pool_ids[i]
	_check(same and pres.active_count == 0, "ghost nodes reused, not reallocated")

	# --- real player with a skeletal model
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	var player := (load("res://game/player/player_combat.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(player)
	CharacterRegistry.apply_to(player, CharacterRegistry.selected())
	for i in 20:
		await physics_frame
	var pres2 := AshAfterimagePresenter.new()
	root.add_child(pres2)
	pres2.bind(player)
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_F as Key
	ev.keycode = KEY_F as Key
	ev.pressed = true
	player.collector.accept_input_event(ev)
	ev = ev.duplicate() as InputEventKey
	ev.pressed = false
	player.collector.accept_input_event(ev)
	var saw_dodge := false
	for i in 30:
		await physics_frame
		saw_dodge = saw_dodge or String(player.get_state_label()) == "dodge"
	_check(saw_dodge, "real player entered dodge")
	_check(pres2.spawned_total >= 1, "real dodge spawned ghosts (%d)" % pres2.spawned_total)
	var skinned := pres2.ghosts.size() > 0 and pres2.ghosts[0].skeleton != null
	print("INFO skeletal ghosts: %s" % skinned)
	_check(skinned, "ghosts copy the skeletal model")
	if skinned:
		_check(pres2.ghosts[0].mats.size() > 0, "ghost meshes use the ember material")
	for i in int(pres2.tuning.ghost_seconds * 60.0) + 20:
		await process_frame
		await physics_frame
	_check(pres2.active_count == 0, "real ghosts return to the pool")

	# A rig lunge / model offset on the live skeleton must not displace ghosts (no double transform).
	if skinned:
		var src := pres2._source
		src.position += Vector3(3.0, 0.0, 0.0)
		pres2.start_trail()
		pres2._spawn_ghost()
		var newest: Node3D = null
		for g in pres2.ghosts:
			if g.active and g.age == 0.0:
				newest = g
		var copy_origin := pres2.ghosts[0].skeleton.global_position if newest == null else (newest as AshAfterimagePresenter.Ghost).skeleton.global_position
		_check(newest != null and copy_origin.distance_to(src.global_position) < 0.01, "ghost skeleton lands on the live skeleton, not offset")

	print("SMOKE_RESULT fail=%d" % _fail)
	quit(1 if _fail > 0 else 0)
