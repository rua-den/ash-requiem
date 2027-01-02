extends CanvasLayer
## Playtest HUD in the main-menu language: ink/ember palette, serif display type.

const INK := AshUiTheme.INK
const MUTED := AshUiTheme.MUTED
const EMBER := AshUiTheme.EMBER
const GOLD_SOUL := Color("f3d9a0")
const FPS_REFRESH_SECONDS := 0.25
## Campaign flash band (1280x720 canvas): right under the objective line, clear of enemy tells and the boss bar.
const CAMPAIGN_FLASH_TOP := 52.0
const CAMPAIGN_FLASH_HEIGHT := 34.0
const CAMPAIGN_FLASH_FONT := 22

## "- / =" style text for the current camera zoom bindings (read from InputSettings, so rebinding shows up).
static func zoom_keys_text() -> String:
	return "%s/%s" % [InputSettings.get_binding_text(InputSettings.ZOOM_IN_ACTION), InputSettings.get_binding_text(InputSettings.ZOOM_OUT_ACTION)]

## F1 is the primary help shortcut. H is an alias only when it is not a rebound combat key.
static func help_keys_text() -> String:
	for action in InputSettings.tracked_actions():
		if InputSettings.current_key(action) == KEY_H:
			return "F1"
	return "F1/H"

## The pause menu button that starts a practice run over (there is no restart key).
static func restart_button_text() -> String:
	if PlaytestSession.tutorial:
		return "Restart tutorial"
	return "Restart Lab" if PlaytestSession.is_lab() else "Restart training"

static func controls_text() -> String:
	if PlaytestSession.is_campaign():
		return _campaign_controls_text()
	var t := InputSettings.get_binding_text
	var restart_hint := "   |   restart from the pause menu" if PlaytestSession.is_training() else ""
	return "%s/%s/%s/%s move   |   %s light   |   %s heavy (after a light or from neutral)\n%s roll as the enemy swings   |   %s during/after dodge = dash attack\n%s guard (tap just before impact for perfect guard)\nISSEN: %s just before impact for True Issen   |   perfect guard then %s = Deflect Issen\nDodge or Issen unblockable attacks such as the elite sweep\n%s jump   |   %s launch (then jump, or hold, to follow)   |   %s in the air = slam\n%s switch weapon (instant; hit-cancel in recovery keeps your combo)   |   %s character ability   |   %s Ultimate (full Demon Energy)\n%s / %s weapon skills (right stick left / right; each weapon has its own two)\nHold %s with MOON = charge   |   %s lock target   |   %s switch target (while locked)%s   |   %s camera zoom   |   Esc or %s resume" % [t.call("move_up"), t.call("move_left"), t.call("move_down"), t.call("move_right"), t.call("attack"), t.call("heavy_attack"), t.call("dodge"), t.call("attack"), t.call("guard"), t.call("dodge"), t.call("attack"), t.call("jump"), t.call("launcher"), t.call("slam"), t.call("weapon_switch"), t.call("character_ability"), t.call("ultimate"), t.call("skill_1"), t.call("skill_2"), t.call("heavy_attack"), t.call("target_lock"), t.call("target_switch"), restart_hint, zoom_keys_text(), help_keys_text()]

static func _campaign_controls_text() -> String:
	var key: Callable = AshTutorialKeys.both
	var lines: PackedStringArray = [
		"%s Move   ·   %s Light   ·   %s Heavy" % [key.call("move"), key.call("attack"), key.call("heavy_attack")],
		"%s Guard   ·   %s Dodge   ·   %s Jump" % [key.call("guard"), key.call("dodge"), key.call("jump")],
		"Just before impact, dodge for True Issen or tap Guard, then press %s to Deflect." % key.call("attack"),
		"%s Launch   ·   %s Slam   ·   %s Absorb Souls" % [key.call("launcher"), key.call("slam"), key.call("absorb_souls")],
		"%s Interact   ·   %s Lock Target   ·   %s Switch Target" % [AshCampaignInteract.label(), key.call("target_lock"), key.call("target_switch")],
	]
	if CampaignBook.chapter not in [VeyrChapter.ID, GardenChapter.ID]:
		lines.append("%s %s" % [key.call("character_ability"), CharacterRegistry.companion_text("Call Kagari")])
	if CampaignBook.chapter == AzrakarChapter.ID:
		lines.append("Hold Guard [%s] beneath the palm until the soldier clears it." % key.call("guard"))
	lines.append("%s / %s Weapon Skills (right stick left / right)" % [InputSettings.get_binding_text("skill_1"), InputSettings.get_binding_text("skill_2")])
	lines.append("%s Ultimate when Demon Energy is full (hit with varied attacks, Issen, absorb)" % key.call("ultimate"))
	lines.append("%s / %s Camera Zoom" % [key.call("camera_zoom_in"), key.call("camera_zoom_out")])
	return "\n".join(lines)

## Brush-stroke / ember health bar: slanted ends, damage-lag segment, low-HP pulse.
class HpBar extends Control:
	var value := 1.0
	var max_value := 1.0
	var shown := -1.0   # smoothed fill (fraction)
	var lag := -1.0     # trailing damage segment (fraction)
	var _lag_hold := 0.0
	var _t := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(340, 26)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_values(v: float, m: float) -> void:
		var unchanged := is_equal_approx(v, value) and is_equal_approx(m, max_value) and shown >= 0.0
		var f_old := value / maxf(max_value, 1.0)
		value = v
		max_value = m
		var f := value / maxf(max_value, 1.0)
		if shown < 0.0:
			shown = f
			lag = f
		if f < f_old - 0.0005:
			_lag_hold = 0.45
		if not unchanged:
			queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		var old_shown := shown
		var old_lag := lag
		var f := value / maxf(max_value, 1.0)
		shown = move_toward(shown, f, delta * 3.0) if f < shown else minf(f, shown + delta * 2.0)
		if _lag_hold > 0.0:
			_lag_hold -= delta
		else:
			lag = move_toward(lag, shown, delta * 0.45)
		if lag < shown:
			lag = shown
		# Only the fill, the lag segment or the low-HP pulse change the picture.
		if shown != old_shown or lag != old_lag or (shown < 0.3 and value > 0.0):
			queue_redraw()

	func _slab(x0: float, x1: float, h: float, slant: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(x0 + slant, 0), Vector2(x1 + slant, 0), Vector2(x1, h), Vector2(x0, h)])

	func _draw() -> void:
		var w := size.x - 10.0
		var h := size.y
		var slant := 8.0
		var f := clampf(shown, 0.0, 1.0)
		var low := f < 0.3 and value > 0.0
		var pulse := 0.5 + 0.5 * sin(_t * 7.0) if low else 0.0
		# ink backing and thin ember outline
		draw_colored_polygon(_slab(0, w, h, slant), Color(0.03, 0.025, 0.035, 0.82))
		var edge := Color(0.55, 0.36, 0.3, 0.7).lerp(Color(1.0, 0.3, 0.2, 1.0), pulse)
		var outline := _slab(0, w, h, slant)
		outline.append(outline[0])
		draw_polyline(outline, edge, 1.5, true)
		var inset := 3.0
		var iw := w - inset * 2.0
		var ih := h - inset * 2.0
		# damage-lag segment (pale gold-white, shrinks after a short hold)
		var lf := clampf(lag, 0.0, 1.0)
		if lf > f + 0.002:
			var seg := PackedVector2Array([
				Vector2(inset + slant * 0.8 + iw * f, inset), Vector2(inset + slant * 0.8 + iw * lf, inset),
				Vector2(inset + slant * 0.2 + iw * lf, inset + ih), Vector2(inset + slant * 0.2 + iw * f, inset + ih)])
			draw_colored_polygon(seg, Color(0.93, 0.8, 0.6, 0.85))
		# fill: crimson at the root to ember at the tip, built from vertical strips
		if f > 0.002:
			var steps := maxi(int(iw * f / 4.0), 1)
			for i in steps:
				var a := float(i) / steps
				var b := float(i + 1) / steps
				var x0 := iw * f * a
				var x1 := iw * f * b + 0.6
				var k := (a + b) * 0.5 * f
				var col := Color(0.55, 0.07, 0.09).lerp(Color(0.93, 0.36, 0.2), k)
				col = col.lerp(Color(1.0, 0.55, 0.35), pulse * 0.5)
				var p := PackedVector2Array([
					Vector2(inset + slant * 0.8 + x0, inset), Vector2(inset + slant * 0.8 + x1, inset),
					Vector2(inset + slant * 0.2 + x1, inset + ih), Vector2(inset + slant * 0.2 + x0, inset + ih)])
				draw_colored_polygon(p, col)
			# brushed highlight along the top and a bright leading edge
			draw_line(Vector2(inset + slant * 0.8, inset + 2), Vector2(inset + slant * 0.8 + iw * f, inset + 2), Color(1, 0.8, 0.6, 0.25), 2.0)
			var tip_x := iw * f
			draw_line(Vector2(inset + slant * 0.8 + tip_x, inset), Vector2(inset + slant * 0.2 + tip_x, inset + ih), Color(1.0, 0.85, 0.6, 0.9), 2.0)

## Demon Energy under the dodge pips: it fills with fighting well, and when full it names the Ultimate's button.
class DemonMeter extends Control:
	const WIDTH := 240.0
	var ratio := 0.0
	var hint := ""
	var _deny := 0.0
	var _t := 0.0
	var _font: Font = ThemeDB.fallback_font
	func _init() -> void:
		custom_minimum_size = Vector2(WIDTH + 12.0, 32)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func set_energy(value: float, button: String) -> void:
		if not is_equal_approx(value, ratio) or button != hint:
			ratio = value
			hint = button
			queue_redraw()
	func deny() -> void:
		_deny = 0.45
	func caption() -> String:
		return "ULTIMATE READY  [%s]" % hint if ratio >= 1.0 else "DEMON ENERGY %d%%" % int(ratio * 100.0)
	func _process(delta: float) -> void:
		_t += delta
		if _deny > 0.0:
			_deny = maxf(_deny - delta, 0.0)
			queue_redraw()
		elif ratio >= 1.0:
			queue_redraw() # the ready pulse
	func _draw() -> void:
		var shake := sin(_deny * 90.0) * 3.0 * (_deny / 0.45)
		var full := ratio >= 1.0
		var pulse := 0.5 + 0.5 * sin(_t * 6.0) if full else 0.0
		var back := PackedVector2Array([Vector2(shake + 6, 0), Vector2(shake + WIDTH + 6, 0), Vector2(shake + WIDTH, 10), Vector2(shake, 10)])
		draw_colored_polygon(back, Color(0.03, 0.025, 0.035, 0.85))
		if ratio > 0.0:
			var w := (WIDTH - 4.0) * ratio
			var fill := Color("8d1622").lerp(Color("e0452a"), ratio)
			if full:
				fill = Color("ff6a2a").lerp(Color("ffd08a"), pulse)
			draw_colored_polygon(PackedVector2Array([Vector2(shake + 6, 2), Vector2(shake + 6 + w, 2), Vector2(shake + 3 + w, 8), Vector2(shake + 3, 8)]), fill)
		back.append(back[0])
		draw_polyline(back, Color("ffd08a") if full else (Color(0.95, 0.12, 0.1) if _deny > 0.0 else Color(0.6, 0.3, 0.3, 0.8)), 2.0 if full else 1.2, true)
		var color: Color = Color("ffd9a0").lerp(Color.WHITE, pulse) if full else Color(0.8, 0.72, 0.72)
		draw_string_outline(_font, Vector2(shake, 25), caption(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color("191219"))
		draw_string(_font, Vector2(shake, 25), caption(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)

var dodge_pips: DodgePips
var demon_meter: DemonMeter
var weapon_slots: WeaponSlots
var skill_slots: SkillSlots
var ability_badge: AbilityBadge
var hp_bar: HpBar
var hp_label: Label
var _vitals_backing: Panel
var _vitals_column: VBoxContainer
var corruption_label: Label
var dodge_label: Label
var info_label: Label
var state_label: Label
var center_label: Label
var death_label: Label
var death_hint: Label
var _shown_revision := -1
var death_overlay: ColorRect
var _center_time := 0.0
var _center_total := 1.0
var _center_peak := 1.0  # flash alpha ceiling, scaled by the effects level
var _hint: Label
var _fps_label: Label
var _fps_timer: Timer
var _fps_interval_frame := 0
var _fps_interval_msec := 0
var style_label: Label
var absorb_prompt: Label
var absorb_ring: AbsorbRing
var controls_hint: Label
var _souls: Node
var _soul_player: Node
var _controls_hint_time := 0.0
var _absorb_flash := 0.0
var _absorb_flash_label: Label
const CONTROLS_HINT_SECONDS := 15.0
const LAB_CHALLENGE_HINT := "Esc / Pad Start → 3-Wave Challenge"
const DODGE_CAPTION := "DODGE CHARGES"
const ISSEN_RHYTHM_CUE := "NO ISSEN · DODGING TOO OFTEN"
const ISSEN_RHYTHM_CUE_SECONDS := 1.4
var _rhythm_cue_left := 0.0
const ABSORB_FLASH_SECONDS := 1.6

## Radial progress for a soul absorb commit.
class AbsorbRing extends Control:
	var progress := 0.0
	## The hold has become an offering (Morthis): the ring turns ivory-gold and fills again.
	var offering := false
	func _init() -> void:
		custom_minimum_size = Vector2(72, 72)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func set_progress(p: float, offer := false) -> void:
		if not is_equal_approx(p, progress) or offer != offering:
			progress = p
			offering = offer
			queue_redraw()
	func _draw() -> void:
		var c := size * 0.5
		draw_arc(c, 28.0, 0.0, TAU, 48, Color(0.05, 0.03, 0.04, 0.8), 8.0, true)
		if offering:
			draw_arc(c, 28.0, 0.0, TAU, 48, Color(0.05, 0.03, 0.04, 0.9), 16.0, true)  # an edge on a pale floor
			draw_arc(c, 28.0, 0.0, TAU, 48, Color(0.78, 0.55, 0.14), 8.0, true)
			draw_arc(c, 28.0, -PI / 2.0, -PI / 2.0 + TAU * progress, 48, Color(1.0, 0.98, 0.9), 11.0, true)
			return
		draw_arc(c, 28.0, -PI / 2.0, -PI / 2.0 + TAU * progress, 48, Color(0.95, 0.75, 0.4), 6.0, true)

## Dodge charges as small diamonds; shakes red when a dodge is refused.
class DodgePips extends Control:
	var charges := 3
	var max_charges := 3
	var _deny := 0.0
	var _font: Font = ThemeDB.fallback_font
	func _init() -> void:
		custom_minimum_size = Vector2(220, 22)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func set_charges(c: int, m: int) -> void:
		if c != charges or m != max_charges:
			charges = c
			max_charges = m
			queue_redraw()
	func deny() -> void:
		_deny = 0.45
	func _process(delta: float) -> void:
		if _deny > 0.0:
			_deny = maxf(_deny - delta, 0.0)
			queue_redraw()
	func _draw() -> void:
		var shake := sin(_deny * 90.0) * 3.0 * (_deny / 0.45)
		for i in max_charges:
			var c := Vector2(10 + i * 21 + shake, 11)
			var pts := PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 0), c + Vector2(0, 7), c + Vector2(-7, 0)])
			var full: bool = i < charges
			var col := Color("f4b26f") if full else Color("1d1820")
			if _deny > 0.0 and not full:
				col = Color(0.95, 0.12, 0.1)
			draw_colored_polygon(pts, col)
			pts.append(pts[0])
			draw_polyline(pts, Color("fef0d4") if full else Color("af9e9c"), 1.5, true)
		var label_color: Color = AshUiTheme.INK if charges > 0 else AshUiTheme.EMBER
		var label_pos := Vector2(9 + max_charges * 21, 15)
		draw_string_outline(_font, label_pos, charge_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color("191219"))
		draw_string(_font, label_pos, charge_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, label_color)

	func charge_text() -> String:
		var text := "DODGE %d/%d" % [charges, max_charges]
		return text + " · RECOVERING" if charges == 0 else text

## Two-slot weapon indicator (bottom-left): active slot bright with an ember edge, switch-cancel flash, refusal shake.
## Character ability: radial cooldown sweep, key hint and name. Hidden when the character has none.
class AbilityBadge extends Control:
	var data: Dictionary = {}
	var _font: Font
	func _init() -> void:
		custom_minimum_size = Vector2(220, 62)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_font = ThemeDB.fallback_font
	func set_data(d: Dictionary) -> void:
		visible = bool(d.get("has_ability", false))
		if d == data:
			return
		data = d.duplicate()
		queue_redraw()
	func _draw() -> void:
		var c := Vector2(30, 31)
		var r := 24.0
		var ready := bool(data.get("ready", false))
		var cd := clampf(float(data.get("cooldown_ratio", 0.0)), 0.0, 1.0)
		var active := clampf(float(data.get("active_ratio", 0.0)), 0.0, 1.0)
		draw_circle(c, r + 3.0, Color(0.06, 0.04, 0.04, 0.85))
		draw_circle(c, r, Color(0.95, 0.55, 0.22, 0.95) if ready else Color(0.3, 0.27, 0.28, 0.9))
		if cd > 0.0:
			draw_arc(c, r * 0.5, -PI / 2.0, -PI / 2.0 + TAU * cd, 32, Color(0.05, 0.03, 0.03, 0.75), r, true)
		if active > 0.0:
			draw_arc(c, r + 5.0, -PI / 2.0, -PI / 2.0 + TAU * active, 40, Color(1.0, 0.85, 0.45), 3.0, true)
		var key := String(data.get("key_hint", ""))
		draw_string(_font, c + Vector2(-20, 7), key, HORIZONTAL_ALIGNMENT_CENTER, 40, 20, Color(0.08, 0.04, 0.03) if ready else Color(0.85, 0.82, 0.8))
		draw_string_outline(_font, Vector2(64, 26), String(data.get("ability_name", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 160, 14, 4, Color("191219"))
		draw_string(_font, Vector2(64, 26), String(data.get("ability_name", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 160, 14, Color(0.93, 0.88, 0.82))
		var sub_text := "READY" if ready else "%.1fs" % float(data.get("cooldown_left", 0.0))
		draw_string_outline(_font, Vector2(64, 46), sub_text, HORIZONTAL_ALIGNMENT_LEFT, 160, 12, 4, Color("191219"))
		draw_string(_font, Vector2(64, 46), sub_text, HORIZONTAL_ALIGNMENT_LEFT, 160, 12, Color(0.95, 0.55, 0.22) if ready else Color(0.6, 0.57, 0.58))

## The equipped weapon's two skills, above the weapon slots: key cap, name, cooldown fill and seconds.
class SkillSlots extends Control:
	const SLOT := Vector2(160.0, 40.0)
	const GAP := 12.0
	var data: Array = []
	var keys: Array[String] = ["", ""]
	var _pad_keys: Array[String] = ["", ""]
	var _pad_revision := -1
	var _glyphs: Array[AshIcon] = []
	var _deny: Array[float] = [0.0, 0.0]
	var _used: Array[float] = [0.0, 0.0]
	var _font: Font = ThemeDB.fallback_font

	func _init() -> void:
		custom_minimum_size = Vector2(SLOT.x * 2.0 + GAP + 12.0, SLOT.y)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i: int in 2:
			var glyph := AshIcon.make(&"", 23.0)
			glyph.name = "SkillGlyphA" if i == 0 else "SkillGlyphB"
			glyph.size = Vector2(23, 23)
			glyph.hide()
			add_child(glyph)
			_glyphs.append(glyph)

	func set_data(next: Array, next_keys: Array[String]) -> void:
		visible = not next.is_empty()
		var bindings_changed := _pad_revision != InputSettings.revision
		if bindings_changed:
			_pad_revision = InputSettings.revision
			for i: int in 2:
				var action: String = "skill_%d" % (i + 1)
				match InputSettings.current_pad(action):
					"a2-": _pad_keys[i] = "Pad R←"
					"a2+": _pad_keys[i] = "Pad R→"
					_: _pad_keys[i] = InputSettings.get_pad_text(action)
		if next != data or next_keys != keys or bindings_changed:
			data = next.duplicate(true)
			keys = next_keys.duplicate()
			for i: int in 2:
				var glyph: AshIcon = _glyphs[i]
				glyph.visible = i < data.size()
				if glyph.visible:
					var slot: Dictionary = data[i]
					glyph.set_skill(StringName(slot.get("id", &"")))
					var ink := Color("ffe0a7") if bool(slot.ready) and not bool(slot.locked) else Color("cfbdad")
					if ink != glyph.tint:
						glyph.tint = ink
					glyph.position = Vector2(_card_x(i) + 8.0, 0.0)
			queue_redraw()

	func deny(index: int) -> void:
		_deny[index] = 0.45

	func used(index: int) -> void:
		_used[index] = 0.35

	## The line under a skill's name.
	func status_text(index: int) -> String:
		var slot: Dictionary = data[index]
		if bool(slot.locked):
			return "LOCKED"
		return "READY" if bool(slot.ready) else "%.1fs" % float(slot.seconds)

	func _process(delta: float) -> void:
		for i in 2:
			if _deny[i] > 0.0 or _used[i] > 0.0:
				_deny[i] = maxf(_deny[i] - delta, 0.0)
				_used[i] = maxf(_used[i] - delta, 0.0)
				_glyphs[i].position.x = _card_x(i) + 8.0
				queue_redraw()

	func _card_x(index: int) -> float:
		return 4.0 + index * (SLOT.x + GAP) + sin(_deny[index] * 90.0) * 3.0 * (_deny[index] / 0.45)

	func _slab(x: float, w: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(x + 7, 0), Vector2(x + w + 7, 0), Vector2(x + w, SLOT.y), Vector2(x, SLOT.y)])

	func _text(at: Vector2, text: String, width: float, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
		draw_string_outline(_font, at, text, align, width, size, 3, Color("191219"))
		draw_string(_font, at, text, align, width, size, color)

	func _draw() -> void:
		for i in mini(data.size(), 2):
			var slot: Dictionary = data[i]
			var x := _card_x(i)
			var usable := bool(slot.ready) and not bool(slot.locked)
			draw_colored_polygon(_slab(x, SLOT.x), Color(0.16, 0.07, 0.05, 0.9) if usable else Color(0.04, 0.035, 0.05, 0.85))
			var left := 0.0 if bool(slot.locked) else clampf(float(slot.ratio), 0.0, 1.0)
			if left > 0.0:
				draw_colored_polygon(_slab(x, SLOT.x * (1.0 - left)), Color(0.42, 0.2, 0.12, 0.55))
			var edge := Color(0.95, 0.55, 0.3) if usable else Color(0.45, 0.32, 0.29, 0.7)
			edge = edge.lerp(Color(1.0, 0.92, 0.65), _used[i] / 0.35)
			if _deny[i] > 0.0:
				edge = Color(0.95, 0.12, 0.1)
			var outline := _slab(x, SLOT.x)
			outline.append(outline[0])
			draw_polyline(outline, edge, 2.0 if usable else 1.0, true)
			# Top: semantic silhouette and full skill name. Bottom: actual key,
			# status and pad hint. Keep the original 160x40 subtitle-safe footprint.
			_text(Vector2(x + 35, 17), String(slot.name).to_upper(), SLOT.x - 36, 12, Color(0.97, 0.9, 0.8) if usable else Color(0.82, 0.76, 0.73))
			var status := status_text(i)
			var pad := _pad_keys[i]
			var pad_w := ceilf(_font.get_string_size(pad, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x) + 2.0
			var status_w := ceilf(_font.get_string_size(status, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x) + 3.0
			var max_key_w := maxf(18.0, SLOT.x - 21.0 - status_w - pad_w)
			var key_font := 12
			while key_font > 9 and _font.get_string_size(keys[i], HORIZONTAL_ALIGNMENT_LEFT, -1, key_font).x + 6.0 > max_key_w:
				key_font -= 1
			var key_w := clampf(ceilf(_font.get_string_size(keys[i], HORIZONTAL_ALIGNMENT_LEFT, -1, key_font).x) + 6.0, 18.0, max_key_w)
			var cap := Rect2(x + 7, 23, key_w, 15)
			draw_rect(cap, Color(0.72, 0.34, 0.13) if usable else Color(0.27, 0.23, 0.24))
			_text(Vector2(cap.position.x, 35), keys[i], cap.size.x, key_font, Color("fff4e3"), HORIZONTAL_ALIGNMENT_CENTER)
			_text(Vector2(cap.end.x + 5, 35), status, status_w, 12, Color(1.0, 0.67, 0.35) if usable else Color(0.80, 0.75, 0.74))
			_text(Vector2(x + SLOT.x - pad_w - 4, 35), pad, pad_w, 11, Color(0.83, 0.77, 0.72), HORIZONTAL_ALIGNMENT_RIGHT)

class WeaponSlots extends Control:
	var names: Array[String] = ["", ""]
	var active := 0
	var single_story_weapon := false
	var ready_to_switch := true
	var key_text := ""
	var _flash := 0.0
	var _flash_text := "SWITCH"
	var _deny := 0.0
	var _pulse := [0.0, 0.0]

	func _init() -> void:
		custom_minimum_size = Vector2(330, 62)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_weapons(new_names: Array[String], new_active: int, can_switch: bool, key: String) -> void:
		var single := PlaytestSession.is_campaign() and new_names.count("") == 1
		if single:
			key = ""
		if single != single_story_weapon or new_names != names or new_active != active or can_switch != ready_to_switch or key != key_text:
			if new_active != active:
				_pulse[new_active] = 0.35
			single_story_weapon = single
			names = new_names
			active = new_active
			ready_to_switch = can_switch
			key_text = key
			queue_redraw()

	func flash(text: String) -> void:
		_flash_text = text
		_flash = 0.55

	func deny(text: String) -> void:
		_flash_text = text
		_deny = 0.45

	func _process(delta: float) -> void:
		var dirty := false
		for i in 2:
			if _pulse[i] > 0.0:
				_pulse[i] = maxf(_pulse[i] - delta, 0.0)
				dirty = true
		if _flash > 0.0:
			_flash = maxf(_flash - delta, 0.0)
			dirty = true
		if _deny > 0.0:
			_deny = maxf(_deny - delta, 0.0)
			dirty = true
		if dirty:
			queue_redraw()

	func _draw() -> void:
		var shake := sin(_deny * 90.0) * 3.0 * (_deny / 0.45)
		for i in 2:
			if single_story_weapon and names[i].is_empty():
				continue
			var is_active := i == active
			var x := 6.0 + i * 156.0 + (shake if not is_active else 0.0)
			var w := 146.0
			var h := 40.0 if is_active else 34.0
			var y := 6.0 if is_active else 12.0
			var slant := 7.0
			var pts := PackedVector2Array([Vector2(x + slant, y), Vector2(x + w + slant, y), Vector2(x + w, y + h), Vector2(x, y + h)])
			var fill := Color(0.16, 0.07, 0.05, 0.9) if is_active else Color(0.04, 0.035, 0.05, 0.7)
			draw_colored_polygon(pts, fill)
			var edge := Color(0.95, 0.55, 0.3, 1.0) if is_active else Color(0.45, 0.32, 0.29, 0.5)
			if is_active and _pulse[i] > 0.0:
				edge = edge.lerp(Color(1.0, 0.9, 0.6), _pulse[i] / 0.35)
			if _deny > 0.0 and not is_active:
				edge = Color(0.95, 0.12, 0.1)
			var outline := pts.duplicate()
			outline.append(pts[0])
			draw_polyline(outline, edge, 2.0 if is_active else 1.0, true)
			var text := names[i] if names[i] != "" else "NO WEAPON"
			var col := Color(0.97, 0.9, 0.8) if is_active else Color(0.62, 0.57, 0.56, 0.85)
			draw_string(AshUiTheme.serif(), Vector2(x + 14, y + h * 0.5 + 6), AshUiTheme.spaced(text) if text.length() <= 9 else text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, w - 18, 15 if is_active else 13, col)
		if _flash > 0.0 or _deny > 0.0:
			var a := clampf(maxf(_flash, _deny) / 0.3, 0.0, 1.0)
			var tc := Color(1.0, 0.8, 0.45, a) if _deny <= 0.0 else Color(1.0, 0.3, 0.25, a)
			draw_string(AshUiTheme.serif(), Vector2(8, 58), AshUiTheme.spaced(_flash_text), HORIZONTAL_ALIGNMENT_LEFT, 320, 13, tc)
		elif key_text != "":
			draw_string(AshUiTheme.serif(), Vector2(8, 58), "[%s] SWITCH" % key_text, HORIZONTAL_ALIGNMENT_LEFT, 320, 11, Color(0.7, 0.64, 0.6, 0.75 if ready_to_switch else 0.35))

func _label(parent: Node, size: int, color: Color, serif := true) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if serif:
		l.add_theme_font_override("font", AshUiTheme.serif())
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(l)
	return l

## Full-width centred label; `from_top` px below the vertical centre (negative = above the bottom edge when `bottom`).
func _centered_label(parent: Node, size: int, color: Color, from: float, bottom := false) -> Label:
	var l := _label(parent, size, color)
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = 1.0 if bottom else 0.5
	l.anchor_bottom = l.anchor_top
	l.offset_left = 0.0
	l.offset_right = 0.0
	l.offset_top = from
	l.offset_bottom = from + 30.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

## Pins a label to the top-right (or bottom-right) corner, right-aligned.
func _corner(l: Label, bottom: bool, margin_x: float, margin_y: float) -> void:
	l.anchor_left = 1.0
	l.anchor_right = 1.0
	l.anchor_top = 1.0 if bottom else 0.0
	l.anchor_bottom = 1.0 if bottom else 0.0
	l.offset_left = -520.0
	l.offset_right = -margin_x
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if bottom:
		l.offset_top = -margin_y - 20.0
		l.offset_bottom = -margin_y
	else:
		l.offset_top = margin_y
		l.offset_bottom = margin_y + 20.0

func _ready() -> void:
	InputSettings.apply_saved()
	if not Input.joy_connection_changed.is_connected(AshTutorialKeys.on_joy_connection_changed):
		Input.joy_connection_changed.connect(AshTutorialKeys.on_joy_connection_changed)
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_vitals_backing = Panel.new()
	_vitals_backing.name = "VitalsBacking"
	_vitals_backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vitals_backing.add_theme_stylebox_override("panel", _readability_style(0.90))
	root.add_child(_vitals_backing)
	var top := VBoxContainer.new()
	_vitals_column = top
	top.position = Vector2(24, 18)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 4)
	root.add_child(top)
	var title := _label(top, 11, EMBER)
	title.text = AshUiTheme.spaced("vitality")
	hp_bar = HpBar.new()
	top.add_child(hp_bar)
	hp_label = _label(top, 14, INK)
	corruption_label = _label(top, 13, EMBER)
	corruption_label.visible = false
	dodge_label = _label(top, 11, MUTED)
	dodge_label.text = DODGE_CAPTION
	dodge_pips = DodgePips.new()
	top.add_child(dodge_pips)
	demon_meter = DemonMeter.new()
	demon_meter.visible = false
	top.add_child(demon_meter)
	info_label = _label(top, 15, INK)
	state_label = _label(top, 11, Color(MUTED, 0.65))
	style_label = _label(top, 26, EMBER)
	top.minimum_size_changed.connect(_fit_vitals_backing)
	top.resized.connect(_fit_vitals_backing)
	_fit_vitals_backing.call_deferred()

	center_label = _label(root, 48, INK)
	center_label.anchor_left = 0.0
	center_label.anchor_right = 1.0
	center_label.anchor_top = 0.0
	center_label.anchor_bottom = 0.0
	center_label.offset_left = 0.0
	center_label.offset_right = 0.0
	center_label.offset_bottom = 170
	center_label.offset_top = 100
	center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_label.add_theme_constant_override("outline_size", 6)
	center_label.add_theme_color_override("font_outline_color", Color(0.25, 0.04, 0.03, 0.8))
	center_label.resized.connect(func() -> void: center_label.pivot_offset = center_label.size * 0.5)
	center_label.modulate.a = 0.0

	_hint = _label(root, 12, Color(MUTED, 0.7))
	_hint.text = AshUiTheme.spaced("%s controls" % help_keys_text())
	_corner(_hint, false, 20, 14)

	_fps_label = _label(root, 18, INK, false)
	_fps_label.name = "FpsCounter"
	_fps_label.focus_mode = Control.FOCUS_NONE
	_fps_label.add_theme_constant_override("outline_size", 4)
	_fps_label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.035, 0.95))
	_corner(_fps_label, false, 20, 36)
	_fps_timer = Timer.new()
	_fps_timer.wait_time = FPS_REFRESH_SECONDS
	_fps_timer.ignore_time_scale = true
	_fps_timer.one_shot = true
	_fps_timer.timeout.connect(_on_fps_counter_timeout)
	add_child(_fps_timer)
	add_to_group(GameSettings.FPS_COUNTER_GROUP)
	set_fps_counter_enabled(GameSettings.show_fps_enabled())

	var stamp := _label(root, 11, Color(MUTED, 0.5))
	stamp.text = "DEV PLAYTEST  /  Godot %s" % Engine.get_version_info().get("string", "")
	_corner(stamp, true, 16, 10)
	# The Campaign is the game itself: no build stamp, no debug state word, and the flash stays off the fight.
	if PlaytestSession.is_campaign():
		stamp.hide()
		state_label.hide()
		center_label.offset_top = CAMPAIGN_FLASH_TOP
		center_label.offset_bottom = CAMPAIGN_FLASH_TOP + CAMPAIGN_FLASH_HEIGHT
		center_label.add_theme_font_size_override("font_size", CAMPAIGN_FLASH_FONT)

	weapon_slots = WeaponSlots.new()
	weapon_slots.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	weapon_slots.grow_vertical = Control.GROW_DIRECTION_BEGIN
	weapon_slots.offset_left = 20
	weapon_slots.offset_bottom = -12
	weapon_slots.offset_top = -74
	weapon_slots.offset_right = 360
	root.add_child(weapon_slots)
	skill_slots = SkillSlots.new()
	skill_slots.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	skill_slots.grow_vertical = Control.GROW_DIRECTION_BEGIN
	skill_slots.offset_left = 22
	skill_slots.offset_bottom = -116
	skill_slots.offset_top = -156
	skill_slots.offset_right = 370
	skill_slots.visible = false
	skill_slots.add_to_group(AshCampaignSubtitles.HUD_GROUP)
	root.add_child(skill_slots)
	ability_badge = AbilityBadge.new()
	ability_badge.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ability_badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ability_badge.offset_left = 370
	ability_badge.offset_bottom = -12
	ability_badge.offset_top = -74
	ability_badge.offset_right = 590
	ability_badge.visible = false
	root.add_child(ability_badge)

	absorb_ring = AbsorbRing.new()
	absorb_ring.set_anchors_preset(Control.PRESET_CENTER)
	absorb_ring.offset_left = -36
	absorb_ring.offset_right = 36
	absorb_ring.offset_top = 70
	absorb_ring.offset_bottom = 142
	absorb_ring.visible = false
	root.add_child(absorb_ring)
	absorb_prompt = _centered_label(root, 20, GOLD_SOUL, 150)
	# Fit the shadowed background to the actual prompt, never the full-width center of gameplay.
	absorb_prompt.anchor_left = 0.5
	absorb_prompt.anchor_right = 0.5
	absorb_prompt.offset_left = -120.0
	absorb_prompt.offset_right = 120.0
	absorb_prompt.add_theme_stylebox_override("normal", _readability_style(0.90))
	absorb_prompt.add_theme_constant_override("outline_size", 3)
	absorb_prompt.add_theme_color_override("font_outline_color", Color("191219"))
	absorb_prompt.visible = false
	_absorb_flash_label = _centered_label(root, 28, GOLD_SOUL, 150)
	_absorb_flash_label.modulate.a = 0.0
	controls_hint = _centered_label(root, 15, INK, -110, true)
	controls_hint.modulate.a = 0.0

	death_overlay = ColorRect.new()
	death_overlay.color = Color(0.12, 0.0, 0.0, 0.58)
	death_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death_overlay.visible = false
	root.add_child(death_overlay)
	death_label = _label(death_overlay, 72, Color("c4282c"))
	death_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	death_label.add_theme_constant_override("outline_size", 8)
	death_label.add_theme_color_override("font_outline_color", Color(0.05, 0.0, 0.0, 0.9))
	death_hint = _centered_label(death_overlay, 24, INK, 70)

## Passive device observation; gameplay and UI actions retain their existing input handlers.
func _input(event: InputEvent) -> void:
	AshTutorialKeys.note_event(event)

func _readability_style(alpha: float) -> StyleBoxFlat:
	var look := AshUiTheme.style(Color(0.05, 0.036, 0.05, alpha), Color(0.48, 0.30, 0.26, 0.55), 1)
	look.set_corner_radius_all(4)
	look.content_margin_left = 9.0
	look.content_margin_right = 9.0
	look.content_margin_top = 3.0
	look.content_margin_bottom = 3.0
	return look

## The backplate follows the existing HUD cluster rather than drawing a new full-screen wash.
func _fit_vitals_backing() -> void:
	if _vitals_backing == null or _vitals_column == null:
		return
	var content_size: Vector2 = _vitals_column.size.max(_vitals_column.get_combined_minimum_size())
	_vitals_backing.position = _vitals_column.position - Vector2(8, 6)
	_vitals_backing.size = content_size + Vector2(16, 12)

func _refresh_absorb_prompt() -> void:
	var text: String = absorb_prompt_text()
	if absorb_prompt.text != text:
		absorb_prompt.text = text
		var width: float = maxf(40.0, absorb_prompt.get_combined_minimum_size().x)
		absorb_prompt.offset_left = -width * 0.5
		absorb_prompt.offset_right = width * 0.5

func refresh_controls() -> void:
	_shown_revision = InputSettings.revision
	_hint.text = AshUiTheme.spaced("%s controls" % help_keys_text())
	death_label.text = "YOU DIED"
	death_hint.text = "Open the pause menu (Esc / Pad Start) and choose %s" % restart_button_text().to_upper() if PlaytestSession.is_training() else ""

func _process(delta: float) -> void:
	_update_soul_hints(delta)
	_update_demon_meter()
	_update_skill_slots()
	if _rhythm_cue_left > 0.0:
		_rhythm_cue_left -= delta
		if _rhythm_cue_left <= 0.0:
			dodge_label.text = DODGE_CAPTION
			dodge_label.add_theme_color_override("font_color", MUTED)
	if _shown_revision != InputSettings.revision:
		refresh_controls()
	if _center_time > 0.0:
		_center_time -= delta
		var elapsed := _center_total - _center_time
		var fade_in := clampf(elapsed / 0.18, 0.0, 1.0)
		var fade_out := clampf(_center_time / 0.5, 0.0, 1.0)
		center_label.modulate.a = fade_in * fade_out * _center_peak
		var s := 1.0 + 0.08 * (1.0 - fade_in)
		center_label.scale = Vector2(s, s)
		if _center_time <= 0.0:
			center_label.text = ""
			center_label.modulate.a = 0.0

## Pause overlays (including the quick controls guide) belong to PauseMenu. Hide HUD hints behind them.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		if center_label != null:
			center_label.visible = false
		if controls_hint != null:
			controls_hint.visible = false
	elif what == NOTIFICATION_UNPAUSED:
		if center_label != null:
			center_label.visible = true
		if controls_hint != null:
			controls_hint.visible = true

func flash(text: String, seconds: float = 1.8) -> void:
	var up := text.to_upper()
	var col := INK
	var glow := Color(0.5, 0.12, 0.05, 0.85)
	if up.contains("ELITE") or up.contains("DIED"):
		col = Color("e0443a")
		glow = Color(0.35, 0.02, 0.02, 0.9)
	elif up.contains("PERFECT") or up.contains("ISSEN"):
		col = Color("f3d9a0")
		glow = Color(0.6, 0.35, 0.05, 0.85)
	elif up.contains("BREAK"):
		col = Color("f08a5d")
		glow = Color(0.55, 0.15, 0.03, 0.9)
	center_label.add_theme_color_override("font_color", col)
	center_label.add_theme_color_override("font_outline_color", glow)
	center_label.text = AshUiTheme.spaced(text) if text.length() <= 22 else text
	var fx := GameSettings.effects_scale()
	_center_peak = minf(fx, 1.0)
	seconds = maxf(seconds * fx, minf(seconds, 0.6))
	_center_time = seconds
	_center_total = seconds

## Campaign Corruption line under vitality; "" hides it.
func set_corruption(text: String) -> void:
	corruption_label.text = text
	corruption_label.visible = not text.is_empty()

func show_death() -> void:
	death_overlay.visible = true

func set_stats(s: Dictionary) -> void:
	var hp := float(s.get("hp", 0.0))
	var max_hp := maxf(float(s.get("max_hp", 1.0)), 1.0)
	hp_bar.set_values(clampf(hp, 0.0, max_hp), max_hp)
	hp_label.text = "%d / %d" % [int(ceil(hp)), int(max_hp)]
	var t := float(s.get("time", 0.0))
	var wave_text := "WAVE %d" % int(s.get("wave", 0))
	if s.get("training", false):
		wave_text = "LAB · NO REWARDS" if PlaytestSession.is_lab() else "TRAINING"
	var clock := "%02d:%02d" % [int(t) / 60, int(t) % 60]
	var foes := int(s.get("enemies_left", 0))
	if PlaytestSession.is_campaign():
		# A route has no waves or score: only what is still standing, and only while something is.
		info_label.text = "FOES %d     %s" % [foes, clock] if foes > 0 else clock
	else:
		info_label.text = "%s     FOES %d     SLAIN %d     %s" % [wave_text, foes, int(s.get("kills", 0)), clock]
	state_label.text = String(s.get("state", "")).to_upper()
	if weapon_slots != null and s.has("weapons"):
		var names: Array[String] = ["", ""]
		var raw: Array = s["weapons"]
		for i in mini(raw.size(), 2):
			names[i] = str(raw[i])
		weapon_slots.set_weapons(names, int(s.get("weapon_slot", 0)), bool(s.get("switch_ready", false)), InputSettings.get_binding_text("weapon_switch"))
	if ability_badge != null and s.has("ability"):
		ability_badge.set_data(s["ability"])
	if dodge_pips != null and s.has("dodge_charges"):
		dodge_pips.set_charges(int(s["dodge_charges"]), int(s.get("dodge_max", 3)))

## Presentation only; disabled means no timer wakeups or FPS reads.
func set_fps_counter_enabled(on: bool) -> void:
	_fps_label.visible = on
	if on:
		_refresh_fps_counter()
		_start_fps_interval()
	else:
		_fps_timer.stop()

func _on_fps_counter_timeout() -> void:
	if not _fps_label.visible:
		return
	# A frame's delta is fixed before the frame runs. If a stall ends the interval
	# inside that frame, the next delta charges the stall to the new interval too,
	# which then expires one frame old: a catch-up sample, so skip it.
	var stale := Engine.get_process_frames() - _fps_interval_frame <= 1 \
			and Time.get_ticks_msec() - _fps_interval_msec < int(FPS_REFRESH_SECONDS * 1000.0)
	if not stale:
		_refresh_fps_counter()
	_start_fps_interval()

func _start_fps_interval() -> void:
	_fps_interval_frame = Engine.get_process_frames()
	_fps_interval_msec = Time.get_ticks_msec()
	_fps_timer.start()

func _refresh_fps_counter() -> void:
	var value := "%d FPS" % Engine.get_frames_per_second()
	if _fps_label.text != value:
		_fps_label.text = value

## Called when the player presses dodge with no charge left, or a True Issen is refused for dodging too often.
func dodge_denied() -> void:
	if _soul_player != null and is_instance_valid(_soul_player) and str(_soul_player.get("denied_reason")) == "issen_rhythm":
		if dodge_label != null:
			dodge_label.text = ISSEN_RHYTHM_CUE
			dodge_label.add_theme_color_override("font_color", EMBER)
			_rhythm_cue_left = ISSEN_RHYTHM_CUE_SECONDS
		return
	if dodge_pips != null:
		dodge_pips.deny()

## Polls the bound player's meter; presentation only.
func _update_demon_meter() -> void:
	if demon_meter == null or _soul_player == null or not is_instance_valid(_soul_player):
		return
	var energy := _soul_player.get("demon_energy") as AshDemonEnergy
	demon_meter.visible = energy != null
	if energy != null:
		demon_meter.set_energy(energy.ratio(), action_label("ultimate"))

## Polls the bound player's weapon skills; presentation only.
func _update_skill_slots() -> void:
	if skill_slots == null:
		return
	var skills: Variant = _soul_player.get("skills") if _soul_player != null and is_instance_valid(_soul_player) else null
	var keys: Array[String] = [InputSettings.get_binding_text("skill_1"), InputSettings.get_binding_text("skill_2")]
	var state: Array = skills.hud_state() if skills != null else []
	skill_slots.set_data(state, keys)

func _on_skill_used(index: int, _skill: AshSkillDef) -> void:
	skill_slots.used(index)

func _on_skill_denied(index: int, reason: String) -> void:
	skill_slots.deny(index)
	if reason == "locked":
		flash("Skill locked", 0.8)

## Called on an Ultimate press while the meter is not full.
func ultimate_denied() -> void:
	if demon_meter != null:
		demon_meter.deny()

## Called when the player swaps weapons; cancel = switched out of a running action.
func weapon_switched(cancel: bool) -> void:
	if weapon_slots != null:
		weapon_slots.flash("SWITCH CANCEL" if cancel else "SWITCH")

## Called when the switch key is refused (reason "only_one_weapon").
func weapon_denied(reason: String) -> void:
	if weapon_slots != null:
		weapon_slots.deny("ONLY ONE WEAPON" if reason == "only_one_weapon" else reason.to_upper())

## Style readout (presentation only): rank letter, score and combo from StyleMeter.snapshot().
func set_style(snap: Dictionary) -> void:
	if style_label == null:
		return
	var combo := int(snap.get("combo", 0))
	style_label.text = "%s   %d%s" % [String(snap.get("rank", "D")), int(snap.get("points", 0.0)), "   x%d" % combo if combo > 1 else ""]

## Key label for an action: keyboard binding plus the gamepad button when one is bound.
static func action_label(action: String) -> String:
	var text := InputSettings.get_binding_text(action)
	if InputMap.has_action(action):
		for ev in InputMap.action_get_events(action):
			if ev is InputEventJoypadButton:
				var idx := (ev as InputEventJoypadButton).button_index
				return "%s / Pad %s" % [text, PAD_NAMES.get(idx, str(idx))]
	return text

const PAD_NAMES := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 6: "Start", 7: "LS", 8: "RS",
	9: "LB", 10: "RB", 11: "D-Up", 12: "D-Down", 13: "D-Left", 14: "D-Right"}

static func absorb_prompt_text() -> String:
	return "Press [%s] Absorb Souls" % AshTutorialKeys.both("absorb_souls")

static func controls_hint_text() -> String:
	var t := InputSettings.get_binding_text
	return "%s%s%s%s Move   |   %s Attack   |   %s Dodge   |   %s Guard   |   %s Jump   |   %s Launch   |   %s Absorb souls (pulls every soul)   |   %s Ultimate   |   %s %s Skills   |   %s Zoom" % [t.call("move_up"), t.call("move_left"), t.call("move_down"), t.call("move_right"), t.call("attack"), t.call("dodge"), t.call("guard"), t.call("jump"), t.call("launcher"), action_label("absorb_souls"), action_label("ultimate"), t.call("skill_1"), t.call("skill_2"), zoom_keys_text()]

## Arena calls this once after building the soul director and player. Hints poll it; the HUD never writes to it.
func bind_souls(director: Node, player: Node) -> void:
	if _souls != null and _souls.has_signal("absorbed") and _souls.is_connected("absorbed", _on_soul_absorbed):
		_souls.disconnect("absorbed", _on_soul_absorbed)
		_souls.disconnect("absorb_lost", _on_soul_absorb_lost)
	_souls = director
	_soul_player = player
	if player != null and player.has_signal("skill_used") and not player.is_connected("skill_used", _on_skill_used):
		player.connect("skill_used", _on_skill_used)
		player.connect("skill_denied", _on_skill_denied)
	if _souls != null:
		_souls.connect("absorbed", _on_soul_absorbed)
		_souls.connect("absorb_lost", _on_soul_absorb_lost)
	if _souls != null and _souls.has_signal("offered") and not _souls.is_connected("offered", _on_soul_offered):
		_souls.connect("offered", _on_soul_offered)

func show_controls_hint() -> void:
	if get_tree().paused:
		return
	controls_hint.text = controls_hint_text()
	if PlaytestSession.is_lab():
		controls_hint.text += "\n" + LAB_CHALLENGE_HINT
	_controls_hint_time = CONTROLS_HINT_SECONDS
	controls_hint.modulate.a = 1.0

## Only the Lab roster binds this observer; whiffs, input and incoming damage cannot dismiss onboarding.
func bind_lab_hint_source(enemy: Node) -> void:
	if enemy.has_signal("hit_taken") and not enemy.is_connected("hit_taken", _on_lab_target_hit):
		enemy.connect("hit_taken", _on_lab_target_hit)

func _on_lab_target_hit(_enemy: Node, event: Dictionary) -> void:
	if _controls_hint_time > 0.0 and PlaytestSession.is_lab() and float(event.get("damage", 0.0)) > 0.0:
		# Leave the Challenge route visible for the original remainder; the full F1/H guide never changes.
		if controls_hint.text != LAB_CHALLENGE_HINT:
			controls_hint.text = LAB_CHALLENGE_HINT

func dismiss_controls_hint() -> void:
	_controls_hint_time = 0.0
	controls_hint.modulate.a = 0.0

func _on_soul_absorbed(_souls_taken: int, heal: float) -> void:
	_show_absorb_result("Absorbed +%d HP" % int(round(heal)))

func _on_soul_offered(_souls_given: int, _value: int) -> void:
	_show_absorb_result(CharacterRegistry.companion_text("Given to Kagari"))

func _on_soul_absorb_lost(_reason: String) -> void:
	_show_absorb_result("Absorb broken")

func _show_absorb_result(text: String) -> void:
	_absorb_flash_label.text = text
	_absorb_flash = ABSORB_FLASH_SECONDS
	_absorb_flash_label.modulate.a = 1.0

func _update_soul_hints(delta: float) -> void:
	if _controls_hint_time > 0.0:
		_controls_hint_time = maxf(_controls_hint_time - delta, 0.0)
		controls_hint.modulate.a = clampf(_controls_hint_time / 2.0, 0.0, 1.0)
	if _absorb_flash > 0.0:
		_absorb_flash = maxf(_absorb_flash - delta, 0.0)
		_absorb_flash_label.modulate.a = clampf(_absorb_flash / 0.5, 0.0, 1.0)
	var near := false
	var absorbing := false
	var progress := 0.0
	var offering := false
	if _souls != null and is_instance_valid(_souls):
		var rules = _souls.get("rules")
		var anchor := _soul_player.get_node_or_null("Motor") as Node3D if _soul_player != null and is_instance_valid(_soul_player) else null
		if anchor == null and _soul_player is Node3D:
			anchor = _soul_player as Node3D
		if rules != null and anchor != null:
			absorbing = bool(rules.absorbing)
			progress = float(rules.absorb_progress(int(_souls.get("tick"))))
			offering = bool(rules.offering)
			if offering:
				progress = float(rules.offer_progress(int(_souls.get("tick"))))
			near = not absorbing and not rules.souls_in_range(anchor.global_position).is_empty()
	absorb_prompt.visible = near
	if near:
		_refresh_absorb_prompt()
	absorb_ring.visible = absorbing
	absorb_ring.set_progress(progress, offering)
