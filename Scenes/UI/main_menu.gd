# =============================================================================
# 主菜单 (MainMenu)
# =============================================================================
# 游戏主菜单界面，提供开始游戏、设置、退出等功能。
# 设置项包括音乐/音效开关和全屏/窗口切换，修改后保存到存档。
# =============================================================================
extends Control
class_name MainMenu

## 主菜单专用光标贴图
@export var menu_cursor: Texture2D

@onready var main_buttons: Control = $MainButtons        ## 主按钮容器（开始/设置/退出）
@onready var settings_buttons: Control = $SettingsButtons  ## 设置按钮容器
@onready var ui_sound: AudioStreamPlayer = $UISound      ## 按钮点击音效
@onready var music_label: Label = %MusicLabel            ## 音乐开关状态标签
@onready var sfx_label: Label = %SFXLabel                ## 音效开关状态标签
@onready var window_label: Label = %WindowLabel          ## 窗口模式状态标签
@onready var hover_sound: AudioStreamPlayer = $HoverSound  ## 按钮悬停音效

func _ready() -> void:
	# 切换为主菜单专用光标
	Cursor.sprite.texture = menu_cursor
	# 从存档恢复设置并更新 UI 显示
	update_audio_bus("Music", music_label, Global.settings.music)
	update_audio_bus("SFX", sfx_label, Global.settings.sfx)
	update_fullscreen(Global.settings.fullscreen)

## 更新音频总线静音状态和标签显示
func update_audio_bus(bus_name: String, label: Label, is_on: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(bus_name), not is_on)
	label.text = "%s: %s" % [bus_name, "ON" if is_on else "OFF"]

## 更新窗口模式（全屏/窗口）并刷新标签显示
func update_fullscreen(is_on: bool) -> void:
	var mode = DisplayServer.WINDOW_MODE_FULLSCREEN if is_on else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)
	window_label.text = "FULLSCREEN" if is_on else "WINDOWED"

## “开始游戏”按钮回调：播放音效并转场到角色选择界面
func _on_play_button_pressed() -> void:
	ui_sound.play()
	Transition.transition_to("res://Scenes/UI/CharacterSelection/character_selection.tscn")


## “设置”按钮回调：播放音效并动画展开设置面板
func _on_settings_button_pressed() -> void:
	ui_sound.play()
	var tween := create_tween()
	tween.tween_property(main_buttons, "global_position:y", 350, 0.2)    # 主按钮下移
	tween.tween_interval(0.1)
	tween.tween_property(settings_buttons, "global_position:x", 145, 0.3)  # 设置按钮滑入

## “退出”按钮回调：保存设置并退出游戏
func _on_quit_button_pressed() -> void:
	ui_sound.play()
	Global.save_data()
	get_tree().quit()


## 音乐开关按钮回调：切换音乐开关状态
func _on_music_button_pressed() -> void:
	ui_sound.play()
	Global.settings.music = not Global.settings.music
	update_audio_bus("Music", music_label, Global.settings.music)


## 音效开关按钮回调：切换音效开关状态
func _on_sfx_button_pressed() -> void:
	ui_sound.play()
	Global.settings.sfx = not Global.settings.sfx
	update_audio_bus("SFX", sfx_label, Global.settings.sfx)


## 窗口模式按钮回调：切换全屏/窗口模式
func _on_window_button_pressed() -> void:
	ui_sound.play()
	Global.settings.fullscreen = not Global.settings.fullscreen
	update_fullscreen(Global.settings.fullscreen)


## “返回”按钮回调：动画收起设置面板
func _on_back_button_pressed() -> void:
	ui_sound.play()
	var tween := create_tween()
	tween.tween_property(settings_buttons, "global_position:x", 558.0, 0.3)  # 设置按钮滑出
	tween.tween_interval(0.1)
	tween.tween_property(main_buttons, "global_position:y", 115, 0.2)        # 主按钮上移

## 按钮悬停回调：播放悬停音效
func _on_button_mouse_entered() -> void:
	hover_sound.play()

## 系统通知处理：窗口关闭时自动保存设置
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Global.save_data()
