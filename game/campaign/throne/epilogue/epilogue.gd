extends Control
const Sound := preload("res://game/campaign/morthis/sound.gd")
## Played ONLY after the throne route has persisted the player's withdrawal order.
## This view owns time and pixels, never a campaign slot, a seal, or an order.
signal finished
const Story := preload("res://game/campaign/throne/story/throne_story.gd")
const PLATES: Array[Texture2D] = [
	preload("res://game/campaign/throne/epilogue/plates/E01.webp"),
	preload("res://game/campaign/throne/epilogue/plates/E02.webp"),
	preload("res://game/campaign/throne/epilogue/plates/E03.webp"),
	preload("res://game/campaign/throne/epilogue/plates/E04.webp"),
	preload("res://game/campaign/throne/epilogue/plates/E05.webp"),
]
const CUES: Array[StringName] = [&"withdrawal", &"", &"cradle", &"farewell", &"apples"]
const SECONDS := [4.0, 4.5, 4.0, 4.0, Story.APPLE_HOLD_SECONDS]
const FADE_SECONDS := 0.5
@onready var image: TextureRect = $Plate
@onready var band: ColorRect = $CaptionBand
@onready var label: Label = $CaptionBand/Caption
@onready var skip_button: Button = $Skip
@onready var fade: ColorRect = $Fade
var index := 0
var elapsed := 0.0
var _age := 0.0
var _done := false
var _armed := false
var _quiet := false
var _previous_mouse := Input.MOUSE_MODE_VISIBLE

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Sound.begin_ending()
	_previous_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	skip_button.pressed.connect(_skip)
	skip_button.grab_focus()
	_show_frame()

func _exit_tree() -> void:
	Input.mouse_mode = _previous_mouse

func _show_frame() -> void:
	image.texture = PLATES[index]
	if index == PLATES.size() - 1:
		Sound.quiet_ending(0.0)
	var lines := Story.lines(CUES[index])
	label.text = "" if lines.is_empty() else "%s   ·   %s" % [lines[0].speaker, lines[0].text]
	band.visible = not lines.is_empty()
	# No lettering over the last still. A new mouse/focus event brings Skip back.
	skip_button.visible = index != PLATES.size() - 1

func _process(delta: float) -> void:
	if _done:
		return
	_age += delta
	if not _armed and _age >= 0.5 and not Input.is_action_pressed("ui_accept") and not Input.is_action_pressed("ui_cancel"):
		_armed = true
	elapsed += delta
	if index == PLATES.size() - 2 and not _quiet and elapsed >= float(SECONDS[index])-0.65:
		_quiet = true
		Sound.quiet_ending(0.65)
	if index == PLATES.size() - 1:
		# Leave four full seconds of the unaltered image before even starting the fade.
		fade.color.a = clampf((elapsed - Story.APPLE_HOLD_SECONDS) / FADE_SECONDS, 0.0, 1.0)
		if elapsed >= Story.APPLE_HOLD_SECONDS + FADE_SECONDS:
			_finish()
	elif elapsed >= float(SECONDS[index]):
		index += 1
		elapsed = 0.0
		_show_frame()

func _input(event: InputEvent) -> void:
	if _done:
		return
	if not skip_button.visible and (event is InputEventMouseMotion or event.is_action_pressed("ui_accept")):
		skip_button.show()
		skip_button.grab_focus()
		get_viewport().set_input_as_handled()
		return
	if _armed and not event.is_echo() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish()

func _skip() -> void:
	if _armed and skip_button.visible:
		_finish()

func _finish() -> void:
	if _done:
		return
	_done = true
	Sound.quiet_ending(0.35)
	skip_button.disabled = true
	finished.emit()
