# =============================================================================
# 房间节点 (LevelRoom)
# =============================================================================
# 地牢中的单个房间，管理墙壁/门的开关、道具生成、玩家检测。
# 每个房间包含四个方向的墙壁和门，可通过 open_wall/lock_room/unlock_room 控制。
# 支持设置为商店房间或传送门房间。
# =============================================================================
extends Node2D
class_name LevelRoom

## 房间内物品/道具可放置的位置标记列表
@export var item_positions: Array[Marker2D]

@onready var player_spawn_pos: Marker2D = $PlayerSpawnPos    ## 玩家出生点标记
@onready var tile_data: TileMapLayer = $TileData              ## 房间地面瓦片图层（用于获取空闲位置）
@onready var portal_pos: Marker2D = $PortalPos              ## 传送门放置位置标记

## 四个方向的墙壁瓦片图层字典，键为方向向量
@onready var room_walls: Dictionary[Vector2i, TileMapLayer] = {
	Vector2i.UP: %WallUP,
	Vector2i.RIGHT: %WallRight,
	Vector2i.DOWN: %WallDown,
	Vector2i.LEFT: %WallLeft,
}

## 四个方向的门瓦片图层字典，键为方向向量
## 门在房间未清除时启用（阻挡通行），清除后禁用
@onready var clear_door_nodes: Dictionary[Vector2i, TileMapLayer] = {
	Vector2i.UP: %DoorUP,
	Vector2i.RIGHT: %DoorRight,
	Vector2i.DOWN: %DoorDown,
	Vector2i.LEFT: %DoorLeft,
}

## 房间内所有可用的瓦片坐标列表（用于随机生成位置）
var tiles: Array[Vector2i]
## 房间是否已被清除（敌人全部消灭）
var is_cleared: bool

func _ready() -> void:
	close_all_walls()  # 初始化时关闭所有墙壁
	register_tiles()   # 注册所有可用的地面瓦片坐标

## 注册地面瓦片坐标，用于后续随机获取空闲生成位置
func register_tiles() -> void:
	for tile in tile_data.get_used_cells():
		tiles.append(tile)

## 将房间设置为商店模式：在物品位置随机生成商店物品
func setup_room_as_shop(data: LevelData) -> void:
	if data.store_data.is_empty():
		return
	
	for item_pos: Marker2D in item_positions:
		var item_data: ItemData = data.get_random_store_item()
		var item_instance: StoreItem = Global.STORE_ITEM_SCENE.instantiate()
		add_child(item_instance)
		item_instance.global_position = item_pos.global_position
		item_instance.setup(item_data)

## 将房间设置为传送门模式：在传送点位置生成传送门
func setup_room_as_portal() -> void:
	var portal = Global.PORTAL_SCENE.instantiate() as Node2D
	add_child(portal)
	portal.global_position = portal_pos.global_position

## 从已注册的地面瓦片中随机返回一个本地坐标（用于生成敌人/宝箱）
func get_free_spawn_position() -> Vector2:
	var tile_cood: Vector2i = tiles.pick_random()
	return tile_data.map_to_local(tile_cood)

## 在房间内随机位置生成道具/障碍物
func create_props(data: LevelData) -> void:
	for i in data.max_props_per_room:
		var tile_coord: Vector2i = tiles.pick_random()
		var tile_pos: Vector2 = tile_data.map_to_local(tile_coord)
		var random_prop: PackedScene = data.props.pick_random()
		var instance: Area2D = random_prop.instantiate()
		instance.position = tile_pos
		add_child(instance)

## 锁定房间：启用所有方向的门（阻挡玩家离开）
## 注意：只对原本未开启的墙壁方向启用门
func lock_room() -> void:
	for direction in clear_door_nodes:
		var wall_door = room_walls[direction]
		var clear_door = clear_door_nodes[direction]
		
		# 如果该方向的墙壁未打开（即没有相邻房间），则启用门
		if wall_door and not wall_door.enabled:
			clear_door.enabled = true

## 解锁房间：禁用所有方向的门（允许通行）
func unlock_room() -> void:
	for direction in clear_door_nodes:
		clear_door_nodes[direction].enabled = false

## 打开指定方向的墙壁（允许通行到相邻房间）
func open_wall(direction: Vector2i) -> void:
	if room_walls.has(direction):
		room_walls[direction].enabled = false

## 关闭所有方向的墙壁（完全封闭房间）
func close_all_walls() -> void:
	for key in room_walls:
		room_walls[key].enabled = true


## 玩家进入房间检测区域时发射事件，通知竞技场
func _on_player_detector_body_entered(body: Node2D) -> void:
	EventBus.on_player_room_entered.emit(self)
