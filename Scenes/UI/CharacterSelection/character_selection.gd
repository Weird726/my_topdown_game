# =============================================================================
# 角色选择界面 (CharacterSelection)
# =============================================================================
# 玩家在此界面选择角色和武器，确认后进入竞技场关卡。
# 动态加载角色卡片和武器卡片，支持点击选择和悬停音效。
# =============================================================================
extends Control
class_name CharacterSelection

## 角色卡片场景
const PLAYER_CARD_SCENE = preload("uid://b6evivgdww0uc")
## 武器卡片场景
const WEAPON_CARD_SCENE = preload("uid://dh82vdgo1scgv")

## 角色选择界面专用光标贴图
@export var selection_cursor: Texture2D
## 可选角色数据列表
@export var players: Array[PlayerData]
## 可选武器数据列表
@export var weapons: Array[WeaponData]

@onready var player_container: HBoxContainer = $PlayerContainer  ## 角色卡片容器
@onready var weapon_container: HBoxContainer = $WeaponContainer  ## 武器卡片容器
@onready var ui_sound: AudioStreamPlayer = $UISound              ## UI 点击音效
@onready var hover_sound: AudioStreamPlayer = $HoverSound        ## 悬停音效

func _ready() -> void:
	# 切换为选择界面专用光标
	Cursor.sprite.texture = selection_cursor
	# 加载角色和武器卡片
	load_selection_items()

## 加载角色和武器卡片到容器中
## 先清理旧卡片，然后根据数据列表动态创建新卡片
func load_selection_items() -> void:
	for node in player_container.get_children():
		node.queue_free()
	for node in weapon_container.get_children():
		node.queue_free()
	
	# 创建角色卡片
	for data: PlayerData in players:
		var card: PlayerCard = PLAYER_CARD_SCENE.instantiate()
		card.pressed.connect(_on_player_card_pressed.bind(data, card))
		player_container.add_child(card)
		card.set_data(data)
	
	# 创建武器卡片
	for data: WeaponData in weapons:
		var card: WeaponCard = WEAPON_CARD_SCENE.instantiate()
		card.pressed.connect(_on_weapon_card_pressed.bind(data, card))
		weapon_container.add_child(card)
		card.set_data(data)

## “开始”按钮回调：确认选择后转场到竞技场
## 必须同时选择了角色和武器才能开始
func _on_play_button_pressed() -> void:
	# 角色或武器未选择时禁止开始
	if not Global.selected_player or not Global.selected_weapon:
		return
	
	ui_sound.play()
	Transition.transition_to("res://Scenes/Arena/arena.tscn")

## “返回”按钮回调：返回主菜单
func _on_back_button_pressed() -> void:
	ui_sound.play()
	Transition.transition_to("res://Scenes/UI/main_menu.tscn")

## 角色卡片点击回调：选中该角色并显示选择标记
func _on_player_card_pressed(data: PlayerData, selected_card: PlayerCard) -> void:
	ui_sound.play()
	Global.selected_player = data
	# 隐藏所有卡片的选择标记，只显示当前选中的
	for card: PlayerCard in player_container.get_children():
		card.selector.hide()
	selected_card.selector.show()

## 武器卡片点击回调：选中该武器并显示选择标记
func _on_weapon_card_pressed(data: WeaponData, selected_card: WeaponCard) -> void:
	ui_sound.play()
	Global.selected_weapon = data
	# 隐藏所有卡片的选择标记，只显示当前选中的
	for card: WeaponCard in weapon_container.get_children():
		card.selector.hide()
	selected_card.selector.show()


## “开始”按钮悬停回调：播放悬停音效
func _on_play_button_mouse_entered() -> void:
	hover_sound.play()


## “返回”按钮悬停回调：播放悬停音效
func _on_back_button_mouse_entered() -> void:
	hover_sound.play()
