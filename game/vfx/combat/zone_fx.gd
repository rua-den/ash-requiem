class_name AshZoneFx
extends Node3D
## The look of a still zone beside its rim: a clock face on the floor that winds up and stops, motes hanging dead in the
## air, and a glass break when time starts again. A child of the zone, listening to its phase; it changes nothing.

const CLOCK := preload("res://game/vfx/combat/fx_clock.gdshader")
const GOLD := Color(1.0, 0.82, 0.4)
const MOTES := 46

var _zone: Node3D
var _radius := 1.0
var _face := MeshInstance3D.new()
var _material := ShaderMaterial.new()
var _motes := MultiMeshInstance3D.new()
var _mote_material := StandardMaterial3D.new()
var _age := 0.0
var _turn := 0.0
var _active := false
var _broken := false

static func dress(zone: Node3D, radius: float) -> AshZoneFx:
	var fx := AshZoneFx.new()
	fx._zone = zone
	fx._radius = radius
	zone.add_child(fx)
	return fx

func _ready() -> void:
	_material.shader = CLOCK
	_material.render_priority = -1
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * _radius * 2.0
	_face.mesh = plane
	_face.material_override = _material
	_face.position.y = 0.03
	_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_face)
	_mote_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mote_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mote_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_mote_material.billboard_keep_scale = true
	_mote_material.albedo_color = Color(GOLD * 1.3, 0.0)
	var flake := ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0.1, 0), Vector3(0.035, 0, 0), Vector3(-0.035, 0, 0),
		Vector3(0.035, 0, 0), Vector3(0, -0.1, 0), Vector3(-0.035, 0, 0)])
	flake.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = flake
	multi.instance_count = maxi(roundi(MOTES * GameSettings.effects_scale()), 8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in multi.instance_count:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
		var at := ray * sqrt(rng.randf()) * _radius * 0.95 + Vector3.UP * rng.randf_range(0.25, 2.6)
		multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.45, 1.25)), at))
	_motes.multimesh = multi
	_motes.material_override = _mote_material
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)
	_zone.connect(&"phase_changed", _on_phase)

func _on_phase(phase: int) -> void:
	_active = phase == AshGardenStillZone.Phase.ACTIVE
	var fx := AshCombatFx.find(self)
	if _active and fx != null:
		fx.time_stops(_zone.global_position, _radius)
	elif phase == AshGardenStillZone.Phase.CRACK and not _broken:
		_broken = true
		if fx != null:
			fx.time_shatters(_zone.global_position, _radius)

func _process(delta: float) -> void:
	_age += delta
	# The hands race while it forms and are dead still once time is held.
	if not _active and not _broken:
		_turn += delta * 9.0
	var strength := minf(_age / 0.3, 1.0) * (0.0 if _broken else 0.55)
	_material.set_shader_parameter(&"turn", _turn)
	_material.set_shader_parameter(&"strength", strength)
	_mote_material.albedo_color.a = strength
