class_name AshBowMesh
extends RefCounted
## Jupiter R4. Authored +X forward / +Y up, with the origin in the wrapped grip.
## Retains the game-driven draw string and nocked arrow; no changes to flight or hit logic.

const ART: PackedScene = preload("res://game/weapons/bow/jupiter/Jupiter-R4.glb")
## Endpoints of the stationary cord measured in the imported prop's local space.
const BELLY := 0.168
const TOP := Vector3(-BELLY, 0.528, 0.0)
const BOTTOM := Vector3(-BELLY, -0.604, 0.0)
const NOCK_RISE := 0.18
const STRING_WIDTH := 0.00165
const ARROW_LENGTH := 0.85

var root := Node3D.new()
var string_mesh := ImmediateMesh.new()
var _string_node := MeshInstance3D.new()
var _string_material: StandardMaterial3D
var _pull := -1.0
var arrow: Node3D

static func build() -> AshBowMesh:
	var bow := AshBowMesh.new()
	bow.root.name = "BowModel"
	var art := ART.instantiate() as Node3D
	art.name = "JupiterR4"
	bow.root.add_child(art)
	# Only the drawn line is replaced. Markers, jewels, armour and wrapped handle stay authored.
	var still_string := art.find_child("Stationary graphic string", true, false) as MeshInstance3D
	assert(still_string != null, "Jupiter R4 string not found; check exported node names")
	if still_string != null:
		still_string.visible = false
	bow._string_material = StandardMaterial3D.new()
	bow._string_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bow._string_material.albedo_color = Color(0.91, 0.85, 0.78)
	bow._string_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	bow._string_node.name = "String"
	bow._string_node.mesh = bow.string_mesh
	bow._string_node.material_override = bow._string_material
	bow._string_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bow.root.add_child(bow._string_node)
	bow.arrow = _nocked_arrow()
	bow.root.add_child(bow.arrow)
	bow.set_pull(0.0)
	return bow

static func _nocked_arrow() -> Node3D:
	var holder := Node3D.new()
	holder.name = "NockedArrow"
	var shaft := AshArrowVisual.model_node()
	# The shared model points down -Z with its centre at the origin; turn it to +X, tail on the nock.
	var scale_to := ARROW_LENGTH / AshArrowVisual.SHAFT_LENGTH
	shaft.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5) * Basis.from_scale(Vector3.ONE * scale_to), Vector3(ARROW_LENGTH * 0.5, 0.0, 0.0))
	holder.add_child(shaft)
	return holder

## Pulls the string back by `pull` metres (0 = rest). Rebuilds only when the value changes.
func set_pull(pull: float) -> void:
	if is_equal_approx(pull, _pull):
		return
	_pull = pull
	var top := TOP
	var bottom := BOTTOM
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
	return Vector3(TOP.x - maxf(_pull, 0.0), NOCK_RISE, 0.0)

## Stock charge/hit feedback on the live string only. Authored PBR surfaces are not overwritten.
func set_glow(mult: float) -> void:
	_string_material.albedo_color = Color(0.91, 0.85, 0.78).lerp(Color.WHITE, clampf(mult - 1.0, 0.0, 1.0))
