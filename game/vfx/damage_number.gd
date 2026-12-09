class_name AshDamageNumber
extends Label3D
## Floating billboard damage number: rises and fades over LIFETIME seconds.

const LIFETIME := 0.6
var _age := 0.0
var _rise := 1.6

static func spawn(parent: Node, pos: Vector3, amount: float, big := false, color := Color(0, 0, 0, 0)) -> AshDamageNumber:
	if parent == null or not is_instance_valid(parent):
		return null
	var n := AshDamageNumber.new()
	n.text = str(int(round(amount)))
	n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	n.no_depth_test = true
	n.shaded = false
	n.double_sided = true
	n.fixed_size = false
	n.render_priority = 10
	n.outline_render_priority = 9
	n.font_size = 96 if big else 64
	n.pixel_size = 0.014 if big else 0.01
	n.outline_size = 24
	n.modulate = Color(1.0, 0.55, 0.1) if big else Color(1.0, 1.0, 1.0)
	if color.a > 0.0:
		n.modulate = color
	n.outline_modulate = Color(0.1, 0.05, 0.0, 1.0)
	if big:
		n._rise = 2.4
	parent.add_child(n)
	n.global_position = pos
	return n

func _process(delta: float) -> void:
	_age += delta
	var k := clampf(_age / LIFETIME, 0.0, 1.0)
	position.y += _rise * delta * (1.0 - k * 0.6)
	var a := 1.0 - k * k
	modulate.a = a
	outline_modulate.a = a
	if k >= 1.0:
		queue_free()
