# =============================================================================
# 敌人生成器 (EnemySpawner)
# =============================================================================
# 负责在房间内生成敌人，并跟踪敌人死亡计数。
# 当房间内所有敌人被消灭时，通过事件总线通知房间清除。
# =============================================================================
extends Node2D
class_name EnemySpawner

## 关联的竞技场主控制器引用
@export var arena: Arena

## 当前存活的所有敌人列表
var enemies: Array[Enemy] = []
## 当前房间内剩余需要消灭的敌人数量
var enemies_killed: int

func _ready() -> void:
	# 监听敌人死亡事件
	EventBus.on_enemy_die.connect(_on_enemy_die)

## 在指定房间内生成随机敌人
## 参数 data: 关卡数据，包含敌人场景列表和数量范围
## 参数 room: 目标房间，用于获取生成点位置
func spawn_enemies(data: LevelData, room: LevelRoom) -> void:
	if data.enemy_scenes.is_empty():
		return
	
	# 等待 0.5 秒再生成，给玩家进入房间的准备时间
	await get_tree().create_timer(0.5).timeout
	
	# 随机确定敌人数量
	var amount = randi_range(data.min_enemies_per_room, data.max_enemies_per_room)
	enemies_killed = amount
	for i in amount:
		# 获取房间内随机空闲位置
		var spawn_local_pos = room.get_free_spawn_position()
		var spawn_global_pos = room.to_global(spawn_local_pos)
		
		# 先播放出生标记动画，等待动画完成
		var marker = Global.SPAWN_MARKER_SCENE.instantiate()
		marker.global_position = spawn_global_pos
		get_parent().add_child(marker)
		await marker.get_child(0).animation_finished
		
		# 动画结束后实例化敌人并放置到对应位置
		var random_scene = data.enemy_scenes.pick_random()
		var enemy: Enemy = random_scene.instantiate()
		get_parent().add_child(enemy)
		
		# 如敌人有武器控制器且关卡配置了武器池，随机分配武器
		if enemy.weapon_controller and not data.walker_weapons.is_empty():
			var random_weapon = data.walker_weapons.pick_random()
			enemy.weapon = random_weapon
			enemy.weapon_controller.equip_weapon(random_weapon)
		
		enemy.parent_room = arena.current_room  # 记录所属房间
		enemy.global_position = spawn_global_pos
		enemies.append(enemy)

## 用于掉落拾取物的道具 ID 池
const DROP_POOL: Array[String] = ["pierce", "bounce"]

## 敌人死亡回调：递减计数器，当所有敌人被消灭时发射房间清除信号
func _on_enemy_die() -> void:
	enemies_killed -= 1
	if enemies_killed <= 0:
		EventBus.on_room_cleared.emit()  # 通知竞技场房间已清除
		call_deferred("_spawn_pickup")
		enemies.clear()
		enemies_killed = 0

## 在房间中心附近生成一个拾取物
func _spawn_pickup() -> void:
	if DROP_POOL.is_empty():
		return
	var room = arena.current_room
	if not room or not room.is_inside_tree():
		return
	var pickup_scene = preload("res://Scenes/Items/pickup_item.tscn")
	var item_id = DROP_POOL.pick_random()
	var item_data_path = "res://Data/Items/item_%s_1.tres" % item_id
	var item_data = load(item_data_path) as ItemData
	if not item_data:
		return
	var pickup = pickup_scene.instantiate()
	var room_center = room.player_spawn_pos.global_position
	pickup.setup(item_id, item_data.icon)
	pickup.global_position = room_center + Vector2(randi_range(-20, 20), randi_range(-20, 20))
	get_parent().add_child(pickup)
