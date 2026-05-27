@tool
class_name ProveSolt
extends Control

@export_enum("证物","人物") var state:int
@onready var sprite_2d: Sprite2D = $Sprite2d

var _prove_resource: ZhenWu
@export var prove_resource:ZhenWu:
	get:
		return _prove_resource
	set(v):
		_prove_resource = v
		if v != null and texture_rect != null and state == 0:
			texture_rect.texture = v.icon

var _renwu_resource: ZhenWu
@export var renwu_resource:ZhenWu:
	get:
		return _renwu_resource
	set(v):
		_renwu_resource = v
		if v != null and texture_rect != null and state == 1:
			texture_rect.texture = v.icon
		

@onready var texture_rect: TextureRect = $MarginContainer/TextureRect
@onready var animation_player: AnimationPlayer = $AnimationPlayer

var tween:Tween
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_theme_stylebox_override("panel",get_theme_stylebox("panel").duplicate_deep(Resource.DEEP_DUPLICATE_ALL))
	if _prove_resource != null:
		texture_rect.texture = _prove_resource.icon


func play_chosen_animation() -> void:
	if animation_player:
		animation_player.play("chosen")

func change_state(cur_state: int) -> void:
	state = clampi(cur_state,0,1)
	texture_rect.texture = null
	if state == 0 && _prove_resource != null:
		texture_rect.texture = _prove_resource.icon
	elif state == 1 && _renwu_resource != null:
		texture_rect.texture = _renwu_resource.icon
	

func stop_chosen_animation() -> void:
	if animation_player:
		animation_player.stop()
		sprite_2d.texture = null


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		if state == 0 and _prove_resource != null:
			texture_rect.texture = _prove_resource.icon
		elif state == 1 and _renwu_resource != null:
			texture_rect.texture = _renwu_resource.icon
