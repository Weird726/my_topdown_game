extends Node
class_name BulletModifier

func on_hit(bullet: Bullet, body: Node2D) -> bool:
	return false

func on_tick(bullet: Bullet, delta: float) -> void:
	pass

func on_expire(bullet: Bullet) -> void:
	pass

func is_done() -> bool:
	return false

func get_modifier_type() -> StringName:
	return &""
