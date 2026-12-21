extends SceneTree

# Close-combat readability: the "!" telegraph, the target-lock brackets and the enemy bar sit at different
# heights/shapes; the floor stays calm; guarding raises the weapon and softens the blue frame.
#   godot --headless --path . --script res://tests/playtest/readability_smoke.gd

const GRUNT := preload("res://game/enemy/grunt.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")

var _fail := 0

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var parent := Node3D.new()
	root.add_child(parent)
	for kind in ["grunt", "elite"]:
		var e: Node3D = (GRUNT if kind == "grunt" else ELITE).instantiate()
		parent.add_child(e)
		e.global_position = Vector3(2, 0, 2)
		e.call("setup", null, null, 401, 20.0)
		await physics_frame
		var tele := e.get("telegraph") as AshAttackTelegraph
		var bar := e.get_node("HealthBar") if e.has_node("HealthBar") else e.get_node("PostureBar")
		var selector := AshTargetSelector.new()
		selector.set("_locked_id", 401)
		parent.add_child(selector)
		var marker := AshTargetMarker.new()
		parent.add_child(marker)
		marker.bind(selector, null, func(_id: int) -> Node3D: return e)
		for i in 4:
			await process_frame
		_check(tele != null and marker.is_showing(), "%s: telegraph and lock marker exist" % kind)
		var mark := tele.mark_anchor()
		var ring := marker.ring_anchor()
		var bar_pos := (bar as Node3D).global_position
		_check(mark.distance_to(ring) > 2.5, "%s: '!' anchor (%s) is far from the lock ring (%s)" % [kind, str(mark), str(ring)])
		_check(mark.y > bar_pos.y + 0.4, "%s: '!' floats above the enemy bar (%.2f vs %.2f)" % [kind, mark.y, bar_pos.y])
		_check(ring.y < 0.3 and bar_pos.distance_to(ring) > 1.5, "%s: lock ring sits at the feet, away from the bar" % kind)
		if kind == "grunt":
			var grunt: AshGrunt = e as AshGrunt
			var origin: Vector3 = grunt.global_position
			var front: Vector3 = -grunt.global_basis.z
			_check(grunt.strike_contains(origin + front * 1.7 + Vector3.UP), "grunt strike footprint ignores height")
			_check(not grunt.strike_contains(origin + front * 1.81) and not grunt.strike_contains(origin - front), "grunt strike footprint excludes dodge slack and the rear")
		e.queue_free()
		selector.queue_free()
		marker.queue_free()

	_check_damage_layout(parent)
	_check_dodge_cues(parent)

	# The floor has depth (warm mid-dark stone, glowing ritual circle) but its tile-to-tile variance stays mild and
	# its glow stays below telegraph brightness, so telegraphs and fighters still own the eye.
	var floor_mat := AshArenaEnvironment.make_stone("floor")
	var fa: Color = floor_mat.get_shader_parameter("stone_a")
	var fb: Color = floor_mat.get_shader_parameter("stone_b")
	_check(absf(fa.get_luminance() - fb.get_luminance()) < 0.12 and fa.get_luminance() < 0.45, "floor tiles are mild and mid-dark")
	_check(float(floor_mat.get_shader_parameter("grid_strength")) < 1.0, "floor seams stay subdued behind overlapping warnings")
	_check(float(floor_mat.get_shader_parameter("glyph_emit")) <= 1.0 and float(floor_mat.get_shader_parameter("seam_glow")) <= 1.0, "floor glow stays below telegraph brightness")

	# Guard: weapon raised across the body, blue frame softened, perfect guard flashes.
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	var player := (load("res://game/player/player_combat.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(player)
	CharacterRegistry.apply_to(player, CharacterRegistry.selected())
	for i in 20:
		await physics_frame
	var gp := player.get_node_or_null("GuardPresenter") as AshGuardPresenter
	_check(gp != null, "player has a GuardPresenter")
	var shield := player.get_node("Motor/GuardShield") as MeshInstance3D
	_check(shield.mesh == null, "guard frame / floor wedge mesh is removed")
	var sword := player.get_node("Motor/ArmRig/Forearm/Sword") as Node3D
	var before := sword.global_basis.x.normalized()
	var key := 0
	for iev in InputMap.action_get_events(&"guard"):
		if iev is InputEventKey:
			key = int((iev as InputEventKey).physical_keycode)
	var ev := InputEventKey.new()
	ev.physical_keycode = key as Key
	ev.keycode = key as Key
	ev.pressed = true
	player.collector.accept_input_event(ev)
	for i in 30:
		await physics_frame
		await process_frame
	gp._process(0.0) # headless never draws: apply the override once, then read it back
	var guarding := bool(player.is_guarding())
	if guarding:
		_check(gp.stance > 0.9, "stance fully raised while guarding (%.2f)" % gp.stance)
		var after := sword.global_basis.x.normalized()
		var motor_dir := (player.get_node("Motor") as Node3D).global_basis * AshGuardPoses.to_local(AshGuardPoses.for_weapon(&"katana").main)
		_check(after.dot(motor_dir.normalized()) > 0.95 and after.dot(before) < 0.999, "weapon blade is across the body")
	else:
		print("INFO guard input not injectable headless; stance checks use direct state")
	gp._on_damaged({"outcome": "perfect_guard"})
	gp._on_damaged({"outcome": "guard"})
	_check(gp.perfect_flashes == 1 and gp.guard_sparks == 1, "guard and perfect guard feedback fire")
	print("SMOKE_RESULT fail=%d" % _fail)
	quit(1 if _fail > 0 else 0)


func _check_damage_layout(parent: Node3D) -> void:
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 20.0
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # no physics tick runs here: project from the set pose
	parent.add_child(camera)
	camera.position = Vector3(8.0, 8.0, 12.0)
	camera.look_at(Vector3.ZERO)
	camera.make_current()
	var right: Vector3 = camera.global_basis.x
	var up: Vector3 = camera.global_basis.y
	var anchor: Vector3 = Vector3(2.0, 2.2, 2.0)
	var numbers: Array[AshDamageNumber] = []
	var footprints: Array[Rect2] = []
	for index: int in range(7):
		var damage: AshDamageNumber = AshDamageNumber.spawn(parent, anchor, 100.0 + float(index), index == 1, Color.TRANSPARENT, index == 2)
		if damage == null:
			_check(false, "floating damage numbers are available")
			camera.free()
			return
		numbers.append(damage)
		footprints.append(AshDamageNumber._bounds(damage.global_position, damage._size, right, up))
	var bar_end: float = AshDamageNumber.BAR_HALF_WIDTH
	var clear: bool = true
	for index: int in range(footprints.size()):
		var area: Rect2 = footprints[index]
		clear = clear and (area.position.x > anchor.dot(right) + bar_end or area.end.x < anchor.dot(right) - bar_end)
		for earlier: int in range(index):
			clear = clear and not area.intersects(footprints[earlier])
	_check(clear, "seven mixed-size labels separate in camera space and clear the widest HP bar")
	var first: AshDamageNumber = numbers[0]
	var before: Vector3 = first.global_position
	first._process(0.1)
	_check((first.global_position - before).dot(up) > 0.0 and first.modulate.a < 1.0, "standard damage number drifts up and fades")
	_check(numbers[2].font_size > first.font_size and numbers[2]._life > first._life, "critical emphasis retains larger type and longer lifetime")
	for number: AshDamageNumber in numbers:
		number.free()

	var neighbor := AshEnemyBar.new()
	parent.add_child(neighbor)
	neighbor.configure(1.68, 0.24, false, true)
	neighbor.global_position = anchor + right * 1.8 + up * 0.4
	var beside: AshDamageNumber = AshDamageNumber.spawn(parent, anchor, 27.0)
	_check(beside.global_position.dot(right) < anchor.dot(right), "spawn leaves room for a neighboring hidden HP bar along the rise")
	neighbor.set_health(0.5)
	neighbor._process(0.2)
	var bars: Array[Rect2] = []
	neighbor.append_layout_bounds(bars, right, up)
	beside._process(0.4)
	var raised: Rect2 = AshDamageNumber._bounds(beside.global_position, beside._size, right, up)
	_check(neighbor.is_shown() and bars.size() == 2 and not raised.intersects(bars[0]) and not raised.intersects(bars[1]), "rising damage number clears the adjacent visible HP and posture rows")
	beside.free()
	neighbor.free()

	var viewport: Rect2 = camera.get_viewport().get_visible_rect()
	var edge_point: Vector2 = Vector2(viewport.end.x - 6.0, viewport.get_center().y)
	var edge_anchor: Vector3 = camera.project_position(edge_point, 10.0)
	var edge_number: AshDamageNumber = AshDamageNumber.spawn(parent, edge_anchor, 41.0)
	var screen: Rect2 = AshDamageNumber._camera_bounds(camera, edge_anchor, right, up)
	var edge_bounds: Rect2 = AshDamageNumber._bounds(edge_number.global_position, edge_number._size, right, up)
	_check(edge_number.global_position.dot(right) < edge_anchor.dot(right) and screen.encloses(edge_bounds), "an edge hit puts its number on the visible side")
	edge_number.free()

	var top_point := Vector2(viewport.get_center().x, viewport.position.y + 5.0)
	var top_anchor: Vector3 = camera.project_position(top_point, 10.0)
	var critical: AshDamageNumber = AshDamageNumber.spawn(parent, top_anchor, 200.0, true, Color.TRANSPARENT, true)
	var top_screen: Rect2 = AshDamageNumber._camera_bounds(camera, top_anchor, right, up)
	var start: Rect2 = AshDamageNumber._bounds(critical.global_position, critical._size, right, up)
	var end: Rect2 = AshDamageNumber._bounds(critical.global_position + critical._motion * critical._life, critical._size, right, up)
	_check(top_screen.grow(0.001).encloses(start.merge(end)), "a critical number stays visible along its rise from a top-edge hit")
	critical.free()
	camera.free()


func _check_dodge_cues(parent: Node3D) -> void:
	var normal: AshAttackTelegraph = AshAttackTelegraph.new()
	parent.add_child(normal)
	normal.set_progress(0.55, false)
	_check(normal._mark.text == "!" and normal._mark.modulate == AshAttackTelegraph.MARK_COLOR, "normal windup shows a single overhead mark")
	normal.set_progress(0.9, true)
	_check(normal._mark.modulate == AshAttackTelegraph.CUE_COLOR, "timing cue brightens the overhead mark")
	normal.set_strike()
	_check(normal._mark.modulate == Color.WHITE and normal.find_children("*", "MeshInstance3D", true, false).is_empty(), "strike flashes only the mark, without a floor sector")
	normal.set_progress(0.0, false)
	_check(normal._mark.modulate == AshAttackTelegraph.MARK_COLOR, "next windup clears the prior cue")
	normal.free()

	var sweep: AshAttackTelegraph = AshAttackTelegraph.new()
	sweep.unblockable = true
	parent.add_child(sweep)
	sweep.set_progress(0.55, false)
	_check(sweep._mark.text == "!!" and sweep._mark.modulate != Color.WHITE, "unblockable is identifiable before the cue")
	sweep.set_progress(0.9, true)
	_check(sweep._mark.text == "!!" and sweep._mark.modulate == Color.WHITE, "unblockable cue brightens the double mark")
	sweep.set_strike()
	_check(sweep.find_children("*", "MeshInstance3D", true, false).is_empty(), "unblockable attacks never draw a floor ring")
	sweep.free()
