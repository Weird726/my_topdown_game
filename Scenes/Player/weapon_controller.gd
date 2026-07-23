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

## 武器槽位数组
var weapon_slots: Array[WeaponData]
## 当前武器在槽位中的索引
var current_index: int = 0
## 最大武器携带数
@export var max_slots := 4
## 是否为玩家武器（控制翻转逻辑，玩家武器在目标左侧时垂直翻转）
@export var is_player_weapon: bool = false

## 切换武器时发射，携带新武器的索引
signal weapon_changed(index: int)

## 初始配置：从武器数据列表填入槽位，装备第 0 把
func setup_from_data(weapon_data_list: Array[WeaponData]) -> void:
	weapon_slots = weapon_data_list.duplicate()
	if weapon_slots.is_empty():
		return
	current_index = 0
	equip_weapon(weapon_slots[0])

## 装备指定武器：根据武器数据实例化场景并添加为子节点
func equip_weapon(data: WeaponData) -> void:
	var weapon_scene = Global.all_weapons[data.weapon_name]
	var weapon: Weapon = weapon_scene.instantiate()
	weapon.global_position.y = -8  # 设置武器偏移（对齐玩家手部位置）
	currrent_weapon = weapon
	currrent_weapon.data = data
	add_child(weapon)

## 切换到指定索引的武器
func switch_to(index: int) -> void:
	if index < 0 or index >= weapon_slots.size():
		return
	if index == current_index:
		return
	current_index = index
	if currrent_weapon:
		currrent_weapon.queue_free()
	equip_weapon(weapon_slots[current_index])
	weapon_changed.emit(current_index)

## 切换到下一把（循环）
func switch_next() -> void:
	if weapon_slots.is_empty():
		return
	var new_index = (current_index + 1) % weapon_slots.size()
	switch_to(new_index)

## 切换到上一把（循环）
func switch_prev() -> void:
	if weapon_slots.is_empty():
		return
	var new_index = (current_index - 1 + weapon_slots.size()) % weapon_slots.size()
	switch_to(new_index)

## 向槽位添加新武器（购买/拾取），槽满返回 false
func add_weapon(data: WeaponData) -> bool:
	if weapon_slots.size() >= max_slots:
		return false
	weapon_slots.append(data)
	return true

## 旋转武器使其瞄准目标位置
func rotate_weapon() -> void:
	if not currrent_weapon:
		return
	
	# 使用 pivot 节点的 look_at 实现武器旋转
	currrent_weapon.pivot.look_at(target_pos)

	# 玩家武器在目标在左侧时垂直翻转（EtG 式翻握）
	if is_player_weapon:
		if target_pos.x < currrent_weapon.global_position.x:
			currrent_weapon.pivot.scale.y = -abs(currrent_weapon.pivot.scale.y)
		else:
			currrent_weapon.pivot.scale.y = abs(currrent_weapon.pivot.scale.y)
