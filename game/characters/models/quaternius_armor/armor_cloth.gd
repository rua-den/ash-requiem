class_name AshArmorCloth
extends Node
## Presentation-only secondary motion for the armor kit's loose cloth (capes, hood tail, loincloth, mantle hem).
## One damped spring per piece lags behind the attachment's world velocity (plus a slow idle flutter) on a fixed
## 1/60 step, so it is deterministic and independent of frame rate. The result is handed to the cloth shader as the
## per-instance `sway` uniform (mesh-local metres, weighted per vertex by COLOR.g). No physics bodies.
## Pieces that hang behind the body are clamped so they never swing forward into the legs (front ones: back).

const STEP := 1.0 / 60.0
const MAX_SUBSTEPS := 4
const STIFFNESS := 170.0
const DAMPING_RATIO := 0.42
const LAG := 0.045
const MAX_SPEED := 6.0
const MAX_OFFSET := 0.24
const FLUTTER := 0.012
const CLEARANCE := 0.01

class Entry extends RefCounted:
	var attachment: Node3D
	var instance: MeshInstance3D
	var mode := 0
	var gain := 1.0
	var phase := 0.0
	var last := Vector3.ZERO
	var has_last := false
	var offset := Vector3.ZERO
	var velocity := Vector3.ZERO

var entries: Array[Entry] = []
var skeleton: Skeleton3D
var _accumulator := 0.0
var _time := 0.0

func add_piece(owner_skeleton: Skeleton3D, attachment: Node3D, instance: MeshInstance3D, mode: int, gain := 1.0) -> void:
	skeleton = owner_skeleton
	var entry := Entry.new()
	entry.attachment = attachment
	entry.instance = instance
	entry.mode = mode
	entry.gain = gain
	entry.phase = float(entries.size()) * 1.7
	entries.append(entry)

func _process(delta: float) -> void:
	advance(delta)

## Advances the springs by `delta` seconds in fixed steps (callable from tests).
func advance(delta: float) -> void:
	_accumulator = minf(_accumulator + maxf(delta, 0.0), STEP * MAX_SUBSTEPS)
	while _accumulator >= STEP:
		_accumulator -= STEP
		_step()
	_publish()

func _step() -> void:
	if skeleton == null or not skeleton.is_inside_tree():
		return
	_time += STEP
	var forward := skeleton.global_transform.basis.z.normalized()
	var right := skeleton.global_transform.basis.x.normalized()
	var omega := sqrt(STIFFNESS)
	var damping := 2.0 * DAMPING_RATIO * omega
	for entry in entries:
		if not is_instance_valid(entry.attachment) or not entry.attachment.is_inside_tree():
			continue
		var position := entry.attachment.global_position
		var speed_vector := Vector3.ZERO
		if entry.has_last:
			speed_vector = (position - entry.last) / STEP
		entry.last = position
		entry.has_last = true
		if speed_vector.length() > MAX_SPEED:
			speed_vector = speed_vector.normalized() * MAX_SPEED
		var target := -speed_vector * LAG + right * FLUTTER * sin(_time * 1.9 + entry.phase)
		if entry.mode == AshArmorKit.SWAY_BACK or entry.mode == AshArmorKit.SWAY_FRONT:
			target += forward * FLUTTER * 0.5 * sin(_time * 1.3 + entry.phase * 0.7) * -1.0
		var acceleration := STIFFNESS * (target - entry.offset) - damping * entry.velocity
		entry.velocity += acceleration * STEP
		entry.offset += entry.velocity * STEP
		_constrain(entry, forward)
		if not (entry.offset.is_finite() and entry.velocity.is_finite()):
			entry.offset = Vector3.ZERO
			entry.velocity = Vector3.ZERO

func _constrain(entry: Entry, forward: Vector3) -> void:
	if entry.offset.length() > MAX_OFFSET:
		entry.offset = entry.offset.normalized() * MAX_OFFSET
	var dir_sign := 0.0
	if entry.mode == AshArmorKit.SWAY_BACK:
		dir_sign = 1.0
	elif entry.mode == AshArmorKit.SWAY_FRONT:
		dir_sign = -1.0
	if dir_sign == 0.0:
		return
	var depth := entry.offset.dot(forward) * dir_sign
	if depth > CLEARANCE:
		entry.offset -= forward * dir_sign * (depth - CLEARANCE)
		var speed := entry.velocity.dot(forward) * dir_sign
		if speed > 0.0:
			entry.velocity -= forward * dir_sign * speed

func _publish() -> void:
	for entry in entries:
		if not is_instance_valid(entry.instance) or not is_instance_valid(entry.attachment) or not entry.attachment.is_inside_tree():
			continue
		var local := entry.attachment.global_transform.basis.inverse() * (entry.offset * entry.gain)
		entry.instance.set_instance_shader_parameter("sway", local)

## Largest current world-space offset length, for tests.
func max_offset() -> float:
	var largest := 0.0
	for entry in entries:
		largest = maxf(largest, entry.offset.length())
	return largest
