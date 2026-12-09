class_name WhipRig
extends WeaponRig
## Gravechain rig. A procedural chain of LINKS segments walked from the hand each frame:
##   reach  0 = bunched coil at the hand .. 1 = fully extended (4.9 m)
##   curl   total horizontal bend in radians (positive = counter-clockwise from above)
##   droop  total downward sag in radians
##   wave   amplitude of an S-shaped ripple
## The four values are animated by the weapon clips, so every whip move is authored data.

const LINKS := 18
const LINK_LEN := 0.27
const TRAIL_BACK := 5
const GRAB_HOLD := 0.35 # seconds the chain stays pinned to the grappled enemy
const GRAB_FADE := 0.15
const GRAB_HEIGHT := 1.0 # aim at the target's chest, not its feet
const GRAB_SAG := 0.12 # slack in the pinned chain (fraction of its length)

@export var reach := 0.12
@export var curl := 0.0
@export var droop := 0.0
@export var wave := 0.0

var _links: Array[Node3D] = []
var _tip_blade: Node3D
var _base_marker: Node3D
var _tip_marker: Node3D
var _weights: Array[float] = []
var _time := 0.0
var _glows: Array = []
var _flare := 0.0
var _sparks: CPUParticles3D
var _grab: Node3D
var _grab_left := 0.0

func _ready() -> void:
	var chain := get_node_or_null("Chain") as Node3D
	if chain != null:
		for i in LINKS:
			var link := chain.get_node_or_null("Link%02d" % i) as Node3D
			if link != null:
				_links.append(link)
	_tip_blade = get_node_or_null("Chain/Link%02d/BoneTip" % (LINKS - 1)) as Node3D
	_base_marker = get_node_or_null("TrailBase") as Node3D
	_tip_marker = get_node_or_null("TrailTip") as Node3D
	_sparks = get_node_or_null("Sparks") as CPUParticles3D
	var total := 0.0
	for i in LINKS:
		var w := 0.4 + float(i) / float(LINKS - 1)
		_weights.append(w)
		total += w
	for i in LINKS:
		_weights[i] /= total
	_glows = RigGlow.collect(self)
	_solve()

func on_action(_action_id: StringName, phase: String, _elapsed: float) -> void:
	if phase == "active":
		_flare = maxf(_flare, 0.5)

func on_hit(_event: Dictionary) -> void:
	_flare = 1.3

func on_grapple(target: Node3D) -> void:
	_grab = target
	_grab_left = GRAB_HOLD + GRAB_FADE

func on_issen(_kind: String) -> void:
	_flare = 2.0

func _process(delta: float) -> void:
	_time += delta
	_flare = maxf(_flare - delta * 4.0, 0.0)
	_grab_left = maxf(_grab_left - delta, 0.0)
	RigGlow.set_mult(_glows, 1.0 + _flare)
	if _sparks != null:
		_sparks.emitting = reach > 0.4
	_solve()

func _solve() -> void:
	if _links.is_empty():
		return
	var pos := Vector3.ZERO
	var yaw := 0.0
	var pitch := 0.0
	var step := LINK_LEN * lerpf(0.3, 1.0, clampf(reach, 0.0, 1.0))
	var positions: Array[Vector3] = []
	var bases: Array[Basis] = []
	for i in _links.size():
		var t := float(i) / float(maxi(_links.size() - 1, 1))
		yaw += curl * _weights[i] + wave * 0.12 * sin(t * 9.0 + _time * 3.0) * t
		pitch -= droop * _weights[i]
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pitch)
		bases.append(basis)
		positions.append(pos)
		pos += basis.x * step
	var scale_x: Array[float] = []
	scale_x.resize(_links.size())
	scale_x.fill(step / LINK_LEN)
	var tip := pos
	var grab_w := _grab_weight()
	if grab_w > 0.0:
		# Pin the end of the chain to the grappled enemy: straight line hand -> target with a little slack.
		var chain := get_node_or_null("Chain") as Node3D
		var goal := chain.to_local(_grab.global_position + Vector3(0.0, GRAB_HEIGHT, 0.0)) if chain != null else tip
		var dist := goal.length()
		if dist > 0.05:
			var dir := goal / dist
			var side := dir.cross(Vector3.UP)
			side = side.normalized() if side.length_squared() > 0.0001 else Vector3.BACK
			var up := side.cross(dir)
			var line_basis := Basis(dir, up, side)
			var n := _links.size()
			var line_pos: Array[Vector3] = []
			for i in n:
				var t := float(i) / float(n - 1)
				line_pos.append(dir * dist * t + Vector3.DOWN * dist * GRAB_SAG * sin(t * PI))
			for i in n:
				var nxt := line_pos[i + 1] if i < n - 1 else goal
				var seg := nxt - line_pos[i]
				var seg_len := maxf(seg.length(), 0.001)
				var b := line_basis
				if seg_len > 0.002:
					var x := seg / seg_len
					var z := x.cross(Vector3.UP)
					z = z.normalized() if z.length_squared() > 0.0001 else side
					b = Basis(x, z.cross(x), z)
				bases[i] = Basis(bases[i].get_rotation_quaternion().slerp(b.get_rotation_quaternion(), grab_w))
				positions[i] = positions[i].lerp(line_pos[i], grab_w)
				scale_x[i] = lerpf(scale_x[i], seg_len / LINK_LEN, grab_w)
			tip = tip.lerp(goal, grab_w)
	for i in _links.size():
		_links[i].transform = Transform3D(bases[i] * Basis.from_scale(Vector3(scale_x[i], 1.0, 1.0)), positions[i])
	if _tip_marker != null:
		_tip_marker.position = tip
	if _base_marker != null:
		_base_marker.position = positions[maxi(positions.size() - TRAIL_BACK, 0)]
	if _sparks != null:
		_sparks.position = tip

func _grab_weight() -> float:
	if _grab_left <= 0.0 or _grab == null or not is_instance_valid(_grab):
		return 0.0
	return smoothstep(0.0, 1.0, clampf(_grab_left / GRAB_FADE, 0.0, 1.0))
