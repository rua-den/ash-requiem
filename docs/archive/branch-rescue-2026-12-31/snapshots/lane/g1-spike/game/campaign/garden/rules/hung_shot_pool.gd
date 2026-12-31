class_name AshHungShotPool
extends Node3D
## Prebuilt hung shots. Nothing is instanced during combat; a full pool refuses the shot.

var shots: Array[AshHungShot] = []

func _init() -> void:
	add_to_group(AshGardenRules.GROUP)

func _ready() -> void:
	for i: int in AshGardenRules.TUNING.pool_size:
		var shot := AshHungShot.new()
		shot.name = "HungShot%d" % i
		add_child(shot)
		shots.append(shot)

## See AshHungShot.fire. Null when every shot is in use.
func fire(from: Vector3, dir: Vector3, speed: float, damage: float, life_seconds: float, volley: int, caster: Node3D, player: Node) -> AshHungShot:
	for shot: AshHungShot in shots:
		if not shot.is_active():
			shot.fire(from, dir, speed, damage, life_seconds, volley, caster, player)
			return shot
	return null

## One Deflect removes the whole volley.
func clear_volley(volley: int) -> void:
	for shot: AshHungShot in shots:
		if shot.is_active() and shot.volley == volley:
			shot.clear()

func clear() -> void:
	for shot: AshHungShot in shots:
		shot.clear()

func active_count() -> int:
	var n := 0
	for shot: AshHungShot in shots:
		n += int(shot.is_active())
	return n

## Hanging shots are not an attack turn (encounter fields must subtract these).
func hung_count() -> int:
	var n := 0
	for shot: AshHungShot in shots:
		n += int(shot.is_hung())
	return n
