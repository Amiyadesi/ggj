extends Resource
class_name SaveGame

## 存储所有可保存的数据
@export var saved_data_list: Array[SaveData] = []

func _init() -> void:
	saved_data_list = []

## 根据UUID获取保存的数据
func get_data_by_uuid(uuid: String) -> SaveData:
	for saved_data in saved_data_list:
		if saved_data.node_uuid == uuid:
			return saved_data
	return null

## 根据UUID更新或添加数据
func set_data_by_uuid(uuid: String, data: Dictionary) -> void:
	var existing = get_data_by_uuid(uuid)
	if existing:
		existing.data = data
	else:
		var new_save = SaveData.new()
		new_save.node_uuid = uuid
		new_save.data = data
		saved_data_list.append(new_save)

## 根据UUID删除数据
func remove_data_by_uuid(uuid: String) -> void:
	for i in range(saved_data_list.size()):
		if saved_data_list[i].node_uuid == uuid:
			saved_data_list.remove_at(i)
			return

## 清空所有数据
func clear() -> void:
	saved_data_list.clear()
