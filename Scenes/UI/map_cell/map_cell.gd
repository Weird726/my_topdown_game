# =============================================================================
# 小地图单元格 (MapCell)
# =============================================================================
# 小地图上的单个房间单元格，显示玩家是否在该位置。
# 由 MapController 动态创建和管理。
# =============================================================================
extends Control
class_name MapCell

@onready var player_icon: TextureRect = $PlayerIcon  ## 玩家位置图标

func _ready() -> void:
	set_player_active(false)  # 初始化时隐藏玩家图标

## 设置玩家是否在此单元格（高亮显示）
func set_player_active(value: bool) -> void:
	player_icon.visible = value
