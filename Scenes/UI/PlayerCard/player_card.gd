# =============================================================================
# 角色选择卡片 (PlayerCard)
# =============================================================================
# 角色选择界面中的角色卡片，显示角色图标和属性描述。
# 支持悬停动画和描述面板弹出。
# =============================================================================
extends TextureButton
class_name PlayerCard

@onready var icon: TextureRect = $Icon                            ## 角色图标
@onready var hover_sound: AudioStreamPlayer = $HoverSound        ## 悬停音效
@onready var selector: TextureRect = $Selector                   ## 选中状态标记
@onready var description_panel: DescriptionPanel = $DescriptionPanel  ## 角色描述面板

## 当前卡片关联的角色数据
var data: PlayerData

## 设置角色数据：更新图标和描述文本
func set_data(value: PlayerData) -> void:
	data = value
	icon.texture = data.icon
	set_description()

## 生成并设置角色属性描述文本
func set_description() -> void:
	var string := "Player: %s\n" % data.id
	string += "HP: %.0f\nSpeed: %.0f\nMagic: %.0f" % [data.max_hp, data.move_speed, data.magic]
	description_panel.set_text(string)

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
