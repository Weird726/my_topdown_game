extends Node2D
class_name WeaponController

var currrent_weapon: Weapon
var target_pos: Vector2

func equip_weapon(data: WeaponData) -> void:
	var weapon_scene = Global.all_weapons[data.weapon_name]
	var weapon: Weapon = weapon_scene.instantiate()
	weapon.global_position.y = -8
	currrent_weapon = weapon
	currrent_weapon.data = data
	add_child(weapon)

func rotate_weapon() -> void:
	if not currrent_weapon:
		return
	
	currrent_weapon.pivot.look_at(target_pos)
