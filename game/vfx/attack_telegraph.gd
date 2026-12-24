class_name AshAttackTelegraph
extends Node3D
## Signal attack timing and guardability above the attacker. Players judge reach from its pose.

const MARK_HEIGHT := 3.4 # above the enemy bar (2.2) and well clear of the ground lock brackets
const MARK_COLOR := Color(1.0, 0.62, 0.12)
const CUE_COLOR := Color(1.0, 0.95, 0.5)
const ARMOR_COLOR := Color(0.85, 0.92, 1.0) # armored window: light hits will not interrupt
const ARMOR_MARK_LIFT: float = 1.1 # clear the grunt's ARMOR label

var _mark: Label3D
var unblockable := false
## Height of the "!" above the attacker's origin; set before the node enters the tree.
var mark_height := MARK_HEIGHT

func _ready() -> void:
	_build()
	visible = false

func _build() -> void:
	if _mark != null:
		return
	_mark = Label3D.new()
	_mark.text = "!!" if unblockable else "!"
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.no_depth_test = true
	_mark.shaded = false
	_mark.double_sided = true
	_mark.font_size = 160
	_mark.pixel_size = 0.008
	_mark.outline_size = 32
	_mark.position = Vector3(0, mark_height, 0)
	_mark.render_priority = 11
	_mark.outline_render_priority = 10
	add_child(_mark)

## World position of the "!" (test hook). Floats above the head, never at the feet.
func mark_anchor() -> Vector3:
	_build()
	return _mark.global_position

## progress 0..1 across the windup. cue = final "about to hit" phase.
func set_progress(progress: float, cue: bool, armor := false) -> void:
	_build()
	var p := clampf(progress, 0.0, 1.0)
	var t := Time.get_ticks_msec() * 0.001
	if unblockable:
		var beat := 0.5 + 0.5 * sin(t * (10.0 + 14.0 * p))
		_mark.modulate = Color.WHITE if cue else Color(1.0, 0.78, 0.8)
		_mark.outline_modulate = Color(0.7, 0.0, 0.1, 1)
		_mark.scale = Vector3.ONE * (1.0 + 0.3 * p) * (1.0 + 0.2 * beat)
		return
	var col := CUE_COLOR if cue else ARMOR_COLOR
	_mark.position.y = mark_height + (ARMOR_MARK_LIFT if armor or _owner_shows_armor_label() else 0.0)
	_mark.modulate = col if (cue or armor) else MARK_COLOR
	_mark.outline_modulate = Color(0.5, 0.2, 0, 1) if cue else (Color(0.15, 0.2, 0.35, 1) if armor else Color(0.3, 0.1, 0, 1))
	var pulse := 1.0 + (0.25 * sin(Time.get_ticks_msec() * 0.04) if cue else 0.0)
	_mark.scale = Vector3.ONE * (1.0 + 0.3 * p) * pulse

## True while the attacker's own "ARMOR" label is up (the grunt); other attackers have none.
func _owner_shows_armor_label() -> bool:
	var parent := get_parent()
	var look: Variant = parent.get("_look") if parent != null else null
	return look is AshEnemyBodyPresenter and look.armor_label != null and look.armor_label.visible

func set_strike() -> void:
	_build()
	_mark.modulate = Color.WHITE
