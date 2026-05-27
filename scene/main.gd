class_name Main
extends Control

var current_child:Node
@export var current_music:AudioStream

var is_lode_game:bool

func _ready() -> void:
	MusicPlayer.play_bgm(current_music)
	Global.main = self
	current_child = get_child(0)

func on_transition_end(new_scene: PackedScene) -> void:
	current_child.queue_free()
	var scene = new_scene.instantiate()
	add_child(scene)
	current_child = scene
		
	
