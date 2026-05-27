extends SaveableComponent
class_name ZhenYanSaveable

## 证言系统存档组件

var zhen_yan: ZhenYanScreen

func _ready() -> void:
	# 设置延迟帧数，等待所有节点初始化完成
	apply_delay_frames = 3
	super._ready()
	zhen_yan = get_parent() if get_parent() is ZhenYanScreen else null


## 保存证言状态
func get_save_data() -> Dictionary:
	if not zhen_yan:
		return {}
	
	var save_data = {
		"visible": zhen_yan.visible,
		"is_playing": zhen_yan._is_playing,
		"current_index": zhen_yan.current_index,
		"next_index": zhen_yan._next_index,
		"zhenyan_array": zhen_yan.zhenyan,  # [[证人, 证言], ...]
		"special_index": zhen_yan.special_index,
	}
	
	# 保存证言资源路径
	if zhen_yan.current_zhenyan_resource:
		save_data["zhenyan_resource_path"] = zhen_yan.current_zhenyan_resource.resource_path
	else:
		save_data["zhenyan_resource_path"] = ""
	
	# 保存对话资源路径
	if zhen_yan.dialogue_resource:
		save_data["dialogue_resource_path"] = zhen_yan.dialogue_resource.resource_path
	else:
		save_data["dialogue_resource_path"] = ""
	
	return save_data


## 应用证言状态
func apply_save_data(data: Dictionary) -> void:
	if not zhen_yan:
		return
	
	# 恢复证言资源
	var zhenyan_resource_path = data.get("zhenyan_resource_path", "")
	if zhenyan_resource_path and ResourceLoader.exists(zhenyan_resource_path):
		var resource = ResourceLoader.load(zhenyan_resource_path) as ZhenYan
		if resource:
			zhen_yan.current_zhenyan_resource = resource
	
	# 恢复对话资源
	var dialogue_resource_path = data.get("dialogue_resource_path", "")
	if dialogue_resource_path and ResourceLoader.exists(dialogue_resource_path):
		var resource = ResourceLoader.load(dialogue_resource_path) as DialogueResource
		if resource:
			zhen_yan.dialogue_resource = resource
	
	# 恢复证言数组（可能包含动态添加的证言）[[证人, 证言], ...]
	var saved_zhenyan = data.get("zhenyan_array", [])
	if saved_zhenyan.size() > 0:
		zhen_yan.zhenyan = saved_zhenyan
	
	# 恢复索引和状态
	zhen_yan.special_index = data.get("special_index", 0)
	zhen_yan.current_index = data.get("current_index", 0)
	zhen_yan._next_index = data.get("next_index", -2)
	zhen_yan._is_playing = data.get("is_playing", false)
	
	# 恢复可见性
	zhen_yan.visible = data.get("visible", false)
	
	# 如果正在进行证言，需要恢复证言播放
	if zhen_yan._is_playing and zhen_yan.visible:
		# 延迟一帧后继续播放证言
		zhen_yan.call_deferred("_play_zhenyan")
