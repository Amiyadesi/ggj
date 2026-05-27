extends Control

@onready var return_button: Button = $ReturnButton

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	SaveManager.load_settings()
	return_button.pressed.connect(GuiTransitions.go_to.bind("MainMenu"))


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
