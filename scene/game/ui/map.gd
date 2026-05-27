extends CanvasLayer

signal transition_bg(bg_key: String, dialogue_title: String)

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var preview_texture: TextureRect = %PreviewTexture
@onready var library: Button = %Library
@onready var church: Button = %Church
@onready var forest: Button = %Forest
@onready var cafeteria: Button = %Cafeteria

## 预览用纹理（仅用于地图UI预览）
const PreviewTextures := {
	"library": preload("res://assets/bg/library.png"),
	"church": preload("res://assets/bg/church.png"),
	"forest": preload("res://assets/bg/forest.png"),
	"cafeteria": preload("res://assets/bg/cafeteria.png"),
}

## 记录已访问的地点 (4个可选地点)
var visited_locations: Dictionary = {
	"forest": false,
	"library": false,
	"church": false,
	"cafeteria": false,
}

## 是否正在运行地图探索流程
var _is_exploring: bool = false


func _ready() -> void:
	visibility_changed.connect(func():
		if visible == true:
			animation_player.play("in"))

	
	# 绑定各个按钮的鼠标进入和点击事件
	library.mouse_entered.connect(func(): preview_texture.texture = PreviewTextures["library"])
	library.pressed.connect(func(): _on_location_pressed("library", library, "library", "library"))
	
	church.mouse_entered.connect(func(): preview_texture.texture = PreviewTextures["church"])
	church.pressed.connect(func(): _on_location_pressed("church", church, "church", "church"))
	
	forest.mouse_entered.connect(func(): preview_texture.texture = PreviewTextures["forest"])
	forest.pressed.connect(func(): _on_location_pressed("forest", forest, "forest", "forest_edge"))
	
	cafeteria.mouse_entered.connect(func(): preview_texture.texture = PreviewTextures["cafeteria"])
	cafeteria.pressed.connect(func(): _on_location_pressed("cafeteria", cafeteria, "cafeteria", "cafeteria_before"))


func _on_location_pressed(location_name: String, button: Button, bg_key: String, dialogue_title: String) -> void:
	"""处理地点按钮点击：标记访问、禁用按钮、发送过渡信号"""
	# 标记已访问并禁用按钮
	visited_locations[location_name] = true
	button.disabled = true
	
	# 发送过渡信号（只传键名）
	transition_bg.emit(bg_key, dialogue_title)
	
	# 关闭地图
	animation_player.play_backwards("in")
	await animation_player.animation_finished
	visible = false
	
	# 开始探索流程
	await _continue_exploration_flow()


## 继续探索流程（从当前状态开始）
## 用于按钮点击后继续，或存档加载后恢复
func _continue_exploration_flow() -> void:
	"""继续地图探索流程"""
	if _is_exploring:
		return  # 防止重复调用
	
	_is_exploring = true
	
	# 等待当前对话结束
	await DialogueManager.dialogue_ended
	
	# 检查是否全部访问完
	if _all_locations_visited():
		await _trigger_day_end_sequence()
	else:
		# 还没访问完，重新显示地图
		visible = true
	
	_is_exploring = false


## 触发第一天结束流程
func _trigger_day_end_sequence() -> void:
	"""全部访问完后的结束流程"""
	# 自动切换到餐厅晚餐场景
	transition_bg.emit("cafeteria", "cafeteria_dinner")
	
	# 等待晚餐对话结束
	await DialogueManager.dialogue_ended
	
	# 晚餐结束后，切换到牢房并播放结束动画
	transition_bg.emit("prison", "day1_end")


## 从存档恢复后继续探索流程
## 应该在 MapSaveable.apply_save_data 之后调用
func resume_exploration() -> void:
	"""从存档恢复后继续探索"""
	# 更新按钮状态
	_update_button_states()
	
	# 如果还没全部访问完，显示地图继续探索
	if not _all_locations_visited():
		visible = true


## 更新按钮状态（根据已访问情况禁用按钮）
func _update_button_states() -> void:
	"""根据访问状态更新按钮"""
	if visited_locations.get("library", false):
		library.disabled = true
	if visited_locations.get("church", false):
		church.disabled = true
	if visited_locations.get("forest", false):
		forest.disabled = true
	if visited_locations.get("cafeteria", false):
		cafeteria.disabled = true


func _all_locations_visited() -> bool:
	"""检查是否所有地点都已访问"""
	for visited in visited_locations.values():
		if not visited:
			return false
	return true
