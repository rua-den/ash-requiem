extends "res://tests/playtest/garden_save_base.gd"
const ViewCover := preload("res://game/camera/view_cover.gd")
const Journey := preload("res://tests/playtest/support/veyr_journey.gd")
var arena: Node
var route: Variant
var rig: AshCombatCamera
var motor: CharacterBody3D
var out: String
var rows: FileAccess

func _run() -> void:
	IsolatedUserConfig.begin("w5_terrain")
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.fixed_seed = 92
	PlaytestSession.intro_seen = true
	out = OS.get_environment("ASH_W5_TERRAIN_OUT")
	if not out.is_empty():
		DirAccess.make_dir_recursive_absolute(out)
		rows = FileAccess.open(out.path_join("terrain.jsonl"), FileAccess.WRITE)
	VeyrChapter.save_path = "user://terrain-veyr.cfg"
	GardenChapter.save_path = "user://terrain-garden.cfg"
	_check(VeyrChapter.replay() and VeyrChapter.run.complete_opening(), "Fixture opens Veyr")
	await _load(VeyrChapter.MAP_ONE_SCENE)
	_veyr_clear(VeyrChapter.run, ["01a","01b","02a","02b"])
	await _vcase("A1", route.layout.point("pillar_a") + Vector3(-0.973,0,-0.831), "A1Cover")
	_veyr_clear(VeyrChapter.run, ["A1","A2","A3"])
	await _vcase("A4", Vector3(-18.9727,-2.009,-84.83064), "A4Control")
	_veyr_clear(VeyrChapter.run, ["A4","B1"])
	_veyr_clear(VeyrChapter.run, ["B2","04a","04b"])
	VeyrChapter.run.operate_court_winch()
	_veyr_clear(VeyrChapter.run, ["04c"])
	_check(VeyrChapter.run.change_map(2), "Enter Bellfoundry fixture")
	await _load(VeyrChapter.MAP_TWO_SCENE)
	await _vcase("05a", route.layout.point("pillar_forge") + Vector3(-0.973,0,-0.831), "ForgeCover")
	if rows != null: rows.close()
	await Journey.cleanup(self)
	IsolatedUserConfig.end()
	_finish("W5_TERRAIN_COVER_SMOKE")

func _load(path: String) -> void:
	change_scene_to_file(path)
	await scene_changed
	await _frames(5)
	arena = current_scene
	route = arena._campaign_route
	rig = arena.camera_rig
	motor = arena.player.motor
	input_target = arena.player

func _vcase(id: String, feet: Vector3, label: String) -> void:
	var j := Journey.new(self,arena,_check)
	await j.enter(id)
	await _frames(3)
	var cover_name: String = "A4Cover" if label == "A4Control" else label
	var collider: StaticBody3D = route.layout.get_node("Geometry/" + cover_name)
	var visual_name: String = cover_name + ("CastingMould" if label == "ForgeCover" else "Basalt")
	var visual: Node3D = route.layout.get_node("Geometry/" + visual_name)
	var mesh := visual.find_children("*", "MeshInstance3D",true,false)[0] as MeshInstance3D
	var material: Material = mesh.get_active_material(0)
	var shape: CollisionShape3D = collider.get_child(1) as CollisionShape3D
	var size: Vector3 = (shape.shape as BoxShape3D).size
	_check(collider.is_in_group(ViewCover.GROUP) and collider.get_meta(ViewCover.ART,null) == visual,label + ": exact optical pair is registered")
	await _case(feet,label)
	var ghost := mesh.get_active_material(0) as StandardMaterial3D
	_check(ghost != null and ghost != material and is_equal_approx(ghost.albedo_color.a,ViewCover.GHOST_ALPHA),label + ": temporary local ghost only")
	_check(collider.collision_layer == 1 and not shape.disabled and (shape.shape as BoxShape3D).size == size,label + ": physical cover preserved")
	rig.teleport_to_floor(feet.y)
	_check(mesh.get_active_material(0) == material,label + ": exact authored opaque material restored")
	route.field.retreat()
	await _frames(2)

func _place(feet: Vector3) -> void:
	motor.global_position = feet + Vector3.UP * 0.91
	motor.velocity = Vector3.ZERO
	motor.reset_physics_interpolation()
	arena._last_safe = motor.global_position
	arena._floor_y = motor.global_position.y
	rig.teleport_to_floor(feet.y)

func _snap(label: String, zoom: float, locked: bool) -> void:
	var s := rig.get_camera_snapshot()
	var space := motor.get_world_3d().direct_space_state
	var at := motor.global_position
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at,at-Vector3.UP*3.0,1))
	var direction: Vector3 = (s.position-s.focus).normalized()
	var raw := space.intersect_ray(PhysicsRayQueryParameters3D.create(s.focus,s.focus+direction*AshCombatCamera.NOMINAL_BOOM,1,rig.occlusion_excludes))
	var floor_name := "" if hit.is_empty() else str(hit.collider.get_path())
	var cover_name := "" if raw.is_empty() else str(raw.collider.get_path())
	var actual_lock: int = arena.selector.get_locked_id()
	var entry := {"label":label,"zoom":zoom,"lock_requested":locked,"lock_id":actual_lock,"position":str(at),"grounded":motor.is_on_floor(),"falls":arena.player_falls,"floor":floor_name,"floor_y":null if hit.is_empty() else hit.position.y,"floor_up":null if hit.is_empty() else hit.normal.y,"boom":s.actual_boom,"raw_cover":cover_name,"raw_hit_distance":null if raw.is_empty() else s.focus.distance_to(raw.position),"near":rig.camera.near,"ortho":rig.camera.size,"pose_valid":s.pose_valid,"focus":str(s.focus)}
	if rows != null:
		rows.store_line(JSON.stringify(entry))
		rows.flush()
	print("T6 ",JSON.stringify(entry))
	_check(not hit.is_empty() and motor.is_on_floor() and arena.player_falls == 0 and hit.normal.y > 0.7,
		label + ": physical floor remains walkable")
	_check(s.pose_valid and s.actual_boom > 25.8, label + ": no near-plane collapse at zoom " + str(zoom))
	if not label.ends_with("-step"):
		_check(not raw.is_empty() and cover_name.ends_with("A4Cover" if label == "A4Control" else label),
			label + ": physical ray still sees the exact cover")
		if locked:
			_check(actual_lock != 0,label + ": acquired real lock")
	if out.is_empty(): return
	# Native viewport rendered on demand to avoid a long llvmpipe run.
	RenderingServer.force_draw(false)
	var img := root.get_texture().get_image()
	if img != null and not img.is_empty():
		img.save_jpg(out.path_join("%s-%s-%s.jpg" % [label,int(zoom),int(locked)]),0.90)

func _action(action: StringName, pressed: bool) -> void:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			_key((event as InputEventKey).physical_keycode,pressed)
			break

func _case(feet: Vector3, label: String) -> void:
	# Controlled landmark seed, then real motor/camera and real lock key.
	# Keep each real renderer sample bounded; zoom convergence is set directly
	# to each valid settled target (not a test of animation).
	_place(feet)
	await _frames(5)
	for zoom: float in [AshCombatCamera.ZOOM_MIN,AshCombatCamera.ZOOM_DEFAULT,AshCombatCamera.ZOOM_MAX]:
		rig.set_zoom_target(zoom)
		rig.camera.size = zoom
		for i: int in 4:
			await physics_frame
		_snap(label,zoom,false)
		_action(&"target_lock",true)
		await _frames(3)
		_snap(label,zoom,true)
		_action(&"target_lock",false)
		await _frames(2)
	# A few real motor input steps away from the object; preserve floor/boom evidence even if blocked.
	_action(&"move_down",true)
	await _frames(10)
	_action(&"move_down",false)
	await _frames(3)
	_snap(label+"-step",rig.camera.size,false)

