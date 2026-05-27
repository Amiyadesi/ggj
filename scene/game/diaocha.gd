extends Control


signal investigation_complete()  # 调查完成信号
signal item_clicked(item_name: String)  # 物品点击信号

@onready var blode_button: Button = $BlodeButton  # 血迹
@onready var fang_button: Button = $FangButton    # 放大镜
@onready var window_button: Button = $WindowButton   # 窗户1
@onready var window_button_2: Button = $WindowButton2  # 窗户2
@onready var book_button: Button = $BookButton    # 散落的书

## 调查状态记录
var investigated_items: Dictionary = {
	"blood": false,      # 血迹
	"magnifier": false,  # 放大镜
	"window": false,     # 窗户（两个窗户算一类）
	"book": false,       # 散落的书
}

## 是否已完成调查
var is_complete: bool = false


func _ready() -> void:
	# 绑定按钮点击事件
	blode_button.pressed.connect(_on_blood_pressed)
	fang_button.pressed.connect(_on_magnifier_pressed)
	window_button.pressed.connect(_on_window_pressed)
	window_button_2.pressed.connect(_on_window_pressed)
	book_button.pressed.connect(_on_book_pressed)


func _on_blood_pressed() -> void:
	""" 点击血迹 """
	if not investigated_items["blood"]:
		investigated_items["blood"] = true
		blode_button.modulate.a = 0.5  # 变暗表示已调查
	item_clicked.emit("blood")
	await DialogueManager.dialogue_ended
	_check_complete()


func _on_magnifier_pressed() -> void:
	""" 点击放大镜 """
	if not investigated_items["magnifier"]:
		investigated_items["magnifier"] = true
		fang_button.modulate.a = 0.5
	item_clicked.emit("magnifier")
	await DialogueManager.dialogue_ended
	
	_check_complete()


func _on_window_pressed() -> void:
	""" 点击窗户（两个窗户算一类） """
	if not investigated_items["window"]:
		investigated_items["window"] = true
		window_button.modulate.a = 0.5
		window_button_2.modulate.a = 0.5
	item_clicked.emit("window")
	await DialogueManager.dialogue_ended
	
	_check_complete()


func _on_book_pressed() -> void:
	""" 点击散落的书 """
	if not investigated_items["book"]:
		investigated_items["book"] = true
		book_button.modulate.a = 0.5
	item_clicked.emit("book")
	await DialogueManager.dialogue_ended
	
	_check_complete()


func _check_complete() -> void:
	""" 检查是否完成所有调查 """
	if is_complete:
		return
	
	for item in investigated_items.values():
		if not item:
			return
	
	# 全部调查完成
	is_complete = true
	investigation_complete.emit()


func reset_investigation() -> void:
	""" 重置调查状态 """
	for key in investigated_items.keys():
		investigated_items[key] = false
	is_complete = false
	
	# 重置按钮透明度
	blode_button.modulate.a = 1.0
	fang_button.modulate.a = 1.0
	window_button.modulate.a = 1.0
	window_button_2.modulate.a = 1.0
	book_button.modulate.a = 1.0


func is_item_investigated(item_name: String) -> bool:
	""" 检查某个物品是否已调查 """
	return investigated_items.get(item_name, false)
