extends Node

var save_path = "user://save.json"

const EXPLOSION_EFFECT_SCENE = preload("uid://de5fn8myqnhth")
const DAMAGE_TEXT_SCENE = preload("uid://dx2y1t3ybnnp8")
const SPAWN_MARKER_SCENE = preload("uid://cplnhi3w25hqa")
const DEAD_PARTICLE_SCENE = preload("uid://brr2ffdjqocv4")
const HIT_MATERIAL = preload("uid://dje3ga7poc2uf")
const BLOOD_EFFECT_SCENE = preload("uid://4rt8t5720p8a")
const CHEST_SCENE = preload("uid://cr53er6wld5fj")
const STORE_ITEM_SCENE = preload("uid://c6q8grt1l13lf")
const PORTAL_SCENE = preload("uid://biee6vh3dp72d")

var settings: Dictionary = {
	"music": true,
	"sfx": true,
	"fullscreen": false
}

var all_players: Dictionary[String, PackedScene] = {
	"Bunny": preload("uid://dw5xg6h5cfeub"),
	"Dog": preload("uid://cu5r7griwxfg"),
	"Mouse": preload("uid://d3g4yk0tis48"),
	"Cat": preload("uid://xi5j10xuy08i")
}

var all_weapons: Dictionary[String, PackedScene] = {
	"AK47": preload("uid://b57ofsjt2bcv8"),
	"Mac 10": preload("uid://b3x42b5kpfv8w"),
	"MP5": preload("uid://57rudljikn4f"),
	"Pistol": preload("uid://bux4bdp1n2ald"),
	"Shotgun": preload("uid://8cdkygegc0cs"),
	"Sniper": preload("uid://bce8k4oda5gdl"),
	"Uzi": preload("uid://whud5qdx03sa"),
	"Sword": preload("uid://bptp81qu62lry"),
	"Axe": preload("uid://b21rtqah8vvd")
}

var player_ref: Player
var selected_player: PlayerData
var selected_weapon: WeaponData
var coins: float = 50

func _ready() -> void:
	load_data()

func get_player() -> PackedScene:
	return all_players[selected_player.id]

func get_weapon() -> PackedScene:
	return all_weapons[selected_weapon.weapon_name]

func create_explosion(pos: Vector2) -> void:
	var explosion: Node2D = EXPLOSION_EFFECT_SCENE.instantiate()
	explosion.global_position = pos
	get_tree().root.add_child(explosion)

func create_damage_text(value: float, pos: Vector2) -> void:
	var damage: DamageText = DAMAGE_TEXT_SCENE.instantiate()
	get_parent().add_child(damage)
	var random_pos = randf_range(0, TAU)
	damage.global_position = pos + Vector2.RIGHT.rotated(random_pos) * 20
	damage.setup(value)
	var blood = BLOOD_EFFECT_SCENE.instantiate()
	get_parent().add_child(blood)
	blood.global_position = pos

func create_dead_particle(texture: Texture2D, pos: Vector2) -> void:
	var particle = DEAD_PARTICLE_SCENE.instantiate() as GPUParticles2D
	get_tree().root.add_child(particle)
	particle.global_position = pos
	particle.texture = texture
	particle.emitting = true

func save_data() -> void:
	var save = settings.duplicate()
	
	var file = FileAccess.open(save_path, FileAccess.WRITE)
	var json_string = JSON.stringify(save)
	file.store_string(json_string)
	file.close()

func load_data() -> void:
	if not FileAccess.file_exists(save_path):
		return
	
	var file = FileAccess.open(save_path, FileAccess.READ)
	var json = file.get_as_text()
	var data = JSON.parse_string(json)
	file.close()
	
	settings = data
