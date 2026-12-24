class_name AshFxStroke
extends MeshInstance3D
## One pooled, short-lived effect mesh: it feeds its shader `t` from 0 to 1 and hides. It runs on scaled process time,
## so pause and slow motion treat it like every other effect.

var life := 0.0
var age := 0.0
var material: ShaderMaterial

func _init(shader: Shader, shape: Mesh) -> void:
	material = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"noise_tex", AshCinderFxLib.noise_texture())
	material.render_priority = 2
	mesh = shape
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 4.0
	visible = false
	set_process(false)

## `delay` keeps it hidden for a moment before it starts.
func play(seconds: float, delay := 0.0) -> void:
	life = maxf(seconds, 0.01)
	age = -delay
	material.set_shader_parameter(&"t", 0.0)
	visible = delay <= 0.0
	set_process(true)

func stop() -> void:
	life = 0.0
	visible = false
	set_process(false)

func busy() -> bool:
	return life > 0.0

func _process(delta: float) -> void:
	age += delta
	if age < 0.0:
		return
	if age >= life:
		stop()
		return
	visible = true
	material.set_shader_parameter(&"t", age / life)
