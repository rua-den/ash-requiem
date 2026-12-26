extends SmokeBase
## The rectangle and phase stream match the Morthis route's HUD attachment.

const BADGE: GDScript = preload("res://game/campaign/morthis/route/command_badge.gd")

func _run() -> void:
	var badge: Control = BADGE.new()
	badge.size = Vector2(220.0, 62.0)
	_check(not badge.visible, "uninitialized badge stays hidden")
	badge.call("set_command", {"phase": "still"}, "U")
	root.add_child(badge)
	await process_frame
	var title: Label = badge.get_node("Command") as Label
	var detail: Label = badge.get_node("Status") as Label
	var time: Label = badge.get_node("Remaining") as Label
	var cap: Label = badge.get_node("KeyHint") as Label
	_check(badge.visible and title.text == "Still" and cap.visible and cap.text == "U",
		"first snapshot reveals Still with the current key")
	_check(badge.mouse_filter == Control.MOUSE_FILTER_IGNORE and cap.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"badge and labels pass input through")

	_show_phase(badge, "warn", "STILL FORMING")
	_check(title.text == "Forming" and detail.text != "STILL FORMING" and not cap.visible,
		"forming displays one clear status with no command")
	_show_phase(badge, "pull", "TARGET OUT OF REACH", 1.24, 0.41)
	_check(title.text == "Pull" and time.text == "1.3 s" and detail.text == "TARGET OUT OF REACH" and not cap.visible,
		"blocked Pull keeps the remaining window and shows its reason")
	_show_phase(badge, "pull", "", 0.04, 0.02)
	_check(cap.visible and time.text == "0.1 s" and detail.text == "Draw target inside",
		"available Pull updates the key and does not show zero during the final tenth")
	_show_phase(badge, "spent", "PULL SPENT", 0.8, 0.45)
	_check(title.text == "Pull spent" and detail.text == "Still is active" and not cap.visible,
		"spent Pull remains distinct from the active zone")
	_show_phase(badge, "spent", "WAIT FOR ZONE", 0.3, 0.75)
	_check(title.text == "Closing" and detail.text == "WAIT FOR ZONE", "a completed offer can precede zone cleanup")
	_show_phase(badge, "recharge", "RECHARGING", 6.0, 0.6)
	_check(title.text == "Recharging" and time.text == "6.0 s" and detail.text != "RECHARGING" and not cap.visible,
		"recharge shows one timer")

	_show_phase(badge, "knot", "TARGET OUT OF REACH", 2.4, 0.8)
	_check(badge.get("phase") == "knot" and title.text == "Mark the knot" and cap.visible,
		"the knot command takes over from the previous denial")
	var long_hint: String = "Right Shoulder Button / Modifier Chord"
	badge.call("set_command", {"phase": "knot", "seconds_left": 2.4, "ratio": 0.8}, long_hint)
	await process_frame
	var panel_rect: Rect2 = Rect2(Vector2.ZERO, badge.size)
	var cap_rect: Rect2 = cap.get_rect().grow_individual(5.0, 0.0, 5.0, 0.0)
	_check(cap.text == long_hint and cap.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS
		and panel_rect.encloses(cap_rect) and cap_rect.size.x <= 96.0,
		"long rebinding is clipped inside its key cap")
	_check(not title.get_rect().intersects(cap_rect) and not title.get_rect().intersects(time.get_rect()),
		"long rebinding leaves the knot name and clock clear")

	for passive: String in ["hushed", "arrow"]:
		_show_phase(badge, passive, "WAIT FOR ZONE", 3.0, 0.7)
		_check(badge.visible and not cap.visible and time.text.is_empty() and detail.text.is_empty(),
			"%s has no command, timer, or stale denial" % passive)
	_show_phase(badge, "still")
	_check(title.text == "Still" and cap.visible, "Still returns after the shot")
	_show_phase(badge, "")
	_check(not badge.visible and not cap.is_visible_in_tree(), "an empty phase removes the badge and key")

	badge.call("set_command",{"phase":"context","title":"Hammer chain","reason":"Need position","ready":false},"U")
	_check(title.text=="Hammer chain" and detail.text=="Need position" and not cap.visible,"context wrong range refuses visible command")
	badge.call("set_command",{"phase":"context","title":"Hammer chain","reason":"Ready · tug","ready":true},"Pad Up")
	_check(cap.visible and cap.text=="Pad Up" and detail.text=="Ready · tug","same context updates legal action and current mapped device")
	badge.call("set_command",{"phase":"context","title":"Hammer chain","reason":"Recharging","seconds_left":2.1,"ratio":0.4},"U")
	_check(not cap.visible and time.text=="2.1 s" and detail.text=="Recharging","actual timed recharge cannot advertise a command")
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	badge.call("_input", pad)
	_check(AshTutorialKeys.last_device == AshTutorialKeys.DEVICE_PAD, "gamepad usage reaches the device tracker")
	var keyboard: InputEventKey = InputEventKey.new()
	keyboard.keycode = KEY_U
	keyboard.pressed = true
	badge.call("_input", keyboard)
	_check(AshTutorialKeys.last_device == AshTutorialKeys.DEVICE_KEYBOARD, "keyboard usage reaches the device tracker")
	badge.queue_free()
	_finish("COMMAND_BADGE_SMOKE")

func _show_phase(badge: Control, phase: String, reason: String = "", seconds: float = 0.0, ratio: float = 0.0) -> void:
	badge.call("set_command", {"phase": phase, "reason": reason, "seconds_left": seconds, "ratio": ratio}, "Pad D-Pad Up")
