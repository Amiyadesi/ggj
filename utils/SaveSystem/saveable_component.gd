extends Node
class_name SaveableComponent

## 这个节点的唯一标识符（UUID）
## 在编辑器中自动生成，即使节点位置改变也保持不变
@export var node_uuid: String = ""

## 是否为静态节点（静态节点不会在退出场景树时注销，适用于跨场景持久化的节点）
@export var is_static: bool = false

## 是否启用自动加载（_ready 时自动从存档加载数据）
@export var auto_load: bool = false

## 延迟应用存档数据的帧数（用于等待动画reset等初始化完成）
@export var apply_delay_frames: int = 0

func _ready() -> void:
	# 如果没有UUID则生成一个
	if node_uuid.is_empty():
		node_uuid = generate_uuid()
	set_meta("node_uuid", node_uuid)
	
	# 注册到SaveManager（通过节点树查找）
	var sm = _get_save_manager()
	if sm and sm.has_method("register_saveable"):
		sm.call("register_saveable", self)
	
	# 自动加载存档（如果启用且存在存档）
	if auto_load:
		sm = _get_save_manager()
		if sm and sm.has_method("has_save") and sm.call("has_save"):
			on_load_game()

func _exit_tree() -> void:
	# 静态节点不注销，保持在SaveManager中
	if is_static:
		return
	
	# 从SaveManager注销
	var sm = _get_save_manager()
	if sm and sm.has_method("unregister_saveable"):
		sm.call("unregister_saveable", self)

## 生成UUID
func generate_uuid() -> String:
	return "%s_%d" % [name, randi()]

## 保存游戏时调用此方法
## 子类应该重写此方法来定义需要保存的数据
func get_save_data() -> Dictionary:
	return {}

## 加载游戏时调用此方法
## 子类应该重写此方法来应用保存的数据
func on_load_game() -> void:
	var sm = _get_save_manager()
	if not sm or not sm.has_method("has_save") or not sm.call("has_save"):
		return

	var saved_data = sm.call("get_data_by_uuid", node_uuid)
	if saved_data:
		# 延迟应用存档数据（等待动画reset等初始化完成）
		if apply_delay_frames > 0:
			_deferred_apply(saved_data.data)
		else:
			apply_save_data(saved_data.data)


## 延迟应用存档数据
func _deferred_apply(data: Dictionary) -> void:
	for i in range(apply_delay_frames):
		await get_tree().process_frame
	apply_save_data(data)

## 应用保存的数据
## 子类应该重写此方法来处理保存的数据
func apply_save_data(_data: Dictionary) -> void:
	pass

## 手动保存此节点的数据
func save_now() -> void:
	var sm = _get_save_manager()
	if sm and sm.has_method("save_node_data"):
		sm.call("save_node_data", node_uuid, get_save_data())

## 获取SaveManager（假定作为自动加载挂在/root/SaveManager）
func _get_save_manager() -> Node:
	if get_tree() and get_tree().root:
		return get_tree().root.get_node_or_null("SaveManager")
	return null
