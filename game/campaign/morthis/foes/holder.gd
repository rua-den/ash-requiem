class_name AshPuppetHolder
extends AshCaster
## The one holding the strings of a group: a caster whose raised spool every string of the group runs to. While it stands
## their fall is short; when it dies they lie down for good (each puppet listens to `died`, see puppet_strings.gd).
## It shoots like any caster and is ended by any hit.

const KEEPER := preload("res://game/campaign/morthis/foes/models/bell_keeper.scn")
const SPOOL_HEIGHT := 3.2
const GOLD := Color(1.0, 0.8, 0.3)
## Enough that reaching it costs a full combo and more: at a caster's 30 two light hits ended a whole group.
const MAX_HEALTH := 90.0

var _spool: Node3D
var _age := 0.0

func _ready() -> void:
	super._ready()
	receiver.max_health = MAX_HEALTH * AshDifficulty.enemy_hp()
	receiver.reset_health()
	_build_spool()

func _build_visuals() -> void:
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	_look.body = _body
	model = MODEL_SCENE.instantiate() as AshEnemyModel
	model.looks = null
	model.model = KEEPER
	model.main_hand = null
	model.off_hand = null
	model.model_scale = 1.42
	model.tint = Color(2.4, 1.9, 1.1)
	model.desaturation = 0.2
	model.rim_color = GOLD
	model.rim_strength = 0.9
	model.eye_color = GOLD
	_body.add_child(model)
	_add_mantle()

## A broad gold mantle: from above it is the one bright shape among the dark strung bodies.
func _add_mantle() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.62, 0.2)
	mat.emission_enabled = true
	mat.emission = GOLD
	mat.emission_energy_multiplier = 0.25
	var cone := CylinderMesh.new()
	cone.top_radius = 0.16
	cone.bottom_radius = 0.66
	cone.height = 0.62
	cone.radial_segments = 9
	var mantle := MeshInstance3D.new()
	mantle.mesh = cone
	mantle.material_override = mat
	mantle.position.y = 1.6
	_body.add_child(mantle)

## Where its puppets' strings run to.
func hand_point() -> Vector3:
	return global_position + Vector3(0.0, SPOOL_HEIGHT if is_inside_tree() else 0.0, 0.0)

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	_age = 0.0
	if _spool != null:
		_spool.visible = true

## A gold ring over its head with a knot in it: the thing to look for.
func _build_spool() -> void:
	_spool = Node3D.new()
	_spool.name = "Spool"
	_spool.position.y = SPOOL_HEIGHT
	add_child(_spool)
	for spec: Array in [[0.34, 0.44, Color(0.08, 0.05, 0.02)], [0.36, 0.42, GOLD]]:
		var torus := TorusMesh.new()
		torus.inner_radius = spec[0]
		torus.outer_radius = spec[1]
		var mesh := MeshInstance3D.new()
		mesh.mesh = torus
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = spec[2]
		mesh.material_override = mat
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.rotation.x = 0.5
		_spool.add_child(mesh)

func _process(delta: float) -> void:
	if _spool == null:
		return
	_spool.visible = state != State.DEAD
	_age += delta
	_spool.rotation.y = _age * 1.6
