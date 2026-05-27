class_name Prove
extends CanvasLayer

@onready var special_prove_solt: ProveSolt = %SpecialProveSolt

@onready var prove_solt_container: HBoxContainer = %ProveSoltContainer
@onready var name_label: Label = %NameLabel
@onready var description_label: Label = %DescriptionLabel
@onready var detail_button: Button = %DetailButton
@onready var prove_button: Button = %ProveButton
@onready var return_button: Button = $ReturnButton
@onready var state_button: Button = %StateButton
@onready var animation_player: AnimationPlayer = $AnimationPlayer

var current_chosen_prove: ProveSolt
@export var zhen_yan_screen: ZhenYanScreen  # 依赖注入
var _chosen_index: int = -1
var chosen_index: int:
	set(value):
		_set_chosen_index(value)
	get:
		return _chosen_index
var state:int = 0

func _ready() -> void:
	visibility_changed.connect(func():
		if visible == true:
			animation_player.play("in"))
	detail_button.pressed.connect(_open_slot_scene.bind(current_chosen_prove))
	prove_button.pressed.connect(_on_prove_button_pressed)
	return_button.pressed.connect(func():
		animation_player.play_backwards("in")
		await animation_player.animation_finished
		visible = false)
	state_button.pressed.connect(_change_state)

	for child in prove_solt_container.get_children():
		if child is ProveSolt:
			child.gui_input.connect(_on_slot_gui_input.bind(child))
	# 默认选中第一个有资源的槽位
	for child in prove_solt_container.get_children():
		if child is ProveSolt and child.prove_resource:
			select_slot(child)
			return
	# 如果都没有资源就清空展示
	select_slot(null)


func _set_chosen_index(value: int) -> void:
	var count := prove_solt_container.get_child_count()
	if count == 0:
		_chosen_index = -1
		return
	var wrapped := wrapi(value, 0, count)
	var slot := prove_solt_container.get_child(wrapped)
	if slot is ProveSolt:
		select_slot(slot)

func _change_state() -> void:
	animation_player.play("change_state")
	state = 1 - state

func _change_state_visual() -> void:
	# 更新所有槽位的状态
	for child in prove_solt_container.get_children():
		if child is ProveSolt:
			child.change_state(state)
	# 更新特殊槽位的状态
	if special_prove_solt:
		special_prove_solt.change_state(state)
	
	# 更新按钮可见性和文字
	if state == 0:  # 证物状态
		detail_button.visible = true
		state_button.text = "人物"
	elif state == 1:  # 人物状态
		detail_button.visible = false
		state_button.text = "证物"
		
	
	# 选中第一个有对应资源的槽位
	for child in prove_solt_container.get_children():
		if child is ProveSolt:
			if state == 0 and child.prove_resource != null:
				select_slot(child)
				return
			elif state == 1 and child.renwu_resource != null:
				select_slot(child)
				return
	# 如果没有找到对应资源，清空选择
	select_slot(null)

func select_slot(slot: ProveSolt) -> void:
	current_chosen_prove = slot
	_chosen_index = _find_slot_index(slot)

	for child in prove_solt_container.get_children():
		if child is ProveSolt:
			if child == slot:
				child.play_chosen_animation()
			else:
				child.stop_chosen_animation()

	if slot:
		if slot.state == 0 && slot.prove_resource != null:
			special_prove_solt.change_state(0)
			special_prove_solt.prove_resource = slot.prove_resource
			_update_labels(slot.prove_resource)
		elif slot.state == 1 && slot.renwu_resource != null:
			special_prove_solt.change_state(1)
			special_prove_solt.renwu_resource = slot.renwu_resource
			_update_labels(slot.renwu_resource)
	else:
		special_prove_solt.prove_resource = null
		_update_labels(null)


func _update_labels(resource: ZhenWu) -> void:
	if resource:
		name_label.text = resource.name
		description_label.text = resource.description
	else:
		name_label.text = ""
		description_label.text = ""


func _on_slot_gui_input(event: InputEvent, slot: ProveSolt) -> void:
	# 如果槽位没有资源则不响应任何操作
	if slot.state == 0 && slot.prove_resource == null:
		return
	elif slot.state == 1 && slot.renwu_resource == null:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		select_slot(slot)
		if event.double_click:
			_open_slot_scene(slot)


func _open_slot_scene(slot: ProveSolt) -> void:
	if slot == null or slot.prove_resource == null:
		return
	var scene: PackedScene = slot.prove_resource.packed_scene
	if scene == null:
		return
	var instance := scene.instantiate()
	add_child(instance)


func _find_slot_index(slot: ProveSolt) -> int:
	if slot == null:
		return -1
	for i in prove_solt_container.get_child_count():
		if prove_solt_container.get_child(i) == slot:
			return i
	return -1


func _on_prove_button_pressed() -> void:
	# 检查是否选中了证物/人物且有资源
	var selected_resource: ZhenWu = null
	if current_chosen_prove != null:
		if current_chosen_prove.state == 0 and current_chosen_prove.prove_resource != null:
			selected_resource = current_chosen_prove.prove_resource
		elif current_chosen_prove.state == 1 and current_chosen_prove.renwu_resource != null:
			selected_resource = current_chosen_prove.renwu_resource
	
	if selected_resource == null:
		return

	# 检查是否注入了 zhen_yan_screen
	if zhen_yan_screen == null:
		return

	var current_index: int = zhen_yan_screen.current_index

	# 使用zhen_yan的本地变量进行验证（避免资源污染）
	if zhen_yan_screen.needed_zhenwu == null:
		return

	# 检查证物/人物是否正确（通过名称比较）
	var is_correct: bool = (
		current_index == zhen_yan_screen.special_index
		and selected_resource.name == zhen_yan_screen.needed_zhenwu.name
	)

	# 关闭证物界面
	hide()

	# 通知证言系统处理结果
	zhen_yan_screen.handle_prove_result(is_correct)


#region 槽位管理方法
func add_zhenwu_to_slot(slot_index: int, zhenwu) -> void:
	"""往指定槽位添加证物资源
	slot_index: 槽位索引（从0开始）
	zhenwu: 要添加的证物资源"""
	if slot_index < 0 or slot_index >= prove_solt_container.get_child_count():
		push_error("Invalid slot index: %d" % slot_index)
		return
	
	var slot = prove_solt_container.get_child(slot_index)
	if slot is ProveSolt:
		slot.prove_resource = zhenwu as ZhenWu


func update_zhenwu_description(slot_index: int, new_description: String) -> void:
	"""修改指定槽位的证物资源描述
	slot_index: 槽位索引（从0开始）
	new_description: 新的描述文本"""
	if slot_index < 0 or slot_index >= prove_solt_container.get_child_count():
		push_error("Invalid slot index: %d" % slot_index)
		return
	
	var slot = prove_solt_container.get_child(slot_index)
	if slot is ProveSolt and slot.prove_resource:
		slot.prove_resource.description = new_description
		# 如果当前选中的是这个槽位，更新显示
		if current_chosen_prove == slot:
			_update_labels(slot.prove_resource)


func get_slot_zhenwu(slot_index: int) -> ZhenWu:
	"""获取指定槽位的证物资源"""
	if slot_index < 0 or slot_index >= prove_solt_container.get_child_count():
		return null
	
	var slot = prove_solt_container.get_child(slot_index)
	if slot is ProveSolt:
		return slot.prove_resource
	return null
#endregion
