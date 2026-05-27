class_name Transition
extends CanvasLayer

const Shader_Patterns:String = "res://scene/Transition/transition_pattern/"

signal transition_end(next_scene:Node)

@export var next_scene_path:String = ""
var latest_proccess:float = 0

@onready var animation_player: AnimationPlayer = %AnimationPlayer
@onready var texture_rect: TextureRect = %TextureRect
@onready var color_rect: ColorRect = %ColorRect


var _png_cache := {}
var _png_count:int = 0
var is_show_prograss:bool 
var is_stage_transition:bool
var not_emit:bool = true

func _enter_tree() -> void:
	_preload_pngs()



func _preload_pngs() -> void:
	var index := 1
	while true:
		var stage_path : String = Shader_Patterns + str(index) + ".png"
		if !ResourceLoader.exists(stage_path):
			break
		var texture := ResourceLoader.load(stage_path)
		if texture:
			_png_count += 1
			_png_cache[_png_count] = texture
		index += 1




func rand_shader_fade(number: int = -1) -> void:
	var fade_option := _png_count + 1
	if number < 0:
		number = randi_range(1, fade_option)
	if number == fade_option:
		color_rect.material.set_shader_parameter("fade", true)
	else:
		color_rect.material.set_shader_parameter("fade", false)
		color_rect.material.set_shader_parameter("dissolve_texture", _png_cache.get(number))
	animation_player.play("ShaderFade")
	await animation_player.animation_finished
	



func _ready() -> void:
	ResourceLoader.load_threaded_request(next_scene_path, "")
	rand_shader_fade()
	pass

func _process(delta: float) -> void:
	var process = []
	var loaded_status = ResourceLoader.load_threaded_get_status(next_scene_path, process)
	var new_process = process[0] * 100
	
	if new_process > latest_proccess:
		latest_proccess = new_process
	
	
	if loaded_status == ResourceLoader.ThreadLoadStatus.THREAD_LOAD_LOADED:
		var next_scene = ResourceLoader.load_threaded_get(next_scene_path)
		if animation_player.is_playing():
			await animation_player.animation_finished
		if is_stage_transition && not_emit:
			not_emit = false
			transition_end.emit(next_scene)
			set_process(false)
			animation_player.play_backwards("ShaderFade")
			await animation_player.animation_finished
			queue_free()
			return
		get_tree().change_scene_to_packed(next_scene)
