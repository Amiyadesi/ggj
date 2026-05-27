class_name ZhenYan
extends Resource



## 证人列表（按顺序）
@export var zhenren_list: Array[String] = []
## 证言列表（按顺序，与 zhenren_list 一一对应）
@export_multiline var zhenyan_list: Array[String] = []
@export var zhuiwen_list: Dictionary[int,Dictionary]
@export var special_index: int
@export var needed_zhenwu: ZhenWu


## 获取证言数组（按顺序）
func get_zhenyan_array() -> Array:
	""" 返回 [[证人, 证言], ...] 格式的数组 """
	var result: Array = []
	var count = mini(zhenren_list.size(), zhenyan_list.size())
	for i in count:
		result.append([zhenren_list[i], zhenyan_list[i]])
	return result


func get_zhenyan_count() -> int:
	return mini(zhenren_list.size(), zhenyan_list.size())
