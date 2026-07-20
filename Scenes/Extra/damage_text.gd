# =============================================================================
# 伤害数字文本 (DamageText)
# =============================================================================
# 在命中位置显示伤害数值的浮动文本，0.5 秒后自动销毁。
# 由 Global.create_damage_text() 创建。
# =============================================================================
extends Control
class_name DamageText

@onready var label: Label = $Label  ## 显示伤害数值的标签

## 初始化伤害文本，设置显示值并启动自动销毁计时器
func setup(value: float) -> void:
	label.text = str(value)
	# 0.5 秒后自动销毁
	await get_tree().create_timer(0.5).timeout
	queue_free()
