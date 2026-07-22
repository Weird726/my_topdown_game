# =============================================================================
# 远程武器 (WeaponRange)
# =============================================================================
# 远程武器实现（如手枪、AK47、狙击枪等），发射子弹攻击敌人。
# 子弹从枪口位置生成，方向由武器旋转角度决定，并加入随机散射。
# =============================================================================
extends Weapon
class_name WeaponRange

@onready var sprite: Sprite2D = %Sprite2D    ## 武器精灵
@onready var fire_pos: Marker2D = %FirePos   ## 枪口位置标记（子弹生成点）

## 瞄准方向向量
var direction: Vector2
## 冷却计时器
var cooldown: float

func _process(delta: float) -> void:
	rotate_weapon()  # 每帧更新武器旋转方向

## 使用远程武器：在枪口位置生成子弹并设置方向和散射
func use_weapon() -> void:
	for i in data.projectiles_count:
		var bullet: Bullet = data.bullet_scene.instantiate()
		bullet.setup(data)  # 设置武器数据（伤害、速度等）
		bullet.global_position = fire_pos.global_position  # 子弹从枪口生成
		# 子弹方向 = 武器旋转角度 + 随机散射
		bullet.global_rotation = pivot.global_rotation + deg_to_rad(randf_range(-data.spread, data.spread))
		get_tree().root.add_child(bullet)

## 旋转武器精灵：根据鼠标位置计算方向，并处理精灵翻转
func rotate_weapon() -> void:
	direction = get_global_mouse_position() - global_position
	# 当鼠标在左边时垂直翻转精灵（使武器看起来从下方握住）
	sprite.flip_v = direction.x < 0
