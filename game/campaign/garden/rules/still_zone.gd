class_name AshGardenStillZone
extends Node3D
## One still zone, centred on the floor. WARN (rim only) -> ACTIVE (holds, slows) -> CRACK (held shots blink) -> gone.
## Garden arrows ask it as they fly; other projectiles (the Ash Caster's bolt) are stopped here, before their own
## physics step, by switching that step off, which keeps their heading and life. It touches only those projectiles and
## the enemies its provider names: never Kane.

signal phase_changed(phase: Phase)
signal finished

enum Phase { WARN, ACTIVE, CRACK, DONE }

const GROUP := &"garden_still_zones"
const HELD_META := &"garden_held"
const HEIGHT_BAND_M := 3.0

var def: AshGardenZoneDef
var auto_step := true
var phase := Phase.WARN
var age_ticks := 0.0
## Unit direction of the way out from the centre (only drawn and queried; see in_gap).
var gap_direction := Vector3.RIGHT
## -1 mirrors the slide of the way out.
var sweep_sign := 1.0
var _gap_from := Vector3.RIGHT
## () -> Array of enemies to slow. Unset: nobody is slowed.
var enemy_provider := Callable()
## () -> Array of projectiles that do not ask for themselves. Default: caster bolts beside this zone.
var projectile_provider := Callable()
var _seen: Dictionary = {}
var _arrows: Array[AshGardenArrow] = []
var _bolts: Array[Node3D] = []
var _slowed: Dictionary = {}
var _source := &""
## Turns with the way out; holds the three looks of the rim.
var _spin: Node3D
var _solid: Node3D
var _forming: Node3D
var _drawn: Array[Node3D] = []
var _shards: Node3D
var _tint: MeshInstance3D
var _show_allied_field := false
var _quiet_rim: bool = false
var _mats: Array[StandardMaterial3D] = []
var _alphas: Array[float] = []

static func spawn(parent: Node, p_def: AshGardenZoneDef, center: Vector3, gap_dir := Vector3.RIGHT, p_sweep_sign := 1.0, show_allied_field := false) -> AshGardenStillZone:
	var zone := AshGardenStillZone.new()
	zone.name = "StillZone"
	zone.def = p_def
	zone.gap_direction = AshGardenShape.flat_dir(gap_dir)
	zone._gap_from = zone.gap_direction
	zone.sweep_sign = p_sweep_sign
	zone._show_allied_field = show_allied_field
	parent.add_child(zone)
	zone.global_position = center
	zone.reset_physics_interpolation()
	return zone

## For turn counting and targeting: is this projectile hanging (harmless)?
static func is_held(projectile: Node) -> bool:
	if projectile is AshGardenArrow:
		return (projectile as AshGardenArrow).is_held()
	return projectile.has_meta(HELD_META)

func _ready() -> void:
	add_to_group(GROUP)
	_source = StringName("garden_zone_%d" % get_instance_id())
	process_physics_priority = -10  # ahead of the projectiles it stops
	if _show_allied_field:
		_build_look()
		phase_changed.connect(_show_rim_phase)
		_show_rim_phase(phase)
		AshZoneFx.dress(self, def.radius_m)
	_refresh_look()

func contains(point: Vector3) -> bool:
	return AshGardenShape.flat(point - global_position).length() <= def.radius_m

## Is `point` in the direction of the way out?
func in_gap(point: Vector3) -> bool:
	if def.gap_degrees <= 0.0:
		return false
	var to := AshGardenShape.flat(point - global_position)
	return to.length() > 0.001 and absf(AshGardenShape.flat(gap_direction).angle_to(to)) <= deg_to_rad(def.gap_degrees * 0.5)

func catches() -> bool:
	return phase == Phase.ACTIVE

func held_count() -> int:
	_prune()
	return _arrows.size() + _bolts.size()

## Swept rim test for one step of a projectile. Returns the fraction of the step at which it stops on the rim, or -1.
## The caller moves there and hangs; a shot past `max_held` is snuffed there. One zone takes a projectile only once.
func catch_projectile(projectile: Node3D, from: Vector3, to: Vector3) -> float:
	if not catches() or _seen.has(projectile.get_instance_id()) or absf(from.y - global_position.y) > HEIGHT_BAND_M:
		return -1.0
	var t := AshGardenShape.first_circle_crossing(AshGardenShape.flat(from), AshGardenShape.flat(to),
		AshGardenShape.flat(global_position), def.radius_m)
	if t < 0.0:
		return -1.0
	_seen[projectile.get_instance_id()] = true
	var full := held_count() >= def.max_held
	if projectile is AshGardenArrow:
		if full:
			(projectile as AshGardenArrow).clear.call_deferred("snuffed")
		else:
			_arrows.append(projectile as AshGardenArrow)
	elif full:
		projectile.queue_free()
	else:
		_bolts.append(projectile)
		projectile.set_meta(HELD_META, true)
		projectile.set_physics_process(false)
	return t

## Break now: held shots still get their full blink.
func cancel() -> void:
	if phase == Phase.WARN or phase == Phase.ACTIVE:
		age_ticks = def.warn_ticks + def.active_ticks
		_enter(Phase.CRACK)

## Remove at once, taking the held shots with it (a gate or a reset): nothing comes back unannounced.
func clear() -> void:
	_prune()
	for arrow in _arrows:
		arrow.clear()
	for bolt in _bolts:
		bolt.queue_free()
	_arrows.clear()
	_bolts.clear()
	_finish()

func _physics_process(delta: float) -> void:
	if auto_step:
		step(delta)

func step(delta: float) -> void:
	if phase == Phase.DONE:
		return
	age_ticks += AshGardenClock.ticks(delta)
	if phase == Phase.WARN and AshGardenClock.reached(age_ticks, def.warn_ticks):
		_enter(Phase.ACTIVE)
	elif phase == Phase.ACTIVE and AshGardenClock.reached(age_ticks, def.warn_ticks + def.active_ticks):
		_enter(Phase.CRACK)
	elif phase == Phase.CRACK and AshGardenClock.reached(age_ticks, def.warn_ticks + def.active_ticks + def.crack_ticks):
		_finish()
		return
	if phase == Phase.ACTIVE:
		_stop_bolts(delta)
	if phase != Phase.WARN:
		_slow_enemies()
	_refresh_look()

func _enter(next: Phase) -> void:
	phase = next
	if next == Phase.CRACK:
		_prune()
		if def.drop_held_at_crack:
			_drop_held()
		else:
			for arrow in _arrows:
				arrow.release_after(def.crack_ticks)
	phase_changed.emit(next)
	_refresh_look()

func _drop_held() -> void:
	for arrow in _arrows:
		arrow.clear()
	for bolt in _bolts:
		bolt.queue_free()
	_arrows.clear()
	_bolts.clear()

func _finish() -> void:
	if phase == Phase.DONE:
		return
	phase = Phase.DONE
	_release_all()
	remove_from_group(GROUP)
	hide()
	phase_changed.emit(phase)
	finished.emit()
	queue_free()

## Freed without finishing (its owner or the room went away): what hangs in it would hang for ever, so it is removed.
func _exit_tree() -> void:
	if phase != Phase.DONE:
		_prune()
		for arrow in _arrows:
			arrow.clear()
	_release_all()

func _release_all() -> void:
	_prune()
	for bolt in _bolts:
		bolt.remove_meta(HELD_META)
		bolt.visible = true
		bolt.set_physics_process(true)
	_bolts.clear()
	_arrows.clear()
	for enemy: Variant in _slowed.keys():
		_unslow(enemy)

func _prune() -> void:
	_arrows = _arrows.filter(func(a: Variant) -> bool: return is_instance_valid(a) and (a as AshGardenArrow).is_held())
	_bolts = _bolts.filter(func(b: Variant) -> bool: return is_instance_valid(b) and not (b as Node).is_queued_for_deletion())

func _default_projectiles() -> Array:
	return get_parent().get_children().filter(func(c: Node) -> bool: return c is AshCasterBolt and not c.is_queued_for_deletion())

func _stop_bolts(delta: float) -> void:
	var projectiles: Array = projectile_provider.call() if projectile_provider.is_valid() else _default_projectiles()
	for bolt: Node3D in projectiles:
		var velocity: Variant = bolt.get("velocity")
		if not velocity is Vector3:
			continue
		var from := bolt.global_position
		var to := from + (velocity as Vector3) * delta
		var t := catch_projectile(bolt, from, to)
		if t >= 0.0:
			bolt.global_position = from.lerp(to, t)
			bolt.reset_physics_interpolation()

func _slow_enemies() -> void:
	var inside: Dictionary = {}
	if enemy_provider.is_valid():
		for enemy: Variant in enemy_provider.call():
			if is_instance_valid(enemy) and enemy is Node3D and not (enemy as Node).has_method("receive_enemy_attack") \
					and contains((enemy as Node3D).global_position):
				inside[enemy] = true
				_slow(enemy)
	for enemy: Variant in _slowed.keys():
		if not inside.has(enemy):
			_unslow(enemy)

## EnemyStatus slows walking and windups alike, is keyed by source (so nothing has to be restored by hand) and is
## emptied when a pooled body is reused. A body without one is left alone.
func _slow(enemy: Node) -> void:
	var status: Variant = enemy.get("status")
	if status is EnemyStatus:
		(status as EnemyStatus).set_external_slow(_source, def.enemy_speed_scale)
		_slowed[enemy] = true

func _unslow(enemy: Variant) -> void:
	if is_instance_valid(enemy):
		var status: Variant = (enemy as Node).get("status")
		if status is EnemyStatus:
			(status as EnemyStatus).clear_external_slow(_source)
	_slowed.erase(enemy)

# ---- presentation ------------------------------------------------------------

func _build_look() -> void:
	var look: AshGardenTellLook = def.look if def.look != null else AshGardenShape.LOOK
	_quiet_rim = look.zone_quiet_rim
	var rim := def.radius_m - look.rim_red_width_m
	var inner := rim - look.rim_bright_width_m
	var half := def.gap_degrees * 0.5
	var gap := rad_to_deg(atan2(gap_direction.x, -gap_direction.z))
	var from := gap + half
	var span := 360.0 - def.gap_degrees
	var bands := [[inner, rim, look.rim_bright, 4], [rim, def.radius_m, look.rim_red, 5]]
	_tint = _part(AshGardenShape.band_mesh(0.0, inner, 0.0, 360.0), look.zone_tint, 0.015, 0)
	add_child(_tint)
	_spin = Node3D.new()
	add_child(_spin)
	_solid = Node3D.new()
	_spin.add_child(_solid)
	for spec: Array in bands:
		_solid.add_child(_part(AshGardenShape.band_mesh(spec[0], spec[1], from, from + span), spec[2], 0.045, spec[3]))
	_build_forming(bands, from, span)
	_build_shards(bands, from, span)
	if def.gap_degrees > 0.0:
		_spin.add_child(_part(AshGardenShape.band_mesh(inner - 0.3, def.radius_m + 0.3, gap - half, gap + half), look.exit_gap, 0.05, 6))

## Draw dashes in order around the boundary. The original Garden encounter also has a faint guide.
func _build_forming(bands: Array, from: float, span: float) -> void:
	_forming = Node3D.new()
	_spin.add_child(_forming)
	if not _quiet_rim:
		var ghost: Color = (def.look if def.look != null else AshGardenShape.LOOK).rim_red
		_forming.add_child(_part(AshGardenShape.band_mesh(def.radius_m - 0.05, def.radius_m, from, from + span), Color(ghost, 0.55), 0.04, 3))
	var dashes := int(span / 12.0)
	var step := span / float(dashes)
	var per_group := 2
	for first in range(0, dashes, per_group):
		var group := Node3D.new()
		_forming.add_child(group)
		_drawn.append(group)
		for spec: Array in bands:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in range(first, mini(first + per_group, dashes)):
				AshGardenShape.add_band(st, spec[0], spec[1], from + step * i, from + step * i + step * 0.6)
			group.add_child(_part(st.commit(), spec[2], 0.045, spec[3]))

## Cracking: static pieces knocked slightly in and out of line.
func _build_shards(bands: Array, from: float, span: float) -> void:
	_shards = Node3D.new()
	_spin.add_child(_shards)
	var pieces := maxi(int(span / 24.0), 1)
	var step := span / float(pieces)
	var offsets: Array = [0.05, -0.05, 0.08, -0.08] if _quiet_rim else [0.24, -0.2, 0.06, -0.3]
	for spec: Array in bands:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in pieces:
			var push: float = offsets[i % offsets.size()]
			AshGardenShape.add_band(st, spec[0] + push, spec[1] + push, from + step * i + 2.5, from + step * (i + 1) - 2.5)
		_shards.add_child(_part(st.commit(), spec[2], 0.045, spec[3]))
	if _quiet_rim:
		return
	var fissures := SurfaceTool.new()
	fissures.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, pieces):
		var angle := from + step * i
		var at := def.radius_m + 0.15
		var turn := 0.0
		for bend: float in [3.5, -4.0, 2.5]:
			var next_at := at - (0.42 if i % 2 == 0 else 0.3)
			var half_width := 0.035
			var a := AshGardenShape.point_on(at, angle + turn)
			var b := AshGardenShape.point_on(next_at, angle + bend)
			var side := (b - a).cross(Vector3.UP).normalized() * half_width
			for v: Vector3 in [a + side, b + side, b - side, a + side, b - side, a - side]:
				fissures.add_vertex(v)
			at = next_at
			turn = bend
	_shards.add_child(_part(fissures.commit(), (def.look if def.look != null else AshGardenShape.LOOK).rim_bright, 0.047, 5))

func _part(mesh: Mesh, color: Color, height: float, priority: int) -> MeshInstance3D:
	var mat := AshGardenShape.material(color, priority)
	_mats.append(mat)
	_alphas.append(color.a)
	return AshGardenShape.instance(mesh, mat, height)

func _show_rim_phase(next: Phase) -> void:
	_solid.visible = next == Phase.ACTIVE
	_forming.visible = next == Phase.WARN
	_shards.visible = next == Phase.CRACK

## Keep the way out aligned with the swept gameplay gap and stop it at the crack.
func _refresh_look() -> void:
	var turn := deg_to_rad(def.gap_sweep_degrees * sweep_sign) * clampf(age_ticks / maxf(def.warn_ticks + def.active_ticks, 1.0), 0.0, 1.0)
	gap_direction = _gap_from.rotated(Vector3.UP, -turn)
	if not _show_allied_field:
		return
	_spin.rotation.y = -turn
	if _quiet_rim:
		_tint.visible = phase == Phase.ACTIVE and GameSettings.effects_level() > 0
	var strength := 1.0
	if phase == Phase.WARN:
		var progress := clampf(age_ticks / maxf(def.warn_ticks, 1.0), 0.0, 1.0)
		strength = lerpf(0.6, 1.0, progress)
		var shown: int = ceili(progress * _drawn.size())
		if _quiet_rim:
			shown = maxi(shown, 1)
		for i in _drawn.size():
			_drawn[i].visible = i < shown
	elif phase == Phase.CRACK:
		if _quiet_rim:
			var crack_age: float = age_ticks - def.warn_ticks - def.active_ticks
			strength = 1.0 - clampf(crack_age / maxf(def.crack_ticks, 1.0), 0.0, 1.0)
		elif fmod(age_ticks, 8.0) >= 4.0:
			strength = 0.45
	for i in _mats.size():
		_mats[i].albedo_color.a = _alphas[i] * strength
	for bolt in _bolts:
		if is_instance_valid(bolt):
			bolt.visible = phase != Phase.CRACK or fmod(age_ticks, 10.0) < 5.0
