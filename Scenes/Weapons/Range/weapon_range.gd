# =============================================================================
# 远程武器 (WeaponRange)
# =============================================================================
# 远程武器实现（如手枪、AK47、狙击枪等），发射子弹攻击敌人。
# 子弹从枪口位置生成，方向由武器旋转角度决定，并加入随机散射。
# 注：武器旋转由 WeaponController 统一管理，此处不独立旋转。
# =============================================================================
extends Weapon
class_name WeaponRange

@onready var fire_pos: Marker2D = %FirePos   ## 枪口位置标记（子弹生成点）

## 冷却计时器
var cooldown: float

## 使用远程武器：在枪口位置生成子弹并设置方向和散射
func use_weapon() -> void:
	for i in data.projectiles_count:
		var bullet: Bullet = data.bullet_scene.instantiate()
		bullet.setup(data)  # 设置武器数据（伤害、速度等）
		bullet.global_position = fire_pos.global_position  # 子弹从枪口生成
		# 子弹方向 = 武器旋转角度 + 随机散射
		bullet.global_rotation = pivot.global_rotation + deg_to_rad(randf_range(-data.spread, data.spread))
		get_tree().root.add_child(bullet)
