class_name WhipRig
extends WeaponRig
## Mars rig. A procedural chain of LINKS segments walked from the hand each frame:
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
## Short rising whip snap: visual extension, not the long-range grapple.
const LIFT_REACH := 0.25
const LIFT_CURL := 0.27
const LIFT_DROOP := 0.32
const LIFT_WAVE := 0.24
const GRAB_SAG := 0.12 # slack in the pinned chain (fraction of its length)

## Original Lab kit: separate meshes, not the static curled display prop.
const ART: PackedScene = preload("res://game/weapons/chain_whip/mars/Mars-R5-GripParts.glb")
const CHAIN_START := 0.198  # centre of the chain-end collar in the source mesh
const LINK_ART_PITCH := 0.25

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
var _finish_flash: MeshInstance3D
var _flare := 0.0
var _sparks: CPUParticles3D
var _grab: Node3D
var _grab_left := 0.0
var _player: Node
var _lift := 0.0

func _ready() -> void:
	_restyle()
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

## Keep the original 18 solver nodes, all animation paths, trail markers and action signals.
## Bind three authored meshes once; each link instance shares the same GPU mesh/materials.
func _restyle() -> void:
	var art := ART.instantiate() as Node3D
	var grip_source := art.find_child("R2_Grip", true, false) as MeshInstance3D
	var link_source := art.find_child("R2_Link", true, false) as MeshInstance3D
	var head_source := art.find_child("R2_AmberHead", true, false) as MeshInstance3D
	assert(grip_source != null and link_source != null and head_source != null, "Mars part names changed")
	var handle := get_node("Handle") as MeshInstance3D
	handle.mesh = grip_source.mesh
	handle.material_override = null
	handle.transform = Transform3D.IDENTITY  # source leather waist spans +/- 8 cm around the origin
	for old_part: String in ["Pommel", "Ring"]:
		get_node(old_part).free()
	var chain := get_node("Chain") as Node3D
	chain.position = Vector3.RIGHT * CHAIN_START
	for i in LINKS:
		var link := chain.get_node("Link%02d" % i) as Node3D
		var rune := link.get_node_or_null("Rune")
		if rune != null:
			rune.free()
		var mesh := link.get_node("Mesh") as MeshInstance3D
		mesh.mesh = link_source.mesh
		mesh.material_override = null
		mesh.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * (i % 2)) * Basis.from_scale(Vector3(LINK_LEN / LINK_ART_PITCH, 1.0, 1.0)), Vector3.ZERO)
	var tip := chain.get_node("Link%02d/BoneTip" % (LINKS - 1)) as Node3D
	for child: Node in tip.get_children():
		if child.name == &"Glow":
			_finish_flash = child as MeshInstance3D
			_finish_flash.position.x = 0.19
			_finish_flash.scale = Vector3.ONE * 0.40
			_finish_flash.visible = false
		else:
			child.free()
	var head := MeshInstance3D.new()
	head.name = "AmberHead"
	head.mesh = head_source.mesh
	tip.add_child(head)
	tip.position.x = LINK_LEN
	art.free()

## Studio-only silhouette: use the live link solver, then frame its naturally curved chain face-on.
func prepare_for_display() -> void:
	super.prepare_for_display()
	set_process(false)
	reach = 0.30
	curl = 5.00
	droop = 0.0
	wave = 0.0
	_solve()
	(get_node("Chain") as Node3D).rotation.x = PI * 0.5

func mounts_at_palm_center() -> bool:
	return true

func guard_reach_adjustable() -> bool:
	return true

func on_equipped(player: Node) -> void:
	_player = player

func on_unequipped() -> void:
	_player = null
	_lift = 0.0

func on_action(action_id: StringName, phase: String, elapsed: float) -> void:
	_lift = 0.0
	if action_id == AshAerialMoveset.LAUNCHER and is_instance_valid(_player):
		var runner: ActionRunner = _player.get("action_runner") as ActionRunner
		if runner != null and runner.current_action != null:
			_lift = SkeletalAnimator.launcher_rise(SkeletalAnimator.launcher_progress(runner.current_action, elapsed))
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
	if _finish_flash != null:
		_finish_flash.visible = _flare > 0.01
	if _sparks != null:
		_sparks.emitting = reach > 0.4
	_solve()

func _solve() -> void:
	if _links.is_empty():
		return
	var pos := Vector3.ZERO
	var yaw := 0.0
	var pitch := 0.0
	var snap_reach := lerpf(reach, LIFT_REACH, _lift)
	var snap_curl := lerpf(curl, LIFT_CURL, _lift)
	var snap_droop := lerpf(droop, LIFT_DROOP, _lift)
	var snap_wave := lerpf(wave, LIFT_WAVE, _lift)
	var step := LINK_LEN * lerpf(0.3, 1.0, clampf(snap_reach, 0.0, 1.0))
	var positions: Array[Vector3] = []
	var bases: Array[Basis] = []
	for i in _links.size():
		var t := float(i) / float(maxi(_links.size() - 1, 1))
		yaw += snap_curl * _weights[i] + snap_wave * 0.12 * sin(t * 9.0 + _time * 3.0) * t
		pitch -= snap_droop * _weights[i]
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
	if _tip_blade != null:
		# the head must not squash with the last link's stretch (bunched coil / slack chain).
		_tip_blade.scale = Vector3(1.0 / maxf(scale_x[scale_x.size() - 1], 0.05), 1.0, 1.0)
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
