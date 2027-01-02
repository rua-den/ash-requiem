extends AshEnemyModel
## Chapter-I only. Swap the visible body, not the UAL rig/pose, carried weapon
## motion, projector, collision or AI. All three shells are baked once offline.
@export var husk_mesh: ArrayMesh

func _ready() -> void:
	super._ready()
	var body := skeleton.get_node("Body") as MeshInstance3D
	var material := body.get_surface_override_material(0) as ShaderMaterial
	var entry: Dictionary = body_materials[0]
	body.mesh = husk_mesh
	body.set_surface_override_material(0, material)
	material.set_shader_parameter(&"fill", 0.23)
	# The hollow mask carries its own inset eyes. Humanoid face geometry is
	# absent from the shell; don't leave the donor's separate eyeballs floating.
	(skeleton.get_node("Eyes") as MeshInstance3D).hide()
	body_materials.clear()
	body_materials.append(entry)
	eye_materials.clear()
