extends Node

## 节点UUID到SaveableComponent的映射表
var _saveable_nodes: Dictionary = {}

## 当前存档
var _current_save: SaveGame = null

## 游戏设置
var current_setting: Dictionary = {
	"Master": 0.5,
	"Music": 0.5,
	"SFX": 0.5,
	"Language": "en",
	"LanguageDetected": false,
}

signal start_save
signal save_over(err: Error)
signal start_load
signal load_over

const SAVE_GAME_PATH = "user://savegame.tres"
const SETTINGS_PATH = "user://saveset.data"


func _ready() -> void:
	# 启动时加载存档文件和设置
	_load_save_game()
	load_settings()


## 注册一个可保存的节点
func register_saveable(component: Node) -> void:
	if not component.has_meta("node_uuid") and not ("node_uuid" in component):
		return
	var uuid = component.node_uuid if "node_uuid" in component else component.get_meta("node_uuid")
	_saveable_nodes[uuid] = component
	DebugHelper.log("[SaveManager] 已注册节点: %s (UUID: %s)" % [component.name, uuid])


## 注销一个可保存的节点
func unregister_saveable(component: Node) -> void:
	if not component.has_meta("node_uuid") and not ("node_uuid" in component):
		return
	var uuid = component.node_uuid if "node_uuid" in component else component.get_meta("node_uuid")
	_saveable_nodes.erase(uuid)
	DebugHelper.log("[SaveManager] 已注销节点: %s (UUID: %s)" % [component.name, uuid])


## 检查是否存在存档
func has_save() -> bool:
	return _current_save != null


## 根据UUID获取保存的数据
func get_data_by_uuid(uuid: String) -> SaveData:
	if _current_save == null:
		return null
	return _current_save.get_data_by_uuid(uuid)


## 保存指定节点的数据
func save_node_data(uuid: String, data: Dictionary) -> void:
	if _current_save == null:
		_current_save = SaveGame.new()
	_current_save.set_data_by_uuid(uuid, data)


## 保存整个游戏（收集所有注册的节点的数据）
func save_game() -> void:
	start_save.emit()
	
	# 创建新的存档或使用现有的
	if _current_save == null:
		_current_save = SaveGame.new()
	else:
		_current_save.clear()
	
	# 收集所有可保存节点的数据
	for uuid in _saveable_nodes.keys():
		var component = _saveable_nodes[uuid]
		if is_instance_valid(component) and component.has_method("get_save_data"):
			var save_data = component.get_save_data()
			_current_save.set_data_by_uuid(uuid, save_data)
	
	# 保存到文件
	var err = ResourceSaver.save(_current_save, SAVE_GAME_PATH)
	
	if err == OK:
		DebugHelper.log("[SaveManager] 游戏已保存到: %s (节点数: %d)" % [SAVE_GAME_PATH, _saveable_nodes.size()])
	else:
		DebugHelper.log("[SaveManager] 保存失败: 错误代码 %d" % err)
	
	save_over.emit(err)


## 加载游戏
func load_game() -> bool:
	start_load.emit()
	
	if _current_save == null:
		DebugHelper.log("[SaveManager] 没有存档可加载")
		load_over.emit()
		return false
	
	# 通知所有注册的节点加载数据
	for uuid in _saveable_nodes.keys():
		var component = _saveable_nodes[uuid]
		if is_instance_valid(component) and component.has_method("on_load_game"):
			component.on_load_game()
	
	DebugHelper.log("[SaveManager] 游戏已加载 (节点数: %d)" % _saveable_nodes.size())
	load_over.emit()
	return true


## 加载存档文件
func _load_save_game() -> void:
	if ResourceLoader.exists(SAVE_GAME_PATH):
		_current_save = load(SAVE_GAME_PATH)
		DebugHelper.log("[SaveManager] 已加载存档文件: %s" % SAVE_GAME_PATH)
	else:
		_current_save = null
		DebugHelper.log("[SaveManager] 未找到存档文件")




## 删除存档
func delete_save() -> void:
	"""删除存档文件"""
	if FileAccess.file_exists(SAVE_GAME_PATH):
		DirAccess.remove_absolute(SAVE_GAME_PATH)
		DebugHelper.log("[SaveManager] 存档已删除: %s" % SAVE_GAME_PATH)
	
	_current_save = null


## 创建新游戏
func new_game() -> void:
	_current_save = SaveGame.new()
	DebugHelper.log("[SaveManager] 创建新游戏")


## 获取所有已保存的UUID列表
func get_all_saved_uuids() -> PackedStringArray:
	if _current_save == null:
		return PackedStringArray()
	
	var uuids = PackedStringArray()
	for saved_data in _current_save.saved_data_list:
		uuids.append(saved_data.node_uuid)
	
	return uuids


# ==================== 设置相关 ====================

func save_settings() -> void:
	var file = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file:
		file.store_var(current_setting)
		DebugHelper.log("[SaveManager] 设置已保存")


func load_settings() -> void:
	var file = FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file:
		current_setting = file.get_var()
		DebugHelper.log("[SaveManager] 设置已加载")
	else:
		# 使用默认设置
		DebugHelper.log("[SaveManager] 未找到设置文件，使用默认设置")
