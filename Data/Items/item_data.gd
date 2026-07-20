# =============================================================================
# 物品数据资源类 (ItemData)
# =============================================================================
# 作为 Resource 子类，定义游戏中商店可购买物品的数据结构。
# 每个物品实例对应一个 .tres 资源文件，包含图标、名称、效果值、价格等属性。
# =============================================================================
extends Resource
class_name ItemData

## 物品图标，用于 UI 显示
@export var icon: Texture2D
## 物品唯一标识符，用于逻辑判断（如 "Potion"、"Mana" 等）
@export var id: String
## 物品显示名称
@export var name: String
## 物品效果数值（如治疗量、法力加成、速度加成等）
@export var value: float
## 物品在商店中的购买价格（以金币为单位）
@export var price: float
## 物品稀有度，可选值：Common（普通）、Rare（稀有）、Epic（史诗）
@export_enum("Common", "Rare", "Epic") var rarity = "Common"
## 物品详细描述文本，用于商店中显示说明
@export_multiline var description: String
