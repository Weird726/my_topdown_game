# =============================================================================
# 武器控制器 (WeaponController)
# =============================================================================
# 管理玩家/敌人的武器装备和旋转瞄准。
# 负责实例化武器场景、装备武器、以及将武器朝向目标位置。
# =============================================================================
extends Node2D
class_name WeaponController

## 当前装备的武器实例引用
var currrent_weapon: Weapon
## 武器瞄准的目标位置（通常为鼠标位置或玩家位置）
var target_pos: Vector2

## 装备指定武器：根据武器数据实例化场景并添加为子节点
func equip_weapon(data: WeaponData) -> void:
	var weapon_scene = Global.all_weapons[data.weapon_name]
	var weapon: Weapon = weapon_scene.instantiate()
	weapon.global_position.y = -8  # 设置武器偏移（对齐玩家手部位置）
	currrent_weapon = weapon
	currrent_weapon.data = data
	add_child(weapon)

## 旋转武器使其瞄准目标位置
func rotate_weapon() -> void:
	if not currrent_weapon:
		return
	
	# 使用 pivot 节点的 look_at 实现武器旋转
	currrent_weapon.pivot.look_at(target_pos)
