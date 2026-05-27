extends SaveableComponent
class_name ZhenwuSaveable

## 证物存档组件
## 挂载到 Prove 节点下，自动保存/恢复所有槽位的证物数据

@export var prove: Prove


func get_save_data() -> Dictionary:
	"""获取所有槽位的证物和人物数据用于存档"""
	if prove == null:
		push_error("[ZhenwuSaveable] prove 未设置")
		return {}
	
	var zhenwu_data: Array = []
	var renwu_data: Array = []
	var container = prove.prove_solt_container
	
	for i in container.get_child_count():
		var slot = container.get_child(i)
		if slot is ProveSolt:
			# 保存证物
			if slot.prove_resource:
				zhenwu_data.append({
					"slot_index": i,
					"resource_path": slot.prove_resource.resource_path,
					"description": slot.prove_resource.description
				})
			else:
				zhenwu_data.append(null)
			# 保存人物
			if slot.renwu_resource:
				renwu_data.append({
					"slot_index": i,
					"resource_path": slot.renwu_resource.resource_path,
					"description": slot.renwu_resource.description
				})
			else:
				renwu_data.append(null)
		else:
			zhenwu_data.append(null)
			renwu_data.append(null)
	
	return {"zhenwu_slots": zhenwu_data, "renwu_slots": renwu_data}


func apply_save_data(data: Dictionary) -> void:
	"""从存档恢复所有槽位的证物和人物数据"""
	if prove == null:
		push_error("[ZhenwuSaveable] prove 未设置")
		return
	
	var container = prove.prove_solt_container
	
	# 恢复证物
	if data.has("zhenwu_slots"):
		var zhenwu_data: Array = data["zhenwu_slots"]
		for item in zhenwu_data:
			if item == null:
				continue
			var slot_index: int = item["slot_index"]
			var resource_path: String = item["resource_path"]
			var description: String = item.get("description", "")
			
			if slot_index >= 0 and slot_index < container.get_child_count():
				var slot = container.get_child(slot_index)
				if slot is ProveSolt and ResourceLoader.exists(resource_path):
					var zhenwu = load(resource_path)
					if zhenwu:
						# 复制一份以避免修改原始资源
						zhenwu = zhenwu.duplicate()
						if description:
							zhenwu.description = description
						slot.prove_resource = zhenwu
	
	# 恢复人物
	if data.has("renwu_slots"):
		var renwu_data: Array = data["renwu_slots"]
		for item in renwu_data:
			if item == null:
				continue
			var slot_index: int = item["slot_index"]
			var resource_path: String = item["resource_path"]
			var description: String = item.get("description", "")
			
			if slot_index >= 0 and slot_index < container.get_child_count():
				var slot = container.get_child(slot_index)
				if slot is ProveSolt and ResourceLoader.exists(resource_path):
					var renwu = load(resource_path)
					if renwu:
						# 复制一份以避免修改原始资源
						renwu = renwu.duplicate()
						if description:
							renwu.description = description
						slot.renwu_resource = renwu
