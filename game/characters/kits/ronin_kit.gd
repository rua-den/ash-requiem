class_name RoninKit
extends CharacterKit
## Ronin: no active ability. Passive "Stilled Breath": the execution slow-motion lasts 3x longer.

const BASE_SLOWMO_REAL_SECONDS := 0.25
const EXTRA_SLOWMO_REAL_SECONDS := 0.5
const SLOWMO_SCALE := 0.25

var extending := false
var extensions := 0
var _until_msec := 0

func _on_issen_performed(_kind: String, _target: Node) -> void:
	extending = true
	extensions += 1
	_until_msec = Time.get_ticks_msec() + int((BASE_SLOWMO_REAL_SECONDS + EXTRA_SLOWMO_REAL_SECONDS) * 1000.0)
	passive_triggered.emit("Stilled Breath")

func _process(_delta: float) -> void:
	if not extending:
		return
	if player == null or bool(player.call("is_dead")) or Time.get_ticks_msec() >= _until_msec:
		_release()
		return
	if not is_equal_approx(Engine.time_scale, SLOWMO_SCALE):
		Engine.time_scale = SLOWMO_SCALE

func _release() -> void:
	extending = false
	if is_equal_approx(Engine.time_scale, SLOWMO_SCALE):
		Engine.time_scale = 1.0

func _active_ratio() -> float:
	if not extending:
		return 0.0
	return clampf(float(_until_msec - Time.get_ticks_msec()) / ((BASE_SLOWMO_REAL_SECONDS + EXTRA_SLOWMO_REAL_SECONDS) * 1000.0), 0.0, 1.0)

func _exit_tree() -> void:
	if extending:
		_release()
