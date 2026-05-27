extends SaveableComponent
class_name GameSaveable

## 引用到主Game节点
var game: Game

@onready var question: Button = %OpenQuestion
@onready var open_prove_button: Button = %OpenProveButton
@onready var history_button: Button = %HistoryButton
@onready var setting_button: Button = %SettingButton
@onready var ui_button: CanvasLayer


func _ready() -> void:
	# 设置延迟帧数，等待所有节点初始化完成
	apply_delay_frames = 2
	super._ready()
	game = get_parent() if get_parent() is Game else get_node("..")
	ui_button = game.ui_button if game else null


## 保存游戏数据（包含对话标题、资源和行ID）
func get_save_data() -> Dictionary:
	if not game:
		return {}
	
	# 获取当前对话的标题和行ID
	var dialogue_line_id = ""
	var dialogue_resource_path = ""
	
	# 从Balloon获取当前对话行ID（精确到行）
	if Global.current_balloon and Global.current_balloon.current_line_id:
		dialogue_line_id = Global.current_balloon.current_line_id
	
	if game.dialogue_resource:
		dialogue_resource_path = game.dialogue_resource.resource_path
	
	var save_data = {
		"dialogue_resource_path": dialogue_resource_path,
		"dialogue_line_id": dialogue_line_id,  # 对话行ID（精确到行）
		"background_key": game.current_bg_key if game.current_bg_key else "",  # 背景键名
		"human_states": [],
		# 游戏状态
		"game_state": game.current_state,
		# 按钮可见性状态
		"ui_button_visible": ui_button.visible if ui_button else true,
		"question_visible": question.visible,
		"open_prove_button_visible": open_prove_button.visible,
		"history_button_visible": history_button.visible,
		"setting_button_visible": setting_button.visible,
	}
	
	# 保存每个人物的状态（不保存VFX）
	for human in game._humans:
		if human and human.lihui_resource:
			var state = {
				"character_name": human.get_character_name(),
				"lihui_resource_path": human.lihui_resource.resource_path,
				"current_texture": human.texture.resource_path if human.texture else "",
				"position": human.position,
				"scale": human.scale,
				"modulate_a": human.modulate.a,
				"z_index": human.z_index,
			}
			save_data["human_states"].append(state)
		else:
			save_data["human_states"].append({})
	
	return save_data


## 应用保存的数据
func apply_save_data(data: Dictionary) -> void:
	if not game:
		return
	
	# 恢复游戏状态
	game.current_state = data.get("game_state", Game.GameState.NORMAL)
	
	# 恢复按钮可见性
	if ui_button:
		ui_button.visible = data.get("ui_button_visible", true)
	question.visible = data.get("question_visible", false)
	open_prove_button.visible = data.get("open_prove_button_visible", false)
	history_button.visible = data.get("history_button_visible", true)
	setting_button.visible = data.get("setting_button_visible", true)
	
	# 恢复对话信息
	var dialogue_line_id = data.get("dialogue_line_id", "")
	var dialogue_resource_path:String = data.get("dialogue_resource_path", "")
	
	# 恢复背景
	var bg_key = data.get("background_key", "")
	if bg_key:
		game.set_next_bg(bg_key)
		game.transition()
	
	# 恢复人物状态
	var human_states = data.get("human_states", [])
	for i in range(human_states.size()):
		if i >= game._humans.size():
			break
		
		var state = human_states[i]
		if state.is_empty():
			continue
		
		var human = game._humans[i]
		var lihui_path = state.get("lihui_resource_path", "")
		
		if lihui_path and ResourceLoader.exists(lihui_path):
			var lihui_resource = ResourceLoader.load(lihui_path) as LiHui
			if lihui_resource:
				human.lihui_resource = lihui_resource
				
				# 恢复纹理
				var texture_path = state.get("current_texture", "")
				if texture_path and ResourceLoader.exists(texture_path):
					human.texture = ResourceLoader.load(texture_path)
		
		# 恢复位置、缩放、透明度和z_index
		human.position = state.get("position", Vector2.ZERO)
		human.scale = state.get("scale", Vector2.ONE)
		human._origin_scale = human.scale
		human.modulate.a = state.get("modulate_a", 1.0)
		human.z_index = state.get("z_index", 0)
	
	# 从保存的行ID恢复对话（精确到行）
	if dialogue_line_id and !dialogue_resource_path.begins_with("zhenyan"):
		if ResourceLoader.exists(dialogue_resource_path):
			var dialogue_res = ResourceLoader.load(dialogue_resource_path) as DialogueResource
			if dialogue_res:
				game.dialogue_resource = dialogue_res
				# 使用行ID直接恢复到指定对话行
				DialogueManager.show_dialogue_balloon(dialogue_res, dialogue_line_id)
	
