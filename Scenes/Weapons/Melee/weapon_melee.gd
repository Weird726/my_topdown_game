extends Weapon
class_name WeaponMelee

@onready var sprite: Sprite2D = %Sprite2D
@onready var slash: GPUParticles2D = %SlashParticle
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var slash_sound: AudioStreamPlayer = $SlashSound
@onready var cooldown: Timer = $Cooldown

var can_use: bool = true
var entities: Array[Node2D]

func _ready() -> void:
	cooldown.wait_time = data.cooldown

func use_weapon() -> void:
	if not can_use:
		return
	
	can_use = false
	cooldown.start()
	slash_sound.play()
	anim_player.play("slash")
	for enemy: Node2D in entities:
		Global.create_damage_text(data.damage, enemy.global_position)
	
	slash.global_rotation = pivot.global_rotation
	slash.emitting = true

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("shoot"):
		use_weapon()

func _on_cooldown_timeout() -> void:
	can_use = true
	anim_player.play("idle")


func _on_hitbox_body_entered(body: Node2D) -> void:
	if is_instance_valid(body):
		entities.append(body)


func _on_hitbox_body_exited(body: Node2D) -> void:
	if is_instance_valid(body):
		entities.erase(body)
