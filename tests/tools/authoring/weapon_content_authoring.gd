extends SceneTree

# Authoring script for the three non-katana weapons. Regenerates every data file under
#   game/weapons/{gauntlets,twin_blades,chain_whip}/ (actions, clips, rig scenes, trail style, WeaponDef).
# Run: godot --headless --path . --script res://tests/tools/authoring/weapon_content_authoring.gd [-- gauntlets|twin_blades|chain_whip]
# Clip rows: [t, arm(yaw, elev, roll), forearm(yaw, elev), wrist(yaw, elev, roll), shoulder offset, lean, curve]
# (degrees, see game/player/weapon_presenter.gd). Left-arm rows use the same units; the left arm is a
# mirrored copy of the right arm hierarchy so the same pose reads symmetrically.

const PRESENTER := preload("res://game/player/weapon_presenter.gd")
const GLOW_SHADER := preload("res://game/vfx/weapons/weapon_glow.gdshader")
const AURA_SHADER := preload("res://game/vfx/weapons/weapon_aura.gdshader")
const SH := Vector3(0.28, 0.5, -0.05)
# The offhand mount sits on the left shoulder (Motor-local -0.28, 0.5, -0.05); rigs are authored relative to it.
const LSH := Vector3.ZERO
const MOUNT := Vector3(-0.28, 0.5, -0.05)
const ROOT := "res://game/weapons/"

var _only := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_only = args[0] if args.size() > 0 else ""
	if _only in ["", "gauntlets"]:
		_build_gauntlets()
	if _only in ["", "twin_blades"]:
		_build_twin()
	if _only in ["", "chain_whip"]:
		_build_whip()
	quit(0)

# ---- generic helpers --------------------------------------------------------------------------

func gmat(base: Color, rim: Color, energy := 1.4, hot := Color(1, 1, 1), hot_mix := 0.0, rim_power := 2.0, rim_strength := 0.9, flicker := 0.0, pulse := 0.1, phase := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GLOW_SHADER
	m.set_shader_parameter("base_color", base)
	m.set_shader_parameter("rim_color", rim)
	m.set_shader_parameter("hot_color", hot)
	m.set_shader_parameter("energy", energy)
	m.set_shader_parameter("hot_mix", hot_mix)
	m.set_shader_parameter("rim_power", rim_power)
	m.set_shader_parameter("rim_strength", rim_strength)
	m.set_shader_parameter("flicker", flicker)
	m.set_shader_parameter("pulse_amount", pulse)
	m.set_shader_parameter("phase", phase)
	return m

## core_soft >= 0 switches the aura to a soft glowing core (core_power sets its falloff); -1 leaves the shader default.
func amat(color: Color, energy := 1.5, base_alpha := 0.12, fresnel := 2.0, noise := 5.0, scroll := Vector2(0.0, -0.6), breakup := 0.6, seed_value := 0.0, core_soft := -1.0, core_power := 1.6) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = AURA_SHADER
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("energy", energy)
	m.set_shader_parameter("base_alpha", base_alpha)
	m.set_shader_parameter("fresnel_power", fresnel)
	m.set_shader_parameter("noise_scale", noise)
	m.set_shader_parameter("scroll", scroll)
	m.set_shader_parameter("breakup", breakup)
	m.set_shader_parameter("seed", seed_value)
	if core_soft >= 0.0:
		m.set_shader_parameter("core_soft", core_soft)
		m.set_shader_parameter("core_power", core_power)
	return m

func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m

func cone(radius: float, height: float, seg := 6) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = seg
	m.rings = 1
	return m

func cyl(radius: float, height: float, seg := 10) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = seg
	m.rings = 1
	return m

func sph(radius: float, seg := 12) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = seg
	m.rings = seg / 2
	return m

func mi(parent: Node, node_name: String, mesh: Mesh, pos: Vector3, rot_deg: Vector3, material: Material, scl := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = node_name
	n.mesh = mesh
	n.position = pos
	n.rotation_degrees = rot_deg
	n.scale = scl
	n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func n3(parent: Node, node_name: String, pos := Vector3.ZERO, rot_deg := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	n.position = pos
	n.rotation_degrees = rot_deg
	parent.add_child(n)
	return n

func marker(parent: Node, node_name: String, pos: Vector3) -> Marker3D:
	var m := Marker3D.new()
	m.name = node_name
	m.position = pos
	parent.add_child(m)
	return m

func particles(parent: Node, node_name: String, pos: Vector3, color: Color, size: float, amount: int, life: float, gravity: Vector3, vel: Vector2, extents: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = node_name
	p.position = pos
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 40.0
	p.gravity = gravity
	p.initial_velocity_min = vel.x
	p.initial_velocity_max = vel.y
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	var sm := sph(size, 6)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = color
	sm.material = mat
	p.mesh = sm
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p

func set_owner_rec(node: Node, owner_node: Node) -> void:
	for child in node.get_children():
		child.owner = owner_node
		set_owner_rec(child, owner_node)

func save_scene(root_node: Node, path: String) -> PackedScene:
	set_owner_rec(root_node, root_node)
	var packed := PackedScene.new()
	var err := packed.pack(root_node)
	if err != OK:
		push_error("pack failed %s %d" % [path, err])
	err = ResourceSaver.save(packed, path)
	print("saved %s error=%d" % [path, err])
	root_node.free()
	return load(path) as PackedScene

# ---- actions ----------------------------------------------------------------------------------

func linear_curve() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 0), 0.0, 1.0, Curve.TANGENT_LINEAR, Curve.TANGENT_LINEAR)
	c.add_point(Vector2(1, 1), 1.0, 0.0, Curve.TANGENT_LINEAR, Curve.TANGENT_LINEAR)
	return c

## spec keys: id, anim, su, ac, rc, windows, dmg, style, tags, hitstop, arc [samples, radius, min, max, half, kb, hitstun],
## follow, queue, cancels, move, whiff (cancelable), hcd (hit cancel delay), multi, launch
func act(dir: String, s: Dictionary) -> CombatAction:
	var a := CombatAction.new()
	a.action_id = StringName(s.id)
	a.animation_key = StringName(s.get("anim", String(s.id) + "_anim"))
	a.startup_seconds = s.su
	a.active_seconds = s.ac
	a.recovery_seconds = s.rc
	var windows: Array[Vector2] = []
	for w in s.get("windows", []):
		windows.append(w)
	a.hit_windows = windows
	var total: float = s.su + s.ac + s.rc
	var cap := total - 0.0005
	if s.has("queue"):
		var qv: Vector2 = s.queue
		var qa: Array[Vector2] = [Vector2(qv.x, minf(qv.y, cap))]
		a.queue_windows = qa
	var follow: Array[StringName] = []
	for f in s.get("follow", []):
		follow.append(StringName(f))
	a.follow_up_ids = follow
	var cancels: Array[Dictionary] = []
	for c in s.get("cancels", []):
		var cw: Vector2 = c[1]
		cancels.append({"destination_id": StringName(c[0]), "window": Vector2(cw.x, minf(cw.y, cap))})
	a.cancels = cancels
	var ta: Array[Vector2] = [Vector2(0.0, minf(0.05, total * 0.5))]
	a.turn_windows = ta
	a.max_correction_degrees = 15.0
	a.source_constraint = CombatAction.SourceConstraint.GROUND
	a.destination_constraint = CombatAction.DestinationConstraint.GROUND
	var arc: Array = s.get("arc", [])
	var kb := 0.0
	var stun := 0.0
	if not arc.is_empty():
		a.arc_angle_samples = int(arc[0])
		a.arc_distance_samples = int(s.get("ds", 3))
		a.arc_radius = float(arc[1])
		a.arc_min_distance = float(arc[2])
		a.arc_max_distance = float(arc[3])
		a.arc_half_angle_degrees = float(arc[4])
		a.contact_reach_m = float(s.get("contact", 0.0))
		kb = float(arc[5])
		stun = maxf(float(arc[6]), 0.0)
	a.payload = {
		&"damage": float(s.dmg),
		&"poise_damage": 0.0,
		&"hitstun_seconds": stun,
		&"knockback_speed_mps": kb,
		&"hitstop_seconds": float(s.get("hitstop", 0.05)),
		&"launch_velocity_mps": s.get("launch", Vector3.ZERO),
		&"style_event": StringName(s.style),
	}
	var tags: Array[StringName] = []
	for t in s.tags:
		tags.append(StringName(t))
	a.tags = tags
	if s.has("active_move"):
		a.active_move_factor = float(s.active_move)
	if s.has("move"):
		a.movement_distance_m = float(s.move)
		a.movement_curve = linear_curve()
	a.whiff_cancelable = bool(s.get("whiff", true))
	a.hit_cancel_delay = float(s.get("hcd", 0.05))
	if s.get("multi", false):
		a.multi_hit = true
		a.hit_reset_policy = CombatAction.HitResetPolicy.RESET_PER_WINDOW
	var path := "%s%s/actions/%s.tres" % [ROOT, dir, s.id]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("%s%s/actions" % [ROOT, dir]))
	ResourceSaver.save(a, path)
	return load(path) as CombatAction

# ---- clips ------------------------------------------------------------------------------------

func row(t: float, a: Vector3, f := Vector2.ZERO, w := Vector3.ZERO, off := Vector3.ZERO, lean := 0.0, curve := 1.0) -> Dictionary:
	return {"t": t, "a": a, "f": f, "w": w, "off": off, "lean": lean, "curve": curve}

func rest_of(rest: Dictionary, t: float, dy := 0.0, de := 0.0, lean := 0.0) -> Dictionary:
	return {"t": t, "a": (rest.a as Vector3) + Vector3(0.0, de, 0.0), "f": rest.f, "w": rest.w, "off": Vector3(0.0, dy, 0.0), "lean": float(rest.lean) + lean, "curve": 1.0}

## Adds the three arm tracks of one arm (right or mirrored left) under the given node paths.
func arm_tracks(anim: Animation, rows: Array, paths: Array, shoulder: Vector3, mirrored: bool, interp: int, looped: bool) -> void:
	# paths = [arm, forearm, wrist]
	var keys := {"arm_rot": [], "arm_pos": [], "fore_rot": [], "sword_rot": []}
	for r in rows:
		var pose := {"a": r.a, "f": r.f, "w": r.w, "p": SH + (r.off as Vector3), "lean": 0.0}
		var v: Dictionary = PRESENTER.to_values(pose)
		var pos: Vector3 = v.arm_pos
		if mirrored:
			var off: Vector3 = r.off
			pos = Vector3(shoulder.x - off.x, shoulder.y + off.y, shoulder.z + off.z)
		keys.arm_rot.append([r.t, v.arm_rot, r.curve])
		keys.arm_pos.append([r.t, pos, r.curve])
		keys.fore_rot.append([r.t, v.fore_rot, r.curve])
		keys.sword_rot.append([r.t, v.sword_rot, r.curve])
	var map := {"arm_rot": "%s:rotation" % paths[0], "arm_pos": "%s:position" % paths[0], "fore_rot": "%s:rotation" % paths[1], "sword_rot": "%s:rotation" % paths[2]}
	for k in map:
		prop_track(anim, map[k], keys[k], interp, looped)

func prop_track(anim: Animation, path: String, keys: Array, interp := 1, looped := false) -> void:
	var track := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(track, NodePath(path))
	anim.track_set_interpolation_type(track, interp)
	anim.track_set_interpolation_loop_wrap(track, looped)
	for k in keys:
		anim.track_insert_key(track, float(k[0]), k[1], float(k[2]) if k.size() > 2 else 1.0)

func vis_track(anim: Animation, path: String, keys: Array) -> void:
	var track := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(track, NodePath(path))
	anim.track_set_interpolation_type(track, Animation.INTERPOLATION_NEAREST)
	anim.value_track_set_update_mode(track, Animation.UPDATE_DISCRETE)
	for k in keys:
		anim.track_insert_key(track, float(k[0]), k[1])

## spec: length, loop, interp, r (rows), l (rows), lpaths, extras [[path, keys, interp?]], vis [[path, keys]]
func build_clip(name: String, spec: Dictionary, lpaths: Array) -> Animation:
	var anim := Animation.new()
	anim.resource_name = name
	anim.length = float(spec.length)
	var looped := bool(spec.get("loop", false))
	if looped:
		anim.loop_mode = Animation.LOOP_LINEAR
	var interp: int = int(spec.get("interp", 1))
	var rows: Array = spec.r
	arm_tracks(anim, rows, ["Motor/ArmRig", "Motor/ArmRig/Forearm", "Motor/ArmRig/Forearm/Sword"], SH, false, interp, looped)
	var lean_keys: Array = []
	var swing_keys: Array = []
	for r in rows:
		lean_keys.append([r.t, Vector3(deg_to_rad(float(r.lean)), 0.0, 0.0), r.curve])
		var a: Vector3 = r.a
		swing_keys.append([r.t, Vector3(0.0, 0.0, deg_to_rad(a.x * 0.1 + a.y)), 1.0])
	prop_track(anim, "Motor/MeshInstance3D:rotation", lean_keys, interp, looped)
	prop_track(anim, "Motor/SwingMarker:rotation", swing_keys, 1, looped)
	if spec.has("l") and not lpaths.is_empty():
		arm_tracks(anim, spec.l, lpaths, LSH, true, interp, looped)
	for e in spec.get("extras", []):
		prop_track(anim, e[0], e[1], int(e[2]) if e.size() > 2 else interp, looped)
	for v in spec.get("vis", []):
		vis_track(anim, v[0], v[1])
	return anim

func save_library(clips: Dictionary, lpaths: Array, path: String) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	for name in clips:
		lib.add_animation(StringName(name), build_clip(name, clips[name], lpaths))
	var err := ResourceSaver.save(lib, path)
	print("saved %s error=%d clips=%d" % [path, err, clips.size()])
	return load(path) as AnimationLibrary

func finish_def(dir: String, d: WeaponDef, trail: WeaponTrailStyle) -> void:
	var tpath := "%s%s/%s_trail.tres" % [ROOT, dir, dir]
	ResourceSaver.save(trail, tpath)
	d.trail = load(tpath) as WeaponTrailStyle
	var path := "%s%s/%s.tres" % [ROOT, dir, dir]
	var err := ResourceSaver.save(d, path)
	print("saved %s error=%d" % [path, err])

func sn(values: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for v in values:
		out.append(StringName(v))
	return out

## Heavies (and the grapple) open into `opener` from 0.1 s into their recovery, so none of them is a dead end.
func open_heavies(specs: Array, opener: String) -> void:
	for s in specs:
		if "heavy" in s.tags or "grapple" in s.tags:
			var active_end: float = float(s.su) + float(s.ac)
			s["queue"] = Vector2(active_end + 0.1, active_end + float(s.rc) - 0.0005)
			s["follow"] = [opener]

func reach_of(specs: Array) -> Dictionary:
	var out := {}
	for s in specs:
		var arc: Array = s.get("arc", [])
		if not arc.is_empty():
			out[StringName(s.id)] = arc.duplicate()
	return out

# ==============================================================================================
# GAUNTLETS: Radiant Fists
# ==============================================================================================

const G_BASE := Color(0.96, 0.68, 0.22)
const G_RIM := Color(1.0, 0.92, 0.65)
const G_HOT := Color(1.0, 1.0, 1.0)
const G_EMBER := Color(1.0, 0.42, 0.08)
const G_DARK := Color(0.2, 0.2, 0.26)

func fist_assembly(parent: Node3D, tag: String) -> void:
	var body := gmat(Color(1.0, 0.9, 0.6), Color(1.0, 0.48, 0.12), 1.25, G_HOT, 0.0, 1.7, 1.0)
	var plate := gmat(Color(1.0, 0.88, 0.6), Color(1.0, 0.55, 0.18), 1.1, G_HOT, 0.0, 2.2, 0.7)
	var hot := gmat(Color(1.0, 0.96, 0.82), Color(1.0, 0.62, 0.22), 1.6, G_HOT, 0.5, 1.8, 1.0, 0.0, 0.2)
	var ember := gmat(G_EMBER, Color(1.0, 0.8, 0.4), 2.2, G_HOT, 0.0, 1.5, 0.8, 0.2, 0.15)
	mi(parent, "Vambrace", box(Vector3(0.46, 0.22, 0.22)), Vector3(-0.2, 0, 0), Vector3.ZERO, body)
	mi(parent, "VambraceTrim", box(Vector3(0.44, 0.05, 0.235)), Vector3(-0.2, 0.0, 0), Vector3.ZERO, ember)
	mi(parent, "Cuff", box(Vector3(0.09, 0.3, 0.3)), Vector3(0.04, 0, 0), Vector3.ZERO, plate)
	mi(parent, "Fist", box(Vector3(0.36, 0.34, 0.36)), Vector3(0.26, 0, 0), Vector3.ZERO, body)
	mi(parent, "Knuckles", box(Vector3(0.14, 0.32, 0.38)), Vector3(0.46, 0, 0), Vector3.ZERO, hot)
	for i in 3:
		mi(parent, "Spike%d" % i, cone(0.055, 0.2), Vector3(0.62, 0.0, (float(i) - 1.0) * 0.12), Vector3(0, 0, -90), ember)
	mi(parent, "WingL", box(Vector3(0.34, 0.025, 0.17)), Vector3(-0.12, 0.0, -0.22), Vector3(0, -22, 0), plate)
	mi(parent, "WingR", box(Vector3(0.34, 0.025, 0.17)), Vector3(-0.12, 0.0, 0.22), Vector3(0, 22, 0), plate)
	mi(parent, "Halo", sph(0.5), Vector3(0.3, 0, 0), Vector3.ZERO, amat(Color(1.0, 0.85, 0.45), 0.42, 0.0, 3.0, 3.0, Vector2(0.2, -0.3), 0.3, 0.0, 1.0, 2.6))
	marker(parent, "TrailBase", Vector3(0.05, 0, 0))
	marker(parent, "TrailTip", Vector3(0.66, 0, 0))

func greave_assembly(root: Node3D, side: String, x: float) -> void:
	var body := gmat(Color(1.0, 0.9, 0.6), Color(1.0, 0.48, 0.12), 1.25, G_HOT, 0.0, 1.7, 1.0)
	var hot := gmat(Color(1.0, 0.96, 0.82), Color(1.0, 0.62, 0.22), 1.6, G_HOT, 0.5, 1.8, 1.0, 0.0, 0.2)
	var ember := gmat(G_EMBER, Color(1.0, 0.8, 0.4), 2.0, G_HOT, 0.0, 1.5, 0.8, 0.2, 0.15)
	var pivot := n3(root, "Greave" + side, Vector3(x, -0.45, 0.0) - MOUNT)
	mi(pivot, "Shin", box(Vector3(0.22, 0.34, 0.24)), Vector3(0, -0.24, 0), Vector3.ZERO, body)
	mi(pivot, "ShinTrim", box(Vector3(0.235, 0.05, 0.255)), Vector3(0, -0.12, 0), Vector3.ZERO, ember)
	mi(pivot, "Knee", box(Vector3(0.2, 0.12, 0.26)), Vector3(0, -0.04, -0.02), Vector3.ZERO, hot)
	mi(pivot, "Boot", box(Vector3(0.24, 0.14, 0.4)), Vector3(0, -0.4, -0.07), Vector3.ZERO, hot)
	mi(pivot, "ToeSpike", cone(0.06, 0.2), Vector3(0, -0.4, -0.34), Vector3(-90, 0, 0), ember)
	mi(pivot, "FootGlow", cyl(0.3, 0.02, 14), Vector3(0, -0.43, -0.06), Vector3.ZERO, amat(Color(1.0, 0.85, 0.45), 0.74, 0.0, 0.6, 2.0, Vector2(0.1, 0.1), 0.3, 0.0, 1.0, 2.6))
	mi(pivot, "GreaveHalo", sph(0.32), Vector3(0, -0.3, -0.04), Vector3.ZERO, amat(Color(1.0, 0.85, 0.45), 0.42, 0.0, 3.0, 3.0, Vector2(0.2, -0.3), 0.3, 0.0, 1.0, 2.6))

func leg(side: String, keys: Array) -> Array:
	var base := "Motor/OffhandMount/GauntletRig/Greave" + side
	var x := 0.13 if side == "R" else -0.13
	var base_pos := Vector3(x, -0.45, 0.0) - MOUNT
	var rot := []
	var scl := []
	var pos := []
	for k in keys:
		var curve: float = k[4] if k.size() > 4 else 1.0
		rot.append([k[0], Vector3(k[1], 0.0, 0.0), curve])
		scl.append([k[0], Vector3(1.0, 1.0 + 1.1 * float(k[2]), 1.0), curve])
		pos.append([k[0], base_pos + Vector3(0.0, 0.0, k[3]), curve])
	return [[base + ":rotation", rot], [base + ":scale", scl], [base + ":position", pos]]

func _build_gauntlets() -> void:
	var dir := "gauntlets"
	# rig (right fist under Sword)
	var rig := Node3D.new()
	rig.name = "GauntletRig"
	rig.set_script(load("res://game/weapons/gauntlets/gauntlet_rig.gd"))
	fist_assembly(rig, "R")
	rig.set("trail_base", NodePath("TrailBase"))
	rig.set("trail_tip", NodePath("TrailTip"))
	var rig_scene := save_scene(rig, ROOT + dir + "/gauntlet_rig.tscn")
	# offhand rig (left arm + fist, both greaves) under Motor/OffhandMount, mount at Motor origin
	var off := Node3D.new()
	off.name = "GauntletRig"
	off.set_script(load("res://game/weapons/gauntlets/gauntlet_rig.gd"))
	var larm := n3(off, "LArm", LSH)
	larm.scale = Vector3(-1, 1, 1)
	var dark := gmat(G_DARK, Color(1.0, 0.8, 0.5), 0.9, G_HOT, 0.0, 2.2, 0.8)
	mi(larm, "UpperArm", box(Vector3(0.38, 0.15, 0.15)), Vector3(0.19, 0, 0), Vector3.ZERO, dark)
	var lfore := n3(larm, "LFore", Vector3(0.38, 0, 0))
	mi(lfore, "Mesh", box(Vector3(0.36, 0.13, 0.13)), Vector3(0.18, 0, 0), Vector3.ZERO, dark)
	var lhand := n3(lfore, "LHand", Vector3(0.4, 0, 0))
	fist_assembly(lhand, "L")
	lhand.get_node("TrailBase").free()
	lhand.get_node("TrailTip").free()
	greave_assembly(off, "L", -0.13)
	greave_assembly(off, "R", 0.13)
	var off_scene := save_scene(off, ROOT + dir + "/gauntlet_offhand_rig.tscn")
	# poses
	var rest := {"a": Vector3(76, -34, 0), "f": Vector2(0, 108), "w": Vector3.ZERO, "p": SH, "lean": 0.0}
	var guard := {"a": Vector3(82, -24, 0), "f": Vector2(0, 116), "w": Vector3.ZERO, "p": SH + Vector3(0, 0.02, -0.05), "lean": 4.0}
	var clips := gauntlet_clips(rest)
	var lib := save_library(clips, ["Motor/OffhandMount/GauntletRig/LArm", "Motor/OffhandMount/GauntletRig/LArm/LFore", "Motor/OffhandMount/GauntletRig/LArm/LFore/LHand"], ROOT + dir + "/gauntlets_animations.tres")
	# actions
	var specs := gauntlet_specs()
	var actions: Array[CombatAction] = []
	for s in specs:
		actions.append(act(dir, s))
	var d := WeaponDef.new()
	d.id = &"gauntlets"
	d.launcher_pose = &"high_kick"
	d.air_dive_pitch_degrees = 45.0 # the air Heavy is a diagonal dive kick; swords cleave straight down (90)
	d.display_name = "Radiant Fists"
	d.epithet = "Hands of the Last Sun"
	d.lore = "Forged from the gilded gloves of a martyred paladin, they still burn with a dying radiance. Each blow is a prayer thrown hard enough to break stone."
	d.element = &"light"
	d.actions = actions
	d.animation_library = lib
	d.opener_id = &"gauntlets_light_1"
	d.neutral_heavy_id = &"gauntlets_heavy_charge"
	d.dash_action_id = &"gauntlets_dash_attack"
	d.light_chain = sn([&"gauntlets_light_1", &"gauntlets_light_2", &"gauntlets_light_3", &"gauntlets_light_4"])
	d.heavy_by_step = sn([])
	d.reach_profiles = reach_of(specs)
	d.charge_action_id = &"gauntlets_heavy_charge"
	d.charge_release_ids = sn([&"gauntlets_heavy_rise", &"gauntlets_heavy_rise_2", &"gauntlets_heavy_dive"])
	d.charge_level_ticks = PackedInt32Array([0, 30, 60])
	d.issen_true_payload = {"damage": 50.0, "posture": 45.0, "style_event": "issen_true"}
	d.issen_deflect_payload = {"damage": 30.0, "posture": 45.0, "style_event": "issen_deflect"}
	d.issen_range_m = 2.5
	d.deflect_mode = &"counter_action"
	d.deflect_counter_action_id = &"gauntlets_counter"
	d.perfect_guard_ticks = 14
	d.guard_chip = 0.0
	d.guard_walk_factor = 0.45
	d.rig_scene = rig_scene
	d.offhand_rig_scene = off_scene
	d.pose_overrides = {"rest": rest, "guard": guard}
	d.guard_pose = {"main": Vector3(-0.3, 0.8, 0.5), "off": Vector3(0.3, 0.8, 0.5)} # fists up, forearms crossed
	d.body_light_clips = [&"jab", &"cross"]
	d.body_heavy_clip = &"cast"
	d.status_profiles = {
		"gauntlets_light_1_hit": {"posture_gain": 10.0},
		"gauntlets_light_2_hit": {"posture_gain": 10.0},
		"gauntlets_light_3_hit": {"posture_gain": 10.0},
		"gauntlets_light_finish_hit": {"posture_gain": 18.0},
		"gauntlets_heavy_rise_hit": {"posture_gain": 20.0},
		"gauntlets_heavy_rise_2_hit": {"posture_gain": 35.0},
		"gauntlets_heavy_dive_hit": {"posture_gain": 55.0},
		"gauntlets_dash_attack_hit": {"posture_gain": 15.0},
		"gauntlets_heavy_counter_hit": {"posture_gain": 45.0},
		"gauntlets_chain_uppercut_heavy_hit": {"posture_gain": 22.0},
		"gauntlets_chain_axe_kick_heavy_hit": {"posture_gain": 40.0},
	}
	var trail := WeaponTrailStyle.new()
	trail.color_light = Color(1.0, 0.92, 0.6)
	trail.color_heavy = Color(1.0, 0.55, 0.15)
	trail.color_dash = Color(1.0, 1.0, 0.85)
	trail.width_inner = 0.2
	trail.fade_s = 0.1
	trail.secondary = false
	finish_def(dir, d, trail)

func gauntlet_specs() -> Array:
	var tl := PackedFloat32Array()
	var s := []
	# light chain: 4 hits, 0.06 s startup. [samples, radius, min, max, half, knockback, hitstun]
	s.append({"id": "gauntlets_light_1", "su": 0.06, "ac": 0.07, "rc": 0.2, "windows": [Vector2(0.06, 0.13)], "dmg": 6.0, "style": "gauntlets_light_1_hit", "tags": ["light"], "hitstop": 0.04,
		"arc": [3, 0.4, 0.6, 1.4, 30.0, 2.0, 0.4], "queue": Vector2(0.06, 0.28), "follow": ["gauntlets_light_2"], "cancels": [["gauntlets_heavy_charge", Vector2(0.13, 0.33)]], "hcd": 0.04})
	s.append({"id": "gauntlets_light_2", "su": 0.06, "ac": 0.07, "rc": 0.2, "windows": [Vector2(0.06, 0.13)], "dmg": 6.0, "style": "gauntlets_light_2_hit", "tags": ["light"], "hitstop": 0.04,
		"arc": [5, 0.4, 0.6, 1.4, 50.0, 2.0, 0.4], "queue": Vector2(0.06, 0.28), "follow": ["gauntlets_light_3"], "cancels": [["gauntlets_chain_uppercut", Vector2(0.13, 0.33)]], "hcd": 0.04})
	s.append({"id": "gauntlets_light_3", "su": 0.09, "ac": 0.08, "rc": 0.26, "windows": [Vector2(0.09, 0.17)], "dmg": 8.0, "style": "gauntlets_light_3_hit", "tags": ["light"], "hitstop": 0.06,
		"arc": [5, 0.45, 0.6, 1.6, 35.0, 2.0, 0.45], "queue": Vector2(0.09, 0.36), "follow": ["gauntlets_light_4"], "cancels": [["gauntlets_chain_axe_kick", Vector2(0.17, 0.42)]], "hcd": 0.05})
	s.append({"id": "gauntlets_light_4", "su": 0.1, "ac": 0.08, "rc": 0.3, "windows": [Vector2(0.1, 0.18)], "dmg": 11.0, "style": "gauntlets_light_finish_hit", "tags": ["light", "finish"], "hitstop": 0.09,
		"arc": [5, 0.45, 0.7, 1.6, 40.0, 3.5, 0.5], "cancels": [["gauntlets_heavy_charge", Vector2(0.18, 0.48)]], "hcd": 0.06, "queue": Vector2(0.28, 0.4795), "follow": ["gauntlets_light_1"]})
	# chain skills: branch off the light chain with Heavy (H) at the cancel window of the named light
	# light_2 + H: rising combo uppercut (launcher). light_3 + H: axe kick (posture breaker).
	s.append({"id": "gauntlets_chain_uppercut", "su": 0.08, "ac": 0.12, "rc": 0.3, "windows": [Vector2(0.08, 0.2)], "dmg": 14.0, "style": "gauntlets_chain_uppercut_heavy_hit", "tags": ["heavy"], "hitstop": 0.13,
		"arc": [5, 0.5, 0.6, 1.6, 40.0, 2.0, 0.6], "launch": Vector3(0, 4.2, 0), "whiff": false, "hcd": 0.1})
	s.append({"id": "gauntlets_chain_axe_kick", "su": 0.14, "ac": 0.12, "rc": 0.34, "windows": [Vector2(0.14, 0.26)], "dmg": 24.0, "style": "gauntlets_chain_axe_kick_heavy_hit", "tags": ["heavy"], "hitstop": 0.13,
		"arc": [7, 0.55, 0.6, 1.7, 45.0, 5.0, 0.8], "whiff": false, "hcd": 0.1})
	# charge heavy: startup is the hold point (level 0), releases are separate actions
	s.append({"id": "gauntlets_heavy_charge", "su": 0.18, "ac": 0.05, "rc": 0.1, "dmg": 0.0, "style": "gauntlets_heavy_charge", "tags": ["charge"], "hitstop": 0.0, "whiff": true})
	s.append({"id": "gauntlets_heavy_rise", "su": 0.08, "ac": 0.12, "rc": 0.3, "windows": [Vector2(0.08, 0.2)], "dmg": 18.0, "style": "gauntlets_heavy_rise_hit", "tags": ["heavy"], "hitstop": 0.13,
		"arc": [5, 0.5, 0.6, 1.6, 40.0, 2.0, 0.6], "launch": Vector3(0, 4.0, 0), "whiff": false, "hcd": 0.1})
	s.append({"id": "gauntlets_heavy_rise_2", "su": 0.1, "ac": 0.14, "rc": 0.34, "windows": [Vector2(0.1, 0.24)], "dmg": 30.0, "style": "gauntlets_heavy_rise_2_hit", "tags": ["heavy"], "hitstop": 0.13,
		"arc": [7, 0.55, 0.6, 1.8, 55.0, 3.0, 0.7], "launch": Vector3(0, 5.5, 0), "whiff": false, "hcd": 0.1})
	s.append({"id": "gauntlets_heavy_dive", "su": 0.16, "ac": 0.16, "rc": 0.4, "windows": [Vector2(0.16, 0.32)], "dmg": 45.0, "style": "gauntlets_heavy_dive_hit", "tags": ["heavy"], "hitstop": 0.14,
		"arc": [7, 0.6, 0.5, 1.7, 50.0, 6.0, 0.8], "move": 2.0, "launch": Vector3(0, 2.0, 0), "whiff": false, "hcd": 0.12})
	s.append({"id": "gauntlets_dash_attack", "su": 0.08, "ac": 0.22, "rc": 0.25, "windows": [Vector2(0.08, 0.3)], "dmg": 16.0, "style": "gauntlets_dash_attack_hit", "tags": ["dash"], "hitstop": 0.08,
		"arc": [3, 0.5, 0.6, 1.8, 25.0, 4.5, -1.0], "queue": Vector2(0.3, 0.5), "follow": ["gauntlets_light_2"], "move": 2.6, "whiff": false, "hcd": 0.1})
	s.append({"id": "gauntlets_counter", "su": 0.05, "ac": 0.1, "rc": 0.3, "windows": [Vector2(0.05, 0.15)], "dmg": 20.0, "style": "gauntlets_heavy_counter_hit", "tags": ["heavy", "counter"], "hitstop": 0.14,
		"arc": [5, 0.5, 0.6, 1.9, 55.0, 5.0, 0.7], "whiff": false, "hcd": 0.1})
	open_heavies(s, "gauntlets_light_1")
	return s

# guard stance (both fists up). R rows [t, a, f, w, off, lean, curve]
func gauntlet_clips(rest: Dictionary) -> Dictionary:
	var gr: Dictionary = rest
	var lrest := gr
	var c := {}
	# idle / move (looping)
	c["idle_anim"] = {"length": 1.6, "loop": true, "interp": 2, "r": [rest_of(gr, 0.0), rest_of(gr, 0.8, 0.02, 3.0, 0.6), rest_of(gr, 1.6)], "l": [rest_of(lrest, 0.0), rest_of(lrest, 0.8, 0.02, 3.0, 0.6), rest_of(lrest, 1.6)],
		"extras": leg("R", [[0.0, 0.0, 0.0, 0.0], [0.8, 0.03, 0.0, 0.0], [1.6, 0.0, 0.0, 0.0]])}
	c["move_anim"] = {"length": 0.5, "loop": true, "interp": 2, "r": [rest_of(gr, 0.0, 0.0, -4.0, -4.0), rest_of(gr, 0.25, 0.04, 5.0, -4.0), rest_of(gr, 0.5, 0.0, -4.0, -4.0)], "l": [rest_of(lrest, 0.0, 0.04, 5.0, 0.0), rest_of(lrest, 0.25, 0.0, -4.0, 0.0), rest_of(lrest, 0.5, 0.04, 5.0, 0.0)],
		"extras": leg("R", [[0.0, 0.5, 0.0, 0.0], [0.25, -0.5, 0.0, 0.0], [0.5, 0.5, 0.0, 0.0]]) + leg("L", [[0.0, -0.5, 0.0, 0.0], [0.25, 0.5, 0.0, 0.0], [0.5, -0.5, 0.0, 0.0]])}
	var L := func(t: float): return rest_of(lrest, t)
	var R := func(t: float): return rest_of(gr, t)
	# light 1: left jab (0.33). The lead (left) fist snaps out.
	c["gauntlets_light_1_anim"] = {"length": 0.33, "r": [R.call(0.0), R.call(0.33)], "l": [L.call(0.0),
		row(0.04, Vector3(-10, -8, 0), Vector2(-75, 18), Vector3.ZERO, Vector3(0.05, 0, 0.08), 6.0, 0.6),
		row(0.09, Vector3(118, 2, 0), Vector2(-85, 8), Vector3.ZERO, Vector3(-0.05, 0, -0.22), -8.0, 1.0),
		row(0.15, Vector3(126, 2, 0), Vector2(-80, 8), Vector3.ZERO, Vector3(-0.05, 0, -0.22), -8.0, 0.5),
		L.call(0.33)]}
	# light 2: right cross (0.33). The rear (right) fist drives through with a hip turn.
	c["gauntlets_light_2_anim"] = {"length": 0.33, "r": [R.call(0.0),
		row(0.04, Vector3(52, -42, 0), Vector2(0, 118), Vector3.ZERO, Vector3(0, 0, 0.1), 8.0, 0.6),
		row(0.09, Vector3(92, 4, 0), Vector2(0, 3), Vector3.ZERO, Vector3(0, 0, -0.3), -14.0, 1.0),
		row(0.15, Vector3(94, 6, 0), Vector2(0, 5), Vector3.ZERO, Vector3(0, 0, -0.32), -14.0, 0.5),
		R.call(0.33)], "l": [L.call(0.0), L.call(0.33)]}
	# light 3: high kick (0.43). Right greave chambers then lifts to head height; fists stay up.
	c["gauntlets_light_3_anim"] = {"length": 0.43, "r": [R.call(0.0), row(0.07, Vector3(60, -35, 0), Vector2(0, 112), Vector3.ZERO, Vector3(0, 0, 0.1), 10.0, 0.6), row(0.17, Vector3(50, -50, 0), Vector2(0, 104), Vector3.ZERO, Vector3(0, 0, 0.05), 18.0), R.call(0.43)],
		"l": [L.call(0.0), row(0.07, Vector3(60, -35, 0), Vector2(0, 112), Vector3.ZERO, Vector3(0, 0, 0.1), 0.0, 0.6), L.call(0.43)],
		"extras": leg("R", [[0.0, 0.0, 0.0, 0.0], [0.06, 0.9, 0.4, -0.05, 0.6], [0.12, 2.0, 1.0, -0.22], [0.26, 1.95, 1.0, -0.22, 0.5], [0.43, 0.0, 0.0, 0.0]])}
	# light 4: finisher spin-kick (0.48), left greave drives through after the high kick
	c["gauntlets_light_4_anim"] = {"length": 0.48, "r": [R.call(0.0), row(0.06, Vector3(60, -35, 0), Vector2(0, 112), Vector3.ZERO, Vector3(0, 0, 0.1), 8.0, 0.6), row(0.14, Vector3(50, -50, 0), Vector2(0, 104), Vector3.ZERO, Vector3(0, 0, 0.05), -14.0), R.call(0.48)],
		"l": [L.call(0.0), row(0.06, Vector3(60, -35, 0), Vector2(0, 112), Vector3.ZERO, Vector3(0, 0, 0.1), 0.0, 0.6), L.call(0.48)],
		"extras": leg("L", [[0.0, 0.0, 0.0, 0.0], [0.06, 0.8, 0.3, -0.05, 0.6], [0.13, 1.6, 1.0, -0.2], [0.24, 1.55, 1.0, -0.2, 0.5], [0.48, 0.0, 0.0, 0.0]])}
	# chain skill: light_2 + H, rising combo uppercut (same shape as the charged rise, shorter hold)
	# chain skill: light_3 + H, axe kick (0.6): leg lifts overhead, then chops down through the target
	c["gauntlets_chain_axe_kick_anim"] = {"length": 0.6, "r": [R.call(0.0), row(0.1, Vector3(60, -35, 0), Vector2(0, 112), Vector3.ZERO, Vector3(0, 0, 0.1), 12.0, 0.6), row(0.2, Vector3(50, -40, 0), Vector2(0, 104), Vector3.ZERO, Vector3(0, 0, 0.05), -10.0), R.call(0.6)],
		"l": [L.call(0.0), row(0.1, Vector3(60, -35, 0), Vector2(0, 112), Vector3.ZERO, Vector3(0, 0, 0.1), 0.0, 0.6), L.call(0.6)],
		"extras": leg("R", [[0.0, 0.0, 0.0, 0.0], [0.08, 1.3, 0.5, -0.1, 0.6], [0.14, 2.5, 1.0, -0.1], [0.2, 0.6, 1.0, -0.28], [0.32, 0.6, 1.0, -0.28, 0.5], [0.6, 0.0, 0.0, 0.0]])}
	# charge: fists pulled low-back, held at 0.18
	c["gauntlets_heavy_charge_anim"] = {"length": 0.33, "r": [R.call(0.0), row(0.18, Vector3(30, -88, 0), Vector2(0, 70), Vector3.ZERO, Vector3(-0.05, -0.18, 0.15), 22.0, 0.6), row(0.23, Vector3(30, -88, 0), Vector2(0, 70), Vector3.ZERO, Vector3(-0.05, -0.18, 0.15), 22.0), R.call(0.33)],
		"l": [L.call(0.0), row(0.18, Vector3(30, -88, 0), Vector2(0, 70), Vector3.ZERO, Vector3(-0.05, -0.18, 0.15), 0.0, 0.6), row(0.23, Vector3(30, -88, 0), Vector2(0, 70), Vector3.ZERO, Vector3(-0.05, -0.18, 0.15), 0.0), L.call(0.33)],
		"extras": leg("R", [[0.0, 0.0, 0.0, 0.0], [0.18, -0.35, 0.0, 0.05, 0.6], [0.33, 0.0, 0.0, 0.0]])}
	# rise: rising uppercut (R) 0.5
	c["gauntlets_heavy_rise_anim"] = {"length": 0.5, "r": [R.call(0.0), row(0.04, Vector3(40, -88, 0), Vector2(0, 70), Vector3.ZERO, Vector3(-0.05, -0.18, 0.15), 22.0, 0.6),
		row(0.13, Vector3(92, 74, 0), Vector2(0, 4), Vector3.ZERO, Vector3(0.0, 0.3, -0.25), -20.0, 1.0), row(0.3, Vector3(92, 78, 0), Vector2(0, 4), Vector3.ZERO, Vector3(0.0, 0.3, -0.25), -14.0, 0.5), R.call(0.5)],
		"l": [L.call(0.0), row(0.1, Vector3(60, -60, 0), Vector2(0, 100), Vector3.ZERO, Vector3(0, -0.05, 0.1), 0.0), L.call(0.5)],
		"extras": leg("R", [[0.0, 0.0, 0.0, 0.0], [0.13, 0.7, 0.5, -0.1], [0.4, 0.3, 0.2, 0.0, 0.5], [0.5, 0.0, 0.0, 0.0]])}
	# chain skill: light_2 + H, rising combo uppercut (the charged rise shape, no hold)
	c["gauntlets_chain_uppercut_anim"] = (c["gauntlets_heavy_rise_anim"] as Dictionary).duplicate(true)
	# rise 2: double palm uppercut 0.6
	c["gauntlets_heavy_rise_2_anim"] = {"length": 0.58, "r": [R.call(0.0), row(0.06, Vector3(40, -88, 0), Vector2(0, 70), Vector3.ZERO, Vector3(-0.05, -0.18, 0.15), 24.0, 0.6),
		row(0.17, Vector3(82, 80, 0), Vector2(0, 4), Vector3.ZERO, Vector3(0.0, 0.32, -0.22), -22.0, 1.0), row(0.36, Vector3(82, 84, 0), Vector2(0, 4), Vector3.ZERO, Vector3(0.0, 0.32, -0.22), -16.0, 0.5), R.call(0.58)],
		"l": [L.call(0.0), row(0.06, Vector3(40, -88, 0), Vector2(0, 70), Vector3.ZERO, Vector3(-0.05, -0.18, 0.15), 0.0, 0.6),
		row(0.17, Vector3(98, 80, 0), Vector2(0, 4), Vector3.ZERO, Vector3(0.0, 0.32, -0.22), 0.0, 1.0), row(0.36, Vector3(98, 84, 0), Vector2(0, 4), Vector3.ZERO, Vector3(0.0, 0.32, -0.22), 0.0, 0.5), L.call(0.58)],
		"extras": leg("R", [[0.0, 0.0, 0.0, 0.0], [0.17, -0.5, 0.0, 0.1], [0.58, 0.0, 0.0, 0.0]]) + leg("L", [[0.0, 0.0, 0.0, 0.0], [0.17, -0.5, 0.0, 0.1], [0.58, 0.0, 0.0, 0.0]])}
	# dive kick 0.72: leap (arms back), both legs drive forward-down
	c["gauntlets_heavy_dive_anim"] = {"length": 0.72, "r": [R.call(0.0), row(0.1, Vector3(20, -95, 0), Vector2(0, 80), Vector3.ZERO, Vector3(-0.05, 0.1, 0.15), 26.0, 0.6),
		row(0.2, Vector3(12, 30, 0), Vector2(0, 40), Vector3.ZERO, Vector3(-0.1, 0.1, 0.2), -34.0, 1.0), row(0.48, Vector3(15, 30, 0), Vector2(0, 40), Vector3.ZERO, Vector3(-0.1, 0.1, 0.2), -34.0, 0.5), R.call(0.72)],
		"l": [L.call(0.0), row(0.1, Vector3(20, -95, 0), Vector2(0, 80), Vector3.ZERO, Vector3(-0.05, 0.1, 0.15), 0.0, 0.6), row(0.2, Vector3(12, 30, 0), Vector2(0, 40), Vector3.ZERO, Vector3(-0.1, 0.1, 0.2), 0.0, 1.0), row(0.48, Vector3(15, 30, 0), Vector2(0, 40), Vector3.ZERO, Vector3(-0.1, 0.1, 0.2), 0.0, 0.5), L.call(0.72)],
		"extras": leg("R", [[0.0, 0.0, 0.0, 0.0], [0.1, -0.5, 0.0, 0.1, 0.6], [0.2, 1.15, 1.0, -0.2], [0.48, 1.1, 1.0, -0.2, 0.5], [0.72, 0.0, 0.0, 0.0]]) +
			leg("L", [[0.0, 0.0, 0.0, 0.0], [0.1, -0.5, 0.0, 0.1, 0.6], [0.2, 1.0, 0.8, -0.15], [0.48, 0.95, 0.8, -0.15, 0.5], [0.72, 0.0, 0.0, 0.0]])}
	# air Heavy dive kick 1.0: knees tucked overhead for the windup, both legs drive out along the 45 degree line, held to impact
	c["air_dive_anim"] = {"length": 1.0, "r": [R.call(0.0), row(0.14, Vector3(20, -95, 0), Vector2(0, 80), Vector3.ZERO, Vector3(-0.05, 0.1, 0.15), 18.0, 0.6),
		row(0.28, Vector3(12, 30, 0), Vector2(0, 40), Vector3.ZERO, Vector3(-0.1, 0.1, 0.2), -45.0, 1.0), row(0.7, Vector3(15, 30, 0), Vector2(0, 40), Vector3.ZERO, Vector3(-0.1, 0.1, 0.2), -45.0, 0.5), R.call(1.0)],
		"l": [L.call(0.0), row(0.14, Vector3(20, -95, 0), Vector2(0, 80), Vector3.ZERO, Vector3(-0.05, 0.1, 0.15), 0.0, 0.6), row(0.28, Vector3(12, 30, 0), Vector2(0, 40), Vector3.ZERO, Vector3(-0.1, 0.1, 0.2), 0.0, 1.0), row(0.7, Vector3(15, 30, 0), Vector2(0, 40), Vector3.ZERO, Vector3(-0.1, 0.1, 0.2), 0.0, 0.5), L.call(1.0)],
		"extras": leg("R", [[0.0, 0.0, 0.0, 0.0], [0.14, 0.6, 1.2, -0.1, 0.6], [0.28, 1.15, 0.4, -0.2], [0.7, 1.1, 0.4, -0.2, 0.5], [1.0, 0.0, 0.0, 0.0]]) +
			leg("L", [[0.0, 0.0, 0.0, 0.0], [0.14, 0.5, 1.2, -0.1, 0.6], [0.28, 1.0, 0.3, -0.15], [0.7, 0.95, 0.3, -0.15, 0.5], [1.0, 0.0, 0.0, 0.0]])}
	# dash: flying knee 0.55
	c["gauntlets_dash_attack_anim"] = {"length": 0.55, "r": [R.call(0.0), row(0.08, Vector3(75, -40, 0), Vector2(0, 108), Vector3.ZERO, Vector3(0, 0, 0.1), 10.0, 0.6), row(0.2, Vector3(60, 20, 0), Vector2(0, 90), Vector3.ZERO, Vector3(0, 0.05, -0.2), -24.0, 1.0), row(0.34, Vector3(60, 20, 0), Vector2(0, 90), Vector3.ZERO, Vector3(0, 0.05, -0.2), -20.0, 0.5), R.call(0.55)],
		"l": [L.call(0.0), row(0.2, Vector3(60, 20, 0), Vector2(0, 90), Vector3.ZERO, Vector3(0, 0.05, -0.2), 0.0, 1.0), L.call(0.55)],
		"extras": leg("R", [[0.0, 0.0, 0.0, 0.0], [0.08, 0.7, 0.3, -0.05, 0.6], [0.2, 1.45, 1.0, -0.25], [0.34, 1.4, 1.0, -0.25, 0.5], [0.55, 0.0, 0.0, 0.0]])}
	# counter: parry punch 0.45
	c["gauntlets_counter_anim"] = {"length": 0.45, "r": [R.call(0.0), row(0.03, Vector3(40, -40, 0), Vector2(0, 118), Vector3.ZERO, Vector3(0, 0, 0.12), 12.0, 0.6),
		row(0.1, Vector3(90, 2, 0), Vector2(0, 2), Vector3.ZERO, Vector3(0, 0, -0.34), -14.0, 1.0), row(0.24, Vector3(92, 4, 0), Vector2(0, 3), Vector3.ZERO, Vector3(0, 0, -0.36), -14.0, 0.5), R.call(0.45)],
		"l": [L.call(0.0), row(0.1, Vector3(70, -30, 0), Vector2(0, 110), Vector3.ZERO, Vector3(0, 0, 0.1), 0.0), L.call(0.45)]}
	return c

# ==============================================================================================
# TWIN BLADES: Ember & Rime
# ==============================================================================================

## main_hand: the held blade is hotter (more sparks, softer shimmer); the orbiting copy stays lean.
func fire_blade(parent: Node3D, main_hand := false) -> void:
	var hilt := gmat(Color(0.22, 0.1, 0.07), Color(1.0, 0.5, 0.15), 0.9, Color.WHITE, 0.0, 2.0, 0.8)
	var guard := gmat(Color(1.0, 0.5, 0.12), Color(1.0, 0.85, 0.45), 2.0, Color.WHITE, 0.0, 1.6, 1.0, 0.25, 0.2)
	var blade := gmat(Color(1.0, 0.38, 0.06), Color(1.0, 0.8, 0.35), 2.0, Color(1.0, 0.95, 0.7), 0.85, 1.6, 1.0, 0.18, 0.15)
	var tooth := gmat(Color(1.0, 0.3, 0.05), Color(1.0, 0.7, 0.25), 2.3, Color.WHITE, 0.0, 1.5, 1.0, 0.3, 0.2)
	mi(parent, "Hilt", box(Vector3(0.32, 0.075, 0.075)), Vector3(0.1, 0, 0), Vector3.ZERO, hilt)
	mi(parent, "Guard", box(Vector3(0.05, 0.07, 0.34)), Vector3(0.28, 0, 0), Vector3.ZERO, guard)
	mi(parent, "Blade", box(Vector3(1.1, 0.06, 0.2)), Vector3(0.9, 0, 0), Vector3.ZERO, blade)
	mi(parent, "TipCap", cone(0.11, 0.26, 4), Vector3(1.57, 0, 0), Vector3(0, 0, -90), blade, Vector3(1, 1, 1.8))
	for i in 3:
		var x := 0.78 + float(i) * 0.26
		mi(parent, "ToothL%d" % i, box(Vector3(0.16, 0.05, 0.08)), Vector3(x, 0, -0.14), Vector3(0, 35, 0), tooth)
		mi(parent, "ToothR%d" % i, box(Vector3(0.16, 0.05, 0.08)), Vector3(x, 0, 0.14), Vector3(0, -35, 0), tooth)
	var heat := mi(parent, "HeatShimmer", cyl(0.24, 1.3, 10), Vector3(0.95, 0.0, 0), Vector3(0, 0, 90), amat(Color(1.0, 0.5, 0.12), 1.0, 0.03 if main_hand else 0.04, 2.0, 4.0, Vector2(0.0, -1.2), 0.9, 2.0))
	particles(parent, "Sparks", Vector3(0.9, 0.05, 0), Color(1.0, 0.55, 0.12), 0.035, 22 if main_hand else 14, 0.7, Vector3(0, 1.4, 0), Vector2(0.2, 0.8), Vector3(0.5, 0.04, 0.1))
	marker(parent, "TrailBase", Vector3(0.38, 0, 0))
	marker(parent, "TrailTip", Vector3(1.65, 0, 0))
	heat.visible = true

func ice_blade(parent: Node3D) -> void:
	var hilt := gmat(Color(0.1, 0.13, 0.22), Color(0.6, 0.9, 1.0), 0.9, Color.WHITE, 0.0, 2.0, 0.8)
	var guard := gmat(Color(0.42, 0.7, 0.95), Color(0.78, 0.94, 1.0), 1.1, Color.WHITE, 0.0, 1.6, 1.0, 0.05, 0.1)
	var blade := gmat(Color(0.38, 0.66, 0.92), Color(0.78, 0.94, 1.0), 1.1, Color(0.8, 0.95, 1.0), 0.7, 1.4, 1.0, 0.04, 0.08)
	var spine := gmat(Color(0.62, 0.86, 1.0), Color(0.85, 0.97, 1.0), 1.5, Color(0.85, 0.97, 1.0), 0.0, 1.5, 1.0)
	mi(parent, "Hilt", box(Vector3(0.32, 0.075, 0.075)), Vector3(0.1, 0, 0), Vector3.ZERO, hilt)
	mi(parent, "Guard", box(Vector3(0.05, 0.05, 0.22)), Vector3(0.28, 0, 0), Vector3.ZERO, guard)
	mi(parent, "Blade", box(Vector3(1.2, 0.04, 0.12)), Vector3(0.95, 0, 0), Vector3.ZERO, blade)
	mi(parent, "Spine", box(Vector3(1.2, 0.045, 0.03)), Vector3(0.95, 0.012, 0), Vector3.ZERO, spine)
	mi(parent, "TipCap", cone(0.07, 0.3, 4), Vector3(1.69, 0, 0), Vector3(0, 0, -90), blade, Vector3(1, 0.5, 1.6))
	for i in 3:
		var x := 0.55 + float(i) * 0.24
		mi(parent, "ShardL%d" % i, cone(0.045, 0.22 - 0.04 * float(i), 4), Vector3(x, 0, -0.1), Vector3(-90, 0, -70), guard)
		mi(parent, "ShardR%d" % i, cone(0.045, 0.22 - 0.04 * float(i), 4), Vector3(x, 0, 0.1), Vector3(90, 0, -70), guard)
	mi(parent, "FrostAura", cyl(0.22, 1.3, 10), Vector3(1.0, 0.0, 0), Vector3(0, 0, 90), amat(Color(0.65, 0.9, 1.0), 0.4, 0.015, 2.2, 3.0, Vector2(0.05, 0.25), 0.8, 5.0))
	particles(parent, "Mist", Vector3(0.95, 0.0, 0), Color(0.75, 0.92, 1.0), 0.07, 10, 1.1, Vector3(0, -0.35, 0), Vector2(0.1, 0.4), Vector3(0.55, 0.04, 0.1))
	marker(parent, "TrailBase", Vector3(0.4, 0, 0))
	marker(parent, "TrailTip", Vector3(1.75, 0, 0))

func _build_twin() -> void:
	var dir := "twin_blades"
	var rig := Node3D.new()
	rig.name = "TwinRig"
	rig.set_script(load("res://game/weapons/twin_blades/twin_rig.gd"))
	var fire := n3(rig, "Blade")
	fire_blade(fire, true)
	rig.set("trail_base", NodePath("Blade/TrailBase"))
	rig.set("trail_tip", NodePath("Blade/TrailTip"))
	rig.set("trail_base_2", NodePath("../../../../OffhandMount/TwinRig/LArm/LFore/LHand/Blade/TrailBase"))
	rig.set("trail_tip_2", NodePath("../../../../OffhandMount/TwinRig/LArm/LFore/LHand/Blade/TrailTip"))
	var rig_scene := save_scene(rig, ROOT + dir + "/twin_rig.tscn")
	var off := Node3D.new()
	off.name = "TwinRig"
	off.set_script(load("res://game/weapons/twin_blades/twin_rig.gd"))
	var larm := n3(off, "LArm", LSH)
	larm.scale = Vector3(-1, 1, 1)
	var dark := gmat(G_DARK, Color(0.6, 0.9, 1.0), 0.9, Color.WHITE, 0.0, 2.2, 0.8)
	mi(larm, "UpperArm", box(Vector3(0.38, 0.15, 0.15)), Vector3(0.19, 0, 0), Vector3.ZERO, dark)
	var lfore := n3(larm, "LFore", Vector3(0.38, 0, 0))
	mi(lfore, "Mesh", box(Vector3(0.36, 0.13, 0.13)), Vector3(0.18, 0, 0), Vector3.ZERO, dark)
	var lhand := n3(lfore, "LHand", Vector3(0.4, 0, 0))
	var ice := n3(lhand, "Blade")
	ice_blade(ice)
	off.set("trail_base", NodePath("LArm/LFore/LHand/Blade/TrailBase"))
	off.set("trail_tip", NodePath("LArm/LFore/LHand/Blade/TrailTip"))
	# orbit pivot: both blades leave the hands and circle the player during the heavy
	var pivot := n3(off, "OrbitPivot", Vector3(0.0, -0.5, 0.0) - MOUNT)
	var of := n3(pivot, "OrbitFire", Vector3(2.4, 0, 0), Vector3(0, 90, 0))
	var fire2 := n3(of, "Blade", Vector3(-0.9, 0, 0))
	fire_blade(fire2)
	fire2.get_node("TrailBase").free()
	fire2.get_node("TrailTip").free()
	of.visible = false
	var oi := n3(pivot, "OrbitIce", Vector3(-2.4, 0, 0), Vector3(0, -90, 0))
	var ice2 := n3(oi, "Blade", Vector3(-0.9, 0, 0))
	ice_blade(ice2)
	ice2.get_node("TrailBase").free()
	ice2.get_node("TrailTip").free()
	oi.visible = false
	var off_scene := save_scene(off, ROOT + dir + "/twin_offhand_rig.tscn")
	var rest := {"a": Vector3(58, -60, 0), "f": Vector2(0, 24), "w": Vector3(30, -6, 0), "p": SH, "lean": 0.0}
	var guard := {"a": Vector3(78, -20, 0), "f": Vector2(-14, 84), "w": Vector3(0, 12, 0), "p": SH + Vector3(0, 0.02, -0.05), "lean": 4.0}
	var lp := ["Motor/OffhandMount/TwinRig/LArm", "Motor/OffhandMount/TwinRig/LArm/LFore", "Motor/OffhandMount/TwinRig/LArm/LFore/LHand"]
	var lib := save_library(twin_clips(rest), lp, ROOT + dir + "/twin_blades_animations.tres")
	var specs := twin_specs()
	var actions: Array[CombatAction] = []
	for s in specs:
		actions.append(act(dir, s))
	var d := WeaponDef.new()
	d.id = &"twin_blades"
	d.launcher_pose = &"twin_rise"
	d.display_name = "Ember & Rime"
	d.epithet = "Fire and Frost Entwined"
	d.lore = "Two cursed swords bound by a witch who could not choose between flame and winter. Together they dance, each leaving a wound the other envies."
	d.element = &"fire_ice"
	d.actions = actions
	d.animation_library = lib
	d.opener_id = &"twin_blades_light_1"
	d.neutral_heavy_id = &"twin_blades_heavy_orbit"
	d.dash_action_id = &"twin_blades_dash_attack"
	d.light_chain = sn([&"twin_blades_light_1", &"twin_blades_light_2", &"twin_blades_light_3", &"twin_blades_light_4", &"twin_blades_light_5"])
	d.heavy_by_step = sn([])
	d.reach_profiles = reach_of(specs)
	d.issen_true_payload = {"damage": 60.0, "posture": 40.0, "style_event": "issen_true"}
	d.issen_deflect_payload = {"damage": 40.0, "posture": 50.0, "style_event": "issen_deflect"}
	d.issen_range_m = 3.5
	d.deflect_mode = &"issen"
	d.perfect_guard_ticks = 12
	d.guard_chip = 0.0
	d.rig_scene = rig_scene
	d.offhand_rig_scene = off_scene
	d.pose_overrides = {"rest": rest, "guard": guard}
	d.guard_pose = {"main": Vector3(-0.65, 0.65, 0.35), "off": Vector3(0.65, 0.65, 0.35)} # X cross
	d.body_light_clips = [&"sword", &"jab", &"finishing_cut", &"cross"]
	var st_fire := {"burn": {"dps": 5.0, "seconds": 3.0}}
	var st_ice := {"chill": {"slow": 0.4, "seconds": 3.0}}
	var st_both := {"burn": {"dps": 5.0, "seconds": 3.0}, "chill": {"slow": 0.4, "seconds": 3.0}}
	d.status_profiles = {
		"twin_blades_light_1_hit": st_fire,
		"twin_blades_light_2_hit": st_ice,
		"twin_blades_light_3_hit": st_fire,
		"twin_blades_light_4_hit": st_ice,
		"twin_blades_light_finish_hit": st_fire,
		"twin_blades_heavy_orbit_hit": st_both,
		"twin_blades_dash_attack_hit": st_both,
	}
	var trail := WeaponTrailStyle.new()
	trail.color_light = Color(1.0, 0.5, 0.12)
	trail.color_heavy = Color(0.6, 0.9, 1.0)
	trail.color_dash = Color(1.0, 0.85, 0.6)
	trail.width_inner = 0.35
	trail.fade_s = 0.1
	trail.secondary = true
	finish_def(dir, d, trail)

func twin_specs() -> Array:
	var s := []
	var lights := [["twin_blades_light_1", "twin_blades_light_1_hit", "twin_blades_light_2"], ["twin_blades_light_2", "twin_blades_light_2_hit", "twin_blades_light_3"], ["twin_blades_light_3", "twin_blades_light_3_hit", "twin_blades_light_4"], ["twin_blades_light_4", "twin_blades_light_4_hit", "twin_blades_light_5"], ["twin_blades_light_5", "twin_blades_light_finish_hit", ""]]
	# Weighty rhythm: quick, quick, pause (long windup), quick, heavy finisher. [startup, active, recovery, damage]
	var rhythm := [[0.09, 0.07, 0.26, 8.0], [0.08, 0.07, 0.27, 8.0], [0.12, 0.07, 0.33, 9.0], [0.09, 0.07, 0.27, 8.0], [0.14, 0.08, 0.42, 11.0]]
	for i in lights.size():
		var l: Array = lights[i]
		var finisher := i == 4
		var r: Array = rhythm[i]
		var su: float = r[0]
		var ac: float = r[1]
		var total: float = su + ac + float(r[2])
		var spec := {"id": l[0], "su": su, "ac": ac, "rc": r[2], "windows": [Vector2(su, su + ac)], "dmg": r[3], "style": l[1], "tags": ["light"] if not finisher else ["light", "finish"], "hitstop": 0.04 if not finisher else 0.09,
			"arc": [5, 0.45, 1.0, 2.4, 60.0 if not finisher else 75.0, 2.0, 0.35], "cancels": [["twin_blades_heavy_orbit", Vector2(su + ac, total - 0.01)]], "hcd": 0.04}
		if l[2] != "":
			spec["queue"] = Vector2(su, total - 0.08)
			spec["follow"] = [l[2]]
		else:
			# The finisher loops back into the opener from its recovery.
			spec["queue"] = Vector2(su + ac + 0.1, total - 0.0005)
			spec["follow"] = ["twin_blades_light_1"]
		s.append(spec)
	s.append({"id": "twin_blades_heavy_orbit", "ds": 5, "su": 0.2, "ac": 0.7, "rc": 0.35, "windows": [Vector2(0.2, 0.3), Vector2(0.4, 0.5), Vector2(0.6, 0.7), Vector2(0.8, 0.9)], "dmg": 8.0, "style": "twin_blades_heavy_orbit_hit", "tags": ["heavy"], "hitstop": 0.05,
		"arc": [9, 0.6, 1.5, 4.0, 180.0, 3.0, 0.5], "multi": true, "whiff": false, "hcd": 0.1, "active_move": 0.35})
	s.append({"id": "twin_blades_dash_attack", "su": 0.08, "ac": 0.25, "rc": 0.25, "windows": [Vector2(0.08, 0.33)], "dmg": 18.0, "style": "twin_blades_dash_attack_hit", "tags": ["dash"], "hitstop": 0.09,
		"arc": [3, 0.5, 1.0, 2.6, 20.0, 4.0, -1.0], "move": 3.2, "whiff": false, "hcd": 0.1, "queue": Vector2(0.39, 0.5795), "follow": ["twin_blades_light_2"]})
	open_heavies(s, "twin_blades_light_1")
	return s

func twin_clips(rest: Dictionary) -> Dictionary:
	var c := {}
	var R := func(t: float): return rest_of(rest, t)
	var L := func(t: float): return rest_of(rest, t)
	var fb := "Motor/ArmRig/Forearm/Sword/TwinRig/Blade:visible"
	var ib := "Motor/OffhandMount/TwinRig/LArm/LFore/LHand/Blade:visible"
	c["idle_anim"] = {"length": 1.6, "loop": true, "interp": 2, "r": [R.call(0.0), rest_of(rest, 0.8, 0.02, 3.0, 0.6), R.call(1.6)], "l": [L.call(0.0), rest_of(rest, 0.8, 0.02, -3.0, 0.0), L.call(1.6)]}
	c["move_anim"] = {"length": 0.5, "loop": true, "interp": 2, "r": [rest_of(rest, 0.0, 0.0, -4.0, -4.0), rest_of(rest, 0.25, 0.04, 5.0, -4.0), rest_of(rest, 0.5, 0.0, -4.0, -4.0)], "l": [rest_of(rest, 0.0, 0.04, 5.0, 0.0), rest_of(rest, 0.25, 0.0, -4.0, 0.0), rest_of(rest, 0.5, 0.04, 5.0, 0.0)]}
	# sweeps: yaw arcs like a wide horizontal cut; the resting hand holds guard
	var sweep_a := func(name: String, right: bool, from_yaw: float, to_yaw: float, from_el: float, to_el: float, lean_from: float, lean_to: float, length: float, rec: float):
		var cut := [R.call(0.0),
			row(0.045, Vector3(from_yaw, from_el, 0), Vector2(18, -16), Vector3.ZERO, Vector3(0, 0.02, 0.1), lean_from, 0.6),
			row(0.07, Vector3(from_yaw + (to_yaw - from_yaw) * 0.08, from_el, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, 0.08), lean_from),
			row(0.14, Vector3(to_yaw, to_el, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, -0.12), lean_to, 1.0),
			row(0.21, Vector3(to_yaw + (to_yaw - from_yaw) * 0.12, to_el - 4.0, 0), Vector2(-10, 0), Vector3.ZERO, Vector3(0, 0, -0.1), lean_to * 0.7, 0.5),
			R.call(length)]
		var idle := [L.call(0.0), L.call(length)]
		c[name] = {"length": length, "r": cut if right else idle, "l": idle if right else cut}
	sweep_a.call("twin_blades_light_1_anim", true, -42.0, 150.0, 14.0, -6.0, 8.0, -10.0, 0.34, 0.2)
	sweep_a.call("twin_blades_light_2_anim", false, -42.0, 150.0, 14.0, -6.0, 8.0, -10.0, 0.34, 0.2)
	sweep_a.call("twin_blades_light_3_anim", true, 170.0, -10.0, 40.0, -22.0, -6.0, 8.0, 0.34, 0.2)
	sweep_a.call("twin_blades_light_4_anim", false, 170.0, -10.0, 40.0, -22.0, -6.0, 8.0, 0.34, 0.2)
	# finisher: both blades cross forward in an X (0.44)
	c["twin_blades_light_5_anim"] = {"length": 0.44, "r": [R.call(0.0),
		row(0.05, Vector3(-20, 60, 0), Vector2(10, 10), Vector3.ZERO, Vector3(0, 0.1, 0.1), 10.0, 0.6),
		row(0.09, Vector3(-4, 70, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0.12, 0.08), 10.0),
		row(0.16, Vector3(120, -28, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, -0.1, -0.2), -18.0, 1.0),
		row(0.26, Vector3(128, -34, 0), Vector2(-8, 0), Vector3.ZERO, Vector3(0, -0.1, -0.18), -14.0, 0.5), R.call(0.44)],
		"l": [L.call(0.0), row(0.05, Vector3(-20, 60, 0), Vector2(10, 10), Vector3.ZERO, Vector3(0, 0.1, 0.1), 0.0, 0.6), row(0.09, Vector3(-4, 70, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0.12, 0.08), 0.0),
		row(0.16, Vector3(120, -28, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, -0.1, -0.2), 0.0, 1.0), row(0.26, Vector3(128, -34, 0), Vector2(-8, 0), Vector3.ZERO, Vector3(0, -0.1, -0.18), 0.0, 0.5), L.call(0.44)]}
	# orbit throw (1.25): wind-up, both blades released, they circle at radius, then return
	var op := "Motor/OffhandMount/TwinRig/OrbitPivot"
	c["twin_blades_heavy_orbit_anim"] = {"length": 1.25, "r": [R.call(0.0),
		row(0.12, Vector3(-60, -10, 0), Vector2(20, 10), Vector3.ZERO, Vector3(-0.05, 0.05, 0.14), 14.0, 0.6),
		row(0.2, Vector3(100, 14, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0.0, -0.2), -14.0, 1.0),
		row(0.9, Vector3(104, 16, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0.0, -0.18), -8.0, 0.5),
		row(1.02, Vector3(60, -10, 0), Vector2(0, 40), Vector3.ZERO, Vector3(0, 0, 0.0), 0.0, 1.0), R.call(1.25)],
		"l": [L.call(0.0), row(0.12, Vector3(-60, -10, 0), Vector2(20, 10), Vector3.ZERO, Vector3(-0.05, 0.05, 0.14), 0.0, 0.6),
		row(0.2, Vector3(80, 14, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0.0, -0.2), 0.0, 1.0), row(0.9, Vector3(76, 16, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0.0, -0.18), 0.0, 0.5),
		row(1.02, Vector3(60, -10, 0), Vector2(0, 40), Vector3.ZERO, Vector3(0, 0, 0.0), 0.0, 1.0), L.call(1.25)],
		"extras": [[op + ":rotation", [[0.0, Vector3.ZERO, 1.0], [0.2, Vector3.ZERO, 1.0], [0.95, Vector3(0, deg_to_rad(-720.0), 0), 1.0], [1.25, Vector3(0, deg_to_rad(-720.0), 0), 1.0]], 1],
			[op + "/OrbitFire:position", [[0.0, Vector3(0.6, 0, 0), 1.0], [0.2, Vector3(0.6, 0, 0), 1.0], [0.42, Vector3(2.7, 0, 0), 1.0], [0.8, Vector3(2.7, 0, 0), 1.0], [1.0, Vector3(0.6, 0, 0), 1.0]], 1],
			[op + "/OrbitIce:position", [[0.0, Vector3(-0.6, 0, 0), 1.0], [0.2, Vector3(-0.6, 0, 0), 1.0], [0.42, Vector3(-2.7, 0, 0), 1.0], [0.8, Vector3(-2.7, 0, 0), 1.0], [1.0, Vector3(-0.6, 0, 0), 1.0]], 1]],
		"vis": [[fb, [[0.0, true], [0.2, false], [1.0, true]]], [ib, [[0.0, true], [0.2, false], [1.0, true]]], [op + "/OrbitFire:visible", [[0.0, false], [0.2, true], [1.0, false]]], [op + "/OrbitIce:visible", [[0.0, false], [0.2, true], [1.0, false]]]]}
	# dash: twin pierce 0.58
	c["twin_blades_dash_attack_anim"] = {"length": 0.58, "r": [R.call(0.0), row(0.08, Vector3(40, 15, 0), Vector2(0, 40), Vector3.ZERO, Vector3(0, 0, 0.18), 12.0, 0.6), row(0.2, Vector3(86, 2, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, -0.32), -22.0, 1.0), row(0.36, Vector3(88, 2, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, -0.34), -20.0, 0.5), R.call(0.58)],
		"l": [L.call(0.0), row(0.08, Vector3(40, 15, 0), Vector2(0, 40), Vector3.ZERO, Vector3(0, 0, 0.18), 0.0, 0.6), row(0.2, Vector3(94, 2, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, -0.32), 0.0, 1.0), row(0.36, Vector3(92, 2, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, -0.34), 0.0, 0.5), L.call(0.58)]}
	return c

# ==============================================================================================
# CHAIN WHIP: Gravechain
# ==============================================================================================

func _build_whip() -> void:
	var dir := "chain_whip"
	var rig := Node3D.new()
	rig.name = "WhipRig"
	rig.set_script(load("res://game/weapons/chain_whip/whip_rig.gd"))
	var leather := gmat(Color(0.16, 0.1, 0.08), Color(1.0, 0.45, 0.12), 0.9, Color.WHITE, 0.0, 2.0, 0.9)
	var brass := gmat(Color(0.6, 0.42, 0.16), Color(1.0, 0.75, 0.35), 1.1, Color.WHITE, 0.0, 2.0, 0.8)
	var iron := gmat(Color(0.14, 0.15, 0.2), Color(1.0, 0.4, 0.12), 1.0, Color.WHITE, 0.0, 2.0, 1.0)
	var rune := gmat(Color(1.0, 0.4, 0.08), Color(1.0, 0.8, 0.4), 2.4, Color.WHITE, 0.0, 1.5, 1.0, 0.3, 0.2)
	var bone := gmat(Color(0.86, 0.83, 0.72), Color(1.0, 0.7, 0.3), 1.3, Color(1.0, 0.9, 0.7), 0.3, 1.8, 1.0)
	mi(rig, "Handle", box(Vector3(0.4, 0.09, 0.09)), Vector3(0.05, 0, 0), Vector3.ZERO, leather)
	mi(rig, "Ring", box(Vector3(0.05, 0.14, 0.14)), Vector3(0.25, 0, 0), Vector3.ZERO, brass)
	mi(rig, "Pommel", sph(0.09, 8), Vector3(-0.17, 0, 0), Vector3.ZERO, rune)
	var chain := n3(rig, "Chain", Vector3(0.3, 0, 0))
	for i in 18:
		var link := n3(chain, "Link%02d" % i)
		var flat := i % 2 == 0
		mi(link, "Mesh", box(Vector3(0.25, 0.07, 0.045) if flat else Vector3(0.25, 0.045, 0.07)), Vector3(0.135, 0, 0), Vector3.ZERO, iron)
		if i % 3 == 1:
			mi(link, "Rune", box(Vector3(0.07, 0.085, 0.085)), Vector3(0.135, 0, 0), Vector3.ZERO, rune)
	var tip_link: Node3D = chain.get_node("Link17")
	var tip := n3(tip_link, "BoneTip", Vector3(0.25, 0, 0))
	mi(tip, "Blade", box(Vector3(0.5, 0.035, 0.13)), Vector3(0.22, 0, 0), Vector3.ZERO, bone)
	mi(tip, "Point", cone(0.065, 0.24, 4), Vector3(0.55, 0, 0), Vector3(0, 0, -90), bone, Vector3(1, 1, 1.9))
	mi(tip, "BarbL", cone(0.03, 0.2, 4), Vector3(0.2, 0, -0.1), Vector3(-90, 0, -135), bone)
	mi(tip, "BarbR", cone(0.03, 0.2, 4), Vector3(0.2, 0, 0.1), Vector3(90, 0, -135), bone)
	mi(tip, "Glow", sph(0.26, 10), Vector3(0.25, 0, 0), Vector3.ZERO, amat(Color(1.0, 0.5, 0.15), 1.5, 0.12, 2.0, 3.0, Vector2(0.1, -0.5), 0.5))
	var sparks := particles(rig, "Sparks", Vector3.ZERO, Color(1.0, 0.5, 0.12), 0.035, 12, 0.9, Vector3(0, -1.5, 0), Vector2(0.2, 0.9), Vector3(0.1, 0.05, 0.1))
	sparks.spread = 80.0
	marker(rig, "TrailBase", Vector3.ZERO)
	marker(rig, "TrailTip", Vector3.ZERO)
	rig.set("trail_base", NodePath("TrailBase"))
	rig.set("trail_tip", NodePath("TrailTip"))
	var rig_scene := save_scene(rig, ROOT + dir + "/whip_rig.tscn")
	var rest := {"a": Vector3(48, -66, 0), "f": Vector2(0, 40), "w": Vector3.ZERO, "p": SH, "lean": 0.0}
	var guard := {"a": Vector3(80, -20, 0), "f": Vector2(0, 80), "w": Vector3.ZERO, "p": SH + Vector3(0, 0.02, -0.05), "lean": 4.0}
	var lib := save_library(whip_clips(rest), [], ROOT + dir + "/chain_whip_animations.tres")
	var specs := whip_specs()
	var actions: Array[CombatAction] = []
	for s in specs:
		actions.append(act(dir, s))
	var d := WeaponDef.new()
	d.id = &"chain_whip"
	d.launcher_pose = &"chain_snap"
	d.display_name = "Mars"
	d.epithet = "Chain of the Drowned Gallows"
	d.lore = "Pulled from the gallows pit, its links still drag whatever they once hanged. It reaches far and lets nothing walk away."
	d.element = &"none"
	d.actions = actions
	d.animation_library = lib
	d.opener_id = &"chain_whip_light_1"
	d.neutral_heavy_id = &"chain_whip_grapple"
	d.dash_action_id = &"chain_whip_dash_attack"
	d.light_chain = sn([&"chain_whip_light_1", &"chain_whip_light_2", &"chain_whip_light_3"])
	d.heavy_by_step = sn([&"chain_whip_heavy_spin", &"chain_whip_heavy_spin", &"chain_whip_heavy_spin"])
	d.reach_profiles = reach_of(specs)
	d.grapple_action_ids = sn([&"chain_whip_grapple"])
	d.grapple_zip_ticks = 10
	d.issen_true_payload = {"damage": 55.0, "posture": 40.0, "style_event": "issen_true"}
	d.issen_deflect_payload = {"damage": 35.0, "posture": 50.0, "style_event": "issen_deflect"}
	d.issen_range_m = 5.0
	d.deflect_mode = &"issen"
	d.perfect_guard_ticks = 8
	d.guard_chip = 0.35
	d.guard_walk_factor = 0.35
	d.rig_scene = rig_scene
	d.pose_overrides = {"rest": rest, "guard": guard}
	d.guard_pose = {"main": Vector3(-0.88, 0.38, 0.25), "reach": 0.0} # chain pulled taut and straight across the chest
	d.body_light_clips = [&"sword", &"return_cut", &"finishing_cut"]
	d.status_profiles = {
		"chain_whip_heavy_grapple_hit": {"grapple": {"pull_m": 1.2}},
		"chain_whip_dash_attack_hit": {"posture_gain": 12.0},
		"chain_whip_heavy_spin_hit": {"posture_gain": 14.0},
	}
	var trail := WeaponTrailStyle.new()
	trail.color_light = Color(1.0, 0.38, 0.08)
	trail.color_heavy = Color(1.0, 0.35, 0.1)
	trail.color_dash = Color(1.0, 0.8, 0.5)
	trail.width_inner = 0.3
	trail.fade_s = 0.3
	trail.secondary = false
	finish_def(dir, d, trail)

func whip_specs() -> Array:
	var s := []
	s.append({"id": "chain_whip_light_1", "ds": 7, "su": 0.1, "ac": 0.1, "rc": 0.25, "windows": [Vector2(0.1, 0.2)], "dmg": 7.0, "style": "chain_whip_light_1_hit", "tags": ["light"], "hitstop": 0.05,
		"contact": 0.5, "arc": [5, 0.4, 1.5, 4.8, 25.0, 2.0, 0.35], "queue": Vector2(0.1, 0.34), "follow": ["chain_whip_light_2"], "cancels": [["chain_whip_heavy_spin", Vector2(0.2, 0.45)]], "hcd": 0.05})
	s.append({"id": "chain_whip_light_2", "ds": 7, "su": 0.1, "ac": 0.1, "rc": 0.25, "windows": [Vector2(0.1, 0.2)], "dmg": 7.0, "style": "chain_whip_light_2_hit", "tags": ["light"], "hitstop": 0.05,
		"contact": 0.5, "arc": [5, 0.4, 1.5, 4.8, 25.0, 2.0, 0.35], "queue": Vector2(0.1, 0.34), "follow": ["chain_whip_light_3"], "cancels": [["chain_whip_heavy_spin", Vector2(0.2, 0.45)]], "hcd": 0.05})
	s.append({"id": "chain_whip_light_3", "ds": 7, "su": 0.12, "ac": 0.1, "rc": 0.3, "windows": [Vector2(0.12, 0.22)], "dmg": 10.0, "style": "chain_whip_light_finish_hit", "tags": ["light", "finish"], "hitstop": 0.09,
		"contact": 0.5, "arc": [5, 0.45, 1.5, 4.8, 25.0, 3.0, 0.5], "cancels": [["chain_whip_heavy_spin", Vector2(0.22, 0.52)]], "hcd": 0.06, "queue": Vector2(0.32, 0.5195), "follow": ["chain_whip_light_1"]})
	s.append({"id": "chain_whip_heavy_spin", "ds": 4, "su": 0.25, "ac": 0.2, "rc": 0.4, "windows": [Vector2(0.25, 0.45)], "dmg": 20.0, "style": "chain_whip_heavy_spin_hit", "tags": ["heavy"], "hitstop": 0.13,
		"arc": [9, 0.6, 1.0, 3.5, 180.0, 6.5, 0.6], "whiff": false, "hcd": 0.1})
	s.append({"id": "chain_whip_grapple", "ds": 6, "su": 0.2, "ac": 0.15, "rc": 0.35, "windows": [Vector2(0.2, 0.35)], "dmg": 16.0, "style": "chain_whip_heavy_grapple_hit", "tags": ["grapple"], "hitstop": 0.06,
		"contact": 0.5, "arc": [3, 0.5, 1.8, 5.0, 12.0, 0.0, 0.4], "whiff": false, "hcd": 0.1})
	s.append({"id": "chain_whip_dash_attack", "ds": 5, "su": 0.1, "ac": 0.25, "rc": 0.25, "windows": [Vector2(0.1, 0.35)], "dmg": 14.0, "style": "chain_whip_dash_attack_hit", "tags": ["dash"], "hitstop": 0.08,
		"contact": 0.5, "arc": [3, 0.5, 1.5, 4.0, 20.0, 4.0, -1.0], "move": 2.5, "whiff": false, "hcd": 0.1, "queue": Vector2(0.41, 0.5995), "follow": ["chain_whip_light_2"]})
	open_heavies(s, "chain_whip_light_1")
	return s

func whip_clips(rest: Dictionary) -> Dictionary:
	var c := {}
	var R := func(t: float): return rest_of(rest, t)
	var wp := "Motor/ArmRig/Forearm/Sword/WhipRig"
	# helper: chain property tracks from [[t, reach, curl, droop, wave]]
	var chain := func(keys: Array) -> Array:
		var rr := []
		var cc := []
		var dd := []
		var ww := []
		for k in keys:
			rr.append([k[0], k[1], 1.0])
			cc.append([k[0], k[2], 1.0])
			dd.append([k[0], k[3], 1.0])
			ww.append([k[0], k[4] if k.size() > 4 else 0.0, 1.0])
		return [[wp + ":reach", rr], [wp + ":curl", cc], [wp + ":droop", dd], [wp + ":wave", ww]]
	c["idle_anim"] = {"length": 1.6, "loop": true, "interp": 2, "r": [R.call(0.0), rest_of(rest, 0.8, 0.02, 3.0, 0.6), R.call(1.6)], "extras": chain.call([[0.0, 0.2, 5.5, 0.9, 0.0], [0.8, 0.22, 5.2, 1.0, 0.3], [1.6, 0.2, 5.5, 0.9, 0.0]])}
	c["move_anim"] = {"length": 0.5, "loop": true, "interp": 2, "r": [rest_of(rest, 0.0, 0.0, -4.0, -6.0), rest_of(rest, 0.25, 0.04, 5.0, -6.0), rest_of(rest, 0.5, 0.0, -4.0, -6.0)], "extras": chain.call([[0.0, 0.24, 5.5, 0.9, 0.3], [0.25, 0.26, 5.0, 1.0, 0.6], [0.5, 0.24, 5.5, 0.9, 0.3]])}
	# light 1: long horizontal sweep right -> left (0.45); the chain lags the arm then snaps straight
	c["chain_whip_light_1_anim"] = {"length": 0.45, "r": [R.call(0.0),
		row(0.06, Vector3(8, -4, 0), Vector2(0, 14), Vector3.ZERO, Vector3(0, 0.02, 0.1), 8.0, 0.6),
		row(0.1, Vector3(18, 0, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, 0.1), 8.0),
		row(0.2, Vector3(150, 0, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, -0.12), -10.0, 1.0),
		row(0.3, Vector3(160, -2, 0), Vector2(-8, 0), Vector3.ZERO, Vector3(0, 0, -0.1), -8.0, 0.5), R.call(0.45)],
		"extras": chain.call([[0.0, 0.2, 5.5, 0.9], [0.07, 0.7, 1.4, 0.15], [0.1, 1.0, 0.0, 0.0], [0.18, 1.0, -1.1, 0.0, 0.4], [0.26, 1.0, 0.3, 0.0, 0.2], [0.34, 0.8, 1.2, 0.2], [0.45, 0.2, 5.5, 0.9]])}
	c["chain_whip_light_2_anim"] = {"length": 0.45, "r": [R.call(0.0),
		row(0.06, Vector3(172, -4, 0), Vector2(0, 14), Vector3.ZERO, Vector3(0, 0.02, 0.1), -6.0, 0.6),
		row(0.1, Vector3(162, 0, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, 0.1), -6.0),
		row(0.2, Vector3(24, 0, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, -0.12), 8.0, 1.0),
		row(0.3, Vector3(14, -2, 0), Vector2(8, 0), Vector3.ZERO, Vector3(0, 0, -0.1), 6.0, 0.5), R.call(0.45)],
		"extras": chain.call([[0.0, 0.2, 5.5, 0.9], [0.07, 0.7, -1.4, 0.15], [0.1, 1.0, 0.0, 0.0], [0.18, 1.0, 1.1, 0.0, -0.4], [0.26, 1.0, -0.3, 0.0, -0.2], [0.34, 0.8, -1.2, 0.2], [0.45, 0.2, 5.5, 0.9]])}
	# light 3: overhead slam (0.52)
	c["chain_whip_light_3_anim"] = {"length": 0.52, "r": [R.call(0.0),
		row(0.08, Vector3(70, 78, 0), Vector2(0, 14), Vector3.ZERO, Vector3(0, 0.14, 0.1), 10.0, 0.6),
		row(0.12, Vector3(82, 74, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0.15, 0.08), 12.0),
		row(0.22, Vector3(92, -6, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, -0.1, -0.18), -22.0, 1.0),
		row(0.34, Vector3(92, -10, 0), Vector2(0, 6), Vector3.ZERO, Vector3(0, -0.1, -0.16), -18.0, 0.5), R.call(0.52)],
		"extras": chain.call([[0.0, 0.2, 5.5, 0.9], [0.08, 0.6, 0.4, -1.2], [0.14, 1.0, 0.0, -1.0], [0.22, 1.0, 0.0, 0.35, 0.2], [0.34, 1.0, 0.0, 0.7], [0.52, 0.2, 5.5, 0.9]])}
	# 360 spin (0.85): arm swings out and round a full turn; chain trails
	c["chain_whip_heavy_spin_anim"] = {"length": 0.85, "r": [R.call(0.0),
		row(0.12, Vector3(-30, -8, 0), Vector2(0, 20), Vector3.ZERO, Vector3(-0.05, 0.02, 0.1), 12.0, 0.6),
		row(0.25, Vector3(-10, 0, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, 0.05), 14.0),
		row(0.46, Vector3(350, 0, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, 0.0), 0.0, 1.0),
		row(0.55, Vector3(372, 0, 0), Vector2(-10, 0), Vector3.ZERO, Vector3(0, 0, 0.0), -6.0, 0.5), R.call(0.85)],
		"extras": chain.call([[0.0, 0.2, 5.5, 0.9], [0.12, 0.55, 1.0, 0.2], [0.25, 0.75, -0.7, 0.0], [0.46, 0.75, -0.9, 0.0], [0.55, 0.7, 0.0, 0.1], [0.85, 0.2, 5.5, 0.9]])}
	# grapple lash (0.7): coil back, whip straight out and hold, drag back
	c["chain_whip_grapple_anim"] = {"length": 0.7, "r": [R.call(0.0),
		row(0.1, Vector3(40, 62, 0), Vector2(0, 24), Vector3.ZERO, Vector3(-0.05, 0.12, 0.14), 12.0, 0.6),
		row(0.2, Vector3(88, 10, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, -0.2), -16.0, 1.0),
		row(0.36, Vector3(88, 10, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, -0.22), -16.0, 0.5),
		row(0.52, Vector3(70, -10, 0), Vector2(0, 30), Vector3.ZERO, Vector3(0, 0, 0.1), 0.0, 1.0), R.call(0.7)],
		"extras": chain.call([[0.0, 0.2, 5.5, 0.9], [0.1, 0.5, 2.4, -0.6], [0.2, 1.0, 0.0, 0.0], [0.36, 1.0, 0.0, 0.0], [0.52, 0.5, 1.2, 0.3], [0.7, 0.2, 5.5, 0.9]])}
	# dash lash (0.6)
	c["chain_whip_dash_attack_anim"] = {"length": 0.6, "r": [R.call(0.0),
		row(0.1, Vector3(60, 30, 0), Vector2(0, 30), Vector3.ZERO, Vector3(0, 0.05, 0.16), 14.0, 0.6),
		row(0.2, Vector3(90, 4, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, -0.3), -24.0, 1.0),
		row(0.38, Vector3(92, 4, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, -0.3), -22.0, 0.5), R.call(0.6)],
		"extras": chain.call([[0.0, 0.2, 5.5, 0.9], [0.1, 0.6, 1.0, 0.0], [0.2, 1.0, 0.0, 0.0], [0.38, 1.0, 0.0, 0.05, 0.2], [0.6, 0.2, 5.5, 0.9]])}
	return c
