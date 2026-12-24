extends RefCounted
## Chapter III's way to the AudioDirector. It is looked up when a sound is played: naming the autoload in a script that
## a test preloads would not compile. No director means no sound, never an error.

static func play(sound: String, options: Dictionary = {}) -> void:
	var director := (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"AudioDirector")
	if director != null:
		director.call(&"play", sound, options)
