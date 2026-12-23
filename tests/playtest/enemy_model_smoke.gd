extends SceneTree

# Headless: grunt, caster and assassin wear KayKit skeletons, elite, shield, hammer and Varkhan human outfit
# rigs. Each animates from the enemy state, dies with the enemy, and a pooled enemy reuses the same single model
# without leaks or duplicates. Grunt and caster looks cycle by build order and never change the combat numbers.
# A grunt look carries no shield (grunts cannot block), resting colours stay clear of the state colours, and the
# head-size knob ships at 1.0 and resizes only the head. The seven grunt looks stay apart: no two share an outline,
# two that wear the same headgear differ clearly in brightness, and no weapon looks longer than the attack.
#   godot --headless --path . --script res://tests/playtest/enemy_model_smoke.gd

const GRUNT := preload("res://game/enemy/grunt.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")
const CASTER := preload("res://game/enemy/caster/caster.tscn")
const ASSASSIN := preload("res://game/enemy/assassin/assassin.tscn")
const GRUNT_LOOKS := preload("res://game/enemy/models/looks/grunt_looks.tres")
const CASTER_LOOKS := preload("res://game/enemy/models/looks/caster_looks.tres")
const UAL := AshEnemyAnimator.RIG_UAL
const KAYKIT := AshEnemyAnimator.RIG_KAYKIT

class FakePlayer extends Node3D:
	var motor := Node3D.new()
	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)
	func receive_enemy_attack(_p: Dictionary) -> String:
		return "miss"
	func is_dead() -> bool:
		return false

var _fail := 0

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _step(n: int) -> void:
	for i in n:
		await physics_frame

func _initialize() -> void:
	call_deferred("_run")

func _models(e: Node) -> Array:
	return e.find_children("*", "AshEnemyModel", true, false)

func _meshes(e: Node) -> int:
	return e.find_children("*", "MeshInstance3D", true, false).size()

func _spawn(parent: Node, scene: PackedScene, pos: Vector3, player: Node, id: int) -> Node3D:
	var e: Node3D = scene.instantiate()
	parent.add_child(e)
	e.global_position = pos
	e.call("setup", player, null, id, 30.0)
	return e

## Builds `count` enemies under a fresh parent and returns them; the parent is the node to free.
func _batch(world: Node3D, scene: PackedScene, count: int) -> Array:
	var holder := Node3D.new()
	world.add_child(holder)
	var out: Array = []
	for n in count:
		out.append(_spawn(holder, scene, Vector3(40 + n * 3, 0, 40), null, 1000 + n))
	await _step(2)
	return out

func _combat_numbers(e: Node) -> Array:
	var shape := e.get_node("Hurtbox/CollisionShape3D") as CollisionShape3D
	var radius: float = (shape.shape as SphereShape3D).radius
	return [e.get_node("HitReceiver").max_health, e.get_node("HitReceiver").health, radius,
		(e.get_node("Hurtbox") as Node3D).position, shape.position, e.get("tuning")]

## Hue in degrees of a colour that is saturated enough to read as a hue at all, else -1.
func _hue(c: Color) -> float:
	return c.h * 360.0 if c.s >= 0.2 else -1.0

func _in_band(c: Color, from: float, to: float) -> bool:
	var h := _hue(c)
	return h >= 0.0 and (h >= from and h <= to if from <= to else h >= from or h <= to)

func _lum(c: Color) -> float:
	return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b

## A grunt cannot block, so none of its looks may show a shield.
func _check_no_shields() -> void:
	for n in GRUNT_LOOKS.looks.size():
		var look: AshEnemyLook = GRUNT_LOOKS.looks[n]
		var shielded := false
		for prop: PackedScene in [look.main_hand, look.off_hand]:
			shielded = shielded or (prop != null and prop.resource_path.contains("Shield"))
		_check(not shielded, "grunt look %d shows no shield it cannot block with" % n)

## Resting colours must not pass for a state: cyan to blue is chill, stagger and airborne; pink to red is the windup;
## an orange body is burning or a lit fuse.
func _check_rest_colours(world: Node3D) -> void:
	var lancer := await _batch(world, load("res://game/enemy/lancer/lancer.tscn"), 1)
	var lm: AshEnemyModel = _models(lancer[0])[0]
	var cold := 0
	for c: Color in [lm.tint, lm.rim_color, lm.eye_color]:
		cold += 1 if _in_band(c, 160.0, 260.0) else 0
	_check(cold == 0, "lancer body, rim and eyes carry no chill or stagger colour (%s / %s / %s)" % [lm.tint, lm.rim_color, lm.eye_color])

	var second: AshEnemyLook = CASTER_LOOKS.looks[1]
	var casters := await _batch(world, CASTER, 2)
	var cm: AshEnemyModel = _models(casters[1])[0]
	var wears_hat := cm.look == second and second.hidden_parts.is_empty()
	_check(wears_hat, "the second caster keeps its hat (no bald head)")
	_check(not _in_band(second.tint, 280.0, 20.0) and not _in_band(second.eye_color, 280.0, 20.0),
		"the second caster is not pink or red at rest (%s / %s)" % [second.tint, second.eye_color])
	_check(is_equal_approx(float((cm.body_materials[0]["mat"] as ShaderMaterial).get_shader_parameter(&"desaturate")), second.desaturation)
		and second.desaturation > (CASTER_LOOKS.looks[0] as AshEnemyLook).desaturation, "the second caster's robe loses the texture's own purple")

	var burster := await _batch(world, load("res://game/enemy/burster/burster.tscn"), 1)
	var bm: AshEnemyModel = _models(burster[0])[0]
	var keg := ((burster[0] as Node).get_node("Body/Keg/Wood") as MeshInstance3D).material_override as ShaderMaterial
	var wood: Color = keg.get_shader_parameter(&"albedo")
	_check(bm.tint.v < 0.15 and _hue(bm.rim_color) < 0.0 and _hue(bm.eye_color) < 0.0,
		"burster body is charred black with no orange of its own (%s / %s / %s)" % [bm.tint, bm.rim_color, bm.eye_color])
	_check(_in_band(wood, 15.0, 40.0) and wood.v > 0.8 and _lum(wood) > _lum(bm.tint) * 4.0,
		"only the bomb is orange, and it stands off the body in greyscale too (%s)" % wood)
	for e: Node in lancer + casters + burster:
		e.get_parent().queue_free()
	await _step(2)

func _headgear(look: AshEnemyLook) -> String:
	if look.borrowed_parts.has("Knight_Helmet"):
		return "knight helm"
	if look.borrowed_parts.has("Skeleton_Rogue_Hood") or (look.model.resource_path.contains("Rogue") and not look.hidden_parts.has("Hood")):
		return "hood"
	if look.model.resource_path.contains("Warrior") and not look.hidden_parts.has("Helmet"):
		return "horned helm"
	return "bare skull"

func _long_cape(look: AshEnemyLook) -> bool:
	return look.borrowed_parts.has("Knight_Cape") or (look.model.resource_path.contains("Rogue") and not look.hidden_parts.has("Cape"))

## [mesh, transform in the bone's space, bone] for each part the look borrows.
func _borrowed(look: AshEnemyLook) -> Array:
	var out: Array = []
	if look == null or look.parts_from == null:
		return out
	var donor := look.parts_from.instantiate()
	for part in look.borrowed_parts:
		var mi := donor.find_child(part, true, false) as MeshInstance3D
		if mi == null or not mi.get_parent() is BoneAttachment3D:
			continue
		var bone := (mi.get_parent() as BoneAttachment3D).bone_name
		var xf := mi.transform
		if bone.begins_with("handslot"):
			xf.basis = xf.basis.scaled(Vector3.ONE * look.borrowed_weapon_scale)
		out.append([mi.mesh, xf, bone])
	donor.free()
	return out

## What a hand holds, in its slot's space: its prop or the part borrowed for it; an empty box for a bare hand.
func _held_box(prop: PackedScene, look: AshEnemyLook, bone: String) -> AABB:
	if prop != null:
		var node := prop.instantiate() as Node3D
		var mesh: MeshInstance3D = node as MeshInstance3D if node is MeshInstance3D else node.find_children("*", "MeshInstance3D", true, false)[0]
		var box := mesh.get_aabb() if mesh == node else mesh.transform * mesh.get_aabb()
		node.free()
		return box
	for row: Array in _borrowed(look):
		if row[2] == bone:
			return (row[1] as Transform3D) * (row[0] as Mesh).get_aabb()
	return AABB()

## Seven silhouettes: told apart by headgear, cape and hands, then by brightness where the headgear is shared.
func _check_grunt_outlines() -> void:
	var looks := GRUNT_LOOKS.looks
	_check(looks.size() == 7, "there are seven grunt looks (%d)" % looks.size())
	var outlines := {}
	var by_head := {}
	var blade: PackedScene = (looks[0] as AshEnemyLook).main_hand
	var reach := _held_box(blade, null, "handslot.r").end.y * 1.2
	for n in looks.size():
		var look: AshEnemyLook = looks[n]
		var head := _headgear(look)
		var right := _held_box(look.main_hand, look, "handslot.r")
		var left := _held_box(look.off_hand, look, "handslot.l")
		outlines[[head, _long_cape(look), right, left]] = true
		var head_tint := look.borrowed_tint if look.borrowed_parts.has("Knight_Helmet") or look.borrowed_parts.has("Skeleton_Rogue_Hood") else look.tint
		by_head.get_or_add(head, []).append(_lum(head_tint))
		var length := right.end.y * look.model_scale / reach
		_check(right.has_volume() and length >= 0.8 and length <= 1.1, "grunt look %d's weapon looks as long as its attack (%.2f of the blade)" % [n, length])
		_check(look.off_hand == null or not look.off_hand.resource_path.contains("Axe"), "grunt look %d holds no off-hand axe head that reads as a small shield" % n)
		for c: Color in [look.tint, look.borrowed_tint]:
			_check(not _in_band(c, 150.0, 260.0) and not (_in_band(c, 340.0, 45.0) and c.v > 0.75), "grunt look %d rests in no state colour (%s)" % [n, c])
		if look.parts_from != null:
			_check(is_equal_approx(look.borrowed_desaturation, 1.0) and _hue(look.borrowed_tint) < 0.0, "grunt look %d keeps none of its borrowed parts' colours" % n)
	_check(outlines.size() == looks.size(), "no two grunt looks share an outline (%d)" % outlines.size())
	_check(by_head.size() == 4, "grunts wear four kinds of head (%s)" % str(by_head.keys()))
	for head: String in by_head:
		var values: Array = by_head[head]
		values.sort()
		for i in range(1, values.size()):
			_check(values[i] / values[i - 1] >= 1.5, "grunts sharing a %s differ in brightness (%.2f / %.2f)" % [head, values[i - 1], values[i]])

## Binds of `skin` that differ from `source`, by bone name.
func _changed_binds(skin: Skin, source: Skin) -> Array:
	var out: Array = []
	for bind in source.get_bind_count():
		if not skin.get_bind_pose(bind).is_equal_approx(source.get_bind_pose(bind)):
			out.append(String(source.get_bind_name(bind)))
	return out

## The head-size knob: ships at 1.0 on the shared Skin; a trial size moves only the head bind of this body's own copy,
## for the merged body and the separate eyes alike, on every skeleton kind.
func _check_head_scale(world: Node3D) -> void:
	for scene: PackedScene in [GRUNT, CASTER, ASSASSIN, load("res://game/enemy/burster/burster.tscn"), load("res://game/enemy/lancer/lancer.tscn")]:
		# A fresh parent each, so both wear the same look and therefore start on the same Skin.
		var batch := await _batch(world, scene, 1)
		batch += await _batch(world, scene, 1)
		var m: AshEnemyModel = _models(batch[0])[0]
		var other: AshEnemyModel = _models(batch[1])[0]
		var kind := scene.resource_path.get_file().get_basename()
		var body := m.skeleton.get_node("Body") as MeshInstance3D
		var eyes := m.skeleton.find_children("*_Eyes", "MeshInstance3D", false, false)[0] as MeshInstance3D
		var source := body.skin
		var mesh := body.mesh
		var head := -1
		for bind in source.get_bind_count():
			if source.get_bind_name(bind) == "head":
				head = bind
		var skull := 0
		for arrays: Array in _body_arrays(m):
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			for v in bones.size() / 4:
				skull += 1 if bones[v * 4] == head else 0
		_check(is_equal_approx(m.head_scale, 1.0) and eyes.skin == source, "%s ships with a full-size head" % kind)
		var original := source.get_bind_pose(head)
		m.head_scale = 0.62
		var sized := body.skin
		_check(sized != source and eyes.skin == sized and _changed_binds(sized, source) == ["head"] and skull > 0
			and sized.get_bind_pose(head).is_equal_approx(Transform3D(Basis.from_scale(Vector3.ONE * 0.62)) * original),
			"%s at 0.62 resizes only the head, eyes with it (%d head vertices)" % [kind, skull])
		_check(source.get_bind_pose(head).is_equal_approx(original) and (other.skeleton.get_node("Body") as MeshInstance3D).skin == source
			and body.mesh == mesh, "%s resizing leaves the shared skin, mesh and other bodies alone" % kind)
		m.head_scale = 1.0
		_check(body.skin == source and eyes.skin == source, "%s goes back to full size" % kind)
		for e: Node in batch:
			e.get_parent().queue_free()
		await _step(2)

## Every look of both kinds: cycles by build order, repeats in a fresh arena, dresses a KayKit body with its
## props and eyes, and leaves health and hurtbox alone.
func _check_looks(world: Node3D) -> void:
	for row: Array in [["grunt", GRUNT, GRUNT_LOOKS, 7], ["caster", CASTER, CASTER_LOOKS, 2]]:
		var kind: String = row[0]
		var looks: AshEnemyLookSet = row[2]
		var count := looks.looks.size()
		_check(count >= int(row[3]), "%s has at least %d looks (%d)" % [kind, row[3], count])
		var batch := await _batch(world, row[1], count * 2)
		var worn: Array = batch.map(func(e: Node) -> AshEnemyLook: return (_models(e)[0] as AshEnemyModel).look)
		var cycles := true
		for n in worn.size():
			cycles = cycles and worn[n] == looks.looks[n % count]
		_check(cycles, "%s looks cycle in build order" % kind)
		var again := await _batch(world, row[1], count)
		_check(again.map(func(e: Node) -> AshEnemyLook: return (_models(e)[0] as AshEnemyModel).look) == worn.slice(0, count), "%s looks repeat under a fresh parent" % kind)
		var signatures := {}
		var numbers := _combat_numbers(batch[0])
		for n in count:
			var e: Node3D = batch[n]
			var m: AshEnemyModel = _models(e)[0]
			var look: AshEnemyLook = m.look
			signatures[[look.model, look.main_hand, look.off_hand, look.tint, look.hidden_parts, look.borrowed_parts]] = true
			var missing: Array = AshEnemyAnimator.enemy_clips(m.clip_set, m.rig).filter(func(c: String) -> bool: return not m.animation_player.has_animation(c))
			_check(m.rig == KAYKIT and missing.is_empty() and m.animator.current_clip == SkeletalAnimator.IDLE, "%s look %d is an idling skeleton with every clip" % [kind, n])
			var lit: bool = m.eye_materials.size() == 1 and m.eye_materials[0].get_shader_parameter(&"base_emission") == look.eye_color
			_check(lit, "%s look %d lights its eyes" % [kind, n])
			_check(_holds(m, "handslot.r", look.main_hand, look) and _holds(m, "handslot.l", look.off_hand, look), "%s look %d carries its props on the right hand bones" % [kind, n])
			var extra := 0
			for part: Array in _borrowed(look):
				var mesh: Mesh = part[0]
				for surface in mesh.get_surface_count():
					extra += (mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
				var rides := _bound_box(m, part[2])
				_check(rides.grow(0.01).encloses((part[1] as Transform3D) * mesh.get_aabb()), "%s look %d's borrowed part rides %s" % [kind, n, part[2]])
			_check(_body_verts(m) == _source_verts(look.model, look.hidden_parts, [look.main_hand, look.off_hand]) + extra, "%s look %d body is exactly its parts and props (%d vertices)" % [kind, n, _body_verts(m)])
			_check(_borrowed(look).size() == look.borrowed_parts.size(), "%s look %d finds every part it borrows" % [kind, n])
			var colours_ok := true
			var borrowed_surfaces := 0
			for entry: Dictionary in m.body_materials:
				var mat := entry["mat"] as ShaderMaterial
				if entry["base"] == look.borrowed_tint and look.parts_from != null:
					borrowed_surfaces += 1
					colours_ok = colours_ok and is_equal_approx(float(mat.get_shader_parameter(&"desaturate")), look.borrowed_desaturation)
				else:
					colours_ok = colours_ok and entry["base"] == look.tint
			_check(colours_ok and borrowed_surfaces == (1 if look.parts_from != null else 0), "%s look %d colours its own and its borrowed parts" % [kind, n])
			var hidden_gone := true
			for part in look.hidden_parts:
				hidden_gone = hidden_gone and m.visual.find_children("*_" + part, "MeshInstance3D", true, false).is_empty()
			_check(hidden_gone, "%s look %d leaves off %s" % [kind, n, str(look.hidden_parts)])
			_check(m.model_scale >= 1.2 * 0.95 - 0.001 and m.model_scale <= 1.2 * 1.05 + 0.001, "%s look %d stays within 5%% of the base size (%.2f)" % [kind, n, m.model_scale])
			_check(_combat_numbers(e) == numbers, "%s look %d keeps health, hurtbox and tuning" % [kind, n])
		_check(signatures.size() == count, "%s looks all differ (%d)" % [kind, signatures.size()])
		if kind == "grunt":
			# The fourth used to be the first in a different tint and hand: it must stand apart in outline.
			var fourth: AshEnemyLook = looks.looks[3]
			var shares := looks.looks.filter(func(l: AshEnemyLook) -> bool: return l.model == fourth.model and l.hidden_parts == fourth.hidden_parts)
			_check(shares.size() == 1 and fourth.main_hand != null and fourth.off_hand != null, "grunt look 3 has a body of its own and arms both hands")
		for e: Node in batch + again:
			e.get_parent().queue_free()
		await _step(2)

## The merged body of a skeleton, every surface's arrays.
func _body_arrays(m: AshEnemyModel) -> Array:
	var body := m.skeleton.get_node("Body") as MeshInstance3D
	var out: Array = []
	for surface in body.mesh.get_surface_count():
		out.append(body.mesh.surface_get_arrays(surface))
	return out

func _body_verts(m: AshEnemyModel) -> int:
	var total := 0
	for arrays: Array in _body_arrays(m):
		total += (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return total

## Vertices the imported rig (without its eyes and hidden parts) and the props have between them.
func _source_verts(model: PackedScene, hidden: PackedStringArray, props: Array) -> int:
	var total := 0
	for scene: PackedScene in [model] + props:
		if scene == null:
			continue
		var node := scene.instantiate()
		var meshes := node.find_children("*", "MeshInstance3D", true, false)
		if node is MeshInstance3D:
			meshes.append(node)
		for mi: MeshInstance3D in meshes:
			var part := String(mi.name).get_slice("_", String(mi.name).get_slice_count("_") - 1)
			if scene == model and (part == "Eyes" or hidden.has(part)):
				continue
			for surface in mi.mesh.get_surface_count():
				total += (mi.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		node.free()
	return total

## The span, in the bone's space, of the vertices riding wholly on it (an empty box when there are none).
func _bound_box(m: AshEnemyModel, bone: String) -> AABB:
	var body := m.skeleton.get_node("Body") as MeshInstance3D
	var bind := -1
	for b in body.skin.get_bind_count():
		if body.skin.get_bind_name(b) == bone:
			bind = b
	var out := AABB()
	var first := true
	for arrays: Array in _body_arrays(m):
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		for v in verts.size():
			if bones[v * 4] == bind and weights[v * 4] > 0.999:
				var point := body.skin.get_bind_pose(bind) * verts[v]
				out = AABB(point, Vector3.ZERO) if first else out.expand(point)
				first = false
	return out

## The vertices riding wholly on `bone` span exactly the prop or borrowed part held there (nothing when neither).
func _holds(m: AshEnemyModel, bone: String, prop: PackedScene, look: AshEnemyLook = null) -> bool:
	var want := _held_box(prop, look, bone)
	var got := _bound_box(m, bone)
	return got.position.distance_to(want.position) < 0.01 and got.size.distance_to(want.size) < 0.01

## Draw-call budget: a skeleton body is at most three surfaces plus its eyes, whatever it wears or carries.
func _check_surface_budget(world: Node3D) -> void:
	var rows := {"grunt": [GRUNT, GRUNT_LOOKS.looks.size()], "caster": [CASTER, CASTER_LOOKS.looks.size()], "assassin": [ASSASSIN, 1],
		"burster": [load("res://game/enemy/burster/burster.tscn"), 1], "lancer": [load("res://game/enemy/lancer/lancer.tscn"), 1]}
	for kind: String in rows:
		var batch := await _batch(world, rows[kind][0], rows[kind][1])
		for n in batch.size():
			var m: AshEnemyModel = _models(batch[n])[0]
			var body := 0
			var eyes := 0
			for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				if String(mi.name).contains("Eyes"):
					eyes += mi.mesh.get_surface_count()
				else:
					body += mi.mesh.get_surface_count()
			_check(body >= 1 and body <= 3 and eyes == 1 and m.body_materials.size() == body, "%s body %d draws %d surfaces plus %d for the eyes" % [kind, n, body, eyes])
		var first: AshEnemyModel = _models(batch[0])[0]
		var second := await _batch(world, rows[kind][0], 1)
		var other: AshEnemyModel = _models(second[0])[0]
		_check((first.skeleton.get_node("Body") as MeshInstance3D).mesh == (other.skeleton.get_node("Body") as MeshInstance3D).mesh
			and first.body_materials[0]["mat"] != other.body_materials[0]["mat"], "%s bodies share the merged mesh, not the material" % kind)
		for e: Node in batch + second:
			e.get_parent().queue_free()
		await _step(2)

## A scene that instances grunt_model.tscn pins its look just by overriding exports: no rotation reaches it, even
## as one of several under the same parent. `main` is its own prop (lancer's spear) or null (the unarmed burster).
func _check_pinned_look(world: Node3D) -> void:
	for main: PackedScene in [null, load("res://game/characters/models/third_party/kaykit_skeletons/props/Skeleton_Staff.gltf")]:
		var holder := Node3D.new()
		world.add_child(holder)
		for n in 3:
			var m := (load("res://game/enemy/models/grunt_model.tscn") as PackedScene).instantiate() as AshEnemyModel
			m.main_hand = main
			m.off_hand = null
			m.model_scale = 1.26
			m.tint = Color(0.95, 0.34, 0.12, 1)
			m.rim_color = Color(1, 0.55, 0.08, 1)
			m.eye_color = Color(1, 0.8, 0.15, 1)
			m.desaturation = 0.4
			holder.add_child(m)
			var body := m.body_materials[0]["mat"] as ShaderMaterial
			var own: bool = m.look == null and m.main_hand == main and m.off_hand == null and is_equal_approx(m.visual.scale.x, 1.26) \
				and _holds(m, "handslot.r", main) and _holds(m, "handslot.l", null) and _body_verts(m) == _source_verts(m.model, PackedStringArray(), [main]) \
				and body.get_shader_parameter(&"albedo") == Color(0.95, 0.34, 0.12, 1) and is_equal_approx(float(body.get_shader_parameter(&"desaturate")), 0.4) \
				and body.get_shader_parameter(&"rim_color") == Vector3(1, 0.55, 0.08) and m.eye_materials[0].get_shader_parameter(&"base_emission") == Color(1, 0.8, 0.15, 1)
			_check(own, "grunt_model instance %d keeps its own look (%s)" % [n, "own prop" if main != null else "unarmed"])
		holder.queue_free()
	await _step(2)

func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var fake := FakePlayer.new()
	world.add_child(fake)

	# 1. Every enemy type has exactly one model with the rig, every clip the animator asks for, and a posed (not T-pose) idle.
	var kinds := {"grunt": GRUNT, "elite": ELITE, "caster": CASTER}
	var spawned: Dictionary = {}
	var i := 0
	for kind in kinds:
		var e := _spawn(world, kinds[kind], Vector3(20 + i * 4, 0, 20), null, 900 + i)
		spawned[kind] = e
		i += 1
		await _step(3)
		var models := _models(e)
		_check(models.size() == 1, "%s has exactly one AshEnemyModel" % kind)
		var m: AshEnemyModel = models[0]
		_check(m.skeleton != null and m.animation_player != null and m.animator != null, "%s model has skeleton, animation player and animator" % kind)
		var missing: Array[String] = []
		for clip in AshEnemyAnimator.enemy_clips(m.clip_set, m.rig):
			if not m.animation_player.has_animation(clip):
				missing.append(clip)
		var want_rig := UAL if kind == "elite" else KAYKIT
		_check(m.rig == want_rig, "%s is on the %s rig (%s)" % [kind, want_rig, m.rig])
		_check(missing.is_empty(), "%s rig has every clip the animator uses %s" % [kind, str(missing)])
		_check(m.animator.current_clip == SkeletalAnimator.IDLE, "%s idles (%s), not T-pose" % [kind, m.animator.current_clip])
		_check(m.body_materials.size() >= 2 and not m.eye_materials.is_empty(), "%s model has body and eye materials (%d / %d)" % [kind, m.body_materials.size(), m.eye_materials.size()])
		var tinted_ok := true
		for entry in m.body_materials:
			if not (e._mats as Array).has(entry):
				tinted_ok = false
		_check(tinted_ok and e._all_mats.size() == m.body_materials.size() + m.eye_materials.size(), "%s hit-flash and dissolve lists include the model materials" % kind)
		_check(m.visual != null and m.visual.get_child_count() == 1, "%s model instance is not duplicated" % kind)
	var gm: AshEnemyModel = _models(spawned["grunt"])[0]
	var em: AshEnemyModel = _models(spawned["elite"])[0]
	_check(em.model_scale > gm.model_scale * 1.3, "elite is clearly larger than a grunt (%.2f vs %.2f)" % [em.model_scale, gm.model_scale])
	_check(em.eye_color != gm.eye_color and em.tint != gm.tint, "elite has its own tint and eye colour")

	# 2. Locomotion: a grunt walking toward the player plays a walk/run clip.
	var g := spawned["grunt"] as AshGrunt
	g.setup(fake, null, 910, 30.0)
	g.global_position = Vector3(0, 0, 12)
	await _step(30)
	var names: Dictionary = AshEnemyAnimator.RIGS[gm.rig]
	var walk_clips := [names["walk"], names["run"]]
	_check(g.state == AshGrunt.State.APPROACH and walk_clips.has(gm.animator.current_clip), "approaching grunt plays a walk clip (%s)" % gm.animator.current_clip)

	# 3. Windup follows the logic's own timer; the strike clip is an attack clip.
	g.state = AshGrunt.State.WINDUP
	g.set("_windup_len", 0.7)
	g.set("_timer", 0.1)
	await _step(2)
	var chop: String = gm.animator.rig_attack_spec("strike_1")[0]
	_check(gm.animator.current_clip == chop, "windup plays the attack clip (%s)" % gm.animator.current_clip)
	var pos_early: float = gm.animation_player.current_animation_position
	g.set("_timer", 0.6)
	await _step(2)
	var pos_late: float = gm.animation_player.current_animation_position
	_check(pos_late > pos_early + 0.1 and gm.animation_player.speed_scale == 0.0, "windup pose is driven by windup progress (%.2f -> %.2f)" % [pos_early, pos_late])
	g.state = AshGrunt.State.ACTIVE
	await _step(2)
	_check(gm.animation_player.speed_scale > 0.0 and gm.animation_player.current_animation_position >= pos_late - 0.01, "strike plays on after the windup")
	g.state = AshGrunt.State.APPROACH

	# 4. Hit reaction, elite attack kinds, caster shot.
	g.get_node("HitReceiver").apply_damage({"damage": 1.0, "style_event": "light_1"})
	await _step(2)
	_check(gm.animator.current_clip == names["hit"], "hit plays the hit clip (%s)" % gm.animator.current_clip)
	var el := spawned["elite"] as AshElite
	el.setup(fake, null, 911, 30.0)
	el.global_position = Vector3(0, 0, 14)
	await _step(3)
	el.call("_begin_windup", "sweep")
	await _step(3)
	_check(em.animator.current_clip == AshEnemyAnimator.SPIN[0], "elite sweep plays the spin clip (%s)" % em.animator.current_clip)
	el.call("_end_attack")
	el.call("add_posture", 100.0)
	await _step(3)
	_check(el.is_broken() and em.animator.current_clip == AshEnemyAnimator.STAGGER_CLIP, "broken elite plays the stagger clip (%s)" % em.animator.current_clip)
	var ca := spawned["caster"] as AshCaster
	ca.setup(fake, null, 912, 30.0)
	ca.global_position = Vector3(0, 0, 10)
	await _step(2)
	ca.state = AshCaster.State.WINDUP
	ca.set("_timer", 0.3)
	await _step(2)
	var cm: AshEnemyModel = _models(ca)[0]
	_check(cm.animator.current_clip == cm.animator.rig_attack_spec("shoot")[0], "caster windup plays the spell clip (%s)" % cm.animator.current_clip)

	# 5. Death: the clip plays and the model dissolves with the enemy.
	g.get_node("HitReceiver").apply_damage({"damage": 9999.0, "style_event": "light_1"})
	await _step(12)
	_check(g.is_dead() and gm.animator.current_clip == names["death"], "dying grunt plays the death clip (%s)" % gm.animator.current_clip)
	var dissolve := float((gm.body_materials[0]["mat"] as ShaderMaterial).get_shader_parameter(&"dissolve"))
	var eye_dissolve := float(gm.eye_materials[0].get_shader_parameter(&"dissolve"))
	_check(dissolve > 0.1 and eye_dissolve > 0.1, "model body and eyes dissolve (%.2f / %.2f)" % [dissolve, eye_dissolve])
	for e in spawned.values():
		e.queue_free()
	await _step(3)

	# 5b. At the end of the windup every attack tag sits on its clip's strike frame, on both rig families.
	for row: Array in [["elite", ELITE, UAL], ["grunt", GRUNT, KAYKIT], ["caster", CASTER, KAYKIT], ["assassin", ASSASSIN, KAYKIT]]:
		var striker := _spawn(world, row[1], Vector3(30, 0, 30), null, 915) as Node3D
		await _step(2)
		var sm: AshEnemyModel = _models(striker)[0]
		sm.animator.set_physics_process(false)
		striker.set_physics_process(false)
		var tags: Array = (AshEnemyAnimator.RIGS[row[2]]["attacks"] as Dictionary).keys()
		if sm.clip_set == &"caster":
			tags = [&"shoot"]
		for tag: StringName in tags:
			var spec := sm.animator.rig_attack_spec(tag)
			sm.animator._attack_key = ""
			sm.animator._play_attack("windup", {"attack": tag, "progress": 1.0})
			var at := sm.animation_player.current_animation_position
			var want: float = float(spec[1]) * sm.animation_player.get_animation(spec[0]).length
			_check(sm.rig == row[2] and sm.animator.current_clip == spec[0] and absf(at - want) < 0.005, "%s %s ends its windup on the strike frame of %s (%.3f / %.3f s)" % [row[0], tag, spec[0], at, want])
		striker.queue_free()

	await _check_looks(world)
	_check_no_shields()
	_check_grunt_outlines()
	await _check_rest_colours(world)
	await _check_head_scale(world)
	await _check_pinned_look(world)
	await _check_surface_budget(world)

	# 5c. The other kinds build one outfitted model with every clip, and Varkhan's surrender kneel really poses him.
	var extras := {
		"shield": "res://game/campaign/veyr/logic/shield.tscn", "hammer": "res://game/campaign/veyr/logic/heavy.tscn",
		"varkhan": "res://game/campaign/veyr/logic/boss.tscn", "assassin": "res://game/enemy/assassin/assassin.tscn",
	}
	for kind: String in extras:
		var node := (load(extras[kind]) as PackedScene).instantiate() as Node3D
		world.add_child(node)
		await _step(2)
		var m: AshEnemyModel = node as AshEnemyModel if node is AshEnemyModel else _models(node)[0]
		var missing: Array[String] = []
		for clip in AshEnemyAnimator.enemy_clips(m.clip_set, m.rig):
			if not m.animation_player.has_animation(clip):
				missing.append(clip)
		var rig := KAYKIT if kind == "assassin" else UAL
		_check(missing.is_empty() and m.rig == rig and m.skeleton.find_bone(AshEnemyAnimator.RIGS[rig]["main_bone"]) >= 0 and not m.eye_materials.is_empty(), "%s has its rig, eyes and clips %s" % [kind, str(missing)])
		if kind == "varkhan":
			node.process_mode = Node.PROCESS_MODE_DISABLED
			var subdual := load("res://game/campaign/veyr/subdual.gd") as GDScript
			var clip: String = subdual.get_script_constant_map()["KNEEL_CLIP"]
			_check(m.animation_player.has_animation(clip), "Varkhan has the kneel clip")
			var heights: Array = []
			m.animation_player.play(clip)
			for time in [0.0, m.animation_player.get_animation(clip).length]:
				m.animation_player.seek(time, true)
				var bones := {}
				for bone in ["pelvis", "calf_l", "calf_r", "foot_l", "foot_r"]:
					bones[bone] = (m.skeleton.global_transform * m.skeleton.get_bone_global_pose(m.skeleton.find_bone(bone))).origin.y - node.global_position.y
				heights.append(bones)
			var down: Dictionary = heights[1]
			_check(down["pelvis"] < float(heights[0]["pelvis"]) * 0.75, "kneel lowers the hips (%.2f -> %.2f m)" % [heights[0]["pelvis"], down["pelvis"]])
			var lowest: float = down.values().min()
			_check(minf(down["calf_l"], down["calf_r"]) < 0.5 and lowest > -0.1, "one knee is down and nothing is through the floor (knees %.2f / %.2f, lowest %.2f)" % [down["calf_l"], down["calf_r"], lowest])
			_check(minf(down["foot_l"], down["foot_r"]) < 0.3, "the front sole reaches the floor (feet %.2f / %.2f)" % [down["foot_l"], down["foot_r"]])
		if kind == "assassin":
			_check(m.clip_set == &"assassin" and m.scene_file_path.ends_with("assassin_model.tscn"), "the real assassin wears its own model (%s)" % m.scene_file_path)
			node.set_physics_process(false)
			m.animator.set_physics_process(false)
			var tag: String = (node.call("presentation_info") as Dictionary).get("attack", "")
			tag = tag if not tag.is_empty() else String(node.call("_attack_tag"))
			m.animator._play_attack("windup", {"attack": tag, "progress": 1.0})
			var spec := m.animator.rig_attack_spec(tag)
			var at := m.animation_player.current_animation_position
			var want: float = float(spec[1]) * m.animation_player.get_animation(spec[0]).length
			_check(m.animator.current_clip == spec[0] and absf(at - want) < 0.005, "assassin %s ends its windup on its slash's strike frame (%.3f / %.3f s)" % [tag, at, want])
		node.queue_free()
	await _step(3)

	# 6. Pool: park / unpark / reuse keeps one model, resets pose and materials, and does not leak nodes.
	var pool := AshEnemyPool.new(world)
	for scene in [GRUNT, ELITE, CASTER, ASSASSIN]:
		pool.prewarm(scene, 1)
		var first: Node3D = pool.acquire(scene)
		var nodes0 := first.find_children("*", "", true, false).size()
		var meshes0 := _meshes(first)
		first.call("unpark", Vector3(18, 0, 18))
		first.call("setup", null, null, 920, 30.0)
		var m: AshEnemyModel = _models(first)[0]
		var all0: int = first._all_mats.size()
		var look0 := m.look
		var idle := m.animation_player.get_animation(SkeletalAnimator.IDLE)
		var driven_positions: Dictionary = {}
		for track in idle.get_track_count():
			if idle.track_is_enabled(track) and idle.track_get_type(track) == Animation.TYPE_POSITION_3D:
				driven_positions[String(idle.track_get_path(track).get_subname(0))] = true
		await _step(10)
		for cycle in 3:
			first.get_node("HitReceiver").apply_damage({"damage": 99999.0, "style_event": "light_1"})
			await _step(70)
			_check(pool.is_pooled(first) and not first.visible, "%s parked after death (cycle %d)" % [first.name, cycle])
			# Runtime pose modifiers, attachments or art tweaks may leave an unkeyed bone channel edited.
			var original_positions: Dictionary = {}
			var overrides: Dictionary = {}
			for bone in m.skeleton.get_bone_count():
				if not driven_positions.has(m.skeleton.get_bone_name(bone)):
					original_positions[bone] = m.skeleton.get_bone_pose_position(bone)
					var edited: Vector3 = original_positions[bone] + Vector3(0.12, 0.01 * (bone + 1), -0.17)
					m.skeleton.set_bone_pose_position(bone, edited)
					overrides[bone] = edited
			var again: Node3D = pool.acquire(scene)
			_check(again == first, "%s is handed out again" % first.name)
			var unkeyed_ok := not overrides.is_empty()
			for bone in overrides:
				if not m.skeleton.get_bone_pose_position(bone).is_equal_approx(overrides[bone]):
					unkeyed_ok = false
			_check(unkeyed_ok, "%s keeps all %d unkeyed position overrides (cycle %d)" % [first.name, overrides.size(), cycle])
			# Compare the same-tick reset with the authoritative animation sample, before any deferred update.
			var reset_pose: Array[Transform3D] = []
			for bone in m.skeleton.get_bone_count():
				reset_pose.append(m.skeleton.get_bone_pose(bone))
			var reset_clock_ok := is_zero_approx(m.animation_player.current_animation_position)
			m.animation_player.seek(0.0, true)
			var pose_ok := reset_clock_ok
			for bone in reset_pose.size():
				if not m.skeleton.get_bone_pose(bone).is_equal_approx(reset_pose[bone]):
					pose_ok = false
					break
			_check(pose_ok, "%s immediate Idle frame-zero bone pose and clock (cycle %d)" % [first.name, cycle])
			for bone in original_positions:
				m.skeleton.set_bone_pose_position(bone, original_positions[bone])
			again.call("unpark", Vector3(18, 0, 18))
			again.call("setup", null, null, 921 + cycle, 30.0)
			await _step(4)
			_check(_models(again).size() == 1 and m.visual.get_child_count() == 1 and m.look == look0, "%s still has exactly one model in the same look after reuse" % first.name)
			_check(m.animator.current_clip == SkeletalAnimator.IDLE, "%s reuse starts in the idle pose (%s)" % [first.name, m.animator.current_clip])
			var clean := true
			for mat in again._all_mats:
				if float((mat as ShaderMaterial).get_shader_parameter(&"dissolve")) != 0.0:
					clean = false
			_check(clean and again._all_mats.size() == all0, "%s materials undissolved, list unchanged (%d)" % [first.name, all0])
			_check(again.find_children("*", "", true, false).size() == nodes0 and _meshes(again) == meshes0, "%s node count flat after reuse (%d)" % [first.name, nodes0])
		first.get_node("HitReceiver").apply_damage({"damage": 99999.0, "style_event": "light_1"})
		await _step(70)
	print("enemy_model_smoke failed:%d" % _fail)
	quit(1 if _fail > 0 else 0)
