class_name BowRig
extends WeaponRig
## Ashen Longbow rig: mounts the procedural bow model (game/vfx/weapons/bow/bow_mesh.gd), animates the
## string draw from the charge/draw state and owns the BowShooter that fires the arrows from on_action.

const MOUNT_OFFSET := Vector3(0.1, 0.0, 0.0)
const DRAW_LIGHT_M := 0.22
const DRAW_MAX_M := 0.36
const DRAW_SPEED := 3.0
const RELEASE_SPEED := 14.0
const FLARE_DECAY := 5.0

var shooter: BowShooter
var bow: AshBowMesh
var _player: Node
var _pull := 0.0
var _pull_target := 0.0
var _charge_ratio := 0.0
var _flare := 0.0
var _charge_glow := 0.0

func _ready() -> void:
	bow = AshBowMesh.build()
	bow.root.position = MOUNT_OFFSET
	add_child(bow.root)

func on_equipped(player: Node) -> void:
	_player = player
	visible = true
	shooter = BowShooter.new(player)
	shooter.arrow_hit.connect(on_hit)

func on_unequipped() -> void:
	shooter = null
	_pull_target = 0.0
	_pull = 0.0
	_charge_ratio = 0.0
	_flare = 0.0
	if bow != null:
		bow.set_pull(0.0)
		bow.set_glow(1.0)

func on_action(action_id: StringName, phase: String, elapsed: float) -> void:
	if shooter != null:
		shooter.on_action(action_id, phase, elapsed)
	if phase == "neutral" or action_id == &"":
		_pull_target = 0.0
		return
	var spec := shooter.tuning.shot_for(action_id) if shooter != null else null
	if spec != null:
		# Draw toward the fire moment, then let go.
		_pull_target = DRAW_LIGHT_M * clampf(elapsed / maxf(spec.fire_time_s, 0.01), 0.0, 1.0) if elapsed < spec.fire_time_s else 0.0
		if elapsed >= spec.fire_time_s:
			_pull = 0.0
			_flare = maxf(_flare, 0.5)
	elif _charge_ratio <= 0.0 and String(action_id).ends_with("_draw"):
		_pull_target = DRAW_LIGHT_M * clampf(elapsed / 0.18, 0.0, 1.0)

func on_hit(_event: Dictionary) -> void:
	_flare = 1.2

func on_charge(_level: int, ratio: float) -> void:
	_charge_ratio = ratio
	if ratio > 0.0:
		_pull_target = lerpf(DRAW_LIGHT_M, DRAW_MAX_M, ratio)
	_charge_glow = ratio

func on_issen(_kind: String) -> void:
	_flare = 2.0

func _process(delta: float) -> void:
	_flare = maxf(_flare - delta * FLARE_DECAY, 0.0)
	_pull = move_toward(_pull, _pull_target, delta * (DRAW_SPEED if _pull_target > _pull else RELEASE_SPEED))
	if bow != null:
		bow.set_pull(snappedf(_pull, 0.004))
		bow.set_glow(1.0 + _flare + _charge_glow * 1.2)
