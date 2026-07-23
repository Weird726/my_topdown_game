# =============================================================================
# 敌人控制器 (Enemy)
# =============================================================================
# 敌人 AI 和行为控制器，支持两种敌人类型：
# 1. Chase（追击型）：直接追向玩家，接触后造成碰撞伤害
# 2. Walker（行走射击兵）：朝玩家走，到射程停下射击
# 包含血量管理、受击反馈、死亡处理等完整敌人生命周期。
# =============================================================================
extends CharacterBody2D
class_name Enemy

const HURT_CFG = preload("res://Data/GameFeel/enemy_hurt.tres")

## 敌人类型：Chase（追击型）或 Walker（行走射击兵）
@export_enum("Chase", "Walker") var enemy_type = "Chase"
enum EnemyStates {
	MOVING,               # 正在移动
	ATTACKING             # 停止移动并攻击
}

@export var max_health := 5.0        ## 最大生命值
@export var collision_damage := 2.0  ## 追击型敌人碰撞时造成的伤害
@export var dead_texture: Texture2D  ## 死亡粒子特效使用的纹理
@export_group("Enemy Chase")         ## 追击型敌人参数组
@export var chase_speed := 60.0      ## 追击速度
@export_group("Enemy Walker")        ## 行走射击兵参数组
@export var move_speed := 40.0       ## 行走射击兵移动速度
@export var weapon: WeaponData       ## 行走射击兵使用的武器数据
@export var shoot_range := 200.0     ## 开火距离

@onready var anim_sprite: AnimatedSprite2D = $AnimSprite       ## 动画精灵
@onready var player_detector: Area2D = $PlayerDetector         ## 玩家检测区域（碰撞伤害）
@onready var hurt_sound: AudioStreamPlayer = $HurtSound        ## 受击音效

@onready var health_bar: ProgressBar = $HealthBar              ## 头顶血量条
@onready var health_component: HealthComponent = $HealthComponent  ## 生命值组件
@onready var enemy_detector: Area2D = $EnemyDetector           ## 敌人检测区域（避碰）
@onready var weapon_controller: WeaponController = get_node_or_null("WeaponController")  ## 武器控制器（Walker 用）

## 是否可以移动（被控制时设为 false）
var can_move: bool = true
## 是否已被击杀（防止重复触发死亡逻辑）
var is_killed: bool
## 攻击冷却计时器
var cooldown: float
## Walker 攻击状态持续时间（秒）
var attack_cooldown: float

## 所属房间引用
var parent_room: LevelRoom
## 当前 AI 状态
var enemy_state: EnemyStates

func _ready() -> void:
	add_to_group("enemy")
	health_bar.value = 1.0
	health_component.init_health(max_health)
	
	if enemy_type == "Walker":
		enemy_state = EnemyStates.MOVING
	
	if not weapon: return
	weapon_controller.equip_weapon(weapon)

func _process(delta: float) -> void:
	if not Global.player_ref: return
	rotate_enemy()  # 根据玩家位置翻转精灵
	
	# 攻击状态时管理武器射击
	if enemy_state == EnemyStates.ATTACKING:
		manage_weapon(delta)

func _physics_process(delta: float) -> void:
	if not Global.player_ref: return
	if not can_move: return
	
	# 根据敌人类型执行不同的移动逻辑
	match enemy_type:
		"Chase":
			run_enemy_chase()
		"Walker":
			run_enemy_walker(delta)

## 追击型敌人 AI：直接朝玩家方向移动，并与其他敌人保持距离（避碰）
func run_enemy_chase() -> void:
	var dir := global_position.direction_to(Global.player_ref.global_position)
	# 检测与其他敌人的重叠，添加排斥力避免堆叠
	for enemy: Enemy in enemy_detector.get_overlapping_bodies():
		if enemy != self and enemy.is_inside_tree():
			var vector = global_position - enemy.global_position
			dir += 10 * vector.normalized() / vector.length()
	velocity = dir * chase_speed
	move_and_slide()

## 行走射击兵 AI：朝玩家走 → 到射程停 → 射 → 继续走
func run_enemy_walker(delta: float) -> void:
	match enemy_state:
		EnemyStates.MOVING:
			# 朝玩家移动
			var dir = global_position.direction_to(Global.player_ref.global_position)
			velocity = dir * move_speed
			move_and_slide()
			# 进入射程后停下射击
			if global_position.distance_to(Global.player_ref.global_position) < shoot_range:
				velocity = Vector2.ZERO
				enemy_state = EnemyStates.ATTACKING
				attack_cooldown = 1.0  # 射击持续 1 秒
		
		EnemyStates.ATTACKING:
			# 停下射击，delta 递减计时
			velocity = Vector2.ZERO
			move_and_slide()
			attack_cooldown -= delta
			if attack_cooldown <= 0:
				enemy_state = EnemyStates.MOVING

## 武器管理：旋转武器朝向玩家，并在冷却结束后射击
func manage_weapon(delta: float) -> void:
	if not weapon: return
	if not weapon_controller: return
	weapon_controller.target_pos = Global.player_ref.global_position
	weapon_controller.rotate_weapon()
	
	# 冷却计时递减
	cooldown -= delta
	if cooldown <= 0:
		weapon_controller.current_weapon.use_weapon()  # 发射武器
		cooldown = weapon_controller.current_weapon.data.cooldown  # 重置冷却

## 根据玩家位置翻转精灵方向（面向玩家）
func rotate_enemy() -> void:
	if global_position.x > Global.player_ref.global_position.x:
		anim_sprite.flip_h = true   # 玩家在左边，精灵向左
	elif global_position.x < Global.player_ref.global_position.x:
		anim_sprite.flip_h = false  # 玩家在右边，精灵向右

## 敌人死亡处理：创建死亡粒子特效、发射死亡事件、销毁节点
func enemy_dead() -> void:
	if is_killed:
		return  # 防止重复触发
	
	is_killed = true
	Global.create_dead_particle(dead_texture, global_position)
	EventBus.on_enemy_die.emit()  # 通知敌人生成器递减计数
	queue_free()

## 追击型敌人碰到玩家时：对玩家造成碰撞伤害并自杀
func _on_player_detector_body_entered(body: Node2D) -> void:
	var hit_dir = (body.global_position - global_position).normalized()
	body.health_component.take_damage(collision_damage, hit_dir)

## 受伤回调：更新血量条、播放受击闪白动画
func _on_health_component_on_unit_damaged(amount: float, _direction: Vector2) -> void:
	health_bar.value = health_component.current_health / max_health
	# 应用受击闪白材质
	anim_sprite.material = Global.HIT_MATERIAL
	anim_sprite.play("hurt")
	# %s 秒后恢复正常
	await get_tree().create_timer(HURT_CFG.flash_duration).timeout
	anim_sprite.material = null
	anim_sprite.play("move")

## 生命值归零回调：触发敌人死亡
func _on_health_component_on_unit_dead() -> void:
	enemy_dead()
