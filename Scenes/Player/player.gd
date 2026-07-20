# =============================================================================
# 玩家控制器 (Player)
# =============================================================================
# 玩家角色控制器，处理移动、武器射击、法力管理、受击/死亡响应。
# 使用 CharacterBody2D 实现物理移动，支持 8 方向移动和武器瞄准。
# =============================================================================
extends CharacterBody2D
class_name Player

## 玩家角色数据引用（生命值、速度、法力等）
@export var data: PlayerData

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

## 当前法力值
var current_mana: float

func _ready() -> void:
	# 初始化法力值为最大值
	current_mana = data.magic
	# 初始化生命值
	health_component.init_health(data.max_hp)

func _process(delta: float) -> void:
	# 武器始终朝向鼠标位置
	weapon_controller.target_pos = get_global_mouse_position()
	weapon_controller.rotate_weapon()
	
	# 武器射击冷却递减
	cooldown -= delta
	# 按住射击键且法力足够时发射武器
	if Input.is_action_pressed("shoot") and current_mana >= weapon_controller.currrent_weapon.data.mana_cost:
		if cooldown <= 0:
			weapon_controller.currrent_weapon.use_weapon()
			cooldown = weapon_controller.currrent_weapon.data.cooldown  # 重置冷却
			use_mana(weapon_controller.currrent_weapon.data.mana_cost)  # 消耗法力

func _physics_process(_delta: float) -> void:
	if not can_move:
		return
	
	# 获取 8 方向输入
	direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction != Vector2.ZERO:
		movement = direction * data.move_speed
		anim_sprite.play("move")  # 播放移动动画
	else:
		movement = Vector2.ZERO
		anim_sprite.play("idle")  # 播放待机动画
	
	velocity = movement
	move_and_slide()  # 执行物理移动
	rotate_player()   # 根据移动方向翻转精灵

## 根据移动方向翻转玩家精灵（左右朝向）
func rotate_player() -> void:
	if direction != Vector2.ZERO:
		if direction.x >= 0.1:
			visuals.scale = Vector2(1.25, 1.25)    # 向右移动，正面显示
		else:
			visuals.scale = Vector2(-1.25, 1.25)   # 向左移动，水平翻转

## 消耗法力值，若法力不足则不执行
func use_mana(value: float) -> void:
	if current_mana < value: return
	current_mana -= value

## 受伤回调：通知 UI 更新血量条显示
func _on_health_component_on_unit_damaged(amount: float) -> void:
	EventBus.on_player_health_updated.emit(health_component.current_health, data.max_hp)


## 死亡回调：销毁玩家节点
func _on_health_component_on_unit_dead() -> void:
	queue_free()


## 治疗回调：通知 UI 更新血量条显示
func _on_health_component_on_unit_healed(amount: float) -> void:
	EventBus.on_player_health_updated.emit(health_component.current_health, data.max_hp)
