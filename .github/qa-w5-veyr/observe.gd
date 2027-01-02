extends "res://tests/tools/part1_journey/veyr_from_zero.gd"
## QA-only observer. Real title/menu, keyboard edges, original camera, normal campaign AI.
## Nothing changes actor transforms, hitpoints, progression, camera zoom or input choices.
const SUBJECTS := {
	"01a": ["Veyr.01a.01"], "01b": ["Veyr.01b.01"],
	"A2": ["Veyr.A2.01", "Veyr.A2.02", "Veyr.A2.03"],
	"04c": ["Veyr.04c.01"], "05c": ["Veyr.05c.01", "Veyr.05c.02", "Veyr.05c.03"],
	"05d": ["Veyr.05d.01"], "06": ["Veyr.06.01"]
}
var saved: Dictionary[String, bool] = {}
var dims := Vector2i(1280, 720)
var first_seen := {}
var output := ""

func _run() -> void:
	if not _is_journey_home() or DisplayServer.get_name() != "X11":
		_stop("requires native X11 and isolated marked HOME"); return
	dims = Vector2i(1920, 1080) if OS.get_environment("ASH_HEIGHT") == "1080" else Vector2i(1280, 720)
	output = OS.get_environment("ASH_W5_OUT")
	DirAccess.make_dir_recursive_absolute(output)
	IsolatedUserConfig.begin("w5_veyr_%d" % dims.y)
	GameSettings.set_display({"window_mode": GameSettings.MODE_WINDOWED, "resolution": "%dx%d" % [dims.x,dims.y], "render_scale": 1.0, "vsync": false})
	root.size = dims
	DisplayServer.window_set_size(dims)
	RenderingServer.render_loop_enabled = false
	print("W5_NATIVE ", Engine.get_version_info().string, " ", RenderingServer.get_video_adapter_name(), " ", dims)
	await super._run()

func _note_run() -> void:
	super._note_run()
	if not SUBJECTS.has(last_room): return
	if not first_seen.has(last_room): first_seen[last_room] = _tick
	var age: int = _tick - int(first_seen[last_room])
	if age < 15: return
	var camera: Camera3D = _arena.camera_rig.camera
	var scale_px: Vector2 = Vector2(dims) / root.get_visible_rect().size
	var visible_rect := Rect2(Vector2(6, 6), Vector2(dims) - Vector2(12,12))
	var actors := {}
	for e: Node3D in _arena.grunts:
		var id: String = e.get_meta(&"veyr_actor", "")
		if id not in SUBJECTS[last_room] or e.is_dead(): continue
		var at: Vector3 = e.global_position + Vector3.UP * 1.2
		var screen: Vector2 = camera.unproject_position(at) * scale_px
		if not visible_rect.has_point(screen) or camera.is_position_behind(at): continue
		var mdl: AshEnemyModel = e.get_node("Body/Model")
		actors[id] = {"px": [snappedf(screen.x,.01),snappedf(screen.y,.01)],"world":[e.global_position.x,e.global_position.y,e.global_position.z],
			"role_scene":e.scene_file_path,"rig":mdl.rig,"clip":str(mdl.animation_player.current_animation),"hp":e.get_node("HitReceiver").health}
	var name_: String = last_room
	if not saved.has(name_) and actors.size() == SUBJECTS[last_room].size():
		_w5_picture(name_, actors, camera)
	if last_room == "01b" and age >= 45 and not saved.has("01b_combat") and not actors.is_empty():
		_w5_picture("01b_combat", actors, camera)
	if last_room == "A2" and age >= 53 and not saved.has("A2_combat") and actors.size() >= 2:
		_w5_picture("A2_combat", actors, camera)

func _w5_picture(label: String, actors: Dictionary, camera: Camera3D) -> void:
	RenderingServer.force_draw(false)
	var img := root.get_texture().get_image()
	if img == null or img.is_empty() or img.get_size() != dims or DisplayServer.window_get_size() != dims or not is_equal_approx(root.scaling_3d_scale, 1.0):
		_stop("invalid raster %s requested=%s image=%s root=%s window=%s scale=%f" % [label, dims, img.get_size() if img != null else Vector2i.ZERO, root.size, DisplayServer.window_get_size(),root.scaling_3d_scale]); return
	if img.save_png(output.path_join(label + ".png")) != OK:
		_stop("failed native PNG write"); return
	var pos := camera.global_position
	var hero: Vector3 = _player.motor.global_position
	var info := {"case":label,"tick":_tick,"age":_tick-int(first_seen[last_room]),"run_group":last_room,"attempt":last_attempt,
		"input_hits":hits,"source":OS.get_environment("PRODUCT_SHA"),"window":[dims.x,dims.y],"renderer":RenderingServer.get_video_adapter_name(),
		"scale":root.scaling_3d_scale,"camera":[pos.x,pos.y,pos.z],"zoom":camera.size,"hero":[hero.x,hero.y,hero.z],
		"actors":actors,"seed":_seed,"method":"title-to-campaign, physical-key bot with observation only"}
	var f := FileAccess.open(output.path_join(label + ".json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(info, "  ") + "\n")
	f.close()
	saved[label] = true
	print("W5_CAPTURE ", JSON.stringify(info))

## A fresh profile now gets an actual tutorial invitation before the two films.
func _accept_button(button: Button) -> bool:
	var title: Node = current_scene
	var is_campaign: bool = is_instance_valid(title) and button != null and button == title.get("campaign_button")
	var accepted := await super._accept_button(button)
	if not accepted or not is_campaign: return accepted
	for i in 120:
		await process_frame
		if not is_instance_valid(title) or current_scene != title: return true
		var invitation: Variant = title.get("tutorial_invite")
		if invitation != null and invitation.is_visible_in_tree():
			var skip: Button = invitation.choices[1]
			if not skip.text.contains("START THE CAMPAIGN") or not await super._accept_button(skip): return false
			for k in 300:
				await process_frame
				if not is_instance_valid(title) or current_scene != title: return true
			return false
	return true

func _attach_map(level: Node) -> void:
	super._attach_map(level)
	DisplayServer.window_set_size(dims)
	root.size = dims
	root.scaling_3d_scale = 1.0
