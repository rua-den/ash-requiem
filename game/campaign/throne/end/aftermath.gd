extends Control
## Deliberately separate from the pure presenter. Running this host directly
## never adopts/edits a disk save or grants an unissued order.
const Epilogue:=preload("res://game/campaign/throne/epilogue/epilogue.tscn")
const ChapterStyle:=preload("res://game/style/chapter/chapter_style.gd")
var view:Control
var notice:VBoxContainer
var hot:=false
func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	get_tree().paused=false
	if not _authorized():
		_message("No withdrawal order is awaiting its epilogue.",false)
		return
	view=Epilogue.instantiate()
	add_child(view)
	view.finished.connect(_ack)
func _authorized()->bool:
	return ThroneChapter.run!=null and ThroneChapter.run.ending_pending and ThroneChapter.run.withdrawal_ordered and ThroneChapter.run.cradle_released and ThroneChapter.unlocked()
func _ack()->void:
	if hot: return
	if not _authorized() or not ThroneChapter.run.finish_ending():
		if is_instance_valid(view): view.hide()
		_message("The withdrawal is safe. The final acknowledgement could not be saved.",true)
		return
	hot=true
	# The finale has no Results, so its chapter Style rank is shown here, after the last still.
	var style:=ChapterStyle.standing(ThroneChapter.ID)
	if style.is_empty():
		_home()
		return
	if is_instance_valid(view): view.hide()
	var paid:="\n+%d Cinders" % style.cinders if style.cinders>0 else ""
	_message("PART I COMPLETE\nChapter Style %s   ·   Best %s%s" % [style.rank,style.best,paid],false)
func _message(message:String,again:bool)->void:
	if is_instance_valid(notice): return
	var center:=CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	notice=VBoxContainer.new()
	center.add_child(notice)
	var label:=Label.new()
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.text=message
	notice.add_child(label)
	if again:
		var retry:=Button.new()
		retry.text="Retry acknowledgement"
		retry.pressed.connect(_ack)
		notice.add_child(retry)
		retry.grab_focus()
	var home:=Button.new()
	home.text="Return to title"
	home.pressed.connect(_home)
	notice.add_child(home)
	if not again: home.grab_focus()
func _home()->void:
	get_tree().paused=false
	Engine.time_scale=1.0
	get_tree().change_scene_to_file(PlaytestSession.MENU_SCENE)
