class_name AshBowMesh
extends RefCounted
## Procedural Ashen Longbow model: dark-wood limbs, leather grip, ember nocks and an ember string.
## Local space is the weapon mount's: +X is the aim direction, limbs run along Y, the string sits behind
## the grip (-X). Swap this file to replace the bow art; BowRig only calls build(), set_pull() and set_glow().

const HALF_LENGTH := 0.58
const BELLY := 0.17
const SEGMENTS := 14
const STRING_WIDTH := 0.007

var root := Node3D.new()
var string_mesh := ImmediateMesh.new()
var _string_node := MeshInstance3D.new()
var _string_material: StandardMaterial3D
var _nock_material: StandardMaterial3D
var _pull := -1.0

static func build() -> AshBowMesh:
	var bow := AshBowMesh.new()
	bow.root.name = "BowModel"
	var limbs := MeshInstance3D.new()
	limbs.name = "Limbs"
	limbs.mesh = _limb_mesh()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.13, 0.08, 0.055)
	wood.roughness = 0.7
	wood.emission_enabled = true
	wood.emission = Color(0.35, 0.12, 0.03)
	wood.emission_energy_multiplier = 0.25
	limbs.material_override = wood
	bow.root.add_child(limbs)
	var grip := MeshInstance3D.new()
	grip.name = "Grip"
	var grip_mesh := BoxMesh.new()
	grip_mesh.size = Vector3(0.07, 0.2, 0.07)
	grip.mesh = grip_mesh
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.3, 0.12, 0.07)
	leather.roughness = 0.9
	grip.material_override = leather
	bow.root.add_child(grip)
	bow._nock_material = StandardMaterial3D.new()
	bow._nock_material.albedo_color = Color(1.0, 0.5, 0.12)
	bow._nock_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bow._nock_material.emission_enabled = true
	bow._nock_material.emission = Color(1.0, 0.4, 0.08)
	bow._nock_material.emission_energy_multiplier = 2.0
	for sign_y in [1.0, -1.0]:
		var nock := MeshInstance3D.new()
		nock.name = "Nock"
		var sphere := SphereMesh.new()
		sphere.radius = 0.024
		sphere.height = 0.048
		sphere.radial_segments = 8
		sphere.rings = 4
		nock.mesh = sphere
		nock.material_override = bow._nock_material
		nock.position = _limb_point(float(sign_y))
		bow.root.add_child(nock)
	bow._string_material = StandardMaterial3D.new()
	bow._string_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bow._string_material.albedo_color = Color(1.0, 0.62, 0.22)
	bow._string_material.emission_enabled = true
	bow._string_material.emission = Color(1.0, 0.45, 0.1)
	bow._string_material.emission_energy_multiplier = 1.6
	bow._string_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	bow._string_node.name = "String"
	bow._string_node.mesh = bow.string_mesh
	bow._string_node.material_override = bow._string_material
	bow._string_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bow.root.add_child(bow._string_node)
	bow.set_pull(0.0)
	return bow

## Point on the limb centreline for s in [-1, 1] (0 = grip).
static func _limb_point(s: float) -> Vector3:
	return Vector3(-BELLY * s * s, HALF_LENGTH * s, 0.0)

static func _limb_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for i in SEGMENTS + 1:
		var s := lerpf(-1.0, 1.0, float(i) / float(SEGMENTS))
		var centre := _limb_point(s)
		var radius := lerpf(0.034, 0.011, absf(s))
		var ring: Array[Vector3] = []
		for corner in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
			ring.append(centre + Vector3(corner.x * radius * 0.8, 0.0, corner.y * radius))
		rings.append(ring)
	for i in SEGMENTS:
		var a: Array = rings[i]
		var b: Array = rings[i + 1]
		for k in 4:
			var k2 := (k + 1) % 4
			for vertex in [a[k], b[k], b[k2], a[k], b[k2], a[k2]]:
				st.add_vertex(vertex)
	st.generate_normals()
	return st.commit()

## Pulls the string back by `pull` metres (0 = rest). Rebuilds only when the value changes.
func set_pull(pull: float) -> void:
	if is_equal_approx(pull, _pull):
		return
	_pull = pull
	var top := _limb_point(1.0)
	var bottom := _limb_point(-1.0)
	var nock := Vector3(top.x - pull, 0.0, 0.0)
	string_mesh.clear_surfaces()
	for axis in [Vector3.BACK, Vector3.RIGHT]:
		var offset: Vector3 = axis * STRING_WIDTH
		string_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for point in [top, nock, bottom]:
			string_mesh.surface_add_vertex(point + offset)
			string_mesh.surface_add_vertex(point - offset)
		string_mesh.surface_end()

## Where an arrow nocks at the current pull, in the model's local space.
func nock_position() -> Vector3:
	return Vector3(_limb_point(1.0).x - maxf(_pull, 0.0), 0.0, 0.0)

## Emissive strength of nocks and string (charge build-up, hit flash).
func set_glow(mult: float) -> void:
	_nock_material.emission_energy_multiplier = 2.0 * mult
	_string_material.emission_energy_multiplier = 1.6 * mult
