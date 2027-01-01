extends RefCounted
## What every optional mini-boss built on an ordinary body shares (PROVISIONAL): a larger frame, the gold rim the
## proof-bearer wears and its name, and the steadiness that keeps its move from being mashed out of it.

const GOLD := Vector3(1.0, 0.84, 0.35)

## Call once, after the base enemy's _ready (a pooled body keeps the result).
static func dress(enemy: Node3D, look: AshEnemyBodyPresenter, model: AshEnemyModel, title: String, size: float) -> void:
	var body := enemy.get_node("Body") as Node3D
	body.scale = Vector3.ONE * size
	look.body_rest_scale = body.scale
	for entry: Dictionary in model.body_materials:
		var material := entry["mat"] as ShaderMaterial
		material.set_shader_parameter(&"rim_color", GOLD)
		material.set_shader_parameter(&"rim_strength", 0.9)
	look.bar.position.y *= size
	var label := Label3D.new()
	label.name = "Name"
	label.text = title
	label.position.y = look.bar.position.y + 0.85
	label.no_depth_test = true
	label.render_priority = 10
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.pixel_size = 0.008
	label.outline_size = 9
	label.modulate = Color(GOLD.x, GOLD.y + 0.02, GOLD.z + 0.15)
	enemy.add_child(label)

## True when a hit hurts but does not move it: anything short of Issen while it winds up or braces. The proof-bearer,
## built on the elite, never flinches at all; a perfect guard and Issen still stop these.
static func holds(event: Dictionary, steady: bool) -> bool:
	var style := String(event.get("style_event", ""))
	return steady and not style.begins_with("issen") and not EnemyStatus.is_status_damage(style)
