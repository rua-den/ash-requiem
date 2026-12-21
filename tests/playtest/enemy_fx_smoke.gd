extends SceneTree

# Headless: hit-spark placement, pooled reuse, body flash, enemy bars, ash death (no material swap).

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
	IsolatedUserConfig.begin("enemy_fx")
	_check_flash_controls()
	var parent := Node3D.new()
	root.add_child(parent)
	_check_airborne_readability(parent)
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
	_check(finisher_energy > routine_energy and finisher_energy <= 0.5,
		"finisher is stronger than routine within the restrained emission budget (%.2f vs %.2f)" % [finisher_energy, routine_energy])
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
	IsolatedUserConfig.end()
	print("SMOKE_RESULT fail=%d" % _fail)
	quit(_fail)

func _check_flash_controls() -> void:
	var look := AshEnemyBodyPresenter.new()
	var steel := ShaderMaterial.new()
	var cloth := ShaderMaterial.new()
	steel.shader = AshEnemyBodyPresenter.BODY_SHADER
	cloth.shader = steel.shader
	var steel_base := Color(0.22, 0.29, 0.36)
	var cloth_base := Color(0.61, 0.29, 0.18)
	look.mats = [{"mat": steel, "base": steel_base}, {"mat": cloth, "base": cloth_base}]
	var chill := EnemyStatus.new()
	chill.chill_left = 0.5
	var burn := EnemyStatus.new()
	burn.burn_ticks_left = 1
	var cue := Color(0.9, 0.45, 0.3)
	for preset in [1, 0]:
		GameSettings.set_effects_level(preset)
		var tag: String = GameSettings.EFFECTS_NAMES[preset]
		look.reset()
		look.apply(cue, 0.32, cue, 0.85, null, false, false)
		_check((steel.get_shader_parameter(&"albedo") as Color).is_equal_approx(steel_base.lerp(cue, 0.32))
			and is_equal_approx(float(steel.get_shader_parameter(&"hit_energy")), 0.85), tag + " cue retains its own color/energy")
		look.armor_flash = 0.20
		look.apply(cue, 0.32, cue, 0.85, null, false, false)
		_check((steel.get_shader_parameter(&"albedo") as Color).is_equal_approx(steel_base.lerp(AshEnemyBodyPresenter.ARMOR_COLOR, 0.4))
			and is_equal_approx(float(steel.get_shader_parameter(&"hit_energy")), 1.1), tag + " armor still overrides cue")

		look.play_hit_flash(false)
		look.apply(cue, 0.32, cue, 0.85, null, false, false)
		_check(_match_flash(steel, steel_base, 0.18, 0.36) and _match_flash(cloth, cloth_base, 0.18, 0.36)
			and is_equal_approx(look.flash, 0.06), tag + " routine hits outrank armor but blend both material colors")
		look.apply(cue, 0.32, cue, 0.85, chill, false, false)
		_check((steel.get_shader_parameter(&"hit_glow") as Color).is_equal_approx(Color(0.3, 0.65, 1.0))
			and is_equal_approx(float(steel.get_shader_parameter(&"hit_energy")), 0.7), tag + " chill can still color the routine glow")

		look.soften_lift_flash()
		look.apply(cue, 0.32, cue, 0.85, null, false, false)
		_check(_match_flash(steel, steel_base, 0.16, 0.22), tag + " confirmed lift retains its original restrained flash")

		look.play_hit_flash(true)
		look.soften_lift_flash()
		look.play_hit_flash(false)
		look.apply(cue, 0.32, cue, 0.85, null, false, false)
		_check(_match_flash(steel, steel_base, 0.25, 0.45) and _match_flash(cloth, cloth_base, 0.25, 0.45)
			and is_equal_approx(look.flash, 0.08), tag + " impact retains its full pulse and separate base colors")
		look.apply(cue, 0.32, cue, 0.85, chill, false, false)
		var chilled_impact := steel_base.lerp(Color.WHITE, 0.25).lerp(Color(0.55, 0.82, 1.0), 0.45)
		_check(_match_flash(steel, chilled_impact, 0.0, 0.45), tag + " chill albedo blends last but cannot steal impact emission")
		look.apply(cue, 0.32, cue, 0.85, burn, false, false)
		_check(_match_flash(steel, steel_base, 0.25, 0.45), tag + " burning cannot steal impact emission")
		look.decay(0.09)
		look.apply(cue, 0.32, cue, 0.85, burn, false, false)
		_check((steel.get_shader_parameter(&"hit_glow") as Color).is_equal_approx(Color(1.0, 0.4, 0.08)),
			tag + " armor resumes under status once the hit ends")
	chill.free()
	burn.free()
	GameSettings.set_effects_level(1)

## P4 corner apex: test the continuous airborne material, not a hit-stop screenshot.
func _check_airborne_readability(parent: Node3D) -> void:
	for scene: PackedScene in [GRUNT, ELITE, preload("res://game/enemy/caster/caster.tscn")]:
		var enemy := scene.instantiate()
		parent.add_child(enemy)
		# The state selection is explicit here; the 20-route smoke exercises actual launch eligibility.
		var cast := enemy as AshCaster
		var melee := enemy as AshGrunt
		if cast != null:
			cast.state = AshCaster.State.AIRBORNE
		else:
			melee.state = AshGrunt.State.AIRBORNE
		var fx: AshEnemyBodyPresenter = enemy.get("_look")
		var status: EnemyStatus = enemy.get("status")
		for variant: String in ["neutral","chill","burn","both"]:
			status.chill_left = 1.0 if variant in ["chill", "both"] else 0.0
			status.burn_ticks_left = 2 if variant in ["burn", "both"] else 0
			if cast != null:
				cast._apply_visuals(0.0)
			else:
				melee._apply_visuals()
			var valid_parts := 0
			for part: Dictionary in fx.mats:
				var mat: ShaderMaterial = part["mat"]
				var energy := float(mat.get_shader_parameter(&"hit_energy"))
				var glow: Color = mat.get_shader_parameter(&"hit_glow")
				if variant in ["burn", "both"]:
					if glow.is_equal_approx(Color(1.0, 0.4, 0.08)) and energy > 0.0:
						valid_parts += 1
				elif glow.is_equal_approx(Color(0.5, 0.75, 1.0)):
					if (variant == "neutral" and energy > 0.0 and energy <= 0.4) or (variant == "chill" and is_equal_approx(energy, 1.4)):
						valid_parts += 1
			_check(valid_parts > 0 and valid_parts == fx.mats.size(), "%s airborne body: %s keeps lift cue or existing status color" % [scene.resource_path.get_file(), variant])
		enemy.free()

func _match_flash(material: ShaderMaterial, base: Color, weight: float, energy: float) -> bool:
	return (material.get_shader_parameter(&"albedo") as Color).is_equal_approx(base.lerp(Color.WHITE, weight)) \
		and (material.get_shader_parameter(&"hit_glow") as Color).is_equal_approx(Color.WHITE) \
		and is_equal_approx(float(material.get_shader_parameter(&"hit_energy")), energy)
