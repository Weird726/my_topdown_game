# =============================================================================
# 关卡数据资源类 (LevelData)
# =============================================================================
# 作为 Resource 子类，定义单个关卡的生成参数和配置。
# 包含房间数量、尺寸、敌人配置、道具配置、商店物品概率等。
# 每个关卡对应一个 .tres 资源文件。
# =============================================================================
extends Resource
class_name LevelData

## 该关卡包含的子关卡数量（用于难度递进）
@export var num_sub_levels := 4
## 该关卡中房间总数
@export var num_rooms := 10
## 每个房间的尺寸（像素）
@export var room_size := Vector2i(384, 384)
## 房间场景，用于实例化每个房间节点
@export var room_scene: PackedScene
## 水平走廊场景，连接左右相邻房间
@export var h_corridor: PackedScene
## 垂直走廊场景，连接上下相邻房间
@export var v_corridor: PackedScene
## 走廊尺寸（像素）
@export var corridor_size := Vector2i(192, 175)
## 每个房间最少生成的敌人数量
@export var min_enemies_per_room := 5
## 每个房间最多生成的敌人数量
@export var max_enemies_per_room := 10
## 每个房间最多生成的道具（障碍物）数量
@export var max_props_per_room := 5
## 可选道具场景列表，房间生成时随机选取
@export var props: Array[PackedScene]
## 可选敌人场景列表，生成敌人时随机选取
@export var enemy_scenes: Array[PackedScene]
## Walker 类型敌人的可选武器池，生成时随机分配
@export var walker_weapons: Array[WeaponData]
## 商店物品配置列表，包含物品数据和出现概率权重
@export var store_data: Array[LevelStoreData]

## 根据权重随机从商店物品列表中抽取一个物品
## 返回: 随机选中的 ItemData 实例
func get_random_store_item() -> ItemData:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	
	# 收集所有物品的概率权重
	var weights: PackedFloat32Array = []
	for data in store_data:
		weights.append(data.item_prob)
	
	# 使用加权随机选择索引
	var index = rng.rand_weighted(weights)
	return store_data[index].item_data
