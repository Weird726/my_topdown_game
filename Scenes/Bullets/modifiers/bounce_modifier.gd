class_name BounceModifier
extends BulletModifier

const BOUNCE_RANGE := 300.0

var bounce_count: int = 1
var _hit: Array[Node] = []

func get_modifier_type() -> StringName:
	return &"bounce"

func on_hit(bullet: Bullet, body: Node2D) -> bool:
	if not (body is Enemy):
		return false
	if body in _hit:
		return true
	_hit.append(body)
	if body not in bullet.hit_enemies:
		bullet.hit_enemies.append(body)
		bullet.apply_hit(body)
	bounce_count -= 1
	if bounce_count >= 0:
		var target = _find_nearest(bullet, body)
		if target:
			bullet.global_rotation = bullet.global_position.direction_to(target.global_position).angle()
	return true

func is_done() -> bool:
	return bounce_count < 0

func _find_nearest(bullet: Bullet, exclude: Node2D) -> Node2D:
	var best: Node2D = null
	var best_dist := BOUNCE_RANGE * BOUNCE_RANGE
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Node2D
		if not enemy or enemy == exclude or not enemy.is_inside_tree():
			continue
		var d = bullet.global_position.distance_squared_to(enemy.global_position)
		if d < best_dist:
			best_dist = d
			best = enemy
	return best
