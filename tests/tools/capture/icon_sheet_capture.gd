extends SceneTree

# Windowed contact sheet of every AshIcon kind (nothing persisted).
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/icon_sheet_capture.gd -- <out.png>

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var out := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://icons.png"
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.04, 0.055)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var grid := GridContainer.new()
	grid.columns = 8
	grid.position = Vector2(30, 30)
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 24)
	bg.add_child(grid)
	for kind in AshIcon.KINDS:
		var cell := VBoxContainer.new()
		cell.add_child(AshIcon.make(kind, 72.0))
		var label := Label.new()
		label.text = String(kind)
		label.add_theme_font_size_override("font_size", 13)
		cell.add_child(label)
		grid.add_child(cell)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	print("SAVED ", out)
	quit(0)
