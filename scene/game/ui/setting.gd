extends CanvasLayer

const MenuPath := "res://scene/menu/menu.tscn"
const TransitionScene := preload("res://scene/Transition/TransitionScene.tscn")

@onready var return_button: Button = $ReturnButton
@onready var save_button: Button = %SaveButton
@onready var menu_button: Button = %MenuButton

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	return_button.pressed.connect(hide)
	save_button.pressed.connect(SaveManager.save_game)
	menu_button.pressed.connect(
		func():
			var transition:Transition = TransitionScene.instantiate()
			transition.next_scene_path = MenuPath
			transition.is_stage_transition = true
			transition.transition_end.connect(Global.main.on_transition_end)
			Global.current_balloon.queue_free()
			GuiTransitions.go_to("Empty")
			Global.main.add_child(transition)
	)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
