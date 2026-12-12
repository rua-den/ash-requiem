extends SceneTree
## The guard presenter skips its pose pass while relaxed (stance 0, nothing to undo) without changing any transform,
## and still raises, holds and releases the pose when guarding.
##   godot --headless --path . --script res://tests/playtest/guard_idle_skip_smoke.gd

const WEAPONS: Array[StringName] = [&"katana", &"twin_blades", &"chain_whip", &"bow"]
var _failures: Array[String] = []
var _player: Node3D

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures.append(label)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame

func _guard(pressed: bool) -> void:
	var key := KEY_K
	for e in InputMap.action_get_events(&"guard"):
		if e is InputEventKey:
			key = (e as InputEventKey).physical_keycode
			break
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = pressed
	_player.collector.accept_input_event(ev)

## Every skeleton bone pose plus the weapon and offhand node transforms.
func _snapshot() -> Array:
	var out: Array = []
	for node in _player.find_children("*", "Skeleton3D", true, false):
		var sk := node as Skeleton3D
		for b in sk.get_bone_count():
			out.append(sk.get_bone_global_pose(b))
	for path in ["Motor/ArmRig/Forearm/Sword", "Motor/OffhandMount"]:
		var n := _player.get_node_or_null(path) as Node3D
		if n != null:
			out.append(n.global_transform)
			for d in n.find_children("*", "Node3D", true, false):
				out.append((d as Node3D).transform)
	return out

func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		var x: Variant = a[i]
		var y: Variant = b[i]
		if x is Transform3D and not (x as Transform3D).is_equal_approx(y as Transform3D):
			return false
	return true

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	await _frames(8)
	var presenter: AshGuardPresenter = null
	for c in _player.get_children():
		if c is AshGuardPresenter:
			presenter = c
	if presenter == null:
		_check(false, "player has a guard presenter")
		quit(1)
		return
	for id in WEAPONS:
		_check(_player.set_loadout(WeaponRegistry.build_loadout([id])), "equip %s" % id)
		_player.reset_player()
		await _frames(12)
		presenter.set_process(false)  # step by hand so the comparison is frame-exact
		presenter.stance = 0.0
		presenter._apply_pose()
		var before := _snapshot()
		var applied: int = presenter.pose_applications
		for i in 5:
			presenter._apply_pose()
		_check(_same(before, _snapshot()), "%s: relaxed _apply_pose leaves every bone and weapon transform unchanged" % id)
		_check(presenter.pose_applications == applied, "%s: relaxed frames skip the pose pass (%d)" % [id, presenter.pose_applications - applied])
		# raise by hand, then release: the pose is applied while raised and undone once relaxed
		presenter.stance = 1.0
		presenter._apply_pose()
		_check(presenter.pose_applications > applied, "%s: raised stance runs the pose pass" % id)
		presenter.stance = 0.0
		presenter._apply_pose()
		_check(not presenter._off_active and not presenter._reach_active, "%s: release pass undoes the offhand/reach writes" % id)
		applied = presenter.pose_applications
		presenter._apply_pose()
		_check(presenter.pose_applications == applied, "%s: skips again after the release pass" % id)
		presenter.set_process(true)
		# live guard still raises and releases the stance
		_guard(true)
		await _frames(30)
		_check(presenter.stance > 0.99, "%s: live guard raises the stance" % id)
		_guard(false)
		await _frames(30)
		_check(presenter.stance < 0.01, "%s: live guard releases the stance" % id)
		applied = presenter.pose_applications
		await _frames(10)
		_check(presenter.pose_applications == applied, "%s: no pose work while idle after the guard" % id)
	print("GUARD_IDLE_SKIP_SMOKE failures=%d %s" % [_failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
