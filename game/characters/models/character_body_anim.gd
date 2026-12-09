class_name CharacterBodyAnim
extends Node3D
## Light procedural motion for a primitive character body. Driven by the motor's velocity.
## Node name conventions inside the model:
##   Leg*    hip pivots, swing while moving
##   Sway*   hanging cloth/hair pivots (hang or trail toward +Z), lift with speed and flutter
##   Orbit*  nodes that turn slowly about their own Y axis
##   Bob*    nodes that float up and down
##   Breathe the torso pivot, subtle idle breathing

var _motor: CharacterBody3D
var _t := 0.0
var _phase := 0.0
var _speed := 0.0
var _legs: Array[Node3D] = []
var _sways: Array[Node3D] = []
var _rest: Dictionary = {}
var _orbits: Array[Node3D] = []
var _bobs: Array[Node3D] = []
var _breathe: Node3D

func _ready() -> void:
	var n := get_parent()
	while n != null and not (n is CharacterBody3D):
		n = n.get_parent()
	_motor = n as CharacterBody3D
	_collect(self)

func _collect(node: Node) -> void:
	for child in node.get_children():
		if child is Node3D:
			var c := child as Node3D
			var nm := String(c.name)
			if nm.begins_with("Leg"):
				_legs.append(c)
			elif nm.begins_with("Sway"):
				_sways.append(c)
				_rest[c] = c.rotation
			elif nm.begins_with("Orbit"):
				_orbits.append(c)
			elif nm.begins_with("Bob"):
				_bobs.append(c)
				_rest[c] = c.position
			elif nm == "Breathe":
				_breathe = c
		_collect(child)

func _process(delta: float) -> void:
	_t += delta
	var spd := 0.0
	if _motor != null:
		spd = Vector2(_motor.velocity.x, _motor.velocity.z).length()
	_speed = lerpf(_speed, spd, 1.0 - exp(-12.0 * delta))
	var k := clampf(_speed / 5.0, 0.0, 1.6)
	_phase += delta * (3.0 + _speed * 1.9)
	for i in _legs.size():
		var side := 1.0 if String(_legs[i].name).ends_with("L") else -1.0
		_legs[i].rotation.x = sin(_phase) * 0.75 * k * side
	position.y = absf(sin(_phase)) * 0.055 * k
	if _breathe != null:
		_breathe.scale = Vector3.ONE * (1.0 + sin(_t * 1.7) * 0.012)
	for i in _sways.size():
		var s := _sways[i]
		var rest: Vector3 = _rest[s]
		var f := float(i)
		s.rotation = rest + Vector3(-k * 0.38 + sin(_t * 1.9 + f * 0.9) * 0.07 * (0.5 + k), sin(_t * 1.3 + f * 1.7) * 0.07, sin(_t * 1.1 + f) * 0.04)
	for o in _orbits:
		o.rotation.y += delta * 0.9
	for i in _bobs.size():
		var b := _bobs[i]
		var rest_pos: Vector3 = _rest[b]
		b.position = rest_pos + Vector3(0, sin(_t * 2.2 + float(i) * 1.3) * 0.05, 0)
