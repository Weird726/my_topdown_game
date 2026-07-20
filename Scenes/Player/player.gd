extends CharacterBody2D
class_name Player

@export var data: PlayerData

@onready var visuals: Node2D = $Visuals
@onready var anim_sprite: AnimatedSprite2D = %AnimatedSprite2D
@onready var health_component: HealthComponent = $HealthComponent
@onready var weapon_controller: WeaponController = $WeaponController

var can_move := true
var movement: Vector2
var direction: Vector2
var cooldown: float

var current_mana: float

func _ready() -> void:
	current_mana = data.magic
	health_component.init_health(data.max_hp)

func _process(delta: float) -> void:
	weapon_controller.target_pos = get_global_mouse_position()
	weapon_controller.rotate_weapon()
	
	cooldown -= delta
	if Input.is_action_pressed("shoot") and current_mana >= weapon_controller.currrent_weapon.data.mana_cost:
		if cooldown <= 0:
			weapon_controller.currrent_weapon.use_weapon()
			cooldown = weapon_controller.currrent_weapon.data.cooldown
			use_mana(weapon_controller.currrent_weapon.data.mana_cost)

func _physics_process(_delta: float) -> void:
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
	move_and_slide()
	rotate_player()

func rotate_player() -> void:
	if direction != Vector2.ZERO:
		if direction.x >= 0.1:
			visuals.scale = Vector2(1.25, 1.25)
		else:
			visuals.scale = Vector2(-1.25, 1.25)

func use_mana(value: float) -> void:
	if current_mana < value: return
	current_mana -= value

func _on_health_component_on_unit_damaged(amount: float) -> void:
	EventBus.on_player_health_updated.emit(health_component.current_health, data.max_hp)


func _on_health_component_on_unit_dead() -> void:
	queue_free()


func _on_health_component_on_unit_healed(amount: float) -> void:
	EventBus.on_player_health_updated.emit(health_component.current_health, data.max_hp)
