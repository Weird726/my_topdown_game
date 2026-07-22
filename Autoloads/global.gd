# =============================================================================
# 全局游戏管理器 (Global)
# =============================================================================
# 作为自动加载的单例节点，负责：
# 1. 管理游戏全局状态（设置、金币、玩家/武器选择）
# 2. 提供常用场景的预加载常量，避免重复加载
# 3. 提供通用工厂方法（创建爆炸、伤害文字、死亡粒子等效果）
# 4. 管理游戏存档的保存与加载（JSON 格式）
# =============================================================================
extends Node

## 存档文件路径，使用 user:// 协议存储于用户数据目录
var save_path = "user://save.json"

# -----------------------------------------------------------------------------
# 预加载场景/资源常量（使用 uid 引用，确保资源移动后仍可访问）
# -----------------------------------------------------------------------------
const EXPLOSION_EFFECT_SCENE = preload("uid://de5fn8myqnhth")   ## 爆炸特效场景
const DAMAGE_TEXT_SCENE = preload("uid://dx2y1t3ybnnp8")      ## 伤害数字文本场景
const SPAWN_MARKER_SCENE = preload("uid://cplnhi3w25hqa")     ## 敌人出生点标记场景
const DEAD_PARTICLE_SCENE = preload("uid://brr2ffdjqocv4")    ## 死亡粒子特效场景
const HIT_MATERIAL = preload("uid://dje3ga7poc2uf")           ## 受击闪白着色器材质
const BLOOD_EFFECT_SCENE = preload("uid://4rt8t5720p8a")      ## 血迹特效场景
const CHEST_SCENE = preload("uid://cr53er6wld5fj")            ## 宝箱场景
const STORE_ITEM_SCENE = preload("uid://c6q8grt1l13lf")       ## 商店物品场景
const PORTAL_SCENE = preload("uid://biee6vh3dp72d")           ## 传送门场景

## 游戏设置字典，存储音乐/音效/全屏开关状态
var settings: Dictionary = {
	"music": true,
	"sfx": true,
	"fullscreen": false
}

## 所有可选玩家角色，键为名称，值为对应的 PackedScene
var all_players: Dictionary[String, PackedScene] = {
	"Bunny": preload("uid://dw5xg6h5cfeub"),
	"Dog": preload("uid://cu5r7griwxfg"),
	"Mouse": preload("uid://d3g4yk0tis48"),
	"Cat": preload("uid://xi5j10xuy08i")
}

## 所有可选武器，键为名称，值为对应的 PackedScene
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

## 当前场景中玩家实例的引用，用于敌人 AI 追踪等
var player_ref: Player
## 玩家在角色选择界面选中的角色数据
var selected_player: PlayerData
## 玩家在武器选择界面选中的武器数据
var selected_weapon: WeaponData
## 玩家当前持有的金币数量
var coins: float = 50

func _ready() -> void:
	load_data()

## 根据当前选中的角色数据，返回对应的玩家 PackedScene
func get_player() -> PackedScene:
	if not selected_player: return null
	return all_players.get(selected_player.id)

## 根据当前选中的武器数据，返回对应的武器 PackedScene
func get_weapon() -> PackedScene:
	if not selected_weapon: return null
	return all_weapons.get(selected_weapon.weapon_name)

## 在指定位置创建爆炸特效，并添加到场景树根节点
func create_explosion(pos: Vector2) -> void:
	var explosion: Node2D = EXPLOSION_EFFECT_SCENE.instantiate()
	explosion.global_position = pos
	get_tree().root.add_child(explosion)

## 在指定位置创建伤害数字文本和血迹特效
## 伤害文字会随机偏移中心点 20 像素，避免重叠
func create_damage_text(value: float, pos: Vector2) -> void:
	var damage: DamageText = DAMAGE_TEXT_SCENE.instantiate()
	get_parent().add_child(damage)
	var random_pos = randf_range(0, TAU)
	damage.global_position = pos + Vector2.RIGHT.rotated(random_pos) * 20
	damage.setup(value)
	var blood = BLOOD_EFFECT_SCENE.instantiate()
	get_parent().add_child(blood)
	blood.global_position = pos

## 在指定位置创建死亡粒子特效，使用给定纹理作为粒子贴图
func create_dead_particle(texture: Texture2D, pos: Vector2) -> void:
	var particle = DEAD_PARTICLE_SCENE.instantiate() as GPUParticles2D
	get_tree().root.add_child(particle)
	particle.global_position = pos
	particle.texture = texture
	particle.emitting = true

## 将当前设置保存为 JSON 文件到用户目录
func save_data() -> void:
	var save = settings.duplicate()
	
	var file = FileAccess.open(save_path, FileAccess.WRITE)
	var json_string = JSON.stringify(save)
	file.store_string(json_string)
	file.close()

## 从用户目录加载 JSON 存档文件，恢复设置数据
## 若存档文件不存在则静默返回，保留默认设置
func load_data() -> void:
	if not FileAccess.file_exists(save_path):
		return
	
	var file = FileAccess.open(save_path, FileAccess.READ)
	var json = file.get_as_text()
	var data = JSON.parse_string(json)
	file.close()
	
	settings = data


## 触发屏幕震动：随机偏移 Camera2D.offset，强度随时间衰减
func trigger_shake(intensity: float = 4.0, duration: float = 0.2) -> void:
	if not player_ref: return
	var camera: Camera2D = player_ref.get_node("Camera2D")
	if not camera: return
	
	var tween = create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(_apply_shake.bind(camera, intensity), 1.0, 0.0, duration)
	tween.tween_callback(_reset_shake.bind(camera))


## Tween 每帧回调：计算随机偏移 × 衰减因子
func _apply_shake(f: float, camera: Camera2D, intensity: float) -> void:
	camera.offset = Vector2(
		randf_range(-intensity, intensity) * f,
		randf_range(-intensity, intensity) * f
	)


## Tween 结束回调：恢复镜头位置
func _reset_shake(camera: Camera2D) -> void:
	camera.offset = Vector2.ZERO


## 触发顿帧（Hitstop）：暂停 Engine.time_scale 几帧后恢复
func trigger_hitstop(duration: float = 0.05) -> void:
	Engine.time_scale = 0.0
	var start := Time.get_ticks_usec()
	while Time.get_ticks_usec() - start < duration * 1_000_000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
