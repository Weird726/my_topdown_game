# =============================================================================
# 近战武器 (WeaponMelee)
# =============================================================================
# 近战武器实现（如剑、斧），通过碰撞检测区域对范围内敌人造成伤害。
# 包含攻击动画、冷却计时、挥砍特效和音效。
# =============================================================================
extends Weapon
class_name WeaponMelee

@onready var sprite: Sprite2D = %Sprite2D              ## 武器精灵
@onready var slash: GPUParticles2D = %SlashParticle    ## 挥砍粒子特效
@onready var anim_player: AnimationPlayer = $AnimationPlayer  ## 攻击动画播放器
@onready var slash_sound: AudioStreamPlayer = $SlashSound    ## 挥砍音效
@onready var cooldown: Timer = $Cooldown                     ## 冷却计时器

## 是否可以攻击（冷却结束后重置）
var can_use: bool = true
## 当前在攻击范围内的实体列表
var entities: Array[Node2D]

func _ready() -> void:
	# 根据武器数据设置冷却时间
	cooldown.wait_time = data.cooldown

## 使用近战武器：播放攻击动画、对范围内敌人造成伤害、发射挥砍特效
func use_weapon() -> void:
	if not can_use:
		return
	
	can_use = false       # 锁定攻击，等待冷却
	cooldown.start()      # 开始冷却计时
	slash_sound.play()    # 播放挥砍音效
	anim_player.play("slash")  # 播放攻击动画
	
	# 对所有在攻击范围内的实体造成伤害
	for enemy: Node2D in entities:
		Global.create_damage_text(data.damage, enemy.global_position)
	
	# 设置挥砍特效方向并发射
	slash.global_rotation = pivot.global_rotation
	slash.emitting = true

## 输入处理：支持敌人近战武器通过输入触发（备用）
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("shoot"):
		use_weapon()

## 冷却结束回调：重置攻击状态并播放待机动画
func _on_cooldown_timeout() -> void:
	can_use = true
	anim_player.play("idle")


## 碰撞体进入攻击范围回调：记录实体到待伤害列表
func _on_hitbox_body_entered(body: Node2D) -> void:
	if is_instance_valid(body):
		entities.append(body)


## 碰撞体离开攻击范围回调：从待伤害列表移除
func _on_hitbox_body_exited(body: Node2D) -> void:
	if is_instance_valid(body):
		entities.erase(body)
