# =============================================================================
# 武器选择卡片 (WeaponCard)
# =============================================================================
# 角色选择界面中的武器卡片，显示武器图标和描述。
# 支持悬停动画和描述面板弹出。
# =============================================================================
extends TextureButton
class_name WeaponCard

@onready var icon: TextureRect = $Icon                            ## 武器图标
@onready var hover_sound: AudioStreamPlayer = $HoverSound        ## 悬停音效
@onready var selector: TextureRect = $Selector                   ## 选中状态标记
@onready var description_panel: DescriptionPanel = $DescriptionPanel  ## 武器描述面板

## 当前卡片关联的武器数据
var data: WeaponData

## 设置武器数据：更新图标和描述文本
func set_data(value: WeaponData) -> void:
	data = value
	icon.texture = data.icon
	set_description()

## 设置武器描述文本
func set_description() -> void:
	description_panel.set_text(data.description)

## 鼠标悬停回调：播放音效并显示弹跳动画
func _on_mouse_entered() -> void:
	hover_sound.play()
	# 图标弹跳动画
	DampedOscillator.animate(icon, "scale", randf_range(400, 450), randf_range(5, 10), randf_range(10, 15), 0.5)
	
	# 描述面板显示并播放弹跳动画
	description_panel.show()
	DampedOscillator.animate(description_panel, "scale", randf_range(400, 450), randf_range(5, 10), randf_range(10, 15), 0.5)
	DampedOscillator.animate(description_panel, "rotation_degrees", 300, 7.5, 15, 0.5 * randf_range(-20, 20))


## 鼠标离开回调：隐藏描述面板
func _on_mouse_exited() -> void:
	description_panel.hide()
