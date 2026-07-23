# =============================================================================
# 生命值组件 (HealthComponent)
# =============================================================================
# 通用生命值组件，可附加到任何需要血量管理的实体（玩家/敌人）。
# 提供受伤、治疗、死亡信号，支持外部监听并响应。
# =============================================================================
extends Node2D
class_name HealthComponent

## 实体受伤时发射，携带伤害数值和击退方向
signal on_unit_damaged(amount: float, direction: Vector2)
## 实体被治疗时发射，携带治疗数值
signal on_unit_healed(amount: float)
## 实体死亡时发射
signal on_unit_dead

## 当前生命值
var current_health: float
## 最大生命值
var max_health: float
## 无敌状态
var invulnerable: bool

## 初始化生命值，将当前值和最大值都设为指定值
func init_health(value: float) -> void:
	current_health = value
	max_health = value

## 受到伤害，减少生命值；direction 为伤害来源方向（用于击退）
func take_damage(value: float, direction: Vector2 = Vector2.ZERO) -> void:
	if invulnerable or current_health <= 0:
		return
	current_health -= value
	on_unit_damaged.emit(value, direction)
		
	if current_health <= 0:
		die()

## 死亡处理：将生命值设为 0 并发射死亡信号
func die() -> void:
	current_health = 0.0
	on_unit_dead.emit()

## 治疗实体，恢复生命值（不超过最大值）
func heal(value: float) -> void:
	var old = current_health
	current_health = min(max_health, current_health + value)
	if current_health > old:
		on_unit_healed.emit(value)
	else:
		on_unit_healed.emit(0)
