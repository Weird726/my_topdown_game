# =============================================================================
# 玩家控制器 (Player)
# =============================================================================
extends CharacterBody2D
class_name Player

@export var data: PlayerData

const DASH_CFG = preload("res://Data/GameFeel/player_dash.tres")
const HURT_CFG = preload("res://Data/GameFeel/player_hurt.tres")

@onready var visuals: Node2D = $Visuals                          ## 视觉节点（用于翻转朝向）
@onready var anim_sprite: AnimatedSprite2D = %AnimatedSprite2D  ## 动画精灵
@onready var health_component: HealthComponent = $HealthComponent  ## 生命值组件
@onready var weapon_controller: WeaponController = $WeaponController  ## 武器控制器

## 是否可以移动（被控制时设为 false）
var can_move := true
## 当前移动向量
var movement: Vector2
## 当前朝向方向
var direction: Vector2
## 武器射击冷却计时器
var cooldown: float

## 冲刺状态开关
var is_dashing := false
## 冲刺时锁定的方向（中途不会变）
var dash_direction: Vector2
## 冲刺计时器
var dash_timer: Timer
## 记录原始碰撞层，冲刺恢复时还原
var original_collision_layer: int
## 击退速度
var knockback_velocity: Vector2


## 当前法力值
var current_mana: float


func _ready() -> void:
	current_mana = data.magic
	health_component.init_health(data.max_hp)

	# 保存原始碰撞层，用于冲刺时子弹穿身
	original_collision_layer = collision_layer

	# 创建冲刺计时器
	dash_timer = Timer.new()
	dash_timer.one_shot = true
	dash_timer.timeout.connect(_on_dash_timer_timeout)
	add_child(dash_timer)


func _process(delta: float) -> void:
	# 冲刺中跳过武器更新和射击
	if is_dashing:
		return

	weapon_controller.target_pos = get_global_mouse_position()
	weapon_controller.rotate_weapon()

	cooldown -= delta
	if Input.is_action_pressed("shoot") and current_mana >= weapon_controller.currrent_weapon.data.mana_cost:
		if cooldown <= 0:
			weapon_controller.currrent_weapon.use_weapon()
			cooldown = weapon_controller.currrent_weapon.data.cooldown
			use_mana(weapon_controller.currrent_weapon.data.mana_cost)


func _physics_process(_delta: float) -> void:
	# 冲刺移动（不受 can_move 影响）
	if is_dashing:
		velocity = dash_direction * DASH_CFG.dash_speed
		move_and_slide()
		return

	if not can_move:
		return

	direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction != Vector2.ZERO:
		movement = direction * data.move_speed
		anim_sprite.play("move")
	else:
		movement = Vector2.ZERO
		anim_sprite.play("idle")

	velocity = movement

	# 击退：在玩家移动基础上叠加击退速度，逐渐衰减
	if knockback_velocity.length() > 1.0:
		velocity += knockback_velocity
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, HURT_CFG.knockback_friction * _delta)

	move_and_slide()
	rotate_player()


## 角色始终面向鼠标（不依赖移动方向）
func rotate_player() -> void:
	if get_global_mouse_position().x > global_position.x:
		visuals.scale = Vector2(1.25, 1.25)
	else:
		visuals.scale = Vector2(-1.25, 1.25)


func use_mana(value: float) -> void:
	if current_mana < value: return
	current_mana -= value


func _input(event: InputEvent) -> void:
	# 右键触发冲刺：仅移动中可冲刺
	if event.is_action_pressed("roll") and not is_dashing and can_move and direction != Vector2.ZERO:
		is_dashing = true
		health_component.invulnerable = true
		collision_layer = 0                           # 移出碰撞层，子弹直接穿过
		dash_direction = direction if direction != Vector2.ZERO else Vector2.RIGHT
		anim_sprite.play("move")                      # 无冲刺素材，临时复用移动动画
		dash_timer.start(DASH_CFG.dash_duration)

	# 武器切换
	if event.is_action_pressed("switch_weapon"):
		weapon_controller.switch_next()
		cooldown = 0   # 切换重置冷却，避免切到新枪还要等
	if event.is_action_pressed("switch_weapon_prev"):
		weapon_controller.switch_prev()
		cooldown = 0


## 冲刺结束回调
func _on_dash_timer_timeout() -> void:
	is_dashing = false
	health_component.invulnerable = false
	collision_layer = original_collision_layer  # 恢复碰撞层


func _on_health_component_on_unit_damaged(amount: float, direction: Vector2) -> void:
	Global.trigger_shake(HURT_CFG.shake_intensity, HURT_CFG.shake_duration)
	EventBus.on_player_health_updated.emit(health_component.current_health, data.max_hp)

	# 击退
	knockback_velocity = direction * HURT_CFG.knockback_force

	# 受击闪烁
	anim_sprite.material = Global.HIT_MATERIAL
	await get_tree().create_timer(HURT_CFG.flash_duration).timeout
	if is_inside_tree():
		anim_sprite.material = null



func _on_health_component_on_unit_dead() -> void:
	queue_free()


func _on_health_component_on_unit_healed(amount: float) -> void:
	EventBus.on_player_health_updated.emit(health_component.current_health, data.max_hp)
