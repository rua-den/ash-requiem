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
const TRAIL_BACK := 3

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

func on_issen(_kind: String) -> void:
	_flare = 2.0

func _process(delta: float) -> void:
	_time += delta
	_flare = maxf(_flare - delta * 4.0, 0.0)
	RigGlow.set_mult(_glows, 1.0 + _flare)
	if _sparks != null:
		_sparks.amount_ratio = clampf(0.25 + reach * 0.75, 0.0, 1.0)
	_solve()

func _solve() -> void:
	if _links.is_empty():
		return
	var pos := Vector3.ZERO
	var yaw := 0.0
	var pitch := 0.0
	var step := LINK_LEN * lerpf(0.3, 1.0, clampf(reach, 0.0, 1.0))
	var positions: Array[Vector3] = []
	for i in _links.size():
		var t := float(i) / float(_links.size() - 1)
		yaw += curl * _weights[i] + wave * 0.12 * sin(t * 9.0 + _time * 3.0) * t
		pitch -= droop * _weights[i]
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pitch)
		var link := _links[i]
		link.transform = Transform3D(basis.scaled(Vector3(step / LINK_LEN, 1.0, 1.0)), pos)
		positions.append(pos)
		pos += basis.x * step
	if _tip_marker != null:
		_tip_marker.position = pos
	if _base_marker != null:
		_base_marker.position = positions[maxi(positions.size() - TRAIL_BACK, 0)]
	if _sparks != null:
		_sparks.position = pos
