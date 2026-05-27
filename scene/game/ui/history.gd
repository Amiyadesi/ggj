extends CanvasLayer

@onready var history_line: RichTextLabel = %HistoryLine
@onready var return_button: Button = $ReturnButton


func _ready() -> void:
	history_line.add_to_group("history_line")
	return_button.pressed.connect(hide)
