# =============================================================================
# 宝箱 (Chest)
# =============================================================================
# 房间清除后生成的宝箱，玩家靠近后自动打开并掉落金币。
# 每个宝箱只能开启一次，开启后播放音效并生成多个金币实体。
# =============================================================================
extends StaticBody2D
class_name Chest

## 金币场景
const COIN_SCENE = preload("uid://daknbigrwj0yq")

## 宝箱掉落的金币数量
@export var coin_amount := 5

@onready var chest_close: Sprite2D = $ChestClose    ## 关闭状态的宝箱精灵
@onready var chest_open: Sprite2D = $ChestOpen      ## 打开状态的宝箱精灵
@onready var chest_sound: AudioStreamPlayer = $ChestSound  ## 开箱音效
@onready var drop_position: Marker2D = $DropPosition      ## 金币掉落位置标记

## 是否已被收集（防止重复开启）
var collected: bool

## 玩家进入检测区域时触发开箱
func _on_area_2d_body_entered(body: Node2D) -> void:
	if collected: return
	
	# 切换为打开状态
	chest_close.hide()
	chest_open.show()
	chest_sound.play()
	
	# 生成指定数量的金币，位置在掉落点附近随机分布
	for i in coin_amount:
		var coin = COIN_SCENE.instantiate() as Coin
		get_tree().root.call_deferred("add_child", coin)
		var pos = drop_position.global_position
		coin.global_position = Vector2(randf_range(pos.x - 30, pos.x + 30), pos.y)
	
	collected = true
