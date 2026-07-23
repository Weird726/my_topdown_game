class_name PierceModifier
extends BulletModifier

var pierce_count: int = 1
var _hit: Array[Node] = []

func get_modifier_type() -> StringName:
	return &"pierce"

func on_hit(bullet: Bullet, body: Node2D) -> bool:
	if not (body is Enemy):
		return false
	if body in _hit:
		return true
	_hit.append(body)
	if body not in bullet.hit_enemies:
		bullet.hit_enemies.append(body)
		bullet.apply_hit(body)
	pierce_count -= 1
	return true

func is_done() -> bool:
	return pierce_count <= 0
