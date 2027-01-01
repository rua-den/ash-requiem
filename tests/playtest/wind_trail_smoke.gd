extends SceneTree
## Wind trail smoke: a dodge or dash draws Trail3D wind streaks that stop when it ends, with no skeleton copies.
##   godot --headless --path . --script res://tests/playtest/wind_trail_smoke.gd

const KEY_F := 70

var _fail := 0

class FakePlayer extends Node3D:
	var label := "idle"
	var weapon: WeaponDef
	func active_weapon() -> WeaponDef:
		return weapon
	func get_state_label() -> String:
		return label

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _initialize() -> void:
	call_deferred("_run")

func _any_emitting(pres: AshWindTrailPresenter) -> bool:
	for trail in pres.trails:
		if trail.emitting:
			return true
	return false

func _run() -> void:
	var fake := FakePlayer.new()
	root.add_child(fake)
	var pres := AshWindTrailPresenter.new()
	root.add_child(pres)
	pres.bind(fake)
	for i in 5:
		await physics_frame
	_check(pres.trails.size() == pres.tuning.trail_count * pres._layer_count() and not _any_emitting(pres), "idle: streaks built, none drawing")
	_check(pres.find_children("*", "Skeleton3D", true, false).is_empty(), "no skeleton copies (the old ghosts were the lag)")
	_check(pres.trails.all(func(trail: Trail3D) -> bool: return not trail.is_physics_interpolated_and_enabled()),
		"streaks are never interpolated in from where they last stood")
	fake.label = "dodge"
	for i in 3:
		await physics_frame
		await process_frame
	_check(pres.active and _any_emitting(pres) and pres.started_total == 1, "dodge starts the wind streaks")
	fake.global_position = Vector3(2.0, 0.0, 0.0)
	await process_frame
	_check(pres.trails[0].global_position.x > 1.5, "streaks follow the body")
	fake.label = "idle"
	for i in 3:
		await physics_frame
	_check(not pres.active and not _any_emitting(pres), "streaks stop when the dodge ends")
	fake.label = "attack:dash_attack"
	for i in 3:
		await physics_frame
	_check(pres.started_total == 2 and _any_emitting(pres), "dash attack also draws wind")
	fake.label = "idle"
	for i in 3:
		await physics_frame

	# Every weapon with a blade or limb dash path gets the wind; the bow's shot does not.
	for id in WeaponRegistry.available_ids():
		fake.weapon = WeaponRegistry.get_def(id)
		fake.label = "attack:" + String(fake.weapon.dash_action_id)
		for i in 3:
			await physics_frame
		_check(pres.active != fake.weapon.rig_drives_attack, "%s dash attack wind (%s)" % [id, pres.active])
		fake.label = "idle"
		for i in 3:
			await physics_frame
		_check(not pres.active and not _any_emitting(pres), "%s dash attack wind stops" % id)
	fake.weapon = null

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
	var pres2 := AshWindTrailPresenter.new()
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
	_check(pres2.started_total >= 1, "real dodge started the wind (%d)" % pres2.started_total)
	_check(not pres2.active, "real dodge ended the wind")
	print("SMOKE_RESULT fail=%d" % _fail)
	quit(1 if _fail > 0 else 0)
