class_name AshBowMesh
extends RefCounted
## Ashen Longbow model: CC0 recurve body, ember nocks and a procedural ember string.
## Local space is the weapon mount's: +X is the aim direction, limbs run along Y, the string sits behind
## the grip (-X). Swap this file to replace the bow art; BowRig only calls build(), set_pull() and set_glow().

const HALF_LENGTH := 0.84  # ~1.7 m tip to tip: about 0.9x the 1.8 m chibi character
const BELLY := 0.26
const NOCK_RISE := 0.18  # the arrow nocks this far above the grip centre, so the fist does not hide it
const STRING_WIDTH := 0.016
const THICKNESS := 3.4  # extra depth of the limbs so the bow reads chunky from every side
const MODEL := "res://game/weapons/third_party/quaternius_medieval_weapons/Bow_Evil.obj"
const MODEL_HALF := 2.84  # half the limb span of the mesh, in mesh units
const ARROW_LENGTH := 0.85
const ARROW_RADIUS := 0.016
const WIDTH := 1.9  # extra limb width in the bow plane
const MODEL_TIP_X := 0.75  # x of the mesh's limb tips (the string line)

var root := Node3D.new()
var string_mesh := ImmediateMesh.new()
var _string_node := MeshInstance3D.new()
var _string_material: StandardMaterial3D
var _nock_material: StandardMaterial3D
var _pull := -1.0
## Arrow nocked on the string while drawing; points along +X (the aim) with its tail on the nock.
var arrow := Node3D.new()

static func build() -> AshBowMesh:
	var bow := AshBowMesh.new()
	bow.root.name = "BowModel"
	bow.root.add_child(_body())
	bow.root.add_child(_grip_wrap())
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
		sphere.radius = 0.055
		sphere.height = 0.11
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
	bow.arrow = _nocked_arrow()
	bow.root.add_child(bow.arrow)
	bow.set_pull(0.0)
	bow.arrow.visible = false
	return bow

static func _nocked_arrow() -> Node3D:
	var holder := Node3D.new()
	holder.name = "NockedArrow"
	var shaft_mat := StandardMaterial3D.new()
	shaft_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shaft_mat.albedo_color = Color(0.9, 0.74, 0.5)
	var head_mat := StandardMaterial3D.new()
	head_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	head_mat.albedo_color = Color(1.0, 0.55, 0.14)
	head_mat.emission_enabled = true
	head_mat.emission = Color(1.0, 0.4, 0.08)
	head_mat.emission_energy_multiplier = 2.5
	var shaft := CylinderMesh.new()
	shaft.top_radius = ARROW_RADIUS
	shaft.bottom_radius = ARROW_RADIUS
	shaft.height = ARROW_LENGTH
	shaft.radial_segments = 6
	shaft.rings = 1
	var head := CylinderMesh.new()
	head.top_radius = 0.0
	head.bottom_radius = ARROW_RADIUS * 3.0
	head.height = 0.14
	head.radial_segments = 6
	head.rings = 1
	# Cylinders run along Y; turn them to +X with the tail on the nock.
	var turn := Basis(Vector3.BACK, -PI * 0.5)
	for part in [[shaft, shaft_mat, ARROW_LENGTH * 0.5], [head, head_mat, ARROW_LENGTH + 0.07]]:
		var node := MeshInstance3D.new()
		node.mesh = part[0]
		node.material_override = part[1]
		node.transform = Transform3D(turn, Vector3(part[2], 0.0, 0.0))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(node)
	return holder

## The CC0 Quaternius "Bow_Evil" body (limbs + riser; its string is not modelled, the string below is
## procedural so it can be drawn). The mesh's string side is +X; it is turned so the aim runs along +X and
## scaled/shifted so its limb tips land on the same points as the string anchors (_limb_point(+-1)).
static func _body() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "Limbs"
	var mesh := AshWeaponModel.load_mesh(MODEL)
	if mesh == null:
		return node
	var s := HALF_LENGTH / MODEL_HALF
	node.mesh = mesh
	node.transform = Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(s * WIDTH, s, s * THICKNESS)), Vector3(_limb_point(1.0).x + MODEL_TIP_X * s * WIDTH, 0.0, 0.0))
	var spec := {"steel": Color(0.52, 0.48, 0.5), "edge_dark": 0.6, "metallic": 0.35, "rim": Color(1.0, 0.45, 0.12), "accent": Color(0.6, 0.32, 0.12), "wood": Color(0.3, 0.17, 0.11), "rim_strength": 1.0, "kind_map": {"Black": &"wood", "Red": &"accent"}}
	var cache := {}
	for i in mesh.get_surface_count():
		var base := mesh.surface_get_material(i)
		var kind := AshWeaponModel.kind_for(base.resource_name if base != null else "", spec)
		if not cache.has(kind):
			cache[kind] = AshWeaponModel.make_material(kind, spec, 0.0, 1.0)
		node.set_surface_override_material(i, cache[kind])
	return node

## Leather wrap over the riser so the hand has something to hold.
static func _grip_wrap() -> MeshInstance3D:
	var grip := MeshInstance3D.new()
	grip.name = "Grip"
	var wrap := CylinderMesh.new()
	wrap.top_radius = 0.085
	wrap.bottom_radius = 0.085
	wrap.height = 0.3
	wrap.radial_segments = 8
	wrap.rings = 1
	grip.mesh = wrap
	grip.material_override = AshWeaponModel.make_material(&"wood", {"wood": Color(0.16, 0.07, 0.045)}, 0.0, 1.0)
	return grip

## Point on the limb centreline for s in [-1, 1] (0 = grip).
static func _limb_point(s: float) -> Vector3:
	return Vector3(-BELLY * s * s, HALF_LENGTH * s, 0.0)

## Pulls the string back by `pull` metres (0 = rest). Rebuilds only when the value changes.
func set_pull(pull: float) -> void:
	if is_equal_approx(pull, _pull):
		return
	_pull = pull
	var top := _limb_point(1.0)
	var bottom := _limb_point(-1.0)
	var nock := Vector3(top.x - pull, NOCK_RISE, 0.0)
	arrow.position = nock
	arrow.visible = pull > 0.03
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
	return Vector3(_limb_point(1.0).x - maxf(_pull, 0.0), NOCK_RISE, 0.0)

## Emissive strength of nocks and string (charge build-up, hit flash).
func set_glow(mult: float) -> void:
	AshWeaponModel.set_energy(root, mult)
	_nock_material.emission_energy_multiplier = 2.0 * mult
	_string_material.emission_energy_multiplier = 1.6 * mult
