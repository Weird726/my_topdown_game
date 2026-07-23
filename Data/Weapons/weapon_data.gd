# =============================================================================
# 武器数据资源类 (WeaponData)
# =============================================================================
# 作为 Resource 子类，定义游戏中武器的属性数据。
# 每个武器对应一个 .tres 资源文件，在武器选择界面展示。
# 包含伤害、冷却、法力消耗、弹道速度、散射范围等参数。
# =============================================================================
extends Resource
class_name WeaponData

## 武器名称，用于在 Global.all_weapons 中查找对应场景
@export var weapon_name: String
## 武器图标，用于 UI 显示
@export var icon: Texture2D
## 武器单次攻击造成的伤害值
@export var damage: float
## 武器攻击冷却时间（秒）
@export var cooldown: float
## 每次攻击消耗的法力值
@export var mana_cost: float
## 子弹散射角度范围（度），数值越大弹道越分散
@export var spread: float
## 子弹飞行速度（像素/秒）
@export var bullet_speed: float
## 子弹磁吸角度（度），0=关闭。发射时若瞄准方向 ±角度内有敌人，子弹会轻微修正方向
@export var magnetism_angle := 0.0
## 每次射击发射的子弹数量（散弹/连射用）
@export var projectiles_count: int = 1
## 子弹场景，用于实例化发射的子弹节点
@export var bullet_scene: PackedScene
## 武器详细描述文本
@export_multiline var description: String
## 最大弹药数（-1 = 无限弹药）
@export var max_ammo := -1
## 当前弹药数（仅 max_ammo > 0 时有效）
var current_ammo: int
## 子弹穿透次数（0=不穿透，1=穿1个敌人后消失，-1=无限穿透）
@export var pierce_count: int = 0
