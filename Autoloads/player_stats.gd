extends Node

## 穿透次数加成
var pierce_bonus: int = 0
## 弹射次数加成
var bounce_bonus: int = 0

const MAX_PIERCE := 5
const MAX_BOUNCE := 5

func reset() -> void:
	pierce_bonus = 0
	bounce_bonus = 0

func add_pierce(amount: int) -> void:
	pierce_bonus = clampi(pierce_bonus + amount, 0, MAX_PIERCE)

func add_bounce(amount: int) -> void:
	bounce_bonus = clampi(bounce_bonus + amount, 0, MAX_BOUNCE)
