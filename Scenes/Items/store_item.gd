# =============================================================================
# 商店物品 (StoreItem)
# =============================================================================
# 商店房间中可购买的物品实体。
# 玩家靠近时显示描述面板，按确认键购买。
# 根据物品 ID 执行不同效果（治疗、加法力、加属性等）。
# =============================================================================
extends Area2D
class_name StoreItem

## 普通品质发光颜色
@export var common_glow: Color
## 稀有品质发光颜色
@export var rare_glow: Color
## 史诗品质发光颜色
@export var epic_glow: Color

@onready var sprite: Sprite2D = $Sprite                      ## 物品图标精灵
@onready var glow: Sprite2D = $Glow                          ## 品质发光效果精灵
@onready var price: RichTextLabel = $Price                   ## 价格标签
@onready var description_panel: DescriptionPanel = $DescriptionPanel  ## 物品描述面板

## 当前物品数据引用
var data: ItemData
## 玩家是否在可购买范围内
var can_buy_item: bool

## 初始化商店物品：设置图标、发光颜色、价格、描述
func setup(item_data: ItemData) -> void:
	data = item_data
	sprite.texture = data.icon
	glow.self_modulate = get_rarity_color()  # 根据稀有度设置发光颜色
	price.text = "[code][img=10]Sprites/coin.png[/img][/code] %s" % data.price
	description_panel.set_text(data.description)

## 购买物品：检查金币是否足够，根据物品 ID 执行对应效果
func buy_item() -> void:
	if not data: return
	if Global.coins < data.price: return
	print("=== 购买 %s（价格 %d）===" % [data.id, data.price])
	
	match data.id:
		"Potion":
			var hp = Global.player_ref.health_component.current_health
			var max_hp = Global.player_ref.health_component.max_health
			print("[商店] 当前血量 %.0f/%.0f" % [hp, max_hp])
			if hp >= max_hp:
				print("[商店] 血量已满，无法使用药水")
				return
			var old_hp = Global.player_ref.health_component.current_health
			Global.player_ref.health_component.heal(data.value)
			print("治疗: %d → %d（恢复 %d）" % [old_hp, Global.player_ref.health_component.current_health, data.value])
		"Mana":
			var old_mana = Global.player_ref.current_mana
			Global.player_ref.current_mana += data.value
			print("法力: %d → %d（+%d）" % [old_mana, Global.player_ref.current_mana, data.value])
		"ManaBoost":
			var old_magic = Global.player_ref.data.magic
			Global.player_ref.data.magic += data.value
			print("最大法力: %d → %d（+%d）" % [old_magic, Global.player_ref.data.magic, data.value])
		"SpeedBoost":
			var old_speed = Global.player_ref.data.move_speed
			Global.player_ref.data.move_speed += data.value
			print("移速: %d → %d（+%d）" % [old_speed, Global.player_ref.data.move_speed, data.value])
	
	Global.coins -= data.price
	print("金币: %d → %d" % [Global.coins + data.price, Global.coins])
	queue_free()

## 输入处理：玩家在可购买范围内按确认键时购买
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and can_buy_item:
		buy_item()

## 根据物品稀有度返回对应的发光颜色
func get_rarity_color() -> Color:
	match data.rarity:
		"Common":
			return common_glow
		"Rare":
			return rare_glow
		"Epic":
			return epic_glow
	return Color.WHITE

## 玩家进入检测区域：标记可购买、显示描述面板并播放弹跳动画
func _on_body_entered(body: Node2D) -> void:
	can_buy_item = true
	description_panel.show()
	# 使用阻尼振荡器动画让描述面板产生弹跳效果
	DampedOscillator.animate(description_panel, "scale", randf_range(400, 450), randf_range(5, 10), randf_range(10, 15), 0.5)
	DampedOscillator.animate(description_panel, "rotation_degrees", 300, 7.5, 15, randf_range(-20, 20) * 0.5)

## 玩家离开检测区域：取消购买状态、隐藏描述面板
func _on_body_exited(body: Node2D) -> void:
	can_buy_item = false
	description_panel.hide()
