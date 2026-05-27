extends Control

@export var transition_scene:PackedScene
@export var next_scene_path:String = ""

@onready var start: Button = %Start
@onready var continue_game: Button = %Continue
@onready var setting: Button = %Setting
@onready var quit: Button = %Quit
@onready var thanks: Button = %Thanks

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	quit.pressed.connect(get_tree().quit)
	setting.pressed.connect(GuiTransitions.go_to.bind("Setting"))
	thanks.pressed.connect(GuiTransitions.go_to.bind("Thanks"))
	if !ResourceLoader.exists("user://savegame.tres"):
		continue_game.disabled = true
	continue_game.pressed.connect(
		func():
			Global.main.is_lode_game = true
			var transition:Transition = transition_scene.instantiate()
			transition.next_scene_path = next_scene_path
			transition.is_stage_transition = true
			transition.transition_end.connect(Global.main.on_transition_end)
			GuiTransitions.go_to("Empty")
			Global.main.add_child(transition)
	)
	start.pressed.connect(func():
		var transition:Transition = transition_scene.instantiate()
		transition.next_scene_path = next_scene_path
		transition.is_stage_transition = true
		transition.transition_end.connect(Global.main.on_transition_end)
		GuiTransitions.go_to("Empty")
		Global.main.add_child(transition)
		)
	
