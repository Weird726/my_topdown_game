# =============================================================================
# 敌人控制器 (Enemy)
# =============================================================================
# 敌人 AI 和行为控制器，支持两种敌人类型：
# 1. Chase（追击型）：直接追向玩家，接触后造成碰撞伤害并自毁
# 2. Weapon（武器型）：在房间内随机移动，停下后向玩家射击
# 包含血量管理、受击反馈、死亡处理等完整敌人生命周期。
# =============================================================================
extends CharacterBody2D
class_name Enemy

## 敌人类型：Chase（追击型）或 Weapon（武器型）
@export_enum("Chase", "Weapon") var enemy_type = "Chase"
## 敌人 AI 状态机枚举
enum EnemyStates {
	FINDING_DESTINATION,  # 正在寻找新的移动目标点
	MOVING,               # 正在移动到目标点
	ATTACKING             # 停止移动并攻击
}

@export var max_health := 5.0        ## 最大生命值
@export var collision_damage := 2.0  ## 追击型敌人碰撞时造成的伤害
@export var dead_texture: Texture2D  ## 死亡粒子特效使用的纹理
@export_group("Enemy Chase")         ## 追击型敌人参数组
@export var chase_speed := 60.0      ## 追击速度
@export_group("Enemy Weapon")        ## 武器型敌人参数组
@export var move_speed := 40.0       ## 武器型敌人移动速度
@export var weapon: WeaponData       ## 武器型敌人使用的武器数据

@onready var anim_sprite: AnimatedSprite2D = $AnimSprite       ## 动画精灵
@onready var player_detector: Area2D = $PlayerDetector         ## 玩家检测区域（碰撞伤害）
@onready var hurt_sound: AudioStreamPlayer = $HurtSound        ## 受击音效

@onready var health_bar: ProgressBar = $HealthBar              ## 头顶血量条
@onready var health_component: HealthComponent = $HealthComponent  ## 生命值组件
@onready var enemy_detector: Area2D = $EnemyDetector           ## 敌人检测区域（避碰）
@onready var weapon_controller: WeaponController = $WeaponController  ## 武器控制器（武器型敌人）

## 是否可以移动（被控制时设为 false）
var can_move: bool = true
## 是否已被击杀（防止重复触发死亡逻辑）
var is_killed: bool
## 武器型敌人攻击冷却计时器
var cooldown: float

## 所属房间引用（用于武器型敌人在房间内移动）
var parent_room: LevelRoom
## 当前 AI 状态
var enemy_state: EnemyStates
## 武器型敌人的移动目标位置
var move_destination: Vector2

func _ready() -> void:
	# 初始化血量条和生命值
	health_bar.value = 1.0
	health_component.init_health(max_health)
	
	# 武器型敌人：装备武器
	if not weapon: return
	weapon_controller.equip_weapon(weapon)

func _process(delta: float) -> void:
	if not Global.player_ref: return
	rotate_enemy()  # 根据玩家位置翻转精灵
	
	# 武器型敌人在攻击状态时管理武器射击
	if enemy_state == EnemyStates.ATTACKING:
		manage_weapon(delta)

func _physics_process(_delta: float) -> void:
	if not Global.player_ref: return
	if not can_move: return
	
	# 根据敌人类型执行不同的移动逻辑
	match enemy_type:
		"Chase":
			run_enemy_chase()
		"Weapon":
			run_enemy_weapon()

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

## 武器型敌人 AI：状态机控制，在房间内随机移动 -> 停下 -> 攻击 -> 循环
func run_enemy_weapon() -> void:
	match enemy_state:
		EnemyStates.FINDING_DESTINATION:
			# 在父房间内随机选择一个目标位置
			var local_pos = parent_room.get_free_spawn_position()
			move_destination = parent_room.to_global(local_pos)
			enemy_state = EnemyStates.MOVING
		
		EnemyStates.MOVING:
			# 向目标位置移动
			var dir = global_position.direction_to(move_destination)
			velocity = dir * move_speed
			move_and_slide()
			# 到达目标位置后切换到攻击状态
			if global_position.distance_to(move_destination) < 2.0:
				velocity = Vector2.ZERO
				enemy_state = EnemyStates.ATTACKING
		
		EnemyStates.ATTACKING:
			# 停止移动，等待 1 秒后重新寻找新位置
			velocity = Vector2.ZERO
			move_and_slide()
			await get_tree().create_timer(1.0).timeout
			enemy_state = EnemyStates.FINDING_DESTINATION

## 武器型敌人武器管理：旋转武器朝向玩家，并在冷却结束后射击
func manage_weapon(delta: float) -> void:
	if not weapon: return
	if not weapon_controller: return
	weapon_controller.target_pos = Global.player_ref.global_position
	weapon_controller.rotate_weapon()
	
	# 冷却计时递减
	cooldown -= delta
	if cooldown <= 0:
		weapon_controller.currrent_weapon.use_weapon()  # 发射武器
		cooldown = weapon_controller.currrent_weapon.data.cooldown  # 重置冷却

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
	body.health_component.take_damage(collision_damage)
	#enemy_dead()

## 受伤回调：更新血量条、播放受击闪白动画
func _on_health_component_on_unit_damaged(amount: float) -> void:
	health_bar.value = health_component.current_health / max_health
	# 应用受击闪白材质
	anim_sprite.material = Global.HIT_MATERIAL
	anim_sprite.play("hurt")
	# 0.15 秒后恢复正常
	await get_tree().create_timer(0.15).timeout
	anim_sprite.material = null
	anim_sprite.play("move")

## 生命值归零回调：触发敌人死亡
func _on_health_component_on_unit_dead() -> void:
	enemy_dead()
