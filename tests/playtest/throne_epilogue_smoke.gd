extends SmokeBase
## Presentation fixture: deliberately does not open any chapter store or assert an actual win.
const Scene := preload("res://game/campaign/throne/epilogue/epilogue.tscn")
var exits := 0

func _run() -> void:
	var view: Variant = Scene.instantiate()
	root.add_child(view)
	view.set_process(false)
	view.finished.connect(func(): exits += 1)
	_check(view.index == 0 and "withdraw" in view.label.text.to_lower(), "starts after Kane has already ordered the withdrawal")
	view._skip()
	_check(exits == 0, "entering/held input cannot immediately dismiss the epilogue")
	var seen := {}
	for i: int in range(5):
		var tex: Texture2D = view.image.texture
		_check(tex.get_width() == 1920 and tex.get_height() == 1080 and not seen.has(tex.resource_path), "distinct full-size authored plate %s" % i)
		seen[tex.resource_path] = true
		if i == 1 or i == 4:
			_check(not view.band.visible and view.label.text.is_empty(), "evacuation and apples aren't covered by dialogue")
		if i < 4:
			view._process(view.SECONDS[i])
	_check(not view.skip_button.visible and not view.skip_button.has_focus(), "last still has no invisible Skip target")
	view._skip()
	_check(exits == 0, "late button release cannot dismiss the quiet frame")
	view._process(3.90)
	_check(exits == 0 and view.fade.color.a == 0.0, "the last picture holds in silence before fade")
	view._process(0.35)
	_check(exits == 0 and view.fade.color.a > 0 and view.fade.color.a < 1, "only then fade")
	view._process(0.3)
	view._skip()
	_check(exits == 1, "one completion even when skip and last tick coincide")
	view.free()
	var skip: Variant = Scene.instantiate()
	root.add_child(skip)
	skip.set_process(false)
	skip.finished.connect(func(): exits += 1)
	skip._process(0.65)
	skip._skip()
	skip._process(10)
	_check(exits == 2 and skip.index == 0, "a fresh Skip stops on the first plate")
	skip.free()
	_finish("THRONE_EPILOGUE_SMOKE")
