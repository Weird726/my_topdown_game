# =============================================================================
# 小地图控制器 (MapController)
# =============================================================================
# 管理 UI 小地图的显示，根据玩家进入的房间动态创建地图单元格。
# 每个房间对应一个 MapCell 节点，玩家当前房间会高亮显示。
# =============================================================================
extends Control
class_name MapController

## 地图单元格场景
const MAP_CELL_SCENE = preload("uid://dcouocll0e7dk")

## 已创建的地图单元格字典，键为相对坐标，值为 MapCell 实例
var minimap_cells: Dictionary[Vector2i, MapCell] = {}
## 玩家当前在小地图上的坐标（相对于起点）
var player_coord := Vector2i.MAX
## 单个地图单元格的尺寸
var cell_size: Vector2

## 玩家进入新房间时调用，更新小地图显示
## 参数 new_room_coord: 新房间的相对坐标（相对于起点）
func update_on_room_entered(new_room_coord: Vector2i) -> void:
	if new_room_coord == player_coord:
		return
	
	# 取消旧位置的玩家标记
	if minimap_cells.has(player_coord):
		minimap_cells[player_coord].set_player_active(false)
	
	# 获取或创建新位置的地图单元格
	var new_cell: MapCell
	if minimap_cells.has(new_room_coord):
		new_cell = minimap_cells[new_room_coord]
	else:
		new_cell = create_map_cell(new_room_coord)
	
	# 更新玩家位置并高亮新单元格
	player_coord = new_room_coord
	new_cell.set_player_active(true)

## 在指定坐标创建新的地图单元格并定位
## 返回: 新创建的 MapCell 实例
func create_map_cell(coord: Vector2i) -> MapCell:
	var new_cell: MapCell = MAP_CELL_SCENE.instantiate()
	
	minimap_cells[coord] = new_cell
	add_child(new_cell)
	
	# 首次创建时记录单元格尺寸
	if cell_size == Vector2.ZERO:
		cell_size = new_cell.size
	
	# 计算单元格在小地图容器中的位置（居中布局）
	var relative_pos = Vector2(coord.x * cell_size.x, coord.y * cell_size.y)
	new_cell.position = (size / 2.0) + relative_pos - (cell_size / 2.0)
	return new_cell

## 重置小地图，清理所有单元格和状态
func reset() -> void:
	for cell: MapCell in minimap_cells.values():
		cell.queue_free()
	
	minimap_cells.clear()
	player_coord = Vector2i.MAX
	cell_size = Vector2.ZERO
