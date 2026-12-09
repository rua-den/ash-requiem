class_name AshHitSpark
extends CPUParticles3D
## One-shot unshaded spark burst built entirely in code. Frees itself when done.

static func spawn(parent: Node, pos: Vector3, direction: Vector3, color := Color(1.0, 0.85, 0.3), amount := 18, speed := 6.0, size := 0.14) -> AshHitSpark:
	if parent == null or not is_instance_valid(parent):
		return null
	var s := AshHitSpark.new()
	s.amount = amount
	s.lifetime = 0.4
	s.one_shot = true
	s.explosiveness = 1.0
	s.local_coords = false
	var dir := direction
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.UP
	dir.y = 0.5
	s.direction = dir.normalized()
	s.spread = 55.0
	s.initial_velocity_min = speed * 0.5
	s.initial_velocity_max = speed
	s.gravity = Vector3(0, -9.0, 0)
	s.scale_amount_min = 0.6
	s.scale_amount_max = 1.2
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.vertex_color_use_as_albedo = true
	mesh.material = mat
	s.mesh = mesh
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(color.r, color.g, color.b, 0.0))
	s.color_ramp = ramp
	s.finished.connect(s.queue_free)
	parent.add_child(s)
	s.global_position = pos
	s.emitting = true
	return s
