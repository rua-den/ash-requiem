class_name AshGardenRules
extends RefCounted
## Shared pieces of the Garden rules. Every live rule node sits in GROUP and has `clear()`: call `clear_all` on
## retry, death and phase change.

const GROUP := &"garden_rule"
const TUNING: AshGardenRulesTuning = preload("res://game/campaign/garden/rules/garden_rules_tuning.tres")
## Ground meshes float this far above the floor they are placed on.
const GROUND_LIFT := 0.04

static func clear_all(tree: SceneTree) -> void:
	tree.call_group(GROUP, &"clear")

## Combat time passed this tick, in 60ths of a second: slow motion stretches real time, pause stops it.
static func ticks(delta: float) -> float:
	return delta * 60.0

static func flat_material(color: Color, priority := 0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	m.render_priority = priority
	return m

## Flat annular sector on the ground around local -Z. Angles are radians about UP, 0 = -Z.
static func sector_mesh(inner: float, outer: float, from: float, to: float, segments := 32) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in segments:
		var a: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, lerpf(from, to, float(i) / segments))
		var b: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, lerpf(from, to, float(i + 1) / segments))
		for v: Vector3 in [a * inner, a * outer, b * outer, a * inner, b * outer, b * inner]:
			surface.add_vertex(v)
	return surface.commit()

static func flat_mesh(mesh: Mesh, material: Material, lift := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = lift
	return mi
