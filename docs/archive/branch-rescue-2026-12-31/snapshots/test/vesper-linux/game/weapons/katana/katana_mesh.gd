class_name AshKatanaMesh
extends RefCounted
## Requiem katana, original procedural geometry (no third-party asset). Mesh space: blade along +Y, edge toward
## +X, thickness along Z; build() turns it onto the rig's +X. Grip centre is the origin, the tip sits GRIP_TO_TIP
## ahead of it. Silhouette: long curved single-edge blade with a bright bevelled edge, a winged tsuba, a ribbed
## tsuka wrap and a gem-capped kashira.

const GRIP_TO_TIP := 0.95
const KASHIRA_Y := -0.14
const GUARD_Y := 0.14
const BLADE_Y := 0.165  # blade root, above the habaki
const SORI := 0.034  # tip bends toward the spine by this much
const HALF_WIDTH_ROOT := 0.03
const HALF_WIDTH_TIP := 0.021
const HALF_THICK := 0.0085
const BLADE_STEPS := 6
const KISSAKI_AT := 0.93  # fraction of the blade where the angled point starts
const WRAP_RINGS := 15

const TUBES := {&"edge": Color(0.62, 0.65, 0.74)}

static func build(spec: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Model"
	# Local Vesper test build: only the visible mesh changes. Retain the calibrated
	# basis, actual grip pivot, canonical tip and existing game shader/flare channels.
	var packed := preload("res://game/weapons/katana/vesper.glb")
	var source := packed.instantiate()
	var authored := source.get_node("Model/Mesh") as MeshInstance3D
	var data := authored.mesh.duplicate(false) as ArrayMesh
	source.free()
	var node := MeshInstance3D.new()
	node.name = "Mesh"
	node.mesh = data
	node.transform = Transform3D(AshWeaponGeo.rig_basis(), Vector3.ZERO)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in data.get_surface_count():
		var kind := StringName(data.surface_get_name(i))
		var pbr := data.surface_get_material(i) as StandardMaterial3D
		var shader := _material(kind, spec)
		shader.set_shader_parameter("albedo", pbr.albedo_color)
		shader.set_shader_parameter("roughness", pbr.roughness)
		shader.set_shader_parameter("metallic", pbr.metallic)
		node.set_surface_override_material(i, shader)
	root.add_child(node)
	var tip := Marker3D.new()
	tip.name = AshWeaponModel.TIP_NAME
	tip.position = Vector3(GRIP_TO_TIP, 0.0, 0.0)
	root.add_child(tip)
	return root

static func _material(kind: StringName, spec: Dictionary) -> ShaderMaterial:
	if kind == &"edge":
		var lit := spec.duplicate()
		lit["steel"] = (spec["steel"] as Color).lightened(0.55)
		var m := AshWeaponModel.make_material(&"steel", lit, 0.0, GRIP_TO_TIP)
		m.resource_name = "edge"
		return m
	return AshWeaponModel.make_material(kind, spec, 0.0, GRIP_TO_TIP)

static func _center_x(s: float) -> float:
	return -SORI * s * s

static func _blade_ring(s: float) -> PackedVector3Array:
	var c := _center_x(s)
	var hw := lerpf(HALF_WIDTH_ROOT, HALF_WIDTH_TIP, s)
	var y := lerpf(BLADE_Y, GRIP_TO_TIP, s)
	return PackedVector3Array([
		Vector3(c + hw, y, 0.0),  # edge
		Vector3(c + hw * 0.25, y, HALF_THICK),  # shinogi ridge
		Vector3(c - hw, y, HALF_THICK * 0.7),  # spine
		Vector3(c - hw, y, -HALF_THICK * 0.7),
		Vector3(c + hw * 0.25, y, -HALF_THICK),
	])

static func _blade(set: Dictionary) -> void:
	var rings: Array = []
	for i in BLADE_STEPS:
		rings.append(_blade_ring(KISSAKI_AT * float(i) / float(BLADE_STEPS - 1)))
	# bevel facets (edge -> ridge on both faces) get the bright edge steel, the rest the dark flat steel.
	AshWeaponGeo.loft(set, [&"edge", &"steel", &"steel", &"steel", &"edge"], rings)
	AshWeaponGeo.cap(set, &"steel", rings[0], Vector3(0.0, BLADE_Y + 0.2, 0.0))
	var last: PackedVector3Array = rings[rings.size() - 1]
	var apex := Vector3(_center_x(1.0) - HALF_WIDTH_TIP * 0.1, GRIP_TO_TIP, 0.0)
	var inside := (AshWeaponGeo.centroid(last) + apex) * 0.5
	for j in last.size():
		var kind: StringName = &"edge" if j == 0 or j == 4 else &"steel"
		AshWeaponGeo.tri(set, kind, last[j], last[(j + 1) % last.size()], apex, inside)

static func _habaki(set: Dictionary) -> void:
	var rings: Array = []
	for y in [GUARD_Y + 0.01, GUARD_Y + 0.02, BLADE_Y + 0.03, BLADE_Y + 0.045]:
		var grow := 1.0 if y < BLADE_Y else 0.85
		rings.append(AshWeaponGeo.oval(8, 0.038 * grow, 0.017 * grow, y))
	AshWeaponGeo.loft(set, [&"accent"], rings)
	AshWeaponGeo.cap(set, &"accent", rings[rings.size() - 1], Vector3(0.0, GUARD_Y, 0.0))

## Winged tsuba: a flat plate with two swept spikes along the blade's width axis and rounded lobes across.
static func _guard(set: Dictionary) -> void:
	var outline := PackedVector3Array([
		Vector3(0.105, 0.045, 0.0),
		Vector3(0.062, 0.012, 0.02),
		Vector3(0.044, 0.0, 0.044),
		Vector3(0.0, 0.0, 0.054),
		Vector3(-0.044, 0.0, 0.044),
		Vector3(-0.062, 0.012, 0.02),
		Vector3(-0.105, 0.045, 0.0),
		Vector3(-0.062, 0.012, -0.02),
		Vector3(-0.044, 0.0, -0.044),
		Vector3(0.0, 0.0, -0.054),
		Vector3(0.044, 0.0, -0.044),
		Vector3(0.062, 0.012, -0.02),
	])
	AshWeaponGeo.plate(set, &"dark", outline, GUARD_Y, 0.018)
	# gold rim ring sitting just under the plate and a small collar above it, so it reads as layered metal.
	var rings: Array = []
	for y in [GUARD_Y - 0.02, GUARD_Y - 0.009]:
		rings.append(AshWeaponGeo.oval(10, 0.05, 0.04, y))
	AshWeaponGeo.loft(set, [&"accent"], rings)
	AshWeaponGeo.cap(set, &"accent", rings[0], Vector3(0.0, GUARD_Y, 0.0))

static func _tsuka(set: Dictionary) -> void:
	var rings: Array = []
	var span := GUARD_Y - 0.02 - (KASHIRA_Y + 0.02)
	for i in WRAP_RINGS:
		var t := float(i) / float(WRAP_RINGS - 1)
		var swell := 1.0 + 0.12 * sin(t * PI)
		var rib := 1.0 if i % 2 == 0 else 0.86
		rings.append(AshWeaponGeo.oval(8, 0.0215 * swell * rib, 0.0165 * swell * rib, KASHIRA_Y + 0.02 + span * t, 0.0, PI / 8.0))
	AshWeaponGeo.loft(set, [&"wood"], rings)
	AshWeaponGeo.cap(set, &"wood", rings[0], Vector3(0.0, 0.0, 0.0))
	# three raised gold menuki-style bands to break up the wrap.
	for t in [0.25, 0.5, 0.75]:
		var y: float = KASHIRA_Y + 0.02 + span * t
		AshWeaponGeo.loft(set, [&"accent"], [AshWeaponGeo.oval(8, 0.0255, 0.02, y - 0.004, 0.0, PI / 8.0), AshWeaponGeo.oval(8, 0.0255, 0.02, y + 0.004, 0.0, PI / 8.0)])

static func _kashira(set: Dictionary) -> void:
	var rings: Array = []
	var shape := [[KASHIRA_Y + 0.025, 0.026, 0.021], [KASHIRA_Y + 0.0, 0.029, 0.023], [KASHIRA_Y - 0.02, 0.022, 0.018], [KASHIRA_Y - 0.034, 0.012, 0.01]]
	for s in shape:
		rings.append(AshWeaponGeo.oval(8, s[1], s[2], s[0], 0.0, PI / 8.0))
	AshWeaponGeo.loft(set, [&"accent"], rings)
	AshWeaponGeo.cap(set, &"accent", rings[rings.size() - 1], Vector3(0.0, 0.0, 0.0))
	AshWeaponGeo.octa(set, &"gem", Vector3(0.0, KASHIRA_Y - 0.045, 0.0), Vector3(0.017, 0.022, 0.017))
