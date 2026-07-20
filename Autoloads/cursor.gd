# =============================================================================
# 自定义光标控制器
# =============================================================================
# 作为自动加载(Autoload)的单例节点，负责隐藏系统默认鼠标光标，
# 并用自定义 Sprite2D 跟随鼠标位置，实现游戏内自定义光标效果。
# =============================================================================
extends CanvasLayer

## 自定义光标精灵，用于替代系统默认鼠标指针
@onready var sprite: Sprite2D = $Sprite

func _ready() -> void:
	# 隐藏系统默认鼠标光标，改用自定义精灵渲染
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)

func _process(delta: float) -> void:
	# 每帧将精灵位置同步到当前鼠标坐标，实现光标跟随
	sprite.position = get_viewport().get_mouse_position()
