extends Node2D
class_name Arena

@export var arena_cursor: Texture2D
@export var levels: Array[LevelData]

@onready var health_bar: TextureProgressBar = %HealthBar
@onready var mana_bar: TextureProgressBar = %ManaBar
@onready var map_controller: MapController = $UI/MapController
@onready var enemy_spawner: EnemySpawner = $EnemySpawner
@onready var total_coins: Label = %TotalCoins
@onready var coin_sound: AudioStreamPlayer = $CoinSound
@onready var dungeon: Node2D = $Dungeon
@onready var level_title: Label = $UI/LevelTitle

var grid: Dictionary[Vector2i, LevelRoom] = {}
var start_room_coord: Vector2i
var end_room_coord: Vector2i
var store_room_coord: Vector2i

var grid_cell_size: Vector2i

var player: Player
var current_room: LevelRoom

var current_level_index: int = 0
var current_sub_level: int = 1
var level_data: LevelData

func _ready() -> void:
	Cursor.sprite.texture = arena_cursor
	EventBus.on_player_health_updated.connect(_on_player_health_updated)
	EventBus.on_player_room_entered.connect(_on_player_room_entered)
	EventBus.on_room_cleared.connect(_on_room_cleared)
	EventBus.on_coin_picked.connect(_on_coin_picked)
	EventBus.on_portal_reached.connect(_on_portal_reached)

	level_data = levels[0]
	generate_dungeon()
	
	await get_tree().create_timer(0.5).timeout
	show_level_title()

func _process(_delta: float) -> void:
	total_coins.text = str(Global.coins)
	if is_instance_valid(Global.player_ref):
		mana_bar.value = Global.player_ref.current_mana / Global.player_ref.data.magic

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		current_room.unlock_room()
		current_room.is_cleared = true

func generate_dungeon() -> void:
	for child in dungeon.get_children():
		child.queue_free()
	
	await get_tree().process_frame
	
	if player:
		player.queue_free()
		Global.player_ref = null
	
	map_controller.reset()
	for child in map_controller.get_children():
		child.queue_free()
	
	grid_cell_size = Vector2i(
		level_data.room_size.x + level_data.corridor_size.x,
		level_data.room_size.y + level_data.corridor_size.y
	)

	generate_level_layout()
	select_special_rooms()
	create_rooms()
	create_corridors()
	load_game_selection()
	
	var first_room: LevelRoom = grid[Vector2i.ZERO]
	first_room.is_cleared = true

func generate_level_layout() -> void:
	grid.clear()
	
	print("Creating layout...")
	var current_coord := Vector2i.ZERO
	grid[current_coord] = null
	var directions := [Vector2i.UP, Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT]
	
	while grid.size() < level_data.num_rooms:
		if randf() > 0.5:
			current_coord = grid.keys().pick_random()
		
		var random_direction = directions.pick_random()
		var next_coord = current_coord + random_direction
		
		# If next_coord exists, find a new one
		var attempts = 0
		while grid.has(next_coord) and attempts < 10:
			random_direction = directions.pick_random()
			next_coord = current_coord + random_direction
			attempts += 1
		
		# If next_coord is valid, add to grid
		if not grid.has(next_coord):
			grid[next_coord] = null
	
	for key: Vector2i in grid.keys():
		print(key)

func create_rooms() -> void:
	print("Creating rooms...")
	for room_coord: Vector2i in grid.keys():
		var room_instance: LevelRoom = level_data.room_scene.instantiate()
		room_instance.position = room_coord * grid_cell_size
		dungeon.add_child(room_instance)
		room_instance.create_props(level_data)
		
		# Link each coord with a room instance
		grid[room_coord] = room_instance
		
		if room_coord == store_room_coord:
			room_instance.is_cleared = true
			room_instance.setup_room_as_shop(level_data)
		
		if room_coord == end_room_coord:
			room_instance.is_cleared = true
			room_instance.setup_room_as_portal()
		
		# Connect rooms using directions
		connect_rooms(room_coord, room_instance)

func create_corridors() -> void:
	print("Creating corridors....")
	for room_coord: Vector2i in grid.keys():
		var room_instance: LevelRoom = grid[room_coord]
		
		# Create right connection
		var right_neighbor = room_coord + Vector2i.RIGHT
		if grid.has(right_neighbor):
			var corridor: Node2D = level_data.h_corridor.instantiate()
			corridor.position = room_instance.position + Vector2(
				grid_cell_size.x / 2.0, 0)
			dungeon.add_child(corridor)
		
		# Create down connection
		var down_neighbor = room_coord + Vector2i.DOWN
		if grid.has(down_neighbor):
			var corridor: Node2D = level_data.v_corridor.instantiate()
			corridor.position = room_instance.position + Vector2(
				0, grid_cell_size.y / 2.0)
			dungeon.add_child(corridor)

func connect_rooms(room_coord: Vector2i, room_instance: LevelRoom) -> void:
	var directions := [Vector2i.UP, Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT]
	for direction in directions:
		var neighbor_coord = room_coord + direction
		if grid.has(neighbor_coord):
			room_instance.open_wall(direction)

func select_special_rooms() -> void:
	start_room_coord = Vector2i.ZERO
	end_room_coord = find_farthest_room()
	
	var candidate_coords = grid.keys()
	candidate_coords.erase(start_room_coord)
	candidate_coords.erase(end_room_coord)
	
	if not candidate_coords.is_empty():
		store_room_coord = candidate_coords.pick_random()
	else:
		store_room_coord = Vector2i.MAX
		print("No shop coord")

func show_level_title() -> void:
	level_title.text = "%d-%d" % [current_level_index + 1, current_sub_level]
	var tween := create_tween()
	level_title.self_modulate = Color(1.0, 1.0, 1.0, 0.0)
	tween.tween_property(level_title, "self_modulate", Color(1.0, 1.0, 1.0, 1.0), 1.0)
	tween.tween_interval(1.0)
	tween.tween_property(level_title, "self_modulate", Color(1.0, 1.0, 1.0, 0.0), 1.0)

func find_farthest_room() -> Vector2i:
	var farthest_room_coord := start_room_coord
	var max_dist := 0.0
	for room_coord: Vector2i in grid.keys():
		var dist = start_room_coord.distance_to(room_coord)
		if dist > max_dist:
			max_dist = dist
			farthest_room_coord = room_coord
	return farthest_room_coord

func load_game_selection() -> void:
	player = Global.get_player().instantiate()
	var first_room: LevelRoom = grid[Vector2i.ZERO]
	var spawn_pos: Marker2D = first_room.player_spawn_pos
	add_child(player)
	player.global_position = spawn_pos.global_position
	player.weapon_controller.equip_weapon(Global.selected_weapon)
	Global.player_ref = player

func find_coord_from_room(room: LevelRoom) -> Vector2i:
	for coord: Vector2i in grid:
		if grid[coord] == room:
			return coord
	return Vector2i.MAX

func _on_player_health_updated(current: float, max: float) -> void:
	health_bar.value = current / max

func _on_player_room_entered(room: LevelRoom) -> void:
	if room != current_room:
		current_room = room
	
		var absolute_coord = find_coord_from_room(room)
		var relative_coord = absolute_coord - start_room_coord
		map_controller.update_on_room_entered(relative_coord)
	
		if not room.is_cleared:
			room.lock_room()
			enemy_spawner.spawn_enemies(level_data, room)

func _on_room_cleared() -> void:
	current_room.unlock_room()
	current_room.is_cleared = true
	var tile_pos := current_room.get_free_spawn_position()
	var chest_pos := current_room.to_global(tile_pos)
	var chest_instance: Chest = Global.CHEST_SCENE.instantiate()
	dungeon.call_deferred("add_child", chest_instance)
	chest_instance.global_position = chest_pos

func _on_coin_picked() -> void:
	coin_sound.play()

func _on_portal_reached() -> void:
	await Transition.show_transition_in().finished
	
	if current_sub_level < level_data.num_sub_levels:
		current_sub_level += 1
		generate_dungeon()
	else:
		current_level_index += 1
		if current_level_index < levels.size():
			current_sub_level = 1
			level_data = levels[current_level_index]
			generate_dungeon()
		else:
			print("No more levels")
			Transition.transition_to("res://Scenes/UI/main_menu.tscn")
	
	await Transition.show_transition_out().finished
	show_level_title()
