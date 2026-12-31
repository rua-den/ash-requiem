extends SceneTree
## Pictures of the closed beta screens at a small and a large window: title, FEEDBACK & LOGS, the tutorial offer and
## the campaign pause menu. Needs a real renderer. Run with APPDATA pointed at a scratch folder.
##   godot --path . --script res://tests/tools/capture/beta_polish_capture.gd -- <output folder>

const PauseMenu := preload("res://game/ui/pause_menu.gd")
const SIZES: Array[Vector2i] = [Vector2i(1024, 576), Vector2i(1920, 1080)]

var _out := ""

func _initialize() -> void:
	call_deferred("_run")

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _shot(name: String) -> void:
	for size in SIZES:
		DisplayServer.window_set_size(size)
		await _frames(12)
		await RenderingServer.frame_post_draw
		var path := _out.path_join("%s_%dx%d.png" % [name, size.x, size.y])
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)

func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	IsolatedUserConfig.begin("beta_capture")
	VeyrChapter.save_path = "user://beta_capture_veyr.cfg"
	var menu: Node = (load(PlaytestSession.MENU_SCENE) as PackedScene).instantiate()
	root.add_child(menu)
	await _frames(20)
	menu.feedback_button.grab_focus()
	await _shot("title")
	menu.feedback_button.pressed.emit()
	await _shot("feedback")
	menu.feedback_page.cancelled.emit()
	menu.campaign_button.pressed.emit()
	await _shot("tutorial_offer")
	menu.queue_free()
	await _frames(3)
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	var pause := PauseMenu.new()
	root.add_child(pause)
	pause.open()
	await _shot("pause_campaign")
	paused = false
	IsolatedUserConfig.end()
	quit()
