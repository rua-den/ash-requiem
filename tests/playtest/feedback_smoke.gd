extends SceneTree
## Feedback smoke (P6-F03): rumble requests per event, rumble off, persistence, flash scaling.

var _fail := 0
var rumbles: Array = []
var shakes: Array = []

class Src extends Node:
	signal damaged(result: Dictionary)
	signal issen_performed(kind: String, target: Node)
	signal absorbed(souls: int, heal: float)
	signal hit_taken(enemy: Variant, event: Dictionary)

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	InputSettings.config_path = "user://test_feedback_settings.cfg"
	if FileAccess.file_exists(InputSettings.config_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSettings.config_path))
	_check(GameSettings.rumble_enabled() and GameSettings.rumble_percent() == 100, "rumble defaults on 100%")
	_check(GameSettings.effects_level() == 1, "effects default Normal")

	var src := Src.new()
	var enemy := Src.new()
	root.add_child(src)
	root.add_child(enemy)
	var pres := AshRumblePresenter.new()
	root.add_child(pres)
	pres.rumble_sink = func(_d: int, w: float, s: float, t: float) -> void: rumbles.append({"weak": w, "strong": s, "seconds": t})
	pres.shake_sink = func(a: float, t: float) -> void: shakes.append({"amp": a, "seconds": t})
	pres.bind(src, src)
	pres.bind_enemy(enemy)

	enemy.hit_taken.emit(null, {"style_event": "light_1"})
	_check(rumbles.size() == 1 and shakes.is_empty(), "light hit: soft rumble, no shake")
	var light: Dictionary = rumbles[0]
	rumbles.clear()
	enemy.hit_taken.emit(null, {"style_event": "heavy_slam"})
	_check(rumbles.size() == 1 and rumbles[0]["strong"] > light["strong"] and shakes.size() == 1, "heavy hit: stronger rumble + shake")
	rumbles.clear()
	shakes.clear()
	enemy.hit_taken.emit(null, {"style_event": "issen_dash"})
	_check(rumbles.is_empty(), "issen strike hit event ignored (covered by issen_performed)")
	src.damaged.emit({"outcome": "hit"})
	_check(rumbles.size() == 1, "player damaged rumbles")
	src.damaged.emit({"outcome": "dodge"})
	_check(rumbles.size() == 1, "dodge does not rumble")
	rumbles.clear()
	shakes.clear()
	src.damaged.emit({"outcome": "perfect_guard"})
	var pg_amp: float = shakes[0]["amp"]
	src.issen_performed.emit("true", null)
	_check(rumbles.size() == 2 and shakes[1]["amp"] > pg_amp, "perfect guard + issen rumble and shake, issen strongest")
	rumbles.clear()
	src.absorbed.emit(3, 5.0)
	_check(rumbles.size() == 1 and rumbles[0]["strong"] == 0.0, "soul absorbed: soft rumble")

	GameSettings.set_rumble_percent(50)
	rumbles.clear()
	src.issen_performed.emit("true", null)
	_check(is_equal_approx(rumbles[0]["strong"], 0.5), "intensity 50% halves motors")
	GameSettings.set_rumble_enabled(false)
	rumbles.clear()
	src.issen_performed.emit("true", null)
	src.damaged.emit({"outcome": "hit"})
	_check(rumbles.is_empty(), "rumble off: no requests")
	_check(not GameSettings.rumble_enabled() and GameSettings.rumble_percent() == 50, "settings persist")
	GameSettings.set_screen_shake_enabled(false)
	shakes.clear()
	src.issen_performed.emit("true", null)
	_check(shakes.is_empty(), "screen shake off: no impulse")

	var hud := load("res://game/ui/playtest_hud.gd").new() as CanvasLayer
	root.add_child(hud)
	await process_frame
	GameSettings.set_effects_level(1)
	hud.flash("PERFECT GUARD!", 1.0)
	var normal_peak: float = hud._center_peak
	var normal_total: float = hud._center_total
	GameSettings.set_effects_level(0)
	hud.flash("PERFECT GUARD!", 1.0)
	_check(hud._center_peak < normal_peak and hud._center_total < normal_total, "effects Low reduces flash alpha and duration")
	GameSettings.set_effects_level(2)
	hud.flash("PERFECT GUARD!", 1.0)
	_check(hud._center_peak <= 1.0 and hud._center_total > normal_total, "effects High longer, alpha capped at 1")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSettings.config_path))
	print("feedback_smoke: %s" % ("PASS" if _fail == 0 else "FAIL (%d)" % _fail))
	quit(1 if _fail > 0 else 0)
