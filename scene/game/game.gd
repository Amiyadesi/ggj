extends Control
class_name Game

const MenuPath := "res://scene/menu/menu.tscn"
const TransitionScene := preload("res://scene/Transition/TransitionScene.tscn")
# 游戏状态枚举
enum GameState {
	NORMAL,  # 正常对话状态
	ZHENYAN,  # 证言状态
}


## 背景纹理映射表
const BG_TEXTURES := {
	"cafeteria": preload("res://assets/bg/cafeteria.png"),
	"church": preload("res://assets/bg/church.png"),
	"firelib": preload("res://assets/bg/firelib.png"),
	"floor": preload("res://assets/bg/floor.png"),
	"forest": preload("res://assets/bg/forest.png"),
	"forest_x": preload("res://assets/bg/forest_x.png"),
	"juchang": preload("res://assets/bg/juchang.png"),
	"library": preload("res://assets/bg/library.png"),
	"prison": preload("res://assets/bg/prison.png"),
	"shenpan": preload("res://assets/bg/shenpan.png"),
	"souzheng": preload("res://assets/bg/in_firelib.png"),
	"start_bg": preload("res://assets/bg/start_bg.png"),
}

## 背景音乐映射表（背景键名 -> 音频资源）
const BGM_MAP := {
	# 审判/讯问场景
	"shenpan": preload("res://assets/music/Lanterns in the Fog.wav"),       # 前期讯问曲
	"shenpan2": preload("res://assets/music/Relentless Cross-Examination.wav"),  # 后期讯问曲（暂用相同键名占位）
	# 杀人案件场景
	"firelib": preload("res://assets/music/Shattered Pulse.wav"),
	"floor": preload("res://assets/music/Shattered Pulse.wav"),
	# 教堂场景
	"church": preload("res://assets/music/Glass Cathedral.wav"),
	"juchang": preload("res://assets/music/Clockwork Carousel of Thorns.wav"),
	"cafeteria": preload("res://assets/music/Sunny Steps.wav"),
	"library": preload("res://assets/music/Sunny Steps.wav")
}

@export var dialogue_resource: DialogueResource
@export var dialogue_title: String = "start"
@export var time_scale:float = 1.0:
	set(v):
		if v > 0:
			Engine.time_scale = v

## UI相关
@onready var zhen_yan: ZhenYanScreen = $ZhenYan
@onready var history: CanvasLayer = $History
@onready var prove: CanvasLayer = $Prove
@onready var setting: CanvasLayer = $Setting
@onready var open_prove_button: Button = %OpenProveButton
@onready var history_button: Button = %HistoryButton
@onready var setting_button: Button = %SettingButton
@onready var ui_button: CanvasLayer = $UiButton
@onready var question: Button = %OpenQuestion
@onready var map: CanvasLayer = $Map
@onready var diaocha: Control = %Diaocha
@onready var prove_button: Button = %ProveButton
@onready var ed: CanvasLayer = $ED


## 动画相关
@onready var vfx_animation_player: AnimationPlayer = $VFX/AnimationPlayer
@onready var color_rect: ColorRect = $VFX/ColorRect
@onready var camera_2d: Camera2D = $Camera2D
@onready var art_font: TextureRect = %ArtFont
@onready var back_deal: ColorRect = %BackDeal
@onready var transition_bg: ColorRect = $VFX/Transition
@onready var eye: ColorRect = $VFX/eye


@onready var middle_texture: TextureRect = %MiddleTexture
@onready var human_1: HumanTexture = $Bg/Human1
@onready var human_2: HumanTexture = $Bg/Human2
@onready var human_3: HumanTexture = $Bg/Human3
@onready var human_4: HumanTexture = $Bg/Human4
@onready var human_5: HumanTexture = $Bg/Human5
@export var _camera_offset: Vector2 = Vector2.ZERO  # 相机锚点偏移量

@export_group("LiHui Map")
@export var lihui_map: Dictionary[int,LiHui] = {} # key: 1-7, value: LiHui

var next_bg: Texture2D
var current_bg_key: String = ""  # 当前背景键名（用于存档）
var current_state: GameState = GameState.NORMAL
var _humans: Array[HumanTexture] = []
var _human_anchors: Array[Control] = []  # 人物相机锚点





func set_next_bg(bg_key: String) -> void:
	"""设置下一个背景（通过键名），并自动切换背景音乐"""
	if BG_TEXTURES.has(bg_key):
		current_bg_key = bg_key  # 记录当前背景键名
		next_bg = BG_TEXTURES[bg_key]
		# 自动切换背景音乐
		_update_bgm_for_background(bg_key)
	else:
		push_error("Invalid bg key: %s" % bg_key)


func _update_bgm_for_background(bg_key: String) -> void:
	"""根据背景键名更新背景音乐"""
	if BGM_MAP.has(bg_key):
		var target_bgm: AudioStream = BGM_MAP[bg_key]
		# 如果目标音乐已经在播放，不做任何操作
		if MusicPlayer.bgm_player.stream == target_bgm and MusicPlayer.bgm_player.playing:
			return
		# 交叉淡入淡出切换到新音乐
		MusicPlayer.crossfade_bgm(target_bgm)
	else:
		# 背景不在映射表中，淡出当前音乐
		MusicPlayer.stop_bgm_fade_out()

func transition() -> void:
	if next_bg != null:
		middle_texture.texture = next_bg
		if next_bg == load("res://assets/bg/shenpan.png"):
			middle_texture.scale.x = 3


func _ready() -> void:
	Global.game = self
	if Global.main != null && Global.main.is_lode_game:
		Global.main.is_lode_game = false
		SaveManager.load_game()
	else:
		DialogueManager.show_dialogue_balloon(dialogue_resource,dialogue_title)
	
	# 初始化人物立绘数组
	_humans = [human_1, human_2, human_3, human_4, human_5]
	
	# 为每个人物创建相机锚点
	_create_human_anchors()

	# 绑定ZhenYan的可见性变化，更新游戏状态
	zhen_yan.visibility_changed.connect(_on_zhenyan_visibility_changed)

	# UI按钮连接
	history_button.pressed.connect(history.show)
	open_prove_button.pressed.connect(func(): 
		prove.show()
		prove.return_button.visible = true
		)
	prove.visibility_changed.connect(
		func():
			ui_button.visible = !prove.visible
	)
	map.visibility_changed.connect(
		func():
			ui_button.visible = !map.visible
	)
	setting_button.pressed.connect(setting.show)
	setting.visibility_changed.connect(
		func():
			ui_button.visible = !setting.visible
	)
	
	# 绑定地图过渡信号
	map.transition_bg.connect(_on_map_transition_bg)
	
	# 绑定调查界面信号
	diaocha.item_clicked.connect(_on_investigation_item_clicked)
	diaocha.investigation_complete.connect(_on_investigation_complete)
	
	# 初始化UI状态
	_update_ui_state()


func start_zhenyan() -> void:
	zhen_yan.start_zhenyan()
	
	


func _on_zhenyan_visibility_changed() -> void:
	"""监听ZhenYan的可见性变化，更新游戏状态"""
	if zhen_yan.visible:
		current_state = GameState.ZHENYAN
	else:
		current_state = GameState.NORMAL

	_update_ui_state()


func _update_ui_state() -> void:
	"""根据当前状态更新UI显示"""
	match current_state:
		GameState.NORMAL:
			# 正常对话状态：隐藏举证按钮
			open_prove_button.visible = false
			question.visible = false
			prove_button.visible = false
		GameState.ZHENYAN:
			# 证言状态：显示举证按钮
			open_prove_button.visible = true
			question.visible = true
			prove_button.visible = true


func add_zhenyan(zhenren: String, content: String) -> void:
	"""添加新的证言（证人，证言内容）"""
	zhen_yan.add_zhenyan(zhenren, content)


#region 证物管理
func add_zhenwu_to_slot(slot_index: int, zhenwu) -> void:
	"""往指定槽位添加证物资源"""
	prove.add_zhenwu_to_slot(slot_index, zhenwu)


func update_zhenwu_description(slot_index: int, new_description: String) -> void:
	"""修改指定槽位的证物资源描述"""
	prove.update_zhenwu_description(slot_index, new_description)
#endregion


#region 相机跟随
func _create_human_anchors() -> void:
	"""为每个人物创建相机锚点"""
	_human_anchors.clear()
	for i in range(_humans.size()):
		var anchor := Control.new()
		anchor.name = "CameraAnchor_%d" % i
		$Bg.add_child(anchor)
		_human_anchors.append(anchor)
	# 初始更新锚点位置
	_update_anchor_positions()


func _process(_delta: float) -> void:
	# 每帧更新锚点位置（跟随人物位置 + 偏移）
	_update_anchor_positions()


func _update_anchor_positions() -> void:
	"""更新所有锚点位置（人物位置 + 偏移量）"""
	for i in range(_humans.size()):
		if i < _human_anchors.size() and _humans[i] and _human_anchors[i]:
			_human_anchors[i].position = _humans[i].position + _camera_offset


func set_camera_offset(offset: Vector2) -> void:
	"""设置相机锚点偏移量"""
	_camera_offset = offset
	_update_anchor_positions()


func set_camera_follower(human_index: int) -> void:
	"""设置相机跟随指定人物的锚点
	human_index: -1 表示跟随中心点，0-4 表示跟随对应人物的锚点"""
	if human_index == -1:
		# 跟随中心点
		camera_2d.follower = $Bg/MiddlePoint
	elif human_index >= 0 and human_index < _human_anchors.size():
		camera_2d.follower = _human_anchors[human_index]
	else:
		push_error("Invalid human index for camera follower: %d" % human_index)


func set_camera_follower_by_name(character_name: String) -> void:
	"""根据角色名设置相机跟随
	角色位置（审判场景）：
	- human_0 = 艾琳 (左边 -700)
	- human_1 = 浅见瞳 (-350)
	- human_2 = 雾岛莉亚/蕾希 (中间 0)
	- human_3 = 米娜 (350)
	- human_4 = 索菲 (右边 700)
	"""
	match character_name:
		"艾琳":
			set_camera_follower(0)
		"浅见瞳":
			set_camera_follower(1)
		"雾岛莉亚", "我":
			set_camera_follower(2)
		"蕾希":
			set_camera_follower(2)
		"米娜":
			set_camera_follower(3)
		"索菲":
			set_camera_follower(4)
		_:
			set_camera_follower(-1)  # 默认跟随中心
#endregion


func play_vfx(st: String, ...arg: Array) -> void:
	match st:
		"flash":
			await _play_flash_vfx()
		"open_eye":
			await tween_open_eye(arg[0] if arg.size() > 0 else 1.0).finished
		"close_eye":
			await tween_close_eye(arg[0] if arg.size() > 0 else 1.0).finished
		"st_transition":
			await tween_start_transition(arg[0] if arg.size() > 0 else 0.75).finished
		"end_transition":
			await tween_end_transition(arg[0] if arg.size() > 0 else 0.75).finished
		"transition_full":
			await tween_transition_full(arg[0] if arg.size() > 0 else 1.5).finished
		_:
			if vfx_animation_player.has_animation(st):
				vfx_animation_player.play(st)
				await vfx_animation_player.animation_finished


func change_back_deal(bo: bool) -> void:
	(back_deal.material as ShaderMaterial).set_shader_parameter("is_grey", bo)


## ========== Tween 动画函数（可并行播放） ==========

func tween_open_eye(duration: float = 1.0) -> Tween:
	"""睁眼动画 - 返回 Tween 对象，可 await tween.finished
	动画效果：0 -> 0.18 -> 0 -> 0.18 -> 1（眨眼效果）"""
	var mat := eye.material as ShaderMaterial
	var tween := create_tween()
	
	# 模拟眨眼效果的关键帧
	var step := duration / 5.0
	tween.tween_property(mat, "shader_parameter/open_amount", 0.18, step * 1.5)  # 0 -> 0.18
	tween.tween_property(mat, "shader_parameter/open_amount", 0.0, step)          # 0.18 -> 0
	tween.tween_property(mat, "shader_parameter/open_amount", 0.18, step)         # 0 -> 0.18
	tween.tween_property(mat, "shader_parameter/open_amount", 1.0, step * 1.5)    # 0.18 -> 1
	
	return tween


func tween_close_eye(duration: float = 1.0) -> Tween:
	"""闭眼动画 - 返回 Tween 对象，可 await tween.finished
	动画效果：1 -> 0 -> 0.18 -> 0.18 -> 0（眨眼后闭上）"""
	var mat := eye.material as ShaderMaterial
	var tween := create_tween()
	
	# 模拟眨眼效果的关键帧
	var step := duration / 5.0
	tween.tween_property(mat, "shader_parameter/open_amount", 0.0, step * 1.5)    # 1 -> 0
	tween.tween_property(mat, "shader_parameter/open_amount", 0.18, step)         # 0 -> 0.18
	tween.tween_property(mat, "shader_parameter/open_amount", 0.18, step)         # 保持 0.18
	tween.tween_property(mat, "shader_parameter/open_amount", 0.0, step * 1.5)    # 0.18 -> 0
	
	return tween


func tween_start_transition(duration: float = 0.75) -> Tween:
	"""开始过渡动画（dissolve 0 -> 1）- 返回 Tween 对象
	动画结束时自动调用 transition() 切换背景"""
	var mat := transition_bg.material as ShaderMaterial
	var tween := create_tween()
	
	tween.tween_property(mat, "shader_parameter/dissolve_amount", 1.0, duration)
	tween.tween_callback(transition)  # 过渡完成时切换背景
	
	return tween


func tween_end_transition(duration: float = 0.75) -> Tween:
	"""结束过渡动画（dissolve 1 -> 0）- 返回 Tween 对象"""
	var mat := transition_bg.material as ShaderMaterial
	var tween := create_tween()
	
	tween.tween_property(mat, "shader_parameter/dissolve_amount", 0.0, duration)
	
	return tween


func tween_transition_full(duration: float = 1.5) -> Tween:
	"""完整过渡动画（进入 + 退出）- 返回 Tween 对象
	先 dissolve 0 -> 1，切换背景，再 dissolve 1 -> 0"""
	var mat := transition_bg.material as ShaderMaterial
	var half := duration / 2.0
	var tween := create_tween()
	
	tween.tween_property(mat, "shader_parameter/dissolve_amount", 1.0, half)
	tween.tween_callback(transition)
	tween.tween_property(mat, "shader_parameter/dissolve_amount", 0.0, half)
	
	return tween


func _play_flash_vfx() -> void:
	"""闪光效果 - 0.2秒"""
	# 初始化
	color_rect.color = Color(1, 1, 1, 0)
	var _current_tween = create_tween()
	# 0.0秒: 保持透明
	# 0.033秒: 变为不透明白色
	_current_tween.tween_property(color_rect, "color", Color(1, 1, 1, 1), 0.033)

	# 0.2秒: 回到透明
	_current_tween.tween_property(color_rect, "color", Color(1, 1, 1, 0), 0.167)

	await _current_tween.finished


func shake(
	amp: float = camera_2d.default_amplitude,
	freq: int = camera_2d.default_frequency,
	dur: int = camera_2d.default_duration,
	enable_damping: bool = camera_2d.default_enable_damping
) -> void:
	camera_2d.shake(amp, freq, dur, enable_damping)


func play_human_action(human_index: int, action: int, ...arg: Array) -> void:
	"""播放指定人物的动作，await 等待完成
	可变参数说明：
	- MOVE_*: [distance, duration, trans, ease]
	- JUMP: [height, duration, trans, ease]
	- SHAKE: [distance, duration, frequency]
	"""
	if human_index < 0 or human_index >= _humans.size():
		push_error("Invalid human index: %d" % human_index)
		return
	
	var human = _humans[human_index]
	if human:
		if arg.size() > 0:
			await human.play_action.callv([action as HumanTexture.ActionType] + arg)
		else:
			await human.play_action(action as HumanTexture.ActionType)


func set_human_focus(...arg: Array) -> void:
	"""更新所有人物立绘焦点，自动根据 Global.current_balloon 判断当前说话角色
	可变参数说明：
	- [duration, trans, ease, focused_scale, unfocused_scale, focused_alpha, unfocused_alpha]
	"""
	for human in _humans:
		if human:
			if arg.size() > 0:
				human.set_focus.callv(arg)
			else:
				human.set_focus()


func reset_human_position(human_index: int, ...arg: Array) -> void:
	"""重置指定人物到初始位置
	可变参数说明：
	- [duration, trans, ease]
	"""
	if human_index < 0 or human_index >= _humans.size():
		push_error("Invalid human index: %d" % human_index)
		return
	
	var human = _humans[human_index]
	if human:
		await human.reset_position(arg)

func reset_all_human_position() -> void:
	"""重置指定人物到初始位置
	可变参数说明：
	- [duration, trans, ease]
	"""
	for i in _humans:
		i.reset_position([0.01])


func set_human_lihui(human_index: int, key: String) -> void:
	"""切换指定人物立绘（按键名，如 ax/ex/hp 等）"""
	if human_index < 0 or human_index >= _humans.size():
		push_error("Invalid human index: %d" % human_index)
		return
	
	var human = _humans[human_index]
	if human:
		human.switch_lihui(key)


func set_human_lihui_resource(human_index: int, lihui_id: int = -1, default_key: String = "ax") -> void:
	"""切换指定人物立绘资源（通过映射表数字键），默认淡出旧图再显示新图
	如果 lihui_id 为 -1，则清除该人物的立绘资源（淡出消失）"""
	if human_index < 0 or human_index >= _humans.size():
		push_error("Invalid human index: %d" % human_index)
		return

	var human = _humans[human_index]
	if not human:
		return
	
	# 清除立绘资源
	if lihui_id == -1:
		var tween := create_tween()
		tween.tween_property(human, "modulate:a", 0.0, human.lihui_fade_duration).set_trans(human.lihui_fade_trans).set_ease(human.lihui_fade_ease)
		human.lihui_resource = null
		tween.tween_callback(func(): human.texture = null)
		await tween.finished
		return
	
	# 切换立绘资源
	if not lihui_map.has(lihui_id):
		push_error("Invalid lihui id: %d" % lihui_id)
		return

	var new_resource: LiHui = lihui_map[lihui_id]
	await human.switch_lihui_resource(new_resource, default_key)


func clear_all_humans() -> void:
	"""清除所有人物立绘（立即隐藏，不播放淡出动画）"""
	for human in _humans:
		if human:
			human.modulate.a = 0.0
			human.lihui_resource = null
			human.texture = null


func clear_all_humans_fade(duration: float = 0.3) -> void:
	"""清除所有人物立绘（淡出动画）"""
	var tween := create_tween()
	tween.set_parallel(true)
	for human in _humans:
		tween.tween_property(human, "modulate:a", 0.0, duration)
	await tween.finished
	for human in _humans:
		if human:
			human.lihui_resource = null
			human.texture = null


func _on_map_transition_bg(bg_key: String, dialogue_title: String) -> void:
	"""处理地图过渡信号：自动存档并切换场景"""
	# 自动存档
	
	
	set_next_bg(bg_key)
	
	# 播放过渡进入动画
	await tween_transition_full().finished
	
	# 播放对话
	DialogueManager.show_dialogue_balloon(dialogue_resource, dialogue_title)
	
	SaveManager.save_game()


#region 特殊追问系统
func show_special_question() -> void:
	"""显示特殊追问选项（用于连续举证中的特殊问题）
	需要先调用set_special_question_options设置选项"""
	# 标记跳过_play_zhenyan，因为这是特殊追问流程
	zhen_yan._skip_play_zhenyan = true
	# 设置证言正在播放状态以便追问面板可以工作
	zhen_yan._is_playing = true
	zhen_yan.visible = true
	# 直接调用追问按钮的处理函数
	zhen_yan._on_open_question_pressed()


func set_special_question_options(options: Dictionary) -> void:
	"""设置特殊追问选项
	options: {"按钮文字": "对话标题", ...}"""
	zhen_yan.set_special_question_options(options)


func auto_open_prove() -> void:
	"""自动打开证物栏（用于需要出示证物的场景）"""
	# 标记正在进行举证，阻止_execute_zhuiwen继续执行后续逻辑
	zhen_yan._proved_during_zhuiwen = true
	# 直接显示举证按钮，不依赖zhen_yan的可见性
	prove_button.visible = true
	prove.return_button.visible = false
	prove.show()


func set_prove_dialogue(correct_title: String = "", wrong_title: String = "") -> void:
	"""设置举证后的对话标题
	correct_title: 举证正确后播放的对话标题，空字符串则使用默认的zhenque
	wrong_title: 举证错误后播放的对话标题，空字符串则使用默认的cuowu"""
	zhen_yan.set_prove_dialogue(correct_title, wrong_title)


func set_needed_zhenwu(zhenwu_name: String) -> void:
	"""设置当前需要出示的证物（通过名称）"""
	zhen_yan.set_needed_zhenwu_by_name(zhenwu_name)
#endregion


#region 调查系统
func _on_investigation_item_clicked(item_name: String) -> void:
	"""处理调查物品点击事件"""
	var dialogue_title: String = ""
	match item_name:
		"blood":
			dialogue_title = "investigate_blood"
		"book":
			dialogue_title = "investigate_book"
		"magnifier":
			dialogue_title = "investigate_magnifier"
		"window":
			dialogue_title = "investigate_window"
	
	if dialogue_title != "":
		DialogueManager.show_dialogue_balloon(dialogue_resource, dialogue_title)


func _on_investigation_complete() -> void:
	"""调查完成后触发"""
	# 等待一小段时间，让玩家看到最后的调查
	await get_tree().create_timer(0.5).timeout
	DialogueManager.show_dialogue_balloon(dialogue_resource, "investigation_complete")
	
	await DialogueManager.dialogue_line_change
	SaveManager.save_game()
	
	
	
	
#endregion


#region 场景切换
func fade_to_black_and_return_to_menu() -> void:
	"""黑屏渐变后返回主菜单"""
	# 停止音乐
	MusicPlayer.stop_music()
	# 播放黑屏渐变动画
	play_vfx("st_transition")
	await get_tree().create_timer(2.0).timeout
	# 返回主菜单
	var transition:Transition = TransitionScene.instantiate()
	transition.next_scene_path = MenuPath
	transition.is_stage_transition = true
	transition.transition_end.connect(Global.main.on_transition_end)
	Global.current_balloon.queue_free()
	GuiTransitions.go_to("Empty")
	Global.main.add_child(transition)


func play_ed() -> void:
	"""播放ED动画（在结局后调用）"""
	# 隐藏所有UI
	ui_button.visible = false
	zhen_yan.visible = false
	prove.visible = false
	play_vfx("st_transition")
	# 播放ED
	ed.play_ed()
#endregion
