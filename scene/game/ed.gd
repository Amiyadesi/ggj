extends CanvasLayer

## ED动画 - 依次展示每个角色的塔罗牌和描述

@onready var texture_rect: TextureRect = $TextureRect
@onready var label: Label = $Label

## 角色数据：[塔罗牌图片路径, 角色名, 描述]
const CHARACTER_DATA := [
	["res://assets/character/1lovers.png", "雾岛莉亚", "「恋人」——在爱与抉择的十字路口，她选择了相信"],
	["res://assets/character/2hermit.png", "浅见瞳", "「隐者」——在黑暗中寻找光明，却迷失在自己的阴影里"],
	["res://assets/character/3deval.png", "米娜", "「恶魔」——被锁链束缚的不是身体，而是心灵"],
	["res://assets/character/4magician.png", "索菲", "「魔术师」——真相与谎言，不过是她指尖的戏法"],
	["res://assets/character/5priestess.png", "露米", "「女祭司」——守护着秘密的神殿，直到最后一刻"],
	["res://assets/character/6justice.png", "艾琳", "「正义」——天平的两端，是罪与罚的永恒博弈"],
	["res://assets/character/7world.png", "蕾希", "「世界」——轮回的尽头，是新的开始"],
]

## 每个角色展示的时间（秒）
const DISPLAY_TIME := 8.0
## 淡入淡出时间
const FADE_TIME := 1.0

var _current_index := 0
var _tween: Tween


func _ready() -> void:
	# 初始隐藏
	visible = false
	texture_rect.modulate.a = 0.0
	label.modulate.a = 0.0


func play_ed() -> void:
	"""播放ED动画"""
	visible = true
	_current_index = 0
	_show_next_character()


func _show_next_character() -> void:
	"""展示下一个角色"""
	if _current_index >= CHARACTER_DATA.size():
		# ED结束，返回主菜单
		_end_ed()
		return
	
	var data: Array = CHARACTER_DATA[_current_index]
	var texture_path: String = data[0]
	var char_name: String = data[1]
	var description: String = data[2]
	
	# 加载塔罗牌图片
	var texture := load(texture_path) as Texture2D
	if texture:
		texture_rect.texture = texture
	
	# 设置文字
	label.text = char_name + "\n" + description
	
	# 淡入动画
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(texture_rect, "modulate:a", 1.0, FADE_TIME)
	_tween.tween_property(label, "modulate:a", 1.0, FADE_TIME)
	
	# 等待展示时间后淡出
	_tween.set_parallel(false)
	_tween.tween_interval(DISPLAY_TIME - FADE_TIME * 2)
	_tween.set_parallel(true)
	_tween.tween_property(texture_rect, "modulate:a", 0.0, FADE_TIME)
	_tween.tween_property(label, "modulate:a", 0.0, FADE_TIME)
	
	# 切换到下一个角色
	_tween.set_parallel(false)
	_tween.tween_callback(_on_character_finished)


func _on_character_finished() -> void:
	"""当前角色展示完毕"""
	_current_index += 1
	_show_next_character()


func _end_ed() -> void:
	"""ED结束，返回主菜单"""
	# 停止音乐
	MusicPlayer.stop_music()
	# 等待一小段时间
	await get_tree().create_timer(1.0).timeout
	# 返回主菜单
	GuiTransitions.go_to("MainMenu")
