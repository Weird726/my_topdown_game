# Game Feel 手感系统设计

## 设计目标

以极低成本大幅提升打击感。三个核心效果的数据驱动参数均可通过 .tres 文件在 Inspector 中实时微调，无需改代码。

## 三个核心效果

### 1. 相机震动（Screen Shake）

**原理**：修改 `Camera2D.offset` 属性，用 Tween 做随机偏移 + 衰减动画。

**触发时机**：
- 玩家受伤时
- 子弹命中敌人时
- 爆炸/范围攻击时

**实现方式**：
- 在 Global 或新建 GameFeel Autoload 中统一管理
- `trigger_shake(intensity)` 接口，各处调用
- 使用 Tween 的 `tween_method` 从 1→0 衰减

```gdscript
# 伪代码
func trigger_shake(intensity := 4.0, duration := 0.2):
    var camera = player.get_node("Camera2D")
    var tween = create_tween()
    tween.tween_method(func(f): camera.offset = Vector2(
        randf_range(-intensity, -intensity) * f,
        randf_range(-intensity, -intensity) * f
    ), 1.0, 0.0, duration)
    tween.tween_callback(func(): camera.offset = Vector2.ZERO)
```

### 2. 顿帧 / 击中停顿（Hitstop）

**原理**：击中瞬间将 `Engine.time_scale` 设为 0（或极低），持续几帧后恢复。

**触发时机**：
- 子弹击中敌人时
- 近战武器命中时

**实现方式**：
- `trigger_hitstop(duration := 0.05)` 接口
- `Engine.time_scale = 0.0` → Timer 等待 → `Engine.time_scale = 1.0`
- 注意：Timer 不受 time_scale 影响，所以用 `process_mode = ALWAYS` 的 Timer 或直接用 `SceneTreeTimer` 加 `process_mode = ALWAYS`

### 3. 受击闪白（Hit Flash）

**现状**：你已经在 `enemy.gd` 中用 `HIT_MATERIAL` + Timer 实现了，效果 OK。
**改进**：可以提取到 `HealthComponent` 中作为通用逻辑，或保持现状（代码量不大，重复也没问题）。

## 涉及文件

| 文件 | 改动 |
|:---|:---|
| `Autoloads/global.gd`（或新建 `game_feel.gd`） | 添加 shake/hitstop 函数 |
| `Scenes/Player/player.gd` | 受伤时触发 shake |
| `Scenes/Bullets/bullet_pistol.gd` | 命中时触发 hitstop + shake |
| `Scenes/Enemy/enemy.gd` | 受伤时触发 shake |

## 推荐的实现位置

两套方案：

**方案 A：直接放在 Global 中**
- 优点：已有的 Autoload，不用新建
- 缺点：Global 又变大了一点（但 ~50 行代码，能接受）

**方案 B：新建 GameFeel Autoload**
- 优点：职责分离清晰
- 缺点：多一个 Autoload

建议用方案 A，Global 目前 122 行，加 50 行不超载。如果以后 GameFeel 膨胀到 100+ 行再拆。

## 参数调优参考

| 参数 | 推荐值 | 说明 |
|:---|:---:|:---|
| 受击震动强度 | 3~5 | 普通子弹命中 |
| 爆炸震动强度 | 8~12 | 爆炸/范围攻击 |
| 顿帧时长 | 0.03~0.08 | 太长影响手感，太短没感觉 |
| Boss 受击顿帧 | 0.1~0.15 | Boss 战可以更长一些 |
