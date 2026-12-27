extends SmokeBase
## Native audio state (Dummy/headless), not a listening judgement or new music.
const Late:=preload("res://game/campaign/bragor/ending/ending.tscn")
const Epilogue:=preload("res://game/campaign/throne/epilogue/epilogue.tscn")
func _run()->void:
	var ad := root.get_node_or_null(^"AudioDirector")
	_check(ad != null,"native audio director is present")
	if ad == null:
		_finish("late_campaign_audio_smoke")
		return
	ad.set_theme("menu",0.0)
	var cold:Control=Late.instantiate()
	root.add_child(cold)
	await _frames(5)
	_check(ad.theme=="ending" and ad.current_track=="calm" and ad._campaign_ending,"cold late ending chooses explicit existing cue")
	cold.queue_free()
	await _frames(2)
	ad.set_theme("combat",0.0)
	for id:String in ["bragor","nerissa","gharoth","nocthar","azrakar","malachar"]:
		ad.boss_id=id
		ad.request_layers("boss",true,0.0)
		_check(ad.current_track==ad.BOSS_TRACKS[id] and ad._track_player(ad.current_track)!=null,"semantic boss %s uses a present permitted track"%id)
	ad.play_sting("sting_clear")
	var live:Control=Late.instantiate()
	root.add_child(live)
	await _frames(3)
	_check(ad.theme=="ending" and ad.current_track=="calm" and not ad._sting.playing,"live overlay and cold share cue; stale sting removed")
	ad.request_layers("boss",true,0.0)
	_check(ad.current_track=="calm","combat cannot steal an ending overlay's cue")
	live.queue_free()
	await _frames(2)
	ad.set_theme("menu",0.0)
	var view:Variant=Epilogue.instantiate()
	root.add_child(view)
	view.set_process(false)
	_check(ad.theme=="ending" and ad.current_track=="calm","finale cold presentation same explicit cue")
	for i:int in range(4): view._process(view.SECONDS[i])
	var silent:=true
	for track:AudioStreamPlayer in ad._tracks.values():
		silent=silent and not track.playing
	_check(view.index==4 and ad.current_track=="" and ad.theme=="" and silent and not ad._sting.playing,"last apple plate begins with every prior track/sting stopped")
	view.queue_free()
	await _frames(2)
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await _frames(10)
	_check(ad.theme=="menu" and ad.current_track=="menu" and not ad._campaign_ending,"real menu scene restores menu theme after finale")
	_finish("late_campaign_audio_smoke")
