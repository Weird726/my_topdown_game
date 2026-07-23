extends Area2D
class_name Bullet

const ENEMY_HIT_CFG = preload("res://Data/GameFeel/enemy_hit.tres")

var data: WeaponData
var modifiers: Array[BulletModifier] = []
var hit_enemies: Array[Node] = []
var hit_count: int = 0

func setup(data: WeaponData) -> void:
	self.data = data

func add_modifier(mod: BulletModifier) -> void:
	modifiers.append(mod)
	add_child(mod)

func _process(delta: float) -> void:
	if not data: return
	for m in modifiers:
		m.on_tick(self, delta)
	move_local_x(data.bullet_speed * delta)

func _on_body_entered(body: Node2D) -> void:
	var handled := false
	for m in modifiers:
		if m.on_hit(self, body):
			handled = true
	if not handled:
		_default_hit(body)
		queue_free()
		return
	if _all_modifiers_done():
		queue_free()

func _all_modifiers_done() -> bool:
	for m in modifiers:
		if not m.is_done():
			return false
	return true

func _default_hit(body: Node2D) -> void:
	apply_hit(body)
	if body is Chest:
		body.queue_free()

func apply_hit(body: Node2D) -> void:
	hit_count += 1
	Global.create_explosion(global_position)
	if body is Enemy or body is Player:
		Global.create_damage_text(data.damage, body.global_position)
		var hit_dir = (body.global_position - global_position).normalized()
		body.health_component.take_damage(data.damage, hit_dir)
		if body is Enemy:
			Global.trigger_shake(ENEMY_HIT_CFG.shake_intensity, ENEMY_HIT_CFG.shake_duration)
			Global.trigger_hitstop(ENEMY_HIT_CFG.hitstop_duration)
