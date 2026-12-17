class_name ProceduralLocomotion
extends Node

## Reusable procedural body animation for the primitive-built characters (player ronin, grunt, elite).
## Drives leg/foot stepping, hip bob and sway, torso counter-rotation, spring-lagged cloth/armour,
## idle breathing and per-state poses from the measured horizontal speed and the owner's
## get_state_label(). Every part's rest transform is stored at _ready and rewritten each frame as
## rest + offset, so nothing drifts. The enemy scripts own Body scale / root transforms; this node
## only writes position/rotation (and for the grunt torso, x/z + rotation) of individual parts.
##
## Conventions (all node-local, model faces -Z): rotation about X by +theta moves points below the
## pivot forward and points above it backward. +yaw turns the front toward -X (left).

enum Kind { PLAYER, GRUNT, ELITE }

const BLEND_TIME := 0.05          # smoothing constant: idle<->walk settles in about 0.15s
const MAX_DT := 1.0 / 30.0

## Attack twist keyframes by action id: [progress, yaw, pitch, roll, forward shift] (radians / metres).
const ATTACK_KEYS := {
	&"light_opener": [[0.0, -0.20, 0.06, 0.0, 0.0], [0.30, -0.45, 0.10, 0.04, 0.0], [0.55, 0.50, -0.10, -0.04, -0.06], [1.0, 0.15, 0.0, 0.0, 0.0]],
	&"light_follow": [[0.0, 0.20, 0.06, 0.0, 0.0], [0.30, 0.45, 0.10, -0.04, 0.0], [0.55, -0.50, -0.10, 0.04, -0.06], [1.0, -0.15, 0.0, 0.0, 0.0]],
	&"light_finish": [[0.0, 0.0, 0.20, 0.0, 0.0], [0.35, 0.0, 0.28, 0.0, 0.04], [0.6, 0.0, -0.42, 0.0, -0.12], [1.0, 0.0, -0.1, 0.0, 0.0]],
	&"heavy_finish": [[0.0, -0.30, 0.12, 0.0, 0.0], [0.35, -0.75, 0.18, 0.06, 0.0], [0.65, 1.55, -0.15, -0.06, -0.08], [1.0, 0.5, 0.0, 0.0, 0.0]],
	&"heavy_neutral": [[0.0, -0.30, 0.12, 0.0, 0.0], [0.35, -0.75, 0.18, 0.06, 0.0], [0.65, 1.55, -0.15, -0.06, -0.08], [1.0, 0.5, 0.0, 0.0, 0.0]],
	&"dash_attack": [[0.0, 0.0, -0.30, 0.0, -0.10], [0.5, 0.1, -0.46, 0.0, -0.22], [1.0, 0.0, -0.25, 0.0, -0.08]],
}

## Which pose-group a part belongs to: "upper" follows torso twist/lean/bob, "hips" follows bob/sway only.
const NONE := ""

var kind: Kind = Kind.PLAYER
var enabled := true

var _root: Node3D
var _motor: Node3D
var _presenter: Node
var _anim: AnimationPlayer
var _body: Node3D
var _parts: Array = []            # {node, key, group, pivot, rest_pos, rest_rot, rest_basis, skip_y}
var _upper_pivot := Vector3.ZERO
var _springs: Dictionary = {}
var _phase := 0.0                 # leg cycles (one cycle = two steps)
var _w := 0.0                     # walk weight 0..1
var _t := 0.0
var _last_pos := Vector3.ZERO
var _have_last := false
var _speed := 0.0
var _vf := 0.0
var _vl := 0.0
var _attack_time := 0.0
var _plant_count := 0
var _off: Dictionary = {}
var _extra_nodes: Array = []

# Tuning per kind, filled in _setup.
var _ref_speed := 5.0
var _stride := 1.4

func _ready() -> void:
	process_physics_priority = 1001
	_root = (owner if owner != null else get_parent()) as Node3D
	if _root == null:
		set_physics_process(false)
		return
	if _root.has_node("Motor"):
		kind = Kind.PLAYER
		_motor = _root.get_node("Motor") as Node3D
		_body = _motor.get_node_or_null("Body") as Node3D
		_presenter = _root.get_node_or_null("WeaponPresenter")
		_anim = _root.get_node_or_null("AnimationPlayer") as AnimationPlayer
		_setup_player()
	elif _root.get_node_or_null("Body/Helm") != null:
		kind = Kind.ELITE
		_setup_elite()
	else:
		kind = Kind.GRUNT
		_setup_grunt()
	if _parts.is_empty():
		set_physics_process(false)

# ---- setup ------------------------------------------------------------------------------------

func _add(node: Node3D, key: String, group: String, pivot: Vector3, skip_y := false) -> void:
	if node == null:
		return
	_parts.append({
		"node": node, "key": key, "group": group, "pivot": pivot,
		"rest_pos": node.position, "rest_rot": node.rotation,
		"rest_basis": Basis.from_euler(node.rotation), "skip_y": skip_y,
	})

func _add_path(base: Node3D, path: String, group: String, pivot: Vector3, skip_y := false) -> void:
	var n := base.get_node_or_null(path) as Node3D
	if n != null:
		_add(n, path.get_file(), group, pivot, skip_y)

func _setup_player() -> void:
	_ref_speed = 5.0
	_stride = 1.5
	_upper_pivot = Vector3(0, -0.1, 0)
	if _body == null:
		return
	var hip_l := Vector3(-0.14, -0.4, 0)
	var hip_r := Vector3(0.14, -0.4, 0)
	_add_path(_body, "FootL", NONE, hip_l)
	_add_path(_body, "FootR", NONE, hip_r)
	_add_path(_body, "ShinL", NONE, hip_l)
	_add_path(_body, "ShinR", NONE, hip_r)
	_add_path(_body, "Hakama", "hips", Vector3(0, -0.2, 0))
	_add_path(_body, "HakamaFold", "hips", Vector3(0, -0.2, 0))
	_add_path(_body, "HaoriSkirt", "hips", Vector3(0, 0.1, 0))
	for n in ["Torso", "Obi", "Collar", "Shoulders", "Neck"]:
		_add_path(_body, n, "upper", Vector3.ZERO)
	for n in ["Head", "Kasa", "KasaKnob"]:
		_add_path(_body, n, "upper", Vector3(0, 0.6, 0))
	for n in ["Scarf"]:
		_add_path(_body, n, "upper", Vector3.ZERO)
	_add_path(_body, "ScarfTail", "upper", Vector3(-0.06, 0.52, 0.05))
	_add_path(_body, "ScarfTail2", "upper", Vector3(0.08, 0.5, 0.05))
	_add_path(_body, "SashTail", "hips", Vector3(0.1, 0.09, 0.27))
	for n in ["Saya", "SayaTip", "Tsuka"]:
		_add_path(_body, n, "upper", Vector3(-0.29, 0.1, -0.1))
	for n in ["UpperArmL", "ForearmL", "HandL"]:
		_add_path(_body, n, "upper", Vector3(-0.34, 0.46, 0))

func _setup_grunt() -> void:
	_ref_speed = 2.6
	_stride = 1.3
	_upper_pivot = Vector3(0, 0.6, 0)
	var hip_l := Vector3(-0.2, 0.55, 0)
	var hip_r := Vector3(0.2, 0.55, 0)
	_add_path(_root, "Body/LegL", NONE, hip_l)
	_add_path(_root, "Body/LegR", NONE, hip_r)
	_add_path(_root, "Body/FootL", NONE, hip_l)
	_add_path(_root, "Body/FootR", NONE, hip_r)
	_add_path(_root, "Body/Kusazuri", "hips", Vector3(0, 0.7, 0))
	_add_path(_root, "Mesh", "upper", Vector3.ZERO, true)
	_add_path(_root, "Body/BackPlate", "upper", Vector3(0, 1.2, 0.3))
	for n in ["PauldronL", "PauldronL2"]:
		_add_path(_root, "Body/" + n, "upper", Vector3(-0.46, 1.25, -0.08))
	for n in ["PauldronR", "PauldronR2"]:
		_add_path(_root, "Body/" + n, "upper", Vector3(0.46, 1.25, -0.08))
	_add_path(_root, "Body/ArmL", "upper", Vector3(-0.46, 1.2, -0.1))
	_add_path(_root, "Body/ArmR", "upper", Vector3(0.46, 1.2, -0.1))
	for n in ["Body/Head", "Body/Jingasa", "Accents/EyeL", "Accents/EyeR", "Accents/HatTrim"]:
		_add_path(_root, n, "upper", Vector3(0, 1.15, -0.3))
	_add_path(_root, "Accents/Belt", "upper", Vector3.ZERO)
	_add_path(_root, "Accents/SpearShaft", "upper", Vector3(0.46, 0.98, -0.22))
	_add_path(_root, "Accents/SpearBlade", "upper", Vector3(0.46, 0.98, -0.22))
	_add_path(_root, "Accents/FlagPole", "upper", Vector3(0.18, 1.3, 0.38))
	_add_path(_root, "Accents/Flag", "upper", Vector3(0.18, 1.3, 0.38))

func _setup_elite() -> void:
	_ref_speed = 2.4
	_stride = 2.0
	_upper_pivot = Vector3(0, 0.55, 0)
	var legs := Node3D.new()
	legs.name = "EliteLegs"
	_root.add_child.call_deferred(legs)
	_extra_nodes.append(legs)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.13, 0.12, 0.15)
	mat.metallic = 0.5
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.9, 0.32, 0.05)
	gold.metallic = 0.3
	gold.emission_enabled = true
	gold.emission = Color(1, 0.35, 0.05)
	gold.emission_energy_multiplier = 1.2
	for side in [-1.0, 1.0]:
		var hip := Vector3(side * 0.32, 0.6, 0)
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.36, 0.62, 0.4)
		leg.mesh = lm
		leg.material_override = mat
		leg.position = Vector3(side * 0.32, 0.31, 0)
		legs.add_child(leg)
		var boot := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.42, 0.14, 0.6)
		boot.mesh = bm
		boot.material_override = gold
		boot.position = Vector3(side * 0.32, 0.07, -0.08)
		legs.add_child(boot)
		var tag := "L" if side < 0.0 else "R"
		_add(leg, "Leg" + tag, NONE, hip)
		_add(boot, "Boot" + tag, NONE, hip)
	_add_path(_root, "Body/Torso", "upper", Vector3.ZERO)
	_add_path(_root, "Body/Belt", "hips", Vector3.ZERO)
	_add_path(_root, "Body/PauldronL", "upper", Vector3(-0.85, 1.6, 0))
	_add_path(_root, "Body/PauldronR", "upper", Vector3(0.85, 1.6, 0))
	_add_path(_root, "Body/Helm", "upper", Vector3(0, 1.95, 0))
	_add_path(_root, "Body/Crest", "upper", Vector3(0, 1.95, 0))

# ---- helpers ----------------------------------------------------------------------------------

func _sp(key: String, target: float, delta: float, freq := 16.0, damp := 0.75) -> float:
	var s: Vector2 = _springs.get(key, Vector2(target, 0.0))
	var a := (target - s.x) * freq * freq - 2.0 * damp * freq * s.y
	s.y += a * delta
	s.x += s.y * delta
	_springs[key] = s
	return s.x

func _kick(key: String, impulse: float) -> void:
	var s: Vector2 = _springs.get(key, Vector2.ZERO)
	s.y += impulse
	_springs[key] = s

func _o(key: String, rot: Vector3 = Vector3.ZERO, pos: Vector3 = Vector3.ZERO) -> void:
	var cur: Array = _off.get(key, [Vector3.ZERO, Vector3.ZERO])
	_off[key] = [(cur[0] as Vector3) + rot, (cur[1] as Vector3) + pos]

static func _sample(keys: Array, p: float) -> Array:
	p = clampf(p, 0.0, 1.0)
	for i in range(1, keys.size()):
		var a: Array = keys[i - 1]
		var b: Array = keys[i]
		if p <= float(b[0]):
			var span := maxf(float(b[0]) - float(a[0]), 0.0001)
			var f := smoothstep(0.0, 1.0, (p - float(a[0])) / span)
			var out := []
			for j in range(1, 5):
				out.append(lerpf(float(a[j]), float(b[j]), f))
			return out
	var last: Array = keys[keys.size() - 1]
	return [last[1], last[2], last[3], last[4]]

func _measure(delta: float) -> void:
	var vel := Vector3.ZERO
	if kind == Kind.PLAYER:
		vel = (_motor as CharacterBody3D).velocity if _motor is CharacterBody3D else Vector3.ZERO
		vel.y = 0.0
		vel = _motor.global_basis.inverse() * vel
	else:
		var pos := _root.global_position
		if _have_last and delta > 0.0:
			vel = (pos - _last_pos) / delta
		_last_pos = pos
		_have_last = true
		vel.y = 0.0
		vel = _root.global_basis.inverse() * vel
	_speed = Vector2(vel.x, vel.z).length()
	_vf = -vel.z
	_vl = vel.x

func _label() -> String:
	if _root.has_method("get_state_label"):
		return String(_root.call("get_state_label"))
	return "idle"

# ---- per frame --------------------------------------------------------------------------------

func get_walk_weight() -> float:
	return _w

func get_phase() -> float:
	return _phase

## Resets every animated part to its rest transform (also used when the owner dies/fades).
func restore_rest() -> void:
	for p in _parts:
		var n: Node3D = p.node
		if is_instance_valid(n):
			n.position = p.rest_pos
			n.rotation = p.rest_rot

func _physics_process(delta: float) -> void:
	if not enabled:
		return
	delta = minf(delta, MAX_DT)
	if delta <= 0.0:
		return
	var label := _label()
	if kind != Kind.PLAYER and label == "dead":
		return  # the enemy script fades/shrinks the body; leave it as is
	_t += delta
	_measure(delta)
	_off.clear()

	var gate := 1.0
	var pose := {"pitch": 0.0, "yaw": 0.0, "roll": 0.0, "drop": 0.0, "fwd": 0.0, "split": 0.0, "spread": 0.0, "legback": 0.0, "limp": 0.0}
	if kind == Kind.PLAYER:
		gate = _player_pose(label, pose, delta)
	else:
		gate = _enemy_pose(label, pose, delta)

	var target_w := clampf(_speed / _ref_speed, 0.0, 1.0) * gate if _speed > 0.15 else 0.0
	_w += (target_w - _w) * (1.0 - exp(-delta / BLEND_TIME))
	if _w < 0.002 and target_w == 0.0:
		_w = 0.0
	var r := clampf(_speed / _ref_speed, 0.0, 1.0)
	var cycles := minf(_speed / _stride, 4.5) if _w > 0.0 else 0.0
	var prev_phase := _phase
	_phase = fposmod(_phase + cycles * delta, 1.0)
	var a := _phase * TAU
	var sL := sin(a)
	var cL := cos(a)
	var w := _w

	# Foot plants: legs reach full forward extension at phase 0.25 (left) and 0.75 (right).
	var plants := int(floor(prev_phase * 2.0 - 0.5)) != int(floor(_phase * 2.0 - 0.5))
	if plants and w > 0.3:
		_plant(w)

	# Smoothed pose channels.
	var pitch := _sp("pitch", float(pose.pitch) - 0.16 * r * w * (1.0 if kind == Kind.PLAYER else 0.8), delta, 18.0, 0.55)
	var yaw := _sp("yaw", float(pose.yaw), delta, 20.0, 0.8)
	var roll := _sp("roll", float(pose.roll) + (-_vl / _ref_speed) * 0.1, delta, 16.0, 0.7)
	var drop := _sp("drop", float(pose.drop), delta, 18.0, 0.8)
	var fwd := _sp("fwd", float(pose.fwd), delta, 18.0, 0.8)
	var split := _sp("split", float(pose.split), delta, 16.0, 0.85)
	var spread := _sp("spread", float(pose.spread), delta, 16.0, 0.85)
	var legback := _sp("legback", float(pose.legback), delta, 14.0, 0.8)
	var lag := _sp("lag", -(_vf / _ref_speed) * 0.4, delta, 11.0, 0.35)   # cloth trails behind
	var shake := _sp("shake", 0.0, delta, 22.0, 0.3)
	var breath := sin(_t * 2.3)
	var idle_k := 1.0 - w

	var amp := 0.0
	var lift := 0.0
	var limp := float(pose.limp)
	match kind:
		Kind.PLAYER:
			amp = 0.45 + 0.15 * r
			lift = 0.09 + 0.07 * r
		Kind.GRUNT:
			amp = 0.4 + 0.1 * r
			lift = 0.07
		Kind.ELITE:
			amp = 0.42
			lift = 0.14
	# Per-leg amplitude: the grunt favours one side and drags the other.
	var ampL := amp * (1.0 - 0.3 * limp)
	var ampR := amp
	var liftL := lift
	var liftR := lift * (1.0 - 0.65 * limp)
	var angL := ampL * sL * w + split + legback
	var angR := -ampR * sL * w - split + legback
	var upL := liftL * maxf(0.0, cL) * w
	var upR := liftR * maxf(0.0, -cL) * w

	# Hip bob: highest when the legs cross vertical, lowest at full stride.
	var bob_amp := 0.055 if kind == Kind.PLAYER else 0.05 if kind == Kind.GRUNT else 0.07
	var bob := bob_amp * cos(2.0 * a) * w
	if kind == Kind.GRUNT:
		bob -= 0.02 * w * (0.5 + 0.5 * cL) * limp   # dips onto the short leg
	var sway_x := (0.035 if kind == Kind.PLAYER else 0.04 if kind == Kind.GRUNT else 0.06) * sL * w
	var breathe_y := 0.01 * breath * idle_k * (0.6 if kind == Kind.PLAYER else 1.0)
	var upper_roll := roll + (0.07 if kind == Kind.PLAYER else 0.09 if kind == Kind.GRUNT else 0.08) * sL * w + 0.012 * sin(_t * 0.7) * idle_k
	var upper_yaw := yaw + (0.2 if kind == Kind.PLAYER else 0.14 if kind == Kind.GRUNT else 0.14) * sL * w
	var upper_pitch := pitch + 0.012 * breath * idle_k
	var upper_y := bob + breathe_y - drop + shake
	var upper_pos := Vector3(sway_x, upper_y, fwd)
	var upper := _group(upper_pitch, upper_yaw, upper_roll, upper_pos, _upper_pivot)
	var hips := _group(0.0, 0.0, 0.0, Vector3(sway_x, bob + breathe_y - drop * 0.5 + shake, fwd * 0.5), Vector3.ZERO)

	# Legs (+ spread for stances).
	_o("FootL", Vector3(angL, 0, 0), Vector3(-spread, upL, 0))
	_o("FootR", Vector3(angR, 0, 0), Vector3(spread, upR, 0))
	var shin_k := 1.0
	_o("ShinL", Vector3(angL * shin_k + 0.25 * upL / maxf(lift, 0.01) * w, 0, 0), Vector3(-spread, upL * 0.5, 0))
	_o("ShinR", Vector3(angR * shin_k + 0.25 * upR / maxf(lift, 0.01) * w, 0, 0), Vector3(spread, upR * 0.5, 0))
	_o("LegL", Vector3(angL, 0, 0), Vector3(-spread, upL * 0.4, 0))
	_o("LegR", Vector3(angR, 0, 0), Vector3(spread, upR * 0.4, 0))
	_o("BootL", Vector3(angL, 0, 0), Vector3(-spread, upL, 0))
	_o("BootR", Vector3(angR, 0, 0), Vector3(spread, upR, 0))

	# Secondary motion (spring lag + stride-driven flutter).
	var skirt := lag + 0.2 * sin(2.0 * a + 0.8) * w + 0.02 * breath * idle_k
	var skirt_roll := -0.14 * sL * w
	var flutter_k := 0.5 + 0.5 * r
	var scarf := lag * 1.5 - 0.12 * flutter_k * w * sin(2.0 * a + 1.3) - 0.05 * idle_k * sin(_t * 2.1)
	_o("Hakama", Vector3(skirt, 0, skirt_roll))
	_o("HakamaFold", Vector3(skirt * 1.2, 0, skirt_roll))
	_o("HaoriSkirt", Vector3(skirt * 0.8, 0, skirt_roll * 0.7))
	_o("Kusazuri", Vector3(skirt * 1.1, 0, skirt_roll))
	_o("ScarfTail", Vector3(scarf, 0.12 * sin(_t * 2.7) * idle_k + _vl * 0.02, 0.03 * sin(2.0 * a) * w))
	_o("ScarfTail2", Vector3(scarf * 1.2 - 0.04 * sin(2.0 * a), -0.14 * sin(_t * 2.3 + 1.0) * idle_k - _vl * 0.02, 0.0))
	_o("SashTail", Vector3(skirt * 1.4, 0, 0.06 * sin(2.0 * a + 0.4) * w))
	_o("Saya", Vector3(-0.05 * sin(2.0 * a) * w, 0, 0))
	_o("SayaTip", Vector3(-0.05 * sin(2.0 * a) * w, 0, 0))
	_o("Tsuka", Vector3(-0.05 * sin(2.0 * a) * w, 0, 0))
	# Head and hat stay level while the torso pitches/rolls.
	var head_pitch := -0.45 * upper_pitch + 0.03 * lag
	var head_roll := -0.5 * upper_roll
	for k in ["Head", "Kasa", "KasaKnob", "Jingasa", "EyeL", "EyeR", "HatTrim", "Helm", "Crest"]:
		_o(k, Vector3(head_pitch, -0.35 * upper_yaw, head_roll))
	# Arms: the player's left arm counter-swings; grunt arms swing loosely; spear/flag/pauldrons lag.
	var arm_gate := 1.0 - clampf(absf(float(pose.yaw)) * 1.2, 0.0, 0.6)
	var arm_l := -0.55 * sL * w * arm_gate + 0.03 * breath * idle_k
	var arm_r := 0.55 * sL * w
	if kind == Kind.PLAYER:
		_o("UpperArmL", Vector3(arm_l, 0, 0))
		_o("ForearmL", Vector3(arm_l * 1.25 - 0.1 * w, 0, 0))
		_o("HandL", Vector3(arm_l * 1.4, 0, 0))
	elif kind == Kind.GRUNT:
		_o("ArmL", Vector3(arm_l * 0.9 + 0.05, 0, 0))
		_o("ArmR", Vector3(0.12 * sin(2.0 * a + 0.5) * w, 0, 0))
		var bob_spear := 0.1 * sin(2.0 * a + 1.0) * w + 0.03 * breath * idle_k
		_o("SpearShaft", Vector3(bob_spear, 0, 0))
		_o("SpearBlade", Vector3(bob_spear, 0, 0))
		_o("Flag", Vector3(lag * 0.8, 0.15 * sin(a * 2.0 + 2.0) * w + 0.06 * sin(_t * 2.0) * idle_k, 0))
		_o("FlagPole", Vector3(lag * 0.4, 0, 0))
		for k in ["PauldronL", "PauldronL2"]:
			_o(k, Vector3(arm_l * 0.15, 0, 0.05 * lag))
		for k in ["PauldronR", "PauldronR2"]:
			_o(k, Vector3(arm_r * 0.15, 0, -0.05 * lag))
	else:
		_o("PauldronL", Vector3(-0.1 * sL * w + shake * 1.5, 0, 0.1 * w * absf(sL) + 0.05 * breath * idle_k))
		_o("PauldronR", Vector3(0.1 * sL * w + shake * 1.5, 0, -0.1 * w * absf(sL) - 0.05 * breath * idle_k))
		_o("Belt", Vector3(skirt * 0.5, 0, skirt_roll * 0.5))

	# Weapon presenter owns the sword arm; its body lean is merged here so there is one Body writer.
	if kind == Kind.PLAYER and _body != null and not _body.has_meta(&"skeletal_model"):
		var lean := Vector3.ZERO
		if _presenter != null and _presenter.get("body_rot_out") is Vector3:
			lean = _presenter.get("body_rot_out")
		_body.rotation = lean

	_apply(upper, hips)

func _plant(w: float) -> void:
	match kind:
		Kind.ELITE:
			_kick("shake", -1.8 * w)
		Kind.GRUNT:
			_kick("shake", -0.5 * w)
		_:
			_kick("shake", -0.12 * w)

func _group(pitch: float, yaw: float, roll: float, pos: Vector3, pivot: Vector3) -> Transform3D:
	var basis := Basis.from_euler(Vector3(pitch, yaw, roll))
	return Transform3D(basis, pos + pivot - basis * pivot)

func _apply(upper: Transform3D, hips: Transform3D) -> void:
	for p in _parts:
		var n: Node3D = p.node
		if not is_instance_valid(n):
			continue
		var off: Array = _off.get(p.key, [Vector3.ZERO, Vector3.ZERO])
		var local := Basis.from_euler(off[0])
		var pivot: Vector3 = p.pivot
		var pos: Vector3 = pivot + local * ((p.rest_pos as Vector3) - pivot) + (off[1] as Vector3)
		var basis: Basis = local * (p.rest_basis as Basis)
		var g: Transform3D = upper if p.group == "upper" else hips if p.group == "hips" else Transform3D.IDENTITY
		pos = g * pos
		basis = g.basis * basis
		# Only touch the node when the pose actually changed: a write dirties the transform and the render instance.
		var cur_pos := n.position
		if p.skip_y:
			if cur_pos.x != pos.x or cur_pos.z != pos.z:
				n.position.x = pos.x
				n.position.z = pos.z
		elif cur_pos != pos:
			n.position = pos
		var euler := basis.get_euler()
		if n.rotation != euler:
			n.rotation = euler

# ---- state poses ------------------------------------------------------------------------------

## Fills pose targets for the player and returns the walk gate (how much stepping continues).
func _player_pose(label: String, pose: Dictionary, delta: float) -> float:
	var gate := 1.0
	if label.begins_with("attack:"):
		_attack_time += delta
		var id := StringName(label.substr(7))
		var keys: Array = ATTACK_KEYS.get(id, ATTACK_KEYS[&"light_opener"])
		var prog := minf(_attack_time / 0.5, 1.0)
		if _anim != null and _anim.is_playing() and _anim.current_animation_length > 0.0:
			prog = _anim.current_animation_position / _anim.current_animation_length
		var s := _sample(keys, prog)
		pose.yaw = s[0]
		pose.pitch = s[1]
		pose.roll = s[2]
		pose.fwd = s[3]
		pose.split = 0.3
		pose.spread = 0.03
		pose.drop = 0.05
		gate = 0.35
	else:
		_attack_time = 0.0
	match label:
		"dodge":
			pose.pitch = -0.3
			pose.drop = 0.17
			pose.spread = 0.03
			pose.split = 0.18
			gate = 0.0
		"guard":
			pose.pitch = 0.05
			pose.drop = 0.07
			pose.spread = 0.1
			pose.split = 0.1
			gate = 0.5
		"hitstun":
			pose.pitch = 0.38
			pose.fwd = 0.1
			pose.roll = 0.1 * sin(_t * 28.0)
			pose.drop = 0.05
			pose.split = -0.15
			gate = 0.0
		"dead":
			pose.pitch = -0.5
			pose.drop = 0.3
			pose.fwd = -0.06
			pose.legback = -0.75
			pose.split = 0.0
			gate = 0.0
		"issen":
			pose.pitch = -0.32
			pose.drop = 0.08
			pose.split = 0.3
			pose.fwd = -0.12
			gate = 0.0
	return gate

func _enemy_pose(label: String, pose: Dictionary, delta: float) -> float:
	var gate := 1.0
	var heavy := kind == Kind.ELITE
	if kind == Kind.GRUNT:
		pose.limp = 1.0
		pose.pitch = -0.1 + 0.03 * sin(_t * 0.9)   # hunched
		pose.roll = 0.03
	else:
		pose.limp = 0.0
	match label:
		"windup", "windup2", "windup_armor":
			pose.pitch = 0.28 if not heavy else 0.2
			pose.drop = -0.03
			pose.fwd = 0.08
			pose.split = 0.1
			gate = 0.2
		"lunge", "sweep", "combo", "active2":
			pose.pitch = -0.3
			pose.fwd = -0.1
			pose.split = 0.28
			pose.drop = 0.04
			gate = 0.2
		"broken", "stagger":
			pose.pitch = 0.22
			pose.roll = 0.2 * sin(_t * 12.0)
			pose.yaw = 0.15 * sin(_t * 9.0)
			pose.drop = 0.04
			gate = 0.0
		"hitstun":
			pose.pitch = 0.3
			pose.roll = 0.1 * sin(_t * 26.0)
			gate = 0.0
		"recovery":
			pose.pitch = -0.08
			gate = 0.4
	return gate

func _exit_tree() -> void:
	enabled = false
