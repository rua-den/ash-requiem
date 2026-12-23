extends Node3D
## The lancer's spear, mounted on whatever hand bone the model has. It takes only the position from the hand and always
## points along the enemy's heading, so it reads the same on any rig; it drives forward on the thrust. Presentation only.

const THRUST_PUSH := 0.4 # under the butt length, so the shaft never leaves the hand

@onready var _shaft: Node3D = $Parts
var _enemy: AshGrunt

func _ready() -> void:
	var node := get_parent()
	while node != null and not node is AshGrunt:
		node = node.get_parent()
	_enemy = node as AshGrunt

func _process(_delta: float) -> void:
	if _enemy == null or _enemy.is_dead():
		return
	var size := global_basis.get_scale()
	global_basis = Basis.looking_at(-_enemy.global_basis.z, Vector3.UP).scaled(size)
	var thrusting := _enemy.state == AshGrunt.State.ACTIVE or _enemy.state == AshGrunt.State.RECOVERY
	_shaft.position.z = -THRUST_PUSH if thrusting else 0.0
