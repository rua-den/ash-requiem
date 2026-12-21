class_name RoninKit
extends CharacterKit
## Ronin: no active ability. Passive "Stilled Breath" holds the stock strike effect for 0.75 s.

const STRIKE_SLOWMO_MINIMUM_SECONDS := 0.75

var extending: bool:
	get:
		return _active_ratio() > 0.0
var extensions := 0

func _on_issen_performed(_kind: String, _target: Node) -> void:
	if is_instance_valid(player) and player.has_method("extend_issen_slowmo") and bool(player.call("extend_issen_slowmo", STRIKE_SLOWMO_MINIMUM_SECONDS)):
		extensions += 1
		passive_triggered.emit("Stilled Breath")

func _active_ratio() -> float:
	if not is_instance_valid(player) or not player.has_method("issen_slowmo_extension_ratio"):
		return 0.0
	return float(player.call("issen_slowmo_extension_ratio"))

func _exit_tree() -> void:
	if is_instance_valid(player) and player.has_method("clear_issen_slowmo"):
		player.call("clear_issen_slowmo")
