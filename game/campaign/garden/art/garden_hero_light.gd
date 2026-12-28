extends Node3D
## Kane is small and dark: a fill from the camera's side and a rim from behind travel with him, so his shape separates
## from the floor without touching his model. Presentation only; it reads the player's position and writes nothing.

const Look := preload("res://game/campaign/garden/art/garden_look.gd")
## Metres from the player, along the camera's flat forward (negative is toward the camera) and up.
const FILL_AT := Vector2(-1.7, 2.3)
const BACK_AT := Vector2(1.3, 1.8)

var _fill: OmniLight3D
var _back: OmniLight3D
var _target: Node3D
var _optional := false


func setup(look: Look) -> void:
	_fill = _lamp("Fill", look.hero_fill, look.hero_fill_energy, 4.6)
	_back = _lamp("Rim", look.hero_back, look.hero_back_energy, 4.2)
	visible = false


static func mount(parent: Node3D, fill: Color, rim: Color, energy: Vector2) -> void:
	var look := Look.new()
	look.hero_fill = fill
	look.hero_back = rim
	look.hero_fill_energy = energy.x
	look.hero_back_energy = energy.y
	var rig := (load("res://game/campaign/garden/art/garden_hero_light.gd") as GDScript).new() as Node3D
	rig.name = "CampaignHeroLight"
	rig.set("_optional", true)
	parent.add_child(rig)
	rig.call("setup", look)


## Name the body to light. Unset, the nearest ancestor with a `player` is used (the arena).
func follow(body: Node3D) -> void:
	_target = body


## The body being lit, or null.
func body() -> Node3D:
	return _target if is_instance_valid(_target) and _target.is_inside_tree() else null


func _lamp(node_name: String, color: Color, energy: float, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.name = node_name
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.1
	lamp.light_specular = 0.15
	lamp.light_volumetric_fog_energy = 0.0
	add_child(lamp)
	return lamp


func _process(_delta: float) -> void:
	if _optional and _low_effects():
		hide()
		return
	if not is_instance_valid(_target):
		_target = _find_player()
	visible = _target != null and _target.is_inside_tree()
	if not visible:
		return
	var camera := get_viewport().get_camera_3d()
	var forward := Vector3.FORWARD if camera == null else -camera.global_basis.z
	forward = Vector3(forward.x, 0.0, forward.z).normalized()
	var at := _target.get_global_transform_interpolated().origin
	_fill.global_position = at + forward * FILL_AT.x + Vector3.UP * (FILL_AT.y - 0.9)
	_back.global_position = at + forward * BACK_AT.x + Vector3.UP * (BACK_AT.y - 0.9)


func _low_effects() -> bool:
	var forced: int = AshEnvQuality.forced_level
	return (forced if forced >= 0 else GameSettings.effects_level()) == AshEnvQuality.LOW


func _find_player() -> Node3D:
	var node := get_parent()
	while node != null:
		var player: Variant = node.get("player")
		if player is Node3D and is_instance_valid(player):
			var motor := (player as Node3D).get_node_or_null("Motor") as Node3D
			return motor if motor != null else player
		node = node.get_parent()
	return null
