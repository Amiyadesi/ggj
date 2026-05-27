extends HSlider


@export_enum("Master","Music","SFX") var bus:String = "Master"

@onready var value_change_stream: AudioStreamPlayer = %ValueChangeStream
@onready var drag_stream: AudioStreamPlayer = %DragStream

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	value = SaveManager.current_setting.get(bus,.5)
	value_changed.connect(func(_value:float): AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus),value))
	drag_ended.connect(on_value_changed)
	drag_started.connect(drag_stream.play)


func on_value_changed(vaule_changed: bool) -> void:
	if vaule_changed:
		value_change_stream.play()
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus),value)
		SaveManager.current_setting.set(bus,value)
		SaveManager.save_settings()
