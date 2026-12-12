class_name CharacterSelect
extends Control
## Fighter select screen (ink / ember, serif). Cards show a live 3D preview, the personality
## line, ability and passive. In Play mode locked fighters are greyed with a lock and
## "UNLOCKS IN STORY"; in Training every fighter is available.

signal confirmed(id: StringName)
signal closed

const INK := Color("e8dfd4")
const MUTED := Color("b3a7a1")
const EMBER := Color("e08b68")
const PLAYER_SCENE := "res://game/player/player_combat.tscn"
const PREVIEW_SIZE := Vector2i(420, 360)
## Same text block height on every card so names, ratings and skin rows line up across the row.
const TEXT_MIN_HEIGHT := 262.0

var mode: int = PlaytestSession.Mode.TRAINING
var cards: Array[Button] = []
var back_button: Button
var status: Label
var _serif: Font
var _previews: Array[Node3D] = []
## Per card: the preview player (skin swaps re-skin it), the offered skins, the shown index and the skin widgets.
var _preview_players: Array[Node] = []
var _card_skins: Array[Array] = []
var _card_skin_idx: Array[int] = []
var skin_prev_buttons: Array[Button] = []
var skin_next_buttons: Array[Button] = []
var skin_labels: Array[Label] = []
var _time := 0.0
var _title: Label
var _mode_line: Label
var _hint: Label
var _row: HBoxContainer

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_serif = AshUiTheme.serif()
	var wash := ColorRect.new()
	wash.color = Color(0.03, 0.025, 0.035, 0.9)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title = _label(self, "S E L E C T   F I G H T E R", 15, EMBER)
	_title.anchor_left = 0.06
	_title.anchor_top = 0.05
	_mode_line = _label(self, "", 12, MUTED)
	_mode_line.anchor_left = 0.06
	_mode_line.anchor_top = 0.05
	_mode_line.offset_top = 26.0
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 22)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)
	_row.anchor_left = 0.06
	_row.anchor_right = 0.94
	_row.anchor_top = 0.13
	_row.anchor_bottom = 0.9
	_row.offset_left = 0.0
	_row.offset_right = 0.0
	_row.offset_top = 0.0
	_row.offset_bottom = 0.0
	status = _label(self, "", 14, EMBER)
	status.anchor_left = 0.06
	status.anchor_top = 0.9
	_hint = _label(self, "", 12, MUTED)
	_hint.anchor_left = 0.06
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_top = -40.0
	back_button = Button.new()
	back_button.text = "BACK"
	back_button.focus_mode = Control.FOCUS_ALL
	back_button.add_theme_font_size_override("font_size", 16)
	back_button.add_theme_color_override("font_color", MUTED)
	back_button.add_theme_color_override("font_hover_color", INK)
	back_button.add_theme_color_override("font_focus_color", INK)
	for state in ["normal", "hover", "pressed", "focus"]:
		back_button.add_theme_stylebox_override(state, _style(Color(0.08, 0.06, 0.07, 0.3), EMBER if state != "normal" else Color(0.45, 0.32, 0.29, 0.35), 1 if state == "normal" else 3, 8.0))
	back_button.pressed.connect(_close)
	add_child(back_button)
	back_button.anchor_left = 0.94
	back_button.anchor_right = 0.94
	back_button.anchor_top = 0.04
	back_button.anchor_bottom = 0.04
	back_button.offset_left = -110.0
	back_button.offset_bottom = 38.0

func _label(parent: Node, value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

## Wrapping label that never widens its card: min width is tiny so the card's width decides the line length.
func _wrap(label: Label) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(10, 0)
	label.size_flags_horizontal = Control.SIZE_FILL

## Keyboard / pad cursor: a cream outline all round. The chosen fighter keeps the ember left bar and the SELECTED tag,
## so "where the cursor is" and "who is picked" never look alike.
func _focus_style() -> StyleBoxFlat:
	var s := _style(Color(0.17, 0.11, 0.1, 0.92), INK, 4)
	s.border_width_top = 2
	s.border_width_right = 2
	s.border_width_bottom = 2
	s.border_color = INK
	return s

func _style(fill: Color, edge: Color, width: int, margin := 14.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.border_width_left = width
	s.border_width_top = 1 if width > 1 else 0
	s.border_width_right = 1 if width > 1 else 0
	s.border_width_bottom = 1 if width > 1 else 0
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin * 0.6
	s.content_margin_bottom = margin * 0.6
	return s

# ------------------------------------------------------------------ open / close

func open(p_mode: int) -> void:
	mode = p_mode
	PlaytestSession.mode = p_mode
	_build_cards()
	if cards.is_empty():
		status.text = "No fighters available."
		visible = true
		back_button.grab_focus.call_deferred()
		return
	var training := mode == PlaytestSession.Mode.TRAINING
	_mode_line.text = "TRAINING   /   ALL FIGHTERS AVAILABLE" if training else "THE LAB   /   FIGHTERS UNLOCK THROUGH THE STORY"
	_hint.text = "%s / %s  choose     PgUp / PgDn  or  LB / RB  skin     %s  confirm     Esc  back" % [InputSettings.get_binding_text("move_left"), InputSettings.get_binding_text("move_right"), InputSettings.get_binding_text("attack")]
	status.text = ""
	visible = true
	var focus_id := CharacterRegistry.resolve_id(CharacterRegistry.selected())
	var idx := maxi(CharacterRegistry.ids().find(focus_id), 0)
	cards[idx].grab_focus.call_deferred()

func _close() -> void:
	visible = false
	_clear_previews()
	closed.emit()

func _clear_previews() -> void:
	_previews.clear()
	_preview_players.clear()
	_card_skins.clear()
	_card_skin_idx.clear()
	skin_prev_buttons.clear()
	skin_next_buttons.clear()
	skin_labels.clear()
	for card in cards:
		card.queue_free()
	cards.clear()

func _build_cards() -> void:
	_clear_previews()
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	for def in CharacterRegistry.all():
		_build_card(def)
	for i in cards.size():
		var prev := cards[(i - 1 + cards.size()) % cards.size()]
		var next := cards[(i + 1) % cards.size()]
		cards[i].focus_neighbor_left = cards[i].get_path_to(prev)
		cards[i].focus_neighbor_right = cards[i].get_path_to(next)
		cards[i].focus_neighbor_top = cards[i].get_path_to(back_button)
		var down: Button = skin_next_buttons[i] if skin_next_buttons[i].visible else back_button
		cards[i].focus_neighbor_bottom = cards[i].get_path_to(down)
		skin_prev_buttons[i].focus_neighbor_right = skin_prev_buttons[i].get_path_to(skin_next_buttons[i])
		skin_prev_buttons[i].focus_neighbor_left = skin_prev_buttons[i].get_path_to(skin_next_buttons[i])
		skin_next_buttons[i].focus_neighbor_left = skin_next_buttons[i].get_path_to(skin_prev_buttons[i])
		skin_next_buttons[i].focus_neighbor_right = skin_next_buttons[i].get_path_to(skin_prev_buttons[i])
		for b in [skin_prev_buttons[i], skin_next_buttons[i]]:
			b.focus_neighbor_top = b.get_path_to(cards[i])
			b.focus_neighbor_bottom = b.get_path_to(back_button)
	if not cards.is_empty():
		back_button.focus_neighbor_bottom = back_button.get_path_to(cards[0])
		back_button.focus_neighbor_top = back_button.get_path_to(cards[0])

func _build_card(def: CharacterDef) -> void:
	var unlocked := CharacterRegistry.is_unlocked(def.id)
	var chosen := def.id == CharacterRegistry.resolve_id(CharacterRegistry.selected())
	var card := Button.new()
	card.name = "Card_%s" % def.id
	card.focus_mode = Control.FOCUS_ALL
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.clip_contents = true
	card.custom_minimum_size = Vector2(150, 0)
	card.set_meta("character_id", def.id)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var edge := EMBER if chosen else Color(0.45, 0.32, 0.29, 0.4)
	card.add_theme_stylebox_override("normal", _style(Color(0.07, 0.055, 0.065, 0.78), edge, 3 if chosen else 1))
	card.add_theme_stylebox_override("hover", _style(Color(0.16, 0.09, 0.09, 0.85), EMBER, 3))
	card.add_theme_stylebox_override("pressed", _style(Color(0.26, 0.12, 0.1, 0.92), EMBER, 4))
	card.add_theme_stylebox_override("focus", _focus_style())
	card.pressed.connect(_on_card_pressed.bind(def.id))
	_row.add_child(card)
	cards.append(card)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 3)
	card.add_child(box)
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 12.0
	box.offset_top = 12.0
	box.offset_right = -12.0
	box.offset_bottom = -12.0
	# Live preview.
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.custom_minimum_size = Vector2(0, 110)
	box.add_child(holder)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(svc)
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.modulate = Color.WHITE if unlocked else Color(0.1, 0.1, 0.13, 1.0)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.size = PREVIEW_SIZE
	svc.add_child(vp)
	var skin_list := SkinRegistry.skins_for(def)
	var current := SkinRegistry.resolve(def)
	_card_skins.append(skin_list)
	_card_skin_idx.append(maxi(skin_list.find(current), 0))
	_previews.append(_build_preview(vp, def, current))
	if not unlocked:
		var lock := LockIcon.new()
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(lock)
		lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		lock.custom_minimum_size = Vector2(54, 64)
		lock.offset_left = -27.0
		lock.offset_right = 27.0
		lock.offset_top = -44.0
		lock.offset_bottom = 20.0
		var tag := _label(holder, "UNLOCKS IN STORY", 13, EMBER)
		tag.name = "LockedTag"
		tag.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		tag.offset_left = -90.0
		tag.offset_right = 90.0
		tag.offset_top = 28.0
		tag.offset_bottom = 52.0
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_build_skin_row(box, def, cards.size() - 1, unlocked)
	var rating_box := AshStatWidgets.compact_ratings("", AshCharacterStats.for_character(def)["ratings"], AshCharacterStats.RATING_KEYS)
	rating_box.name = "Ratings"
	rating_box.modulate = Color.WHITE if unlocked else Color(0.55, 0.53, 0.56, 1.0)
	box.add_child(rating_box)
	var dim := Color.WHITE if unlocked else Color(0.55, 0.53, 0.56, 1.0)
	var text := VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_constant_override("separation", 3)
	text.custom_minimum_size = Vector2(0, TEXT_MIN_HEIGHT)
	text.size_flags_horizontal = Control.SIZE_FILL
	box.add_child(text)
	var name_label := _label(text, def.display_name, 30, INK if unlocked else MUTED)
	name_label.add_theme_font_override("font", _serif)
	var epithet := _label(text, def.epithet.to_upper(), 12, EMBER if unlocked else MUTED)
	epithet.modulate = dim
	var quote := _label(text, def.personality, 13, MUTED)
	quote.add_theme_font_override("font", _serif)
	_wrap(quote)
	var swatches := HBoxContainer.new()
	swatches.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swatches.add_theme_constant_override("separation", 6)
	text.add_child(swatches)
	for color in def.palette:
		var sw := ColorRect.new()
		sw.color = color if unlocked else color.darkened(0.6)
		sw.custom_minimum_size = Vector2(26, 8)
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatches.add_child(sw)
	_spacer(text, 4)
	var ability_head := "ABILITY   %s" % def.ability_name if def.has_ability() else "ABILITY   none"
	if def.has_ability():
		ability_head += "   %ds" % int(def.ability_cooldown)
	var ah := _label(text, ability_head.to_upper(), 12, EMBER)
	ah.modulate = dim
	var at := _label(text, def.ability_text if def.has_ability() else "Pure blade work.", 12, MUTED)
	_wrap(at)
	at.modulate = dim
	var ph := _label(text, ("PASSIVE   %s" % def.passive_name).to_upper(), 12, EMBER)
	ph.modulate = dim
	var pt := _label(text, def.passive_text, 12, MUTED)
	_wrap(pt)
	pt.modulate = dim
	if chosen and unlocked:
		var sel := _label(holder, "SELECTED", 11, EMBER)
		sel.name = "SelectedTag"
		sel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		sel.offset_left = -90.0
		sel.offset_right = -2.0
		sel.offset_top = 2.0
		sel.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func _build_skin_row(box: VBoxContainer, def: CharacterDef, idx: int, unlocked: bool) -> void:
	var row := HBoxContainer.new()
	row.name = "SkinRow"
	row.custom_minimum_size = Vector2(0, 30)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var prev := _skin_button(row, "<", idx, -1)
	var label := _label(row, "", 13, EMBER if unlocked else MUTED)
	label.name = "SkinName"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(40, 0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var next := _skin_button(row, ">", idx, 1)
	var many: bool = _card_skins[idx].size() > 1
	prev.visible = many
	next.visible = many
	skin_prev_buttons.append(prev)
	skin_next_buttons.append(next)
	skin_labels.append(label)
	_refresh_skin_label(idx)

func _skin_button(row: HBoxContainer, text: String, card_idx: int, step: int) -> Button:
	var b := Button.new()
	b.name = "SkinPrev" if step < 0 else "SkinNext"
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(34, 26)
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", EMBER)
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, _style(Color(0.08, 0.06, 0.07, 0.4), EMBER if state != "normal" else Color(0.45, 0.32, 0.29, 0.4), 1 if state == "normal" else 3, 6.0))
	b.pressed.connect(cycle_skin.bind(card_idx, step))
	row.add_child(b)
	return b

func _refresh_skin_label(idx: int) -> void:
	var list: Array = _card_skins[idx]
	if list.is_empty():
		return
	var skin := list[_card_skin_idx[idx]] as SkinDef
	var text := skin.display_name.to_upper()
	if not SkinRegistry.is_unlocked(skin.id):
		text += "   (LOCKED)"
	skin_labels[idx].text = text

## Shows the next/previous skin of card `idx` (wraps). An unlocked skin is persisted for that class at once.
func cycle_skin(idx: int, step: int) -> void:
	if idx < 0 or idx >= cards.size() or _card_skins[idx].size() < 2:
		return
	var list: Array = _card_skins[idx]
	_card_skin_idx[idx] = (_card_skin_idx[idx] + step + list.size()) % list.size()
	var skin := list[_card_skin_idx[idx]] as SkinDef
	var def := CharacterRegistry.get_def(cards[idx].get_meta("character_id"))
	if SkinRegistry.is_unlocked(skin.id):
		SkinRegistry.select(def, skin.id)
		status.text = ""
	else:
		status.text = "%s skin is locked." % skin.display_name
	_refresh_skin_label(idx)
	var player := _preview_players[idx]
	if is_instance_valid(player):
		CharacterRegistry.apply_visual(player, def, skin)
		_pose_rest(player)
		_start_idle(player)

func _spacer(parent: Node, height: float) -> void:
	var space := Control.new()
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	space.custom_minimum_size = Vector2(0.0, height)
	parent.add_child(space)

## Body-only preview: the real player scene with processing disabled, posed at rest.
func _build_preview(vp: SubViewport, def: CharacterDef, skin: SkinDef) -> Node3D:
	var world := Node3D.new()
	vp.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.5, 0.7)
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 1.1
	world.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 200, 0)
	rim.light_energy = 0.6
	rim.light_color = Color(1.0, 0.7, 0.5)
	world.add_child(rim)
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	world.add_child(pivot)
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	pivot.add_child(player)
	_preview_players.append(player)
	CharacterRegistry.apply_visual(player, def, skin)
	_pose_rest(player)
	_start_idle(player)
	for hidden in ["SwordTrail", "Motor/GuardShield"]:
		var n := player.get_node_or_null(hidden) as Node3D
		if n != null:
			n.visible = false
	var motor := player.get_node_or_null("Motor") as Node3D
	if motor != null:
		motor.position = Vector3.ZERO
		motor.rotation = Vector3.ZERO
	var cam := Camera3D.new()
	cam.fov = 15.5
	world.add_child(cam)
	cam.position = Vector3(0.0, 0.8, -10.0)
	cam.look_at_from_position(cam.position, Vector3(0, 0.6, 0), Vector3.UP)
	cam.current = true
	return pivot

## The preview player is process-disabled, so its rigged body would stay in the bind (T) pose.
## Let only the AnimationPlayer run; SkeletalAnimator already queued the idle clip in setup().
func _start_idle(player: Node) -> void:
	for node in player.find_children("*", "AnimationPlayer", true, false):
		var anim := node as AnimationPlayer
		anim.process_mode = Node.PROCESS_MODE_ALWAYS
		for idle in [SkeletalAnimator.IDLE, SuperheroAnimator.S_IDLE]:
			if anim.has_animation(idle):
				anim.get_animation(idle).loop_mode = Animation.LOOP_LINEAR
				anim.play(idle)
				break

func _pose_rest(player: Node) -> void:
	var values := WeaponPresenter.to_values(WeaponPresenter.POSES["rest"])
	var arm := player.get_node_or_null("Motor/ArmRig") as Node3D
	var fore := player.get_node_or_null("Motor/ArmRig/Forearm") as Node3D
	var sword := player.get_node_or_null("Motor/ArmRig/Forearm/Sword") as Node3D
	if arm == null or fore == null or sword == null:
		return
	arm.rotation = values.arm_rot
	arm.position = values.arm_pos
	fore.rotation = values.fore_rot
	sword.rotation = values.sword_rot

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	for i in _previews.size():
		var pivot := _previews[i]
		if is_instance_valid(pivot):
			pivot.rotation.y = deg_to_rad(28.0) + sin(_time * 0.7 + float(i) * 1.3) * 0.65

# ------------------------------------------------------------------ input

func _on_card_pressed(id: StringName) -> void:
	if not CharacterRegistry.is_unlocked(id):
		var def := CharacterRegistry.get_def(id)
		status.text = "%s is locked. Unlocks in story." % def.display_name
		return
	CharacterRegistry.select(id)
	confirmed.emit(id)

func _focused_index() -> int:
	return cards.find(get_viewport().gui_get_focus_owner() as Button)

## Card index when focus sits on one of its skin buttons (-1 otherwise).
func _card_of_focus() -> int:
	var focused := get_viewport().gui_get_focus_owner() as Button
	var i := skin_prev_buttons.find(focused)
	return i if i >= 0 else skin_next_buttons.find(focused)

## PageUp/PageDown or the pad shoulders cycle the skin of the focused card: -1 previous, 1 next, 0 not a skin input.
static func _skin_cycle_step(event: InputEvent) -> int:
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_PAGEUP:
				return -1
			KEY_PAGEDOWN:
				return 1
	elif event is InputEventJoypadButton and event.pressed:
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_LEFT_SHOULDER:
				return -1
			JOY_BUTTON_RIGHT_SHOULDER:
				return 1
	return 0

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _skin_cycle_step(event) != 0:
		var focus := _focused_index()
		if focus < 0:
			focus = _card_of_focus()
		cycle_skin(focus, _skin_cycle_step(event))
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var idx := _focused_index()
	if event.is_action_pressed("ui_cancel"):
		_close()
	elif event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		if cards.is_empty():
			return
		cards[(maxi(idx, 0) - 1 + cards.size()) % cards.size()].grab_focus()
	elif event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		if cards.is_empty():
			return
		cards[(idx + 1) % cards.size()].grab_focus()
	elif InputSettings.is_accept(event):
		var focused := get_viewport().gui_get_focus_owner() as Button
		if focused != null:
			focused.pressed.emit()
	else:
		return
	# Confirming can change the scene; the select screen may already be out of the tree.
	var vp := get_viewport() if is_inside_tree() else null
	if vp != null:
		vp.set_input_as_handled()

class LockIcon extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var col := Color(0.88, 0.55, 0.4, 0.95)
		var body := Rect2(w * 0.08, h * 0.42, w * 0.84, h * 0.54)
		draw_rect(body, Color(0.1, 0.07, 0.08, 0.95))
		draw_rect(body, col, false, 3.0)
		draw_arc(Vector2(w * 0.5, h * 0.42), w * 0.28, PI, TAU, 24, col, 4.0)
		draw_line(Vector2(w * 0.22, h * 0.42), Vector2(w * 0.22, h * 0.3), col, 4.0)
		draw_line(Vector2(w * 0.78, h * 0.42), Vector2(w * 0.78, h * 0.3), col, 4.0)
		draw_circle(Vector2(w * 0.5, h * 0.62), w * 0.07, col)
		draw_rect(Rect2(w * 0.485, h * 0.62, w * 0.03, h * 0.16), col)
