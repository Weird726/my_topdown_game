extends StaticBody2D
class_name Chest

const COIN_SCENE = preload("uid://daknbigrwj0yq")

@export var coin_amount := 5

@onready var chest_close: Sprite2D = $ChestClose
@onready var chest_open: Sprite2D = $ChestOpen
@onready var chest_sound: AudioStreamPlayer = $ChestSound
@onready var drop_position: Marker2D = $DropPosition

var collected: bool

func _on_area_2d_body_entered(body: Node2D) -> void:
	if collected: return
	
	chest_close.hide()
	chest_open.show()
	chest_sound.play()
	
	for i in coin_amount:
		var coin = COIN_SCENE.instantiate() as Coin
		get_tree().root.call_deferred("add_child", coin)
		var pos = drop_position.global_position
		coin.global_position = Vector2(randf_range(pos.x - 30, pos.x + 30), pos.y)
	
	collected = true
