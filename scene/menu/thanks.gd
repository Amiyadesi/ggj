extends Control

@onready var return_button: Button = $ReturnButton
@onready var rich_text_label: RichTextLabel = $VBoxContainer/RichTextLabel

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	return_button.pressed.connect(GuiTransitions.go_to.bind("MainMenu"))
	rich_text_label.meta_clicked.connect(OS.shell_open)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
