extends Resource
class_name GameFeelData

@export var shake_intensity: float = 4.0
@export var shake_duration: float = 0.2
@export var hitstop_duration: float = 0.05
@export var flash_duration: float = 0.15
@export var dash_speed: float = 600.0
@export var dash_duration: float = 0.15
## 冲刺落地后的射击硬直时间（秒），期间不可射击但可移动
@export var dash_recovery: float = 0.1
## 翻滚冷却时间（秒），期间不可再次翻滚，防止连滚加速
@export var dash_cooldown: float = 0.3
@export var knockback_force: float = 300.0
@export var knockback_friction: float = 600.0
## 准星吸附半径（像素），鼠标距离敌人 ≤ 此值时触发吸附
@export var snap_radius: float = 0.0
## 准星吸附强度（0~1），0=无吸附，1=完全锁定敌人
@export var snap_strength: float = 0.0
