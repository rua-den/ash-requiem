class_name AshCampaignSubtitles
extends CanvasLayer
## Spoken lines of the campaign: speaker and text on a dark backing, one line at a time, the rest queued. The band
## is Kagari's (garden/boss/kagari_presence.gd): low on the screen, or under the Campaign flash when a body added with
## avoid() reaches into the low one. A line too wide to clear the HUD's bottom-left blocks in that band sits right of
## them. The clock is simulation time, so pause holds it and slow motion slows it. Presentation only.

signal line_started(speaker: String, text: String)

## Shares of the screen height.
const LINE_TOP := 0.77
const LINE_BOTTOM := 0.84
const UPPER_TOP := 0.125
const UPPER_BOTTOM := 0.19
## Silence between two queued lines, in ticks.
const GAP_TICKS := 12.0
## HUD blocks a line must not run under (the weapon skill cards), and the room left beside them.
const HUD_GROUP := &"ash_hud_subtitle_clear"
const HUD_GAP := 12.0
const FONT_SIZE := 26
const BACKING := Color(0.05, 0.03, 0.04, 0.74)

## While it returns true no new line starts (a boss tell is on screen). The line up runs its time.
var hold: Callable

var _queue: Array[Dictionary] = []
var _left := 0.0
var _gap := 0.0
## {node, low, high}: metres from the node's origin, down and up, that a line must not cover.
var _bodies: Array[Dictionary] = []
var _band: CenterContainer
var _speaker: Label
var _line: Label

func _init() -> void:
	name = "CampaignSubtitles"
	layer = 6

func _ready() -> void:
	_band = CenterContainer.new()
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_band)
	_band.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_band.anchor_top = LINE_TOP
	_band.anchor_bottom = LINE_BOTTOM
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := StyleBoxFlat.new()
	look.bg_color = BACKING
	look.set_corner_radius_all(6)
	look.content_margin_left = 18.0
	look.content_margin_right = 18.0
	look.content_margin_top = 3.0
	look.content_margin_bottom = 5.0
	panel.add_theme_stylebox_override("panel", look)
	_band.add_child(panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	_speaker = _label(row, FONT_SIZE - 6, AshUiTheme.GOLD)
	_speaker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_line = _label(row, FONT_SIZE, AshUiTheme.INK)
	_band.visible = false

func _label(parent: Node, size_px: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", AshUiTheme.serif())
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.03, 0.95))
	label.add_theme_constant_override("outline_size", 6)
	parent.add_child(label)
	return label

## A body a line must not cover (Kane, a boss).
func avoid(node: Node3D, low := -1.9, high := 1.4) -> void:
	_bodies.append({"node": node, "low": low, "high": high})

## `speaker` may be "" (words read off a thing).
func say(speaker: String, text: String, seconds := 3.0) -> void:
	_queue.append({"speaker": speaker, "text": text, "ticks": seconds * 60.0})
	if _left <= 0.0 and _gap <= 0.0:
		_start_next()

func clear() -> void:
	_queue.clear()
	_left = 0.0
	_gap = 0.0
	if _band != null:
		_band.visible = false

## The text on screen, "" if none.
func line() -> String:
	return _line.text if _left > 0.0 else ""

func speaker() -> String:
	return _speaker.text if _left > 0.0 else ""

func pending() -> int:
	return _queue.size()

## Screen rectangle of the line's backing, empty when nothing shows.
func box() -> Rect2:
	return (_band.get_child(0) as Control).get_global_rect() if _left > 0.0 else Rect2()

func _physics_process(delta: float) -> void:
	var ticks := AshGardenClock.ticks(delta)
	if _left > 0.0:
		_clear_hud()  # the cards can show up after the first line has started
		_left -= ticks
		if _left <= 0.0:
			_band.visible = false
			_gap = GAP_TICKS
		return
	_gap = maxf(_gap - ticks, 0.0)
	if _gap <= 0.0:
		_start_next()

func _start_next() -> void:
	if _queue.is_empty() or _band == null or (hold.is_valid() and bool(hold.call())):
		return
	var next: Dictionary = _queue.pop_front()
	_speaker.text = next.speaker
	_speaker.visible = not String(next.speaker).is_empty()
	_line.text = next.text
	_left = next.ticks
	_place()  # once per line: it never hops while it is read
	_band.visible = true
	line_started.emit(next.speaker, next.text)

func _place() -> void:
	var upper := false
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var height := get_viewport().get_visible_rect().size.y
		for body: Dictionary in _bodies:
			if not is_instance_valid(body.node) or not (body.node as Node3D).is_inside_tree() or not (body.node as Node3D).visible:
				continue
			var at: Vector3 = (body.node as Node3D).global_position
			if camera.unproject_position(at + Vector3.UP * body.low).y > LINE_TOP * height \
					and camera.unproject_position(at + Vector3.UP * body.high).y < LINE_BOTTOM * height:
				upper = true
				break
	# The bottom first, pushing the top along: an anchor cannot pass the opposite one.
	_band.set_anchor(SIDE_BOTTOM, UPPER_BOTTOM if upper else LINE_BOTTOM, true, true)
	_band.set_anchor(SIDE_TOP, UPPER_TOP if upper else LINE_TOP, true)
	_clear_hud()

## Centred, unless that puts the line over a HUD block at its height: then just far enough to the right.
func _clear_hud() -> void:
	var view := get_viewport().get_visible_rect()
	var left := view.get_center().x - (_band.get_child(0) as Control).get_combined_minimum_size().x * 0.5
	var x := left
	for block: Control in get_tree().get_nodes_in_group(HUD_GROUP):
		var rect := block.get_global_rect()
		if block.is_visible_in_tree() and rect.position.y < _band.anchor_bottom * view.size.y \
				and rect.end.y > _band.anchor_top * view.size.y:
			x = maxf(x, rect.end.x + HUD_GAP)
	_band.offset_left = x - left
	_band.offset_right = x - left
