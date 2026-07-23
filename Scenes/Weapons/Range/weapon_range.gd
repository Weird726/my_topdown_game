# =============================================================================
# 远程武器 (WeaponRange)
# =============================================================================
# 远程武器实现（如手枪、AK47、狙击枪等），发射子弹攻击敌人。
# 子弹从枪口位置生成，方向由武器旋转角度决定，并加入随机散射。
# 注：武器旋转由 WeaponController 统一管理，此处不独立旋转。
# =============================================================================
extends Weapon
class_name WeaponRange

const MAGNETISM_RANGE := 500.0  ## 子弹磁吸最大搜索距离

@onready var fire_pos: Marker2D = %FirePos   ## 枪口位置标记（子弹生成点）

## 冷却计时器
var cooldown: float

## 使用远程武器：在枪口位置生成子弹并设置方向和散射
func use_weapon() -> void:
	for i in data.projectiles_count:
		var bullet: Bullet = data.bullet_scene.instantiate()
		bullet.setup(data)  # 设置武器数据（伤害、速度等）
		# 武器自带穿透：自动添加 PierceModifier
		if data.pierce_count != 0:
			var pierce = PierceModifier.new()
			pierce.pierce_count = data.pierce_count if data.pierce_count > 0 else -1
			bullet.add_modifier(pierce)
		# 被动道具：穿透加成
		if PlayerStats.pierce_bonus > 0:
			var p = PierceModifier.new()
			p.pierce_count = PlayerStats.pierce_bonus
			bullet.add_modifier(p)
		# 被动道具：弹射加成
		if PlayerStats.bounce_bonus > 0:
			var b = BounceModifier.new()
			b.bounce_count = PlayerStats.bounce_bonus
			bullet.add_modifier(b)
		bullet.global_position = fire_pos.global_position  # 子弹从枪口生成
		# 基础方向 = 武器旋转角度 + 随机散射
		var base_rotation := pivot.global_rotation + deg_to_rad(randf_range(-data.spread, data.spread))
		# 子弹磁吸：在瞄准锥体内找最近敌人，轻微修正方向
		if data.magnetism_angle > 0:
			var target = _find_nearest_enemy_in_cone(fire_pos.global_position, pivot.global_rotation, data.magnetism_angle)
			if target:
				var target_angle = fire_pos.global_position.direction_to(target.global_position).angle()
				base_rotation = lerp_angle(base_rotation, target_angle, 0.5)
				print("[Magnetism] bullet corrected toward ", target.name, " at angle ", rad_to_deg(absf(base_rotation - pivot.global_rotation)), "°")
		bullet.global_rotation = base_rotation
		get_tree().root.add_child(bullet)

## 在瞄准方向 ±cone_angle_deg 的锥体内查找最近的敌人
func _find_nearest_enemy_in_cone(origin: Vector2, aim_angle: float, cone_angle_deg: float) -> Enemy:
	var aim_dir := Vector2.RIGHT.rotated(aim_angle)
	var cone_cos := cos(deg_to_rad(cone_angle_deg))
	var best: Enemy = null
	var best_dot := cone_cos  # 必须大于锥体边缘才能匹配
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Enemy
		if not enemy or not enemy.is_inside_tree():
			continue
		var offset := enemy.global_position - origin
		var dist := offset.length()
		if dist < 1.0 or dist > MAGNETISM_RANGE:
			continue
		var dir := offset / dist
		var dot := dir.dot(aim_dir)
		if dot > best_dot:
			best_dot = dot
			best = enemy
	return best
