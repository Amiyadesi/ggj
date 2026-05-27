extends SaveableComponent
class_name VFXSaveable

## 引用VFX相关节点
@onready var vfx_animation_player: AnimationPlayer = $"../AnimationPlayer"
@onready var color_rect: ColorRect = $"../ColorRect"
@onready var art_font: TextureRect = %ArtFont
@onready var back_deal: ColorRect = %BackDeal
@onready var transition_bg: ColorRect = $"../Transition"
@onready var eye: ColorRect = $"../eye"


func _ready() -> void:
	# 设置延迟帧数，等待 AnimationPlayer 的 RESET 动画完成
	apply_delay_frames = 2
	super._ready()


## 保存VFX节点的所有修改过的属性（不保存动画本身，保存动画修改的属性）
func get_save_data() -> Dictionary:
	var vfx_data = {
		"color_rect": {},
		"art_font": {},
		"back_deal": {},
		"transition_bg": {},
		"eye": {},
	}
	
	# 保存 ColorRect 的属性（闪光效果等）
	if color_rect:
		vfx_data["color_rect"] = {
			"color": color_rect.color,
			"visible": color_rect.visible,
			"modulate": color_rect.modulate,
			"self_modulate": color_rect.self_modulate,
		}
	
	# 保存 ArtFont 的属性（美术字/标题等）
	if art_font:
		vfx_data["art_font"] = {
			"texture": art_font.texture.resource_path if art_font.texture else "",
			"visible": art_font.visible,
			"modulate": art_font.modulate,
			"self_modulate": art_font.self_modulate,
			"scale": art_font.scale,
			"position": art_font.position,
			"rotation": art_font.rotation,
		}
	
	# 保存 BackDeal 的 shader 参数
	if back_deal:
		vfx_data["back_deal"] = {}
		if back_deal.material is ShaderMaterial:
			var shader_mat = back_deal.material as ShaderMaterial
			vfx_data["back_deal"]["shader_params"] = {}
			var is_grey = shader_mat.get_shader_parameter("is_grey")
			if is_grey != null:
				vfx_data["back_deal"]["shader_params"]["is_grey"] = is_grey
	
	# 保存 TransitionBg 的 shader 参数
	if transition_bg:
		vfx_data["transition_bg"] = {}
		if transition_bg.material is ShaderMaterial:
			var shader_mat = transition_bg.material as ShaderMaterial
			vfx_data["transition_bg"]["shader_params"] = {}
			var dissolve_amount = shader_mat.get_shader_parameter("dissolve_amount")
			if dissolve_amount != null:
				vfx_data["transition_bg"]["shader_params"]["dissolve_amount"] = dissolve_amount
	
	# 保存 Eye 的 shader 参数 (open_amount)
	if eye:
		vfx_data["eye"] = {}
		if eye.material is ShaderMaterial:
			var shader_mat = eye.material as ShaderMaterial
			vfx_data["eye"]["shader_params"] = {}
			var open_amount = shader_mat.get_shader_parameter("open_amount")
			if open_amount != null:
				vfx_data["eye"]["shader_params"]["open_amount"] = open_amount
	
	return vfx_data


## 应用保存的VFX属性数据
func apply_save_data(data: Dictionary) -> void:
	# 恢复 ColorRect 属性
	if color_rect and data.has("color_rect"):
		var cr_data = data["color_rect"]
		if cr_data.has("color"):
			color_rect.color = cr_data["color"]
		if cr_data.has("visible"):
			color_rect.visible = cr_data["visible"]
		if cr_data.has("modulate"):
			color_rect.modulate = cr_data["modulate"]
		if cr_data.has("self_modulate"):
			color_rect.self_modulate = cr_data["self_modulate"]
	
	# 恢复 ArtFont 属性
	if art_font and data.has("art_font"):
		var af_data = data["art_font"]
		if af_data.has("texture"):
			var texture_path = af_data["texture"]
			if texture_path and ResourceLoader.exists(texture_path):
				art_font.texture = ResourceLoader.load(texture_path)
		if af_data.has("visible"):
			art_font.visible = af_data["visible"]
		if af_data.has("modulate"):
			art_font.modulate = af_data["modulate"]
		if af_data.has("self_modulate"):
			art_font.self_modulate = af_data["self_modulate"]
		if af_data.has("scale"):
			art_font.scale = af_data["scale"]
		if af_data.has("position"):
			art_font.position = af_data["position"]
		if af_data.has("rotation"):
			art_font.rotation = af_data["rotation"]
	
	# 恢复 BackDeal 的 shader 参数
	if back_deal and data.has("back_deal"):
		var bd_data = data["back_deal"]
		if bd_data.has("shader_params") and back_deal.material is ShaderMaterial:
			var shader_mat = back_deal.material as ShaderMaterial
			var params = bd_data["shader_params"]
			for param_name in params:
				shader_mat.set_shader_parameter(param_name, params[param_name])
	
	# 恢复 TransitionBg 的 shader 参数
	if transition_bg and data.has("transition_bg"):
		var tb_data = data["transition_bg"]
		if tb_data.has("shader_params") and transition_bg.material is ShaderMaterial:
			var shader_mat = transition_bg.material as ShaderMaterial
			var params = tb_data["shader_params"]
			for param_name in params:
				shader_mat.set_shader_parameter(param_name, params[param_name])
	
	# 恢复 Eye 的 shader 参数
	if eye and data.has("eye"):
		var eye_data = data["eye"]
		if eye_data.has("shader_params") and eye.material is ShaderMaterial:
			var shader_mat = eye.material as ShaderMaterial
			var params = eye_data["shader_params"]
			for param_name in params:
				shader_mat.set_shader_parameter(param_name, params[param_name])
