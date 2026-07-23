# =============================================================================
# 子弹基类 (Bullet)
# =============================================================================
# 作为 Area2D 子类，是所有子弹的通用实现。
# 子弹沿本地 X 轴方向直线移动，碰到物体后造成伤害并自我销毁。
# 通过 WeaponRange 实例化并设置初始参数。
# =============================================================================
extends Area2D
class_name Bullet

const ENEMY_HIT_CFG = preload("res://Data/GameFeel/enemy_hit.tres")

## 武器数据引用，包含伤害、速度等参数
var data: WeaponData

## 初始化子弹，设置武器数据
func setup(data: WeaponData) -> void:
	self.data = data

func _process(delta: float) -> void:
	if not data: return
	# 沿本地 X 轴方向移动（子弹发射方向由旋转决定）
	move_local_x(data.bullet_speed * delta)

## 碰撞检测回调：碰到物体时创建特效并造成伤害
func _on_body_entered(body: Node2D) -> void:
	# 创建爆炸特效
	Global.create_explosion(global_position)
	
	if body is Enemy or body is Player:
		Global.create_damage_text(data.damage, body.global_position)
		var hit_dir = (body.global_position - global_position).normalized()
		body.health_component.take_damage(data.damage, hit_dir)
		if body is Enemy:
			Global.trigger_shake(ENEMY_HIT_CFG.shake_intensity, ENEMY_HIT_CFG.shake_duration)
			Global.trigger_hitstop(ENEMY_HIT_CFG.hitstop_duration)
	elif body is Chest:
		body.queue_free()
	# 子弹碰撞后立即销毁
	queue_free()
