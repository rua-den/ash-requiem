extends Control
## The route supplies the command snapshot. The badge consumes no input and
## keeps timing and eligibility on the simulation side.

const PHASES: Dictionary = {
	"still": ["Still", "Hold nearby foes"],
	"warn": ["Forming", "Wait for the circle"],
	"pull": ["Pull", "Draw target inside"],
	"spent": ["Pull spent", "Still is active"],
	"recharge": ["Recharging", "Still returns next"],
	"hushed": ["Hushed", ""],
	"interrupted": ["Interrupted", "Kagari was struck"],
	"knot": ["Mark the knot", "Kagari takes the shot"],
	"arrow": ["Knot marked", ""],
	"context": ["", ""],
}
const TIMED: Array[String] = ["warn", "pull", "spent", "recharge", "knot", "interrupted"]
const ACTIONS: Array[String] = ["still", "pull", "knot"]
const DARK: Color = Color(0.062, 0.046, 0.053, 0.94)
const BORDER: Color = Color(0.64, 0.50, 0.32, 0.55)
const DIM: Color = Color("b9aa96")
const DISABLED: Color = Color("897968")
const TEXT_X: float = 49.0
const PAD: float = 10.0
const KEY_HEIGHT: float = 17.0
const KEY_MAX_WIDTH: float = 96.0
const BOND_MARKS: Array[String] = ["", "I", "II", "III"]

var phase: String = ""
var _seconds: float = 0.0
var _ratio: float = 0.0
var _reason: String = ""
var _hint: String = ""
var _context_title: String = ""
var _context_ready: bool = false
var _eyebrow: Label
var _title: Label
var _sub: Label
var _time: Label
var _key: Label
var _panel: StyleBoxFlat = StyleBoxFlat.new()
var _cap: StyleBoxFlat = StyleBoxFlat.new()

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func _ready() -> void:
	_panel.bg_color = DARK
	_panel.border_color = BORDER
	_panel.set_border_width_all(1)
	_panel.set_corner_radius_all(4)
	_cap.bg_color = Color(0.25, 0.18, 0.11, 0.96)
	_cap.border_color = Color(0.70, 0.53, 0.28, 0.78)
	_cap.set_border_width_all(1)
	_cap.set_corner_radius_all(3)
	_eyebrow = _make_label("Speaker", 11, AshUiTheme.GOLD)
	_title = _make_label("Command", 17, AshUiTheme.INK)
	_sub = _make_label("Status", 12, DIM)
	_time = _make_label("Remaining", 13, AshUiTheme.GOLD)
	_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_key = _make_label("KeyHint", 12, AshUiTheme.INK)
	_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	resized.connect(_layout)
	_refresh()

func _input(event: InputEvent) -> void:
	AshTutorialKeys.note_event(event)

func pull_available() -> bool:
	return phase == "pull" and _reason.is_empty()

func set_command(state: Dictionary, key_hint: String) -> void:
	var next_phase: String = String(state.get("phase", ""))
	var seconds: float = float(state.get("seconds_left", 0.0))
	var ratio: float = float(state.get("ratio", 0.0))
	seconds = ceilf(maxf(seconds, 0.0) * 10.0) / 10.0 if is_finite(seconds) else 0.0
	ratio = clampf(ratio, 0.0, 1.0) if is_finite(ratio) else 0.0
	var reason: String = String(state.get("reason", "")).strip_edges()
	var hint: String = key_hint.strip_edges()
	var title: String = String(state.get("title", ""))
	var ready: bool = bool(state.get("ready", false))
	if phase == next_phase and _seconds == seconds and _ratio == ratio and _reason == reason and _hint == hint and _context_title == title and _context_ready == ready:
		return
	if phase == next_phase and _seconds == seconds and _reason == reason and _hint == hint and _context_title == title and _context_ready == ready:
		_ratio = ratio
		queue_redraw()
		return
	_context_title = title
	_context_ready = ready
	phase = next_phase
	_seconds = seconds
	_ratio = ratio
	_reason = reason
	_hint = hint
	if is_node_ready():
		_refresh()

func _make_label(node_name: String, pixels: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_override("font", AshUiTheme.serif())
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label

func _refresh() -> void:
	var bond: int = AshCompanionKagari.card_tier
	_eyebrow.text = CharacterRegistry.companion_text("KAGARI") + ("  ·  BOND " + BOND_MARKS[bond] if bond > 0 else "")
	visible = PHASES.has(phase)
	if not visible:
		return
	var copy: Array = PHASES[phase]
	var blocked: bool = (phase in ["still", "pull"] and not _reason.is_empty()) or (phase == "context" and not _context_ready)
	var show_reason: bool = blocked or (_reason == "WAIT FOR ZONE" and phase in ["warn", "spent", "recharge"])
	var closing: bool = phase == "spent" and _reason == "WAIT FOR ZONE"
	_title.text = _context_title if phase == "context" else ("Closing" if closing else copy[0])
	_sub.text = _reason if show_reason or phase == "context" else CharacterRegistry.companion_text(copy[1])
	_sub.add_theme_color_override("font_color", AshUiTheme.GOLD if show_reason else DIM)
	_time.text = "%.1f s" % _seconds if (phase in TIMED or phase == "context") and _seconds > 0.0 else ""
	_key.text = _hint if (phase in ACTIONS or phase == "context") and not blocked else ""
	_key.visible = not _key.text.is_empty()
	_layout()

func _layout() -> void:
	if _key == null or not visible:
		return
	var width: float = maxf(size.x - TEXT_X - PAD, 1.0)
	var time_width: float = minf(56.0, width * 0.38) if not _time.text.is_empty() else 0.0
	var key_font: Font = _key.get_theme_font("font")
	var key_width: float = clampf(key_font.get_string_size(_key.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12).x + 13.0,
		24.0, KEY_MAX_WIDTH) if _key.visible else 0.0
	_eyebrow.position = Vector2(TEXT_X, 3.0)
	_eyebrow.size = Vector2(maxf(width - key_width - 5.0, 1.0), KEY_HEIGHT)
	_title.position = Vector2(TEXT_X, 20.0)
	_title.size = Vector2(maxf(width - time_width, 1.0), 20.0)
	_time.position = Vector2(size.x - PAD - time_width, 22.0)
	_time.size = Vector2(maxf(time_width, 1.0), 17.0)
	_sub.position = Vector2(TEXT_X, 40.0)
	_sub.size = Vector2(width, 15.0)
	_key.position = Vector2(size.x - PAD - key_width + 5.0, 3.0)
	_key.size = Vector2(maxf(key_width - 10.0, 1.0), KEY_HEIGHT)
	queue_redraw()

func _draw() -> void:
	if not PHASES.has(phase):
		return
	draw_style_box(_panel, Rect2(Vector2.ZERO, size))
	var ready: bool = (phase in ACTIONS and (phase == "knot" or _reason.is_empty())) or (phase == "context" and _context_ready)
	var ink: Color = AshUiTheme.GOLD if ready or phase in TIMED else DISABLED
	var centre: Vector2 = Vector2(24.0, 29.0)
	draw_circle(centre, 14.0, Color(0.22, 0.15, 0.11, 0.9))
	draw_arc(centre, 14.0, 0.0, TAU, 30, Color(ink, 0.43), 1.0, true)
	_draw_glyph(centre, ink)
	if _key.visible:
		draw_style_box(_cap, _key.get_rect().grow_individual(5.0, 0.0, 5.0, 0.0))
	if phase in TIMED or (phase == "context" and _seconds > 0.0):
		var track: Rect2 = Rect2(TEXT_X, size.y - 5.0, maxf(size.x - TEXT_X - PAD, 0.0), 2.0)
		draw_rect(track, Color(0.36, 0.28, 0.21, 0.74))
		if _ratio > 0.0:
			draw_rect(Rect2(track.position, Vector2(track.size.x * _ratio, 2.0)), Color(ink, 0.83))

func _draw_glyph(c: Vector2, ink: Color) -> void:
	match phase:
		"still", "warn":
			if phase == "still":
				draw_arc(c, 8.0, 0.0, TAU, 22, ink, 1.25, true)
			else:
				for i: int in 4:
					var angle: float = float(i) * TAU * 0.25
					draw_arc(c, 8.0, angle + 0.16, angle + 1.4, 6, ink, 1.25, true)
			_trace(c, [Vector2(0, -4), Vector2(3, 0), Vector2(0, 4), Vector2(-3, 0), Vector2(0, -4)], ink)
		"pull":
			for direction: float in [-1.0, 1.0]:
				_trace(c, [Vector2(direction * 7, -5), Vector2(direction * 3, 0), Vector2(direction * 7, 5)], ink)
			draw_circle(c, 1.4, ink, true, -1.0, true)
		"spent":
			draw_arc(c, 8.0, 0.0, TAU, 22, ink, 1.25, true)
			_trace(c, [Vector2(-4, 0), Vector2(-1, 3), Vector2(4, -3)], ink)
		"recharge":
			draw_arc(c, 8.0, -PI * 0.3, PI * 1.4, 18, ink, 1.25, true)
			_trace(c, [Vector2(-5, -3), Vector2(-2.5, -7.5), Vector2(-7, -8)], ink)
		"knot":
			_trace(c, [Vector2(-7, -4), Vector2(-3, -7), Vector2(6, 3), Vector2(3, 7), Vector2(-7, -4)], ink)
			_trace(c, [Vector2(-6, 3), Vector2(4, -7), Vector2(7, -4), Vector2(-3, 7), Vector2(-6, 3)], ink)
		"arrow":
			_trace(c, [Vector2(-7, 6), Vector2(6, -6), Vector2(1, -6)], ink)
			_trace(c, [Vector2(6, -6), Vector2(6, -1)], ink)
		"context":
			_trace(c, [Vector2(-6, 5), Vector2(0, -6), Vector2(6, 5)], ink)
			if _context_ready: draw_circle(c, 2.0, ink)
		"hushed", "interrupted":
			_trace(c, [Vector2(-6, 0), Vector2(6, 0)], ink)

func _trace(origin: Vector2, points: Array[Vector2], ink: Color) -> void:
	for i: int in range(1, points.size()):
		draw_line(origin + points[i - 1], origin + points[i], ink, 1.4, true)
