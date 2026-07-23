# =============================================================================
# 玩家角色数据资源类 (PlayerData)
# =============================================================================
# 作为 Resource 子类，定义可选玩家角色的基础属性。
# 每个角色对应一个 .tres 资源文件，在角色选择界面展示。
# =============================================================================
extends Resource
class_name PlayerData

## 角色图标，用于角色选择卡片显示
@export var icon: Texture2D
## 角色唯一标识符，用于在 Global.all_players 中查找对应场景
@export var id: String
## 角色最大生命值
@export var max_hp := 5.0
## 角色移动速度（像素/秒）
@export var move_speed := 200.0
## 角色最大法力值（同时也是法力恢复上限）
@export var magic := 1.0
## 角色初始携带的武器列表（武器切换的槽位来源）
@export var weapons: Array[WeaponData]
