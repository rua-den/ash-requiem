extends SceneTree
## HUD bars redraw only when something visible changed: an idle full-HP bar and an unchanged ability badge draw zero
## times per frame, while HP change, the damage-lag segment, the low-HP pulse and badge changes still draw.
##   godot --headless --path . --script res://tests/playtest/hud_redraw_smoke.gd

var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _run() -> void:
	IsolatedUserConfig.begin("hud_redraw")
	var hud := load("res://game/ui/playtest_hud.gd").new() as CanvasLayer
	root.add_child(hud)
	for i in 3:
		await process_frame
	var draws := [0, 0]
	hud.hp_bar.draw.connect(func() -> void: draws[0] += 1)
	hud.ability_badge.draw.connect(func() -> void: draws[1] += 1)
	var stats := {"hp": 100.0, "max_hp": 100.0, "state": "idle",
		"ability": {"has_ability": true, "ready": true, "cooldown_ratio": 0.0, "active_ratio": 0.0, "key_hint": "Q", "ability_name": "Ember"}}
	hud.set_stats(stats)
	for i in 4:
		await process_frame
	draws[0] = 0
	draws[1] = 0
	for i in 30:
		hud.set_stats(stats.duplicate(true))
		await process_frame
	_check(draws[0] == 0, "idle full-HP bar never redraws (%d)" % draws[0])
	_check(draws[1] == 0, "unchanged ability badge never redraws (%d)" % draws[1])
	var hurt := stats.duplicate(true)
	hurt["hp"] = 60.0
	hud.set_stats(hurt)
	await process_frame
	await process_frame
	_check(draws[0] >= 1, "HP change redraws the bar")
	await create_timer(2.2).timeout
	draws[0] = 0
	for i in 20:
		await process_frame
	_check(draws[0] == 0 and is_equal_approx(hud.hp_bar.lag, hud.hp_bar.shown), "bar goes idle once the lag segment has settled (%d)" % draws[0])
	hud.hp_bar._lag_hold = 0.0
	hud.hp_bar.lag = 1.0
	draws[0] = 0
	await process_frame
	await process_frame
	_check(draws[0] >= 1 and hud.hp_bar.lag < 1.0, "trailing damage segment keeps redrawing while it shrinks")
	hud.hp_bar.lag = hud.hp_bar.shown
	var low := stats.duplicate(true)
	low["hp"] = 10.0
	hud.set_stats(low)
	await create_timer(2.0).timeout
	draws[0] = 0
	for i in 10:
		await process_frame
	_check(draws[0] >= 8, "low-HP pulse redraws every frame (%d)" % draws[0])
	var cooling := stats.duplicate(true)
	cooling["ability"]["ready"] = false
	cooling["ability"]["cooldown_ratio"] = 0.5
	hud.set_stats(cooling)
	await process_frame
	await process_frame
	_check(draws[1] >= 1, "ability data change redraws the badge")
	IsolatedUserConfig.end()
	print("HUD_REDRAW_SMOKE failures=%d %s" % [_failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
