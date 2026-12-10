class_name SuperheroRigged
extends Node3D
## Alternative, not-yet-used character body: the CC0 Quaternius Superhero (male, ~1.8 m, realistic
## proportions) with the CC0 Universal Animation Library clips (Idle, Walk, Jog, Sprint, Sword_Attack,
## Hit_Chest, Death01, Roll, ...). Both share one 65-bone skeleton, so the clips play without retargeting.
## The game's characters still use the KayKit models; this scene exists for comparison and future work.

const BODY := preload("res://game/characters/models/third_party/quaternius_superhero/Superhero_Male_FullBody.gltf")
const CLIPS := preload("res://game/characters/models/third_party/quaternius_superhero/UAL1_Standard.glb")
const LOOPED: Array[String] = ["Idle", "Walk", "Walk_Formal", "Jog_Fwd", "Sprint", "Sword_Idle", "Crouch_Idle", "Crouch_Fwd"]

var body: Node3D
var skeleton: Skeleton3D
var animation_player: AnimationPlayer

func _ready() -> void:
	body = BODY.instantiate() as Node3D
	add_child(body)
	skeleton = body.find_child("Skeleton3D", true, false) as Skeleton3D
	var donor := CLIPS.instantiate()
	var source := donor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	animation_player = AnimationPlayer.new()
	animation_player.name = "AnimationPlayer"
	body.add_child(animation_player)
	animation_player.root_node = animation_player.get_path_to(body)
	var library := AnimationLibrary.new()
	for clip in source.get_animation_list():
		var animation := source.get_animation(clip).duplicate() as Animation
		animation.loop_mode = Animation.LOOP_LINEAR if LOOPED.has(clip) else Animation.LOOP_NONE
		library.add_animation(clip, animation)
	animation_player.add_animation_library("", library)
	donor.free()
	animation_player.play("Idle")

func play(clip: String) -> void:
	if animation_player != null and animation_player.has_animation(clip):
		animation_player.play(clip, 0.15)
