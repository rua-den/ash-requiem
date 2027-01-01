extends "res://game/ui/menu_dialog.gd"
## The title screen's list of beaten bosses. B / Esc and BACK emit `cancelled`.

const WIDTH := 560.0

func _init() -> void:
	super("boss rematch", "Choose a boss", WIDTH)
	add_line("Campaign numbers, story weapons and fighter. Nothing is saved or paid.", 15, AshUiTheme.MUTED)
	for id: StringName in BossRematch.beaten():
		add_choice(BossRematch.title(id), &"sword", _choose.bind(id))
	add_choice("BACK", &"back", func() -> void: cancelled.emit())

func _choose(id: StringName) -> void:
	if not visible:
		return
	visible = false
	BossRematch.start(get_tree(), id)
