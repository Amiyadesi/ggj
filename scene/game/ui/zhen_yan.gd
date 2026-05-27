class_name ZhenYanScreen
extends CanvasLayer

@export var dialogue_resource: DialogueResource
@export var dialogue_balloon: PackedScene
@export var current_zhenyan_resource: ZhenYan:
	set(v):
		if v:
			current_zhenyan_resource = v
			_load_zhenyan_from_resource()

## 证言数组：[[证人, 证言], ...]
var zhenyan: Array = []
var special_index: int
var needed_zhenwu: ZhenWu  # 当前需要出示的证物（本地副本，避免污染资源）
var zhuiwen_list: Dictionary = {}  # 追问选项（本地副本，避免污染资源）
var current_index: int = 0:
	set(v):
		current_index = clampi(v, 0, zhenyan.size())
var current_balloon: Balloon

var _is_playing: bool = false
var _next_index: int = -2  # -2 表示"无"，允许 -1 作为有效值
var _spawned_buttons: Array[Button] = []  # 动态生成的追问按钮
var _skip_play_zhenyan: bool = false  # 用于标记是否跳过_play_zhenyan（特殊追问场景）
var _proved_during_zhuiwen: bool = false  # 用于标记在追问中进行了举证

# 举证自定义对话标题（为空则使用默认的zhenque/cuowu）
var _prove_correct_title: String = ""
var _prove_wrong_title: String = ""

# 临时追问选项（用于连续举证中的特殊追问）
var _temp_zhuiwen_options: Dictionary = {}

@onready var last: Button = %Last
@onready var open_question: Button = %OpenQuestion
@onready var button_temple: Button = %ButtonTemple
@onready var zhui_wen: Control = $ZhuiWen
@onready var animation_player: AnimationPlayer = $ZhuiWen/AnimationPlayer
@onready var audio_stream_player: AudioStreamPlayer = $ZhuiWen/AudioStreamPlayer
@onready var vfx_animation_player: AnimationPlayer = $"../VFX/AnimationPlayer"



func _ready() -> void:
	

	if current_zhenyan_resource:
		_load_zhenyan_from_resource()

	last.pressed.connect(_on_last_pressed)
	open_question.pressed.connect(_on_open_question_pressed)
	button_temple.visible = false  # 隐藏模板按钮


func _load_zhenyan_from_resource() -> void:
	"""从资源加载证言数据"""
	zhenyan = current_zhenyan_resource.get_zhenyan_array()
	special_index = current_zhenyan_resource.special_index
	needed_zhenwu = current_zhenyan_resource.needed_zhenwu
	# 深拷贝zhuiwen_list，避免修改预加载的资源
	zhuiwen_list = current_zhenyan_resource.zhuiwen_list.duplicate(true)


func start_zhenyan() -> void:
	await get_tree().create_timer(.3).timeout
	current_index = 0
	_next_index = -2
	_is_playing = true
	_skip_play_zhenyan = false  # 重置标志
	DialogueManager.show_dialogue_balloon_scene(
		dialogue_balloon, dialogue_resource, "beforezhenyan"
	)
	await DialogueManager.dialogue_line_change
	await DialogueManager.dialogue_ended
	vfx_animation_player.play("zhenyan")
	# 如果在beforezhenyan中已经调用了show_special_question()，则跳过_play_zhenyan
	if _skip_play_zhenyan:
		_skip_play_zhenyan = false
		return
	_play_zhenyan()


func _on_last_pressed() -> void:
	if not _is_playing:
		return

	# 第一句话不能选择上一句
	if current_index == 0:
		return

	if current_balloon and is_instance_valid(current_balloon):
		current_balloon.queue_free()

	_next_index = current_index - 1
	DialogueManager.dialogue_ended.emit()


func _on_open_question_pressed() -> void:
	"""打开追问选项面板，显示当前证言的所有追问选项"""
	if not _is_playing:
		return
	# 清理之前生成的按钮
	
	if zhui_wen.visible:
		animation_player.play_backwards("in")
		await animation_player.animation_finished
		zhui_wen.visible = false
		# 退出追问面板后，根据当前索引决定是否显示"上一句"按钮
		last.visible = current_index > 0
	else:
		zhui_wen.visible = true
		# 显示追问面板时隐藏"上一句"按钮
		last.visible = false
		animation_player.play("in")
	
	_clear_spawned_buttons()
	# 检查是否有临时追问选项（优先使用）
	var zhuiwen_options: Dictionary = {}
	if not _temp_zhuiwen_options.is_empty():
		zhuiwen_options = _temp_zhuiwen_options
		_temp_zhuiwen_options = {}  # 一次性使用
	elif zhuiwen_list.has(current_index):
		zhuiwen_options = zhuiwen_list[current_index]
	
	if zhuiwen_options.is_empty():
		# 没有追问选项，使用默认行为
		var next_title: String = "zhuiwen%d" % [current_index]
		await _execute_zhuiwen(next_title)
		return
	
	# 检查是否只有_disabled键（禁用状态）
	if zhuiwen_options.size() == 1 and zhuiwen_options.has("_disabled"):
		var disabled_text: String = zhuiwen_options["_disabled"]
		var button_parent = button_temple.get_parent()
		var new_button: Button = button_temple.duplicate()
		new_button.text = disabled_text
		new_button.visible = true
		new_button.disabled = true
		button_parent.add_child(new_button)
		_spawned_buttons.append(new_button)
		return
	
	# 生成追问按钮
	var button_parent = button_temple.get_parent()
	for button_text in zhuiwen_options.keys():
		# 跳过_disabled键
		if button_text == "_disabled":
			continue
		var dialogue_title: String = zhuiwen_options[button_text]
		var new_button: Button = button_temple.duplicate()
		new_button.text = button_text
		new_button.visible = true
		button_parent.add_child(new_button)
		new_button.pressed.connect(_on_zhuiwen_button_pressed.bind(dialogue_title))
		_spawned_buttons.append(new_button)
	
	# 显示追问面板
	


func _clear_spawned_buttons() -> void:
	"""清理动态生成的追问按钮"""
	for btn in _spawned_buttons:
		if is_instance_valid(btn):
			btn.queue_free()
	_spawned_buttons.clear()


func _on_zhuiwen_button_pressed(dialogue_title: String) -> void:
	"""追问按钮被点击，播放对应的对话"""
	# 播放退出动画
	audio_stream_player.play()
	animation_player.play_backwards("in")
	await animation_player.animation_finished
	zhui_wen.visible = false
	# 退出追问面板后恢复"上一句"按钮（如果不是第一句）
	last.visible = current_index > 0
	
	# 清理按钮
	_clear_spawned_buttons()
	
	# 执行追问
	await _execute_zhuiwen(dialogue_title)


func _execute_zhuiwen(dialogue_title: String) -> void:
	"""执行追问对话并继续证言"""
	visible = false
	_is_playing = false
	_next_index = -2
	_skip_play_zhenyan = false  # 重置标志
	_proved_during_zhuiwen = false  # 重置举证标志

	if current_balloon and is_instance_valid(current_balloon):
		current_balloon.queue_free()

	# 记录当前的对话资源，用于检测是否发生了切换
	var original_dialogue := dialogue_resource

	# 播放追问对话，并保存气球引用以便后续可以删除
	current_balloon = DialogueManager.show_dialogue_balloon_scene(dialogue_balloon, dialogue_resource, dialogue_title)
	await DialogueManager.dialogue_ended

	# 如果在追问对话中调用了switch_to_zhenyanX，dialogue_resource会改变
	# 此时不应该继续执行后续代码，因为新的证言已经开始了
	if dialogue_resource != original_dialogue:
		return
	
	# 如果在追问对话中调用了show_special_question()，跳过后续代码
	if _skip_play_zhenyan:
		_skip_play_zhenyan = false
		return
	
	# 如果在追问对话中进行了举证，跳过后续代码（举证逻辑已经处理了）
	if _proved_during_zhuiwen:
		_proved_during_zhuiwen = false
		return

	# 追问后继续播放证言
	current_index += 1
	if current_index >= zhenyan.size():
		current_balloon = DialogueManager.show_dialogue_balloon_scene(
			dialogue_balloon, dialogue_resource, "afterzhenyan"
		)
		await DialogueManager.dialogue_ended
		current_index = 0
	_is_playing = true
	visible = true
	_play_zhenyan()


func add_zhenyan(zhenren: String, content: String) -> void:
	"""添加新的证言（证人，证言内容）"""
	# 检查是否已存在相同证言
	for item in zhenyan:
		if item[0] == zhenren and item[1] == content:
			return
	zhenyan.append([zhenren, content])


func _play_zhenyan() -> void:
	if not _is_playing:
		return

	visible = true
	# 设置当前证人和证言到 Global
	var current_item = zhenyan[current_index]
	Global.current_zhenren = current_item[0]
	Global.current_zhenyan = current_item[1]
	
	# 根据证人切换相机跟随
	Global.game.set_camera_follower_by_name(current_item[0])
	
	current_balloon = DialogueManager.show_dialogue_balloon_scene(
		dialogue_balloon, dialogue_resource, "zhenyan"
	)
	await DialogueManager.dialogue_ended

	if not _is_playing:
		return

	if _next_index != -2:
		current_index = _next_index
		_next_index = -2
	else:
		current_index += 1

	# 如果证言播放完了，先播放 afterzhenyan，然后重置回第一句
	if current_index >= zhenyan.size():
		visible = false
		current_balloon = DialogueManager.show_dialogue_balloon_scene(
			dialogue_balloon, dialogue_resource, "afterzhenyan"
		)
		await DialogueManager.dialogue_ended
		visible = true
		current_index = 0

	_play_zhenyan()


func handle_prove_result(is_correct: bool) -> void:
	"""处理举证结果，播放对应的对话"""
	# 标记在追问中进行了举证，阻止_execute_zhuiwen继续执行后续逻辑
	_proved_during_zhuiwen = true
	
	if is_correct:
		_is_playing = false
		visible = false

	if current_balloon and is_instance_valid(current_balloon):
		current_balloon.queue_free()

	# 根据正确性播放对应的对话（优先使用自定义标题）
	var next_title: String
	if is_correct:
		next_title = _prove_correct_title if _prove_correct_title != "" else "zhenque"
	else:
		next_title = _prove_wrong_title if _prove_wrong_title != "" else "cuowu"
	
	# 清空自定义标题（一次性使用）
	_prove_correct_title = ""
	_prove_wrong_title = ""
	
	DialogueManager.show_dialogue_balloon_scene(dialogue_balloon, dialogue_resource, next_title)
	await DialogueManager.dialogue_ended

	# 如果举证错误，恢复证言状态继续播放当前证言
	if not is_correct:
		_is_playing = true
		visible = true
		_play_zhenyan()


func set_prove_dialogue(correct_title: String = "", wrong_title: String = "") -> void:
	"""设置举证后的对话标题
	correct_title: 举证正确后播放的对话标题，空字符串则使用默认的zhenque
	wrong_title: 举证错误后播放的对话标题，空字符串则使用默认的cuowu"""
	_prove_correct_title = correct_title
	_prove_wrong_title = wrong_title


func set_special_question_options(options: Dictionary) -> void:
	"""设置临时追问选项（用于连续举证中的特殊追问）
	options: {"按钮文字": "对话标题", ...}"""
	_temp_zhuiwen_options = options


func set_needed_zhenwu(zhenwu: ZhenWu) -> void:
	"""设置当前需要出示的证物（用于连续举证场景）
	同时会将special_index设置为当前证言索引"""
	# 使用本地变量而不是修改资源，避免污染预加载的资源
	needed_zhenwu = zhenwu
	# 同时更新special_index为当前索引，确保举证验证能通过
	special_index = current_index


func set_needed_zhenwu_by_name(zhenwu_name: String) -> void:
	"""通过名称设置当前需要出示的证物或人物
	同时会将special_index设置为当前证言索引"""
	# 预加载所有证物资源
	var zhenwu_list: Array[ZhenWu] = [
		preload("res://resource/zhenwu1.tres"),
		preload("res://resource/zhenwu2.tres"),
		preload("res://resource/zhenwu3.tres"),
		preload("res://resource/zhenwu4.tres"),
		preload("res://resource/zhenwu5.tres"),
		preload("res://resource/zhenwu6.tres"),
	]
	# 预加载所有人物资源
	var renwu_list: Array[ZhenWu] = [
		preload("res://resource/renwu/renwu1.tres"),
		preload("res://resource/renwu/renwu2.tres"),
		preload("res://resource/renwu/renwu3.tres"),
		preload("res://resource/renwu/renwu4.tres"),
		preload("res://resource/renwu/renwu5.tres"),
		preload("res://resource/renwu/renwu6.tres"),
		preload("res://resource/renwu/renwu7.tres"),
	]
	# 先在证物中查找
	for zhenwu in zhenwu_list:
		if zhenwu.name == zhenwu_name:
			set_needed_zhenwu(zhenwu)
			return
	# 再在人物中查找
	for renwu in renwu_list:
		if renwu.name == zhenwu_name:
			set_needed_zhenwu(renwu)
			return
	push_warning("ZhenWu/Renwu not found: " + zhenwu_name)


func continue_zhenyan() -> void:
	"""继续播放下一句证言（用于追问后继续）"""
	current_index += 1
	if current_index >= zhenyan.size():
		current_balloon = DialogueManager.show_dialogue_balloon_scene(
			dialogue_balloon, dialogue_resource, "afterzhenyan"
		)
		await DialogueManager.dialogue_ended
		current_index = 0
	_is_playing = true
	visible = true
	_play_zhenyan()


func switch_to_zhenyan2() -> void:
	"""切换到第二阶段证言"""
	_switch_zhenyan_resource(preload("res://resource/zhenyan2.tres"), preload("res://dialogue/zhenyan2.dialogue"))


func switch_to_zhenyan3() -> void:
	"""切换到第三阶段证言"""
	_switch_zhenyan_resource(preload("res://resource/zhenyan3.tres"), preload("res://dialogue/zhenyan3.dialogue"))


func switch_to_zhenyan4() -> void:
	"""切换到第四阶段证言"""
	_switch_zhenyan_resource(preload("res://resource/zhenyan4.tres"), preload("res://dialogue/zhenyan4.dialogue"))


func switch_to_zhenyan5() -> void:
	"""切换到第五阶段证言"""
	_switch_zhenyan_resource(preload("res://resource/zhenyan5.tres"), preload("res://dialogue/zhenyan5.dialogue"))


func insert_zhenyan(index: int, zhenren: String, content: String, zhuiwen_options: Dictionary = {}) -> void:
	"""在指定位置插入新的证言，并更新追问选项索引
	index: 插入位置
	zhenren: 证人名称
	content: 证言内容
	zhuiwen_options: 可选，新证言的追问选项 {"按钮文字": "对话标题", ...}"""
	if index < 0 or index > zhenyan.size():
		index = zhenyan.size()
	zhenyan.insert(index, [zhenren, content])
	
	# 更新本地zhuiwen_list中所有大于等于index的键
	var old_list = zhuiwen_list.duplicate(true)
	var new_list: Dictionary = {}
	
	for key in old_list.keys():
		if key >= index:
			# 索引+1
			new_list[key + 1] = old_list[key]
		else:
			new_list[key] = old_list[key]
	
	# 如果提供了新证言的追问选项，添加到新索引
	if not zhuiwen_options.is_empty():
		new_list[index] = zhuiwen_options
	
	zhuiwen_list = new_list
	
	# 如果special_index >= index，也需要+1
	if special_index >= index:
		special_index += 1


func _switch_zhenyan_resource(new_resource: ZhenYan, new_dialogue: DialogueResource) -> void:
	"""内部方法：切换证言资源并开始新证言"""
	if current_balloon and is_instance_valid(current_balloon):
		current_balloon.queue_free()
	_is_playing = false
	visible = false
	_clear_spawned_buttons()
	
	
	current_zhenyan_resource = new_resource
	dialogue_resource = new_dialogue
	current_index = 0
	_next_index = -2
	
	# 开始新的证言
	Global.game.start_zhenyan()
