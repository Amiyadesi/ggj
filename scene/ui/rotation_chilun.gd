extends TextureRect

@export_enum("顺时针","逆时针") var direction:int
@export var rotation_speed:float = 90
@export var initailize_energy:float = .5
@export var energy_amplitude:float = .3
@export var scale_amplitude:float = .5

@onready var point_light_2d: PointLight2D = $"PointLight2D"

var origin_scale:float

func _ready() -> void:
	pivot_offset = size/2
	origin_scale = point_light_2d.texture_scale

func _process(delta: float) -> void:
	pivot_offset = size/2
	auto_rotation(delta)
	point_light_2d.energy = initailize_energy + energy_amplitude*sin(rotation_degrees/40)
	point_light_2d.texture_scale = origin_scale + scale_amplitude*sin(rotation_degrees/20)


func auto_rotation(delta: float) -> void:
	if direction == 0:
		rotation_degrees += rotation_speed * delta
	else:
		rotation_degrees -= rotation_speed * delta
