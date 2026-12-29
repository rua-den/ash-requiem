extends "res://tests/tools/morthis_bot/morthis_bot.gd"
var prev := 0
var last := ""
var draw_tick := 0
var saved := {}
var samples: Array = []
func _isolate() -> void:
	super()
	GameSettings.set_effects_level(2)
	GameSettings.preview_display({"resolution":"1280x720","window_mode": GameSettings.MODE_WINDOWED, "render_scale":1.0,"max_fps":0,"vsync":false})
	root.size = Vector2i(960,540)
	RenderingServer.frame_post_draw.connect(_measure_live)

func _observe() -> void:
	var old := _group
	super()
	if old!=_group:
		print("GROUP ",_group," ",_tick)
	if _group=="10d" and not RenderingServer.is_render_loop_enabled():
		RenderingServer.set_render_loop_enabled(true)
		print("BEGIN ",root.size, " ",root.msaa_3d," ",Engine.max_fps," ",root.scaling_3d_scale)
	if _group == "10z" and _group_ticks > 490:
		_save_live()

func _save_live() -> void:
	var f := FileAccess.open(_out+".json",FileAccess.WRITE)
	f.store_string(JSON.stringify(samples))
	f.close()
	print("SAMPLES ",samples.size())
	quit()

func _measure_live() -> void:
	var now := Time.get_ticks_usec()
	if not is_instance_valid(_arena) or paused or _group not in ["10d","10e","10f","10z"]:
		prev = 0
		return
	if last!=_group:
		draw_tick = _tick
		prev = 0
		last = _group
	if _tick - draw_tick < 100:
		if not saved.has(last) and _tick-draw_tick>=72:
			root.get_texture().get_image().save_png(_out+last+".png")
			saved[last]=true
		return
	if prev>0:
		samples.append([last,_tick,(now-prev)/1000.0,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),root.scaling_3d_scale,_player.health])
	prev=now
