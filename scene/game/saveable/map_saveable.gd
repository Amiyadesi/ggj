extends SaveableComponent
class_name MapSaveable

## 引用到Map节点
var map: CanvasLayer


func _ready() -> void:
	# 设置延迟帧数
	apply_delay_frames = 2
	super._ready()
	map = get_parent()


## 保存地图数据（已访问的地点和探索状态）
func get_save_data() -> Dictionary:
	if not map or not ("visited_locations" in map):
		return {}
	
	return {
		"visited_locations": map.visited_locations.duplicate(),
		"is_exploring": map._is_exploring if "_is_exploring" in map else false,
	}


## 应用保存的数据
func apply_save_data(data: Dictionary) -> void:
	if not map:
		return
	
	# 恢复已访问的地点
	var visited = data.get("visited_locations", {})
	if visited.is_empty():
		return
	
	map.visited_locations = visited
	
	# 恢复探索流程（会自动更新按钮状态并显示地图）
	map.resume_exploration()
