extends Area2D
class_name PickupItem

var item_id: String

func setup(id: String, texture: Texture2D) -> void:
	item_id = id
	$Sprite.texture = texture

func _on_body_entered(body: Node2D) -> void:
	if not body is Player:
		return
	match item_id:
		"pierce":
			PlayerStats.add_pierce(1)
		"bounce":
			PlayerStats.add_bounce(2)
		"split":
			pass
	await _show_notification()
	queue_free()

func _show_notification() -> void:
	var label = Label.new()
	label.text = "获得: " + item_id
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_font_size_override("font_size", 24)
	label.position = Vector2(160, 80)
	var layer = CanvasLayer.new()
	layer.add_child(label)
	get_tree().current_scene.add_child(layer)
	await get_tree().create_timer(1.0).timeout
	if is_instance_valid(layer):
		layer.queue_free()
