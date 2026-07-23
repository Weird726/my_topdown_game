# =============================================================================
# 竞技场/关卡主控制器 (Arena)
# =============================================================================
# 游戏核心场景控制器，负责：
# 1. 程序化生成关卡地图（房间布局、走廊连接、特殊房间分配）
# 2. 管理玩家生成、UI 更新（血量/法力/金币）
# 3. 监听事件总线，处理房间进入、敌人清除、传送门触发等逻辑
# 4. 控制关卡进度（子关卡递进、关卡切换）
# =============================================================================
extends Node2D
class_name Arena

## 竞技场专用光标贴图
@export var arena_cursor: Texture2D
## 所有关卡数据列表，每个元素对应一个关卡的配置
@export var levels: Array[LevelData]

@onready var health_bar: TextureProgressBar = %HealthBar        ## 玩家血量进度条
@onready var mana_bar: TextureProgressBar = %ManaBar            ## 玩家法力进度条
@onready var map_controller: MapController = $UI/MapController  ## 小地图控制器
@onready var enemy_spawner: EnemySpawner = $EnemySpawner        ## 敌人生成器
@onready var total_coins: Label = %TotalCoins                   ## 金币数量显示标签
@onready var coin_sound: AudioStreamPlayer = $CoinSound         ## 拾取金币音效播放器
@onready var dungeon: Node2D = $Dungeon                         ## 地牢节点，所有房间和走廊的父节点
@onready var level_title: Label = $UI/LevelTitle                ## 关卡标题标签（显示如 "1-2"）

## 地图网格字典，键为网格坐标，值为对应的 LevelRoom 实例
var grid: Dictionary[Vector2i, LevelRoom] = {}
## 起始房间（玩家出生点）的网格坐标
var start_room_coord: Vector2i
## 终点房间（传送门所在）的网格坐标
var end_room_coord: Vector2i
## 商店房间的网格坐标
var store_room_coord: Vector2i

## 网格单元格尺寸（房间尺寸 + 走廊尺寸）
var grid_cell_size: Vector2i

## 当前场景中的玩家实例引用
var player: Player
## 玩家当前所在的房间引用
var current_room: LevelRoom

## 当前关卡索引（从 0 开始）
var current_level_index: int = 0
## 当前子关卡编号（从 1 开始）
var current_sub_level: int = 1
## 当前关卡的数据配置引用
var level_data: LevelData

## 击杀计数（用于死亡画面统计）
var _kill_count: int = 0

func _ready() -> void:
	# 每局开始重置被动道具累积
	PlayerStats.reset()
	# 切换为竞技场专用光标，隐藏系统鼠标
	Cursor.sprite.texture = arena_cursor
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	# 连接事件总线信号，监听游戏事件
	EventBus.on_player_health_updated.connect(_on_player_health_updated)
	EventBus.on_player_room_entered.connect(_on_player_room_entered)
	EventBus.on_room_cleared.connect(_on_room_cleared)
	EventBus.on_coin_picked.connect(_on_coin_picked)
	EventBus.on_portal_reached.connect(_on_portal_reached)
	EventBus.on_player_died.connect(_on_player_died)
	EventBus.on_enemy_die.connect(_on_enemy_die)

	# 初始化第一关并生成地图
	level_data = levels[0]
	generate_dungeon()
	await get_tree().process_frame
	_spawn_player()
	
	# 等待 0.5 秒后显示关卡标题动画
	await get_tree().create_timer(0.5).timeout
	show_level_title()

func _process(_delta: float) -> void:
	# 每帧更新金币显示
	total_coins.text = str(Global.coins)
	# 每帧更新法力条（法力值 / 最大法力值）
	if is_instance_valid(Global.player_ref):
		mana_bar.value = Global.player_ref.current_mana / Global.player_ref.data.magic

func _input(event: InputEvent) -> void:
	# 按下 ESC 键时解锁当前房间并标记为已清除（调试用）
	if event.is_action_pressed("ui_cancel"):
		current_room.unlock_room()
		current_room.is_cleared = true

## 生成整个关卡地图：清理旧数据 -> 生成布局 -> 创建房间 -> 创建走廊
func generate_dungeon() -> void:
	# 把玩家移到屏幕外，防止新房间创建时误触 body_entered
	if is_instance_valid(player):
		player.global_position = Vector2(-10000, -10000)
	
	# 清理旧的地牢子节点
	for child in dungeon.get_children():
		child.queue_free()
	
	await get_tree().process_frame
	
	# 重置小地图
	map_controller.reset()
	for child in map_controller.get_children():
		child.queue_free()
	
	# 计算网格单元格尺寸 = 房间尺寸 + 走廊尺寸
	grid_cell_size = Vector2i(
		level_data.room_size.x + level_data.corridor_size.x,
		level_data.room_size.y + level_data.corridor_size.y
	)

	# 按顺序执行地图生成流程
	generate_level_layout()   # 生成房间布局（随机游走算法）
	select_special_rooms()    # 确定起点、终点、商店位置
	create_rooms()            # 实例化房间节点
	create_corridors()        # 实例化走廊节点
	
	# 将起始房间标记为已清除（不生成敌人）
	var first_room: LevelRoom = grid[Vector2i.ZERO]
	first_room.is_cleared = true

## 使用随机游走算法生成房间布局
## 从原点开始，每次随机向上下左右扩展一个新房间，直到达到目标数量
func generate_level_layout() -> void:
	grid.clear()
	
	print("Creating layout...")
	var current_coord := Vector2i.ZERO
	grid[current_coord] = null  # 起点房间
	var directions := [Vector2i.UP, Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT]
	
	# 循环直到房间数量达到关卡配置的数量
	while grid.size() < level_data.num_rooms:
		# 50% 概率从已有房间中随机选一个作为扩展起点
		if randf() > 0.5:
			current_coord = grid.keys().pick_random()
		
		# 随机选择一个方向扩展
		var random_direction = directions.pick_random()
		var next_coord = current_coord + random_direction
		
		# 如果目标位置已存在，尝试重新选择方向（最多 10 次）
		var attempts = 0
		while grid.has(next_coord) and attempts < 10:
			random_direction = directions.pick_random()
			next_coord = current_coord + random_direction
			attempts += 1
		
		# 如果找到有效的新位置，添加到网格
		if not grid.has(next_coord):
			grid[next_coord] = null

	for key: Vector2i in grid.keys():
		print(key)

## 实例化所有房间节点，设置位置，并配置特殊房间（商店/传送门）
func create_rooms() -> void:
	print("Creating rooms...")
	for room_coord: Vector2i in grid.keys():
		# 实例化房间场景并设置位置
		var room_instance: LevelRoom = level_data.room_scene.instantiate()
		room_instance.position = room_coord * grid_cell_size
		dungeon.add_child(room_instance)
		room_instance.create_props(level_data)  # 生成房间内的道具/障碍物
		
		# 将网格坐标与房间实例关联
		grid[room_coord] = room_instance
		
		# 商店房间：标记为已清除，设置为商店模式
		if room_coord == store_room_coord:
			room_instance.is_cleared = true
			room_instance.setup_room_as_shop(level_data)
		
		# 终点房间：标记为已清除，放置传送门
		if room_coord == end_room_coord:
			room_instance.is_cleared = true
			room_instance.setup_room_as_portal()
		
		# 根据相邻关系打通房间之间的墙壁
		connect_rooms(room_coord, room_instance)

## 根据房间相邻关系创建走廊节点（水平/垂直）
func create_corridors() -> void:
	print("Creating corridors....")
	for room_coord: Vector2i in grid.keys():
		var room_instance: LevelRoom = grid[room_coord]
		
		# 检查右侧邻居，若存在则创建水平走廊
		var right_neighbor = room_coord + Vector2i.RIGHT
		if grid.has(right_neighbor):
			var corridor: Node2D = level_data.h_corridor.instantiate()
			corridor.position = room_instance.position + Vector2(
				grid_cell_size.x / 2.0, 0)
			dungeon.add_child(corridor)
		
		# 检查下方邻居，若存在则创建垂直走廊
		var down_neighbor = room_coord + Vector2i.DOWN
		if grid.has(down_neighbor):
			var corridor: Node2D = level_data.v_corridor.instantiate()
			corridor.position = room_instance.position + Vector2(
				0, grid_cell_size.y / 2.0)
			dungeon.add_child(corridor)

## 根据网格相邻关系打开房间对应的墙壁（允许通行）
func connect_rooms(room_coord: Vector2i, room_instance: LevelRoom) -> void:
	var directions := [Vector2i.UP, Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT]
	for direction in directions:
		var neighbor_coord = room_coord + direction
		if grid.has(neighbor_coord):
			room_instance.open_wall(direction)  # 打开对应方向的墙壁

## 确定特殊房间的位置：起点(原点)、终点(最远房间)、商店(随机中间房间)
func select_special_rooms() -> void:
	start_room_coord = Vector2i.ZERO  # 起点始终在原点
	end_room_coord = find_farthest_room()  # 终点为距离起点最远的房间
	
	# 从剩余房间中随机选一个作为商店
	var candidate_coords = grid.keys()
	candidate_coords.erase(start_room_coord)
	candidate_coords.erase(end_room_coord)
	
	if not candidate_coords.is_empty():
		store_room_coord = candidate_coords.pick_random()
	else:
		store_room_coord = Vector2i.MAX
		print("No shop coord")

## 显示关卡标题动画（淡入 -> 停留 -> 淡出）
func show_level_title() -> void:
	level_title.text = "%d-%d" % [current_level_index + 1, current_sub_level]
	var tween := create_tween()
	level_title.self_modulate = Color(1.0, 1.0, 1.0, 0.0)  # 初始透明
	tween.tween_property(level_title, "self_modulate", Color(1.0, 1.0, 1.0, 1.0), 1.0)  # 淡入
	tween.tween_interval(1.0)  # 停留 1 秒
	tween.tween_property(level_title, "self_modulate", Color(1.0, 1.0, 1.0, 0.0), 1.0)  # 淡出

## 使用欧氏距离找到距离起点最远的房间坐标（作为终点/Boss房间）
func find_farthest_room() -> Vector2i:
	var farthest_room_coord := start_room_coord
	var max_dist := 0.0
	for room_coord: Vector2i in grid.keys():
		var dist = start_room_coord.distance_to(room_coord)
		if dist > max_dist:
			max_dist = dist
			farthest_room_coord = room_coord
	return farthest_room_coord

## 首次生成玩家实例并装备武器
func _spawn_player() -> void:
	if not Global.selected_player or not Global.selected_weapon:
		return
	player = Global.get_player().instantiate()
	var first_room: LevelRoom = grid[Vector2i.ZERO]
	var spawn_pos: Marker2D = first_room.player_spawn_pos
	add_child(player)
	player.global_position = spawn_pos.global_position
	player.weapon_controller.setup_from_data([Global.selected_weapon])
	Global.player_ref = player

## 跨层时仅移动玩家位置，不重建（保留血量/道具）
func _reposition_player() -> void:
	if not player:
		_spawn_player()
		return
	var first_room: LevelRoom = grid[Vector2i.ZERO]
	var spawn_pos: Marker2D = first_room.player_spawn_pos
	player.global_position = spawn_pos.global_position

## 根据房间实例反查其在网格中的坐标
## 返回: 对应的 Vector2i 坐标，未找到则返回 Vector2i.MAX
func find_coord_from_room(room: LevelRoom) -> Vector2i:
	for coord: Vector2i in grid:
		if grid[coord] == room:
			return coord
	return Vector2i.MAX

## 玩家血量变化回调：更新 UI 血量条
func _on_player_health_updated(current: float, max: float) -> void:
	health_bar.value = current / max

## 玩家进入新房间回调：更新小地图、触发敌人生成
func _on_player_room_entered(room: LevelRoom) -> void:
	if room != current_room:
		current_room = room
	
		# 计算相对于起点的坐标，更新小地图显示
		var absolute_coord = find_coord_from_room(room)
		var relative_coord = absolute_coord - start_room_coord
		map_controller.update_on_room_entered(relative_coord)
	
		# 如果房间未清除，锁定房间并生成敌人
		if not room.is_cleared:
			room.lock_room()
			enemy_spawner.spawn_enemies(level_data, room)

## 房间清除回调：解锁房间、在空闲位置生成宝箱
func _on_room_cleared() -> void:
	current_room.unlock_room()
	current_room.is_cleared = true
	# 在房间内随机空闲位置生成宝箱
	var tile_pos := current_room.get_free_spawn_position()
	var chest_pos := current_room.to_global(tile_pos)
	var chest_instance: Chest = Global.CHEST_SCENE.instantiate()
	dungeon.call_deferred("add_child", chest_instance)
	chest_instance.global_position = chest_pos

## 金币拾取回调：播放拾取音效
func _on_coin_picked() -> void:
	coin_sound.play()

## 传送门触发回调：处理关卡进度递进和场景切换
func _on_portal_reached() -> void:
	# 先播放淡出转场
	await Transition.show_transition_in().finished
	
	if current_sub_level < level_data.num_sub_levels:
		# 还有子关卡：递进子关卡，重新生成地图
		current_sub_level += 1
		generate_dungeon()
	else:
		# 子关卡已全部通关：尝试进入下一关
		current_level_index += 1
		if current_level_index < levels.size():
			current_sub_level = 1
			level_data = levels[current_level_index]
			generate_dungeon()
		else:
			# 所有关卡已通关，返回主菜单
			print("No more levels")
			Transition.transition_to("res://Scenes/UI/main_menu.tscn")
			return
	
	await get_tree().process_frame
	_reposition_player()
	await Transition.show_transition_out().finished
	show_level_title()

## 玩家死亡回调：显示死亡画面
func _on_player_died() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_create_death_screen()

## 敌人死亡计数
func _on_enemy_die() -> void:
	_kill_count += 1

## 创建死亡画面 UI
func _create_death_screen() -> void:
	var layer := CanvasLayer.new()
	layer.name = "DeathScreen"
	add_child(layer)

	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.7)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(overlay)

	var title := Label.new()
	title.text = "你死了"
	title.add_theme_font_size_override("font_size", 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(200, 60)
	title.position = Vector2(220, 60)
	layer.add_child(title)

	var stats := Label.new()
	stats.text = "到达第 %d 层 · 击杀 %d 个敌人" % [current_level_index + 1, _kill_count]
	stats.add_theme_font_size_override("font_size", 20)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.size = Vector2(300, 30)
	stats.position = Vector2(170, 130)
	layer.add_child(stats)

	var btn_restart := Button.new()
	btn_restart.text = "重新开始"
	btn_restart.size = Vector2(120, 30)
	btn_restart.position = Vector2(260, 200)
	btn_restart.pressed.connect(_restart_game)
	layer.add_child(btn_restart)

	var btn_menu := Button.new()
	btn_menu.text = "返回主菜单"
	btn_menu.size = Vector2(120, 30)
	btn_menu.position = Vector2(260, 240)
	btn_menu.pressed.connect(_back_to_menu)
	layer.add_child(btn_menu)

## 重新开始游戏
func _restart_game() -> void:
	Global.coins = 50
	PlayerStats.reset()
	get_tree().reload_current_scene()

## 返回主菜单
func _back_to_menu() -> void:
	Global.coins = 50
	PlayerStats.reset()
	Transition.transition_to("res://Scenes/UI/main_menu.tscn")
