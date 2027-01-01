class_name AshEnemyBodyPresenter
extends RefCounted
## Presentation half of an enemy body, owned by the enemy that creates it (grunt, elite, caster): the per-instance
## shader materials and their tint/glow uniforms (with the change-detection key), the hit-flash, punch and armor-flash
## timers and squash, the STAGGER/ARMOR labels, the health bar handle, and the death dissolve and sag.
## It never reads or writes combat state: the enemy decides the look from its state and passes it to `apply`.

const HELD_EDGE_ENERGY: float = 0.45
const BODY_SHADER := preload("res://game/vfx/shaders/ash_body.gdshader")
const ARMOR_COLOR := Color(0.62, 0.66, 0.72)
const SOFT_ARMOR_ENERGY: float = 0.2
const IMPACT_FLASH_SECONDS: float = 0.08
const ROUTINE_FLASH_SECONDS: float = 0.06
## Keep material differences visible throughout a hit; impact still reads brighter than a routine hit.
const ROUTINE_FLASH_TINT: float = 0.18
const ROUTINE_FLASH_ENERGY: float = 0.36
const IMPACT_FLASH_TINT: float = 0.25
const IMPACT_FLASH_ENERGY: float = 0.45
## Original hit energies used only to preserve the status overlay's existing emission precedence.
const ROUTINE_STATUS_PRIORITY_ENERGY: float = 0.8
const IMPACT_STATUS_PRIORITY_ENERGY: float = 3.2
## A launcher needs to show the victim's kicked-back pose, not a saturated white silhouette.
const LAUNCH_FLASH_TINT: float = 0.16
const LAUNCH_FLASH_ENERGY: float = 0.22
const HITSTUN_TINT: float = 0.2
const CUE_TINT: float = 0.32
const CUE_GLOW_ENERGY: float = 0.85
const STRIKE_GLOW_ENERGY: float = 1.1
const PUNCH_SECONDS := 0.14
const AIRBORNE_BODY_GLOW: float = 0.35
const AIRBORNE_STATUS_GLOW: float = 1.4
## Whole-body windups for a figure whose stock meshes are hidden (Gharoth's shell, Nerissa's veils): no attack clip
## shows on it. [drawn back, struck] as offset (m, -Z is forward), pitch (rad, positive lifts the front), yaw (rad).
const GESTURES := {
	&"combo_1": [Vector3(0, 0.1, 0.45), 0.42, 0.3, Vector3(0, 0, -0.55), -0.18, -0.25],
	&"combo_2": [Vector3(0, 0.1, 0.45), 0.42, -0.4, Vector3(0, 0, -0.55), -0.18, 0.3],
	&"combo_3": [Vector3(0, 0.2, 0.55), 0.6, 0.0, Vector3(0, 0, -0.65), -0.24, 0.0],
	&"sweep": [Vector3(0, -0.3, 0.1), 0.08, 1.0, Vector3(0, 0, -0.15), 0.0, -1.2],
	&"lunge": [Vector3(0, -0.4, 0.9), -0.28, 0.0, Vector3(0, 0.1, -0.5), 0.16, 0.0],
}
const GESTURE_RISE_SECONDS := 0.45
## The drawn-back body hangs, then goes in this long before the blow lands.
const GESTURE_RELEASE_SECONDS := 0.15

## Every body/accent ShaderMaterial (dissolve targets).
var all_mats: Array = []
## [{mat: ShaderMaterial, base: Color}] tinted parts.
var mats: Array = []
var flash: float = 0.0
var _impact_flash: bool = false
var _launch_flash: bool = false
var punch := 0.0
var punch_amount := 0.0
var armor_flash := 0.0
## A braced body is winding up through the hits: its armor flash stays dim so the pose still reads.
var armor_soft := false
var bar: AshEnemyBar
var stagger_label: Label3D
## Held in time by Kagari (Morthis only): the edge replaces the regular Stagger label.
var held: bool = false:
	set(value):
		held = value
		if not value:
			_set_held_edge(false)
var armor_label: Label3D
## The node that is squashed on a hit (and sags on death). Rest scale is restored on reset.
var body: Node3D
var body_rest_scale := Vector3.ONE
var _model: AshEnemyModel
## Unknown until the first attack: a boss dresses its body after the materials are collected.
var _figure_hidden := -1
var _body_rest := Transform3D.IDENTITY
var _vis_key: Array = []
var _vis_status_prev := false
var _held_edge_on: bool = false

# ---- build ------------------------------------------------------------------

## Grunt and elite: converts the scene's body and accent meshes to per-instance ShaderMaterials (built once, so death
## only animates a uniform instead of swapping materials) and registers the rigged model's materials.
func collect_scene_materials(host: Node3D, model: AshEnemyModel) -> void:
	mats.clear()
	all_mats.clear()
	var parts: Array = []
	var body_node := host.get_node_or_null("Body")
	if body_node is Node3D:
		body = body_node as Node3D
		body_rest_scale = body.scale
		_body_rest = body.transform
	_model = model
	if body_node != null:
		for n in body_node.find_children("*", "MeshInstance3D", true, false):
			if not AshEnemyModel.owns(n as MeshInstance3D):
				parts.append(n)
	for part in parts:
		var m := _convert_part(part as MeshInstance3D)
		mats.append({"mat": m, "base": m.get_shader_parameter(&"albedo")})
	var accents := host.get_node_or_null("Accents")
	if accents != null:
		for n in accents.find_children("*", "MeshInstance3D", true, false):
			_convert_part(n as MeshInstance3D)
			# Small trim pieces (eyes, belt, flag): their shadows are invisible but cost a shadow-pass draw each.
			(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if model != null:
		model.register_materials(mats, all_mats)

## Caster: the rigged model brings its own materials.
func collect_model_materials(model: AshEnemyModel) -> void:
	mats.clear()
	all_mats.clear()
	model.register_materials(mats, all_mats)

## Replaces a part's material with a per-instance ShaderMaterial copy (ash_body.gdshader) built at
## spawn time, so death only animates a uniform instead of swapping materials (shader variant hitch).
func _convert_part(mi: MeshInstance3D) -> ShaderMaterial:
	var src: StandardMaterial3D = null
	if mi.material_override is StandardMaterial3D:
		src = mi.material_override as StandardMaterial3D
	elif mi.mesh != null and mi.mesh.get_surface_count() > 0 and mi.mesh.surface_get_material(0) is StandardMaterial3D:
		src = mi.mesh.surface_get_material(0) as StandardMaterial3D
	var m := ShaderMaterial.new()
	m.shader = BODY_SHADER
	m.set_shader_parameter(&"seed", randf() * 40.0)
	if src != null:
		if src.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			m.set_shader_parameter(&"albedo", Color(0, 0, 0, 1))
			m.set_shader_parameter(&"base_emission", src.albedo_color)
			m.set_shader_parameter(&"base_energy", src.emission_energy_multiplier if src.emission_enabled else 1.0)
		else:
			m.set_shader_parameter(&"albedo", src.albedo_color)
			if src.emission_enabled:
				m.set_shader_parameter(&"base_emission", src.emission)
				m.set_shader_parameter(&"base_energy", src.emission_energy_multiplier)
		m.set_shader_parameter(&"roughness", src.roughness)
		m.set_shader_parameter(&"metallic", src.metallic)
	else:
		m.set_shader_parameter(&"albedo", Color(1, 1, 1, 1))
	mi.material_override = m
	all_mats.append(m)
	return m

## A billboarded, always-on-top status label (STAGGER / ARMOR / BREAK), hidden until shown.
func make_label(host: Node3D, text: String, font_size: int, outline_size: int, color: Color, outline_color: Color, height: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.shaded = false
	label.double_sided = true
	label.font_size = font_size
	label.pixel_size = 0.012
	label.outline_size = outline_size
	label.modulate = color
	label.outline_modulate = outline_color
	label.position = Vector3(0, height, 0)
	label.render_priority = 11
	label.visible = false
	host.add_child(label)
	return label

# ---- per tick ---------------------------------------------------------------

## Give finishers, Issen, and defeats stronger visual emphasis.
## Only reduce the persistent lift glow on neutral bodies. Keep existing burn/chill precedence and colors.
static func airborne_glow(status: EnemyStatus) -> float:
	if status != null and (status.burn_ticks_left > 0 or status.chill_left > 0.0):
		return AIRBORNE_STATUS_GLOW
	return AIRBORNE_BODY_GLOW


static func emphasizes_hit(style: String, defeated: bool) -> bool:
	return defeated or style.begins_with("issen") or AshHitTier.is_finisher(style) or style.begins_with("slam")


func play_hit_flash(impact: bool) -> void:
	# Rapid follow-up hits cannot cut short an active finisher's flash.
	if not impact and _impact_flash and flash > 0.0:
		return
	_impact_flash = impact
	_launch_flash = false
	flash = IMPACT_FLASH_SECONDS if impact else ROUTINE_FLASH_SECONDS


## The enemy just confirmed a real lift. Never desaturate an existing finisher/KO flash.
func soften_lift_flash() -> void:
	if not _impact_flash:
		_launch_flash = true

## Moves a hidden figure's whole body through its attack. `elapsed` is the time in the current phase and `windup` the
## whole windup, so a held blow visibly hangs. Call before `apply`, which squashes on top of it.
func gesture(attack: StringName, phase: StringName, elapsed: float, windup: float) -> void:
	if body == null or not GESTURES.has(attack) or not figure_hidden():
		return
	var spec: Array = GESTURES[attack]
	var drawn := _gesture_pose(spec[0], spec[1], spec[2])
	var struck := _gesture_pose(spec[3], spec[4], spec[5])
	var target := _body_rest
	match phase:
		&"windup":
			var rise := clampf(elapsed / minf(GESTURE_RISE_SECONDS, windup * 0.55), 0.0, 1.0)
			var release := clampf(1.0 - (windup - elapsed) / GESTURE_RELEASE_SECONDS, 0.0, 1.0)
			target = _body_rest.interpolate_with(drawn, ease(rise, 0.5)).interpolate_with(struck, release * release)
		&"active", &"link":
			target = struck
		&"recovery":
			target = struck.interpolate_with(_body_rest, clampf((elapsed - 0.2) / 0.4, 0.0, 1.0))
	var scale := body.scale
	var from := Transform3D(body.basis.orthonormalized(), body.position)
	body.transform = from.interpolate_with(target, 0.6)
	body.scale = scale

## True when none of the stock figure's meshes is shown.
func figure_hidden() -> bool:
	if _figure_hidden < 0:
		_figure_hidden = 0
		if _model != null and _model.visual != null:
			_figure_hidden = 1
			for mesh: MeshInstance3D in _model.visual.find_children("*", "MeshInstance3D", true, false):
				if AshEnemyModel.owns(mesh) and _shown(mesh):
					_figure_hidden = 0
					break
	return _figure_hidden == 1

func _shown(node: Node) -> bool:
	while node != null and node != _model.get_parent():
		if node is Node3D and not (node as Node3D).visible:
			return false
		node = node.get_parent()
	return true

## Back to standing at once, for a body that stops being updated.
func rest_pose() -> void:
	if body != null:
		body.position = _body_rest.origin
		body.rotation = _body_rest.basis.get_euler()

## Pitches about the feet on the far side from the lift, so nothing sinks into the floor.
func _gesture_pose(offset: Vector3, pitch: float, yaw: float) -> Transform3D:
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var pivot := Vector3(0, 0, 0.8 * signf(pitch))
	return Transform3D(_body_rest.basis.orthonormalized() * turn, _body_rest.origin + offset + pivot - turn * pivot)

## Counts the flash, punch and armor-flash timers down.
func decay(delta: float) -> void:
	flash = maxf(flash - delta, 0.0)
	punch = maxf(punch - delta, 0.0)
	armor_flash = maxf(armor_flash - delta, 0.0)

## Pushes the enemy's chosen look to the materials. Armor flash and hit flash override it (flash wins). Uniforms are
## only written when the look changed or a status tint is being blended on top.
## Show ARMOR only when a hit meets armor, never as an advance cue.
func apply(tint: Color, tint_w: float, glow: Color, energy: float, status: EnemyStatus, stagger_on: bool) -> void:
	var held_now: bool = held and stagger_on
	_set_held_edge(held_now)
	if held_now:
		tint_w = 0.0
		energy = 0.0
		stagger_on = false
	if armor_flash > 0.0:
		tint = ARMOR_COLOR
		tint_w = 0.4
		glow = Color(0.85, 0.92, 1.0)
		energy = SOFT_ARMOR_ENERGY if armor_soft else 1.1
	var status_energy := energy
	if flash > 0.0:
		tint = Color.WHITE
		tint_w = IMPACT_FLASH_TINT if _impact_flash else (LAUNCH_FLASH_TINT if _launch_flash else ROUTINE_FLASH_TINT)
		glow = Color.WHITE
		energy = IMPACT_FLASH_ENERGY if _impact_flash else (LAUNCH_FLASH_ENERGY if _launch_flash else ROUTINE_FLASH_ENERGY)
		status_energy = IMPACT_STATUS_PRIORITY_ENERGY if _impact_flash else (LAUNCH_FLASH_ENERGY if _launch_flash else ROUTINE_STATUS_PRIORITY_ENERGY)
	# Only push the uniforms when the look changed (or a status tint is being blended on top).
	var status_active: bool = status != null and (status.burn_ticks_left > 0 or status.chill_left > 0.0)
	var key := [tint, tint_w, glow, energy]
	if status_active or _vis_status_prev or key != _vis_key:
		_vis_key = key
		for e in mats:
			var m: ShaderMaterial = e["mat"]
			m.set_shader_parameter(&"albedo", (e["base"] as Color).lerp(tint, tint_w))
			m.set_shader_parameter(&"hit_glow", glow)
			m.set_shader_parameter(&"hit_energy", status_energy if status_active else energy)
	if status_active:
		status.apply_tint(mats)
		if status_energy != energy:
			# Only dim the neutral pulse that survived the status blend, not a colored status override.
			for e in mats:
				var m: ShaderMaterial = e["mat"]
				if (m.get_shader_parameter(&"hit_glow") as Color) == Color.WHITE:
					m.set_shader_parameter(&"hit_energy", energy)
	_vis_status_prev = status_active
	if stagger_label != null:
		stagger_label.visible = stagger_on
	if armor_label != null:
		armor_label.visible = armor_flash > 0.0
	var k := clampf(punch / PUNCH_SECONDS, 0.0, 1.0)
	var sq := punch_amount * sin(k * PI)
	var squash := Vector3(1.0 + sq, 1.0 - sq * 0.8, 1.0 + sq)
	if body != null:
		body.scale = body_rest_scale * squash

func _set_held_edge(on: bool) -> void:
	if on == _held_edge_on:
		return
	_held_edge_on = on
	var edge_energy: float = HELD_EDGE_ENERGY if on else 0.0
	for entry: Dictionary in mats:
		var material: ShaderMaterial = entry["mat"]
		material.set_shader_parameter(&"still_edge", edge_energy)

func update_health(receiver: HitReceiver) -> void:
	if bar != null and receiver != null:
		bar.set_health(receiver.health / maxf(receiver.max_health, 0.001))

## A lethal Issen skips live look ticks, so clear the outgoing attack cue
## synchronously. The regular death dissolve and any held edge remain independent.
func clear_defeated_issen_cue() -> void:
	for row: Dictionary in mats:
		var material: ShaderMaterial = row["mat"] as ShaderMaterial
		material.set_shader_parameter(&"albedo", row["base"])
		material.set_shader_parameter(&"hit_energy", 0.0)

## Death dissolve at progress k (0..1): labels off, every material dissolves; a primitive (model-less) body also sags.
func death_tick(k: float, sag: bool) -> void:
	_set_held_edge(false)
	if stagger_label != null:
		stagger_label.visible = false
	if armor_label != null:
		armor_label.visible = false
	for m in all_mats:
		(m as ShaderMaterial).set_shader_parameter(&"dissolve", k)
	if sag:
		var sag_scale := Vector3(1.0 + 0.06 * k, 1.0 - 0.3 * k, 1.0 + 0.06 * k)
		if body != null:
			body.scale = body_rest_scale * sag_scale

## Back to the freshly built look for a pooled enemy that is about to be reused.
func reset() -> void:
	held = false
	flash = 0.0
	_impact_flash = false
	_launch_flash = false
	punch = 0.0
	punch_amount = 0.0
	armor_flash = 0.0
	armor_soft = false
	_vis_key = []
	_vis_status_prev = false
	if stagger_label != null:
		stagger_label.visible = false
	if armor_label != null:
		armor_label.visible = false
	if body != null:
		body.scale = body_rest_scale
	rest_pose()
	for e in mats:
		var m: ShaderMaterial = e["mat"]
		m.set_shader_parameter(&"albedo", e["base"])
		m.set_shader_parameter(&"hit_glow", Color(0, 0, 0))
		m.set_shader_parameter(&"hit_energy", 0.0)
	for m in all_mats:
		(m as ShaderMaterial).set_shader_parameter(&"dissolve", 0.0)
	if bar != null:
		bar.reset()
