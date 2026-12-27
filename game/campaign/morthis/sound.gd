extends RefCounted
## Chapter III's way to the AudioDirector. It is looked up when a sound is played: naming the autoload in a script that
## a test preloads would not compile. No director means no sound, never an error.

static func play(sound: String, options: Dictionary = {}) -> void:
	var director := (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"AudioDirector")
	if director != null:
		director.call(&"play", sound, options)


## Late ending views are preloadable from --script tests; use the same runtime
## lookup as other authored cues instead of a compile-time autoload name.
static func begin_ending() -> void:
	var director := (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"AudioDirector")
	if director != null: director.call(&"begin_campaign_ending")

static func quiet_ending(fade: float) -> void:
	var director := (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"AudioDirector")
	if director != null: director.call(&"quiet_campaign_ending", fade)
