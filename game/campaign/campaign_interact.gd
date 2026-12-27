class_name AshCampaignInteract
extends RefCounted
## One world interaction edge per campaign route. Its UI-prefixed InputMap action stays out of the combat collector.

const ACTION := InputSettings.CAMPAIGN_INTERACT_ACTION

var _revision: int = InputSettings.revision
var _frame: int = -1
var _down: bool

func _init() -> void:
	InputSettings.register_runtime_actions()
	_down = held()

## Poll once per live route tick, even when there is no nearby interaction.
func pressed() -> bool:
	var frame: int = Engine.get_physics_frames()
	var down: bool = held()
	# A press inherited across a rebind or pause cannot record a world interaction.
	var uninterrupted: bool = _revision == InputSettings.revision and (_frame < 0 or frame == _frame + 1)
	# A physical press flushed inside physics_frame can precede Godot’s just-pressed tick.
	var fresh: bool = uninterrupted and not _down and (down or Input.is_action_just_pressed(ACTION))
	_revision = InputSettings.revision
	_frame = frame
	_down = down
	return fresh

static func held() -> bool:
	return Input.is_action_pressed(ACTION) if InputMap.has_action(ACTION) else false

static func label() -> String:
	if not InputMap.has_action(ACTION):
		InputSettings.register_runtime_actions()
	return AshTutorialKeys.both(ACTION)
