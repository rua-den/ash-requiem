extends SceneTree

# Headless: hit-spark placement, pooled reuse, enemy bars, ash death (no material swap).

const GRUNT := preload("res://game/enemy/grunt.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")

var _fail := 0

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _step(n: int) -> void:
	for i in n:
		await physics_frame

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var parent := Node3D.new()
	root.add_child(parent)
	var pos := Vector3(6, 1, 6)
	var s := AshHitSpark.spawn(parent, pos, Vector3.FORWARD)
	_check(s != null and s.get_parent() == parent, "spark spawned under parent")
	_check(s.global_position.is_equal_approx(pos), "spark global position (6,1,6): %s" % str(s.global_position))
	_check(s.emit_origin.is_equal_approx(pos), "spark started emitting only after positioning (emit_origin %s)" % str(s.emit_origin))
	_check(s.emitting, "spark emitting after positioning")
	# Reuse from the pool at a different spot, under an offset parent.
	await _step(40)
	_check(not s.is_inside_tree(), "finished spark returned to pool")
	var parent2 := Node3D.new()
	parent2.position = Vector3(-3, 0, 2)
	root.add_child(parent2)
	var s2 := AshHitSpark.spawn(parent2, Vector3(1, 1, 1), Vector3.ZERO)
	_check(s2 == s, "pooled spark reused")
	_check(s2.global_position.is_equal_approx(Vector3(1, 1, 1)) and s2.emit_origin.is_equal_approx(Vector3(1, 1, 1)), "reused spark repositioned before emitting")
	var b := AshBurst.spawn(parent, Vector3(4, 0, -4))
	_check(b.global_position.is_equal_approx(Vector3(4, 0, -4)), "ash burst positioned")

	# Grunt bar: hidden until first damage, chip lags, fades after idle.
	var g: AshGrunt = GRUNT.instantiate()
	parent.add_child(g)
	g.global_position = Vector3(0, 0, 8)
	g.setup(null, null, 301, 20.0)
	var bar := g.get_node_or_null("HealthBar") as AshEnemyBar
	_check(bar != null and bar.get_parent() == g and g.get_node("Body").find_child("HealthBar") == null, "grunt has HealthBar outside Body")
	await _step(2)
	_check(not bar.visible and bar.get_alpha() < 0.01, "grunt bar hidden before damage")
	g.get_node("HitReceiver").apply_damage({"damage": 15.0, "style_event": "light_1"})
	await _step(2)
	var flash_material: ShaderMaterial = g._look.mats[0]["mat"]
	var routine_energy: float = float(flash_material.get_shader_parameter(&"hit_energy"))
	_check(routine_energy > 0.0 and routine_energy <= 1.0, "routine hit uses a restrained body flash (%.2f)" % routine_energy)
	await _step(10)
	_check(bar.visible and bar.get_alpha() > 0.4, "grunt bar shown after damage")
	_check(bar._chip > bar._hp_ratio, "chip segment lags behind HP")
	await _step(60)
	_check(is_equal_approx(bar._chip, bar._hp_ratio) or bar._chip < 1.0, "chip catches up")
	await _step(220)
	_check(bar.get_alpha() < 0.05, "grunt bar fades after ~3s idle")

	# Ash death: material stays the same ShaderMaterial, dissolve uniform rises, node frees.
	var model_mat: Variant = g.model.body_materials[0]["mat"] if g.model != null else null
	_check(g._all_mats.size() >= 10 and model_mat is ShaderMaterial, "parts use per-instance ShaderMaterial (%d)" % g._all_mats.size())
	g.get_node("HitReceiver").apply_damage({"damage": 5.0, "style_event": "air_finisher_hit"})
	await _step(2)
	var finisher_energy: float = float(flash_material.get_shader_parameter(&"hit_energy"))
	_check(finisher_energy > routine_energy * 3.0, "finisher retains strong body flash (%.2f)" % finisher_energy)
	g.get_node("HitReceiver").apply_damage({"damage": 999.0, "style_event": "light_1"})
	await _step(25)
	var dis: Variant = (g._all_mats[0] as ShaderMaterial).get_shader_parameter(&"dissolve")
	_check(g.is_dead() and float(dis) > 0.2 and g.model.body_materials[0]["mat"] == model_mat, "dissolve advancing, no material swap (%s)" % str(dis))
	var burst_found := false
	for c in parent.get_children():
		if c is AshBurst:
			burst_found = true
	_check(burst_found, "ash burst spawned on death")
	await _step(60)
	_check(not is_instance_valid(g), "dissolved grunt freed")

	# Elite bar: always visible, posture row, break state.
	var e: AshElite = ELITE.instantiate()
	parent.add_child(e)
	e.global_position = Vector3(0, 0, 8)
	e.setup(null, null, 302, 20.0)
	var ebar := e.get_node_or_null("PostureBar") as AshEnemyBar
	await _step(3)
	_check(ebar != null and ebar.visible and ebar._posture_mat != null, "elite bar visible with posture row")
	e.add_posture(90.0)
	await _step(3)
	_check(is_equal_approx(ebar._posture_ratio, 0.9), "posture row tracks posture (%.2f)" % ebar._posture_ratio)
	e.add_posture(20.0)
	await _step(3)
	_check(ebar._broken, "bar shows BREAK state")
	print("SMOKE_RESULT fail=%d" % _fail)
	quit(_fail)
