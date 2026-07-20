# =============================================================================
# 场景转场效果管理器
# =============================================================================
# 作为自动加载的单例节点，控制场景切换时的着色器转场动画。
# 通过调节 ColorRect 上材质的 "progress" 参数实现淡入/淡出效果。
# =============================================================================
extends Node

## 全屏 ColorRect，用于渲染转场着色器效果
@onready var effect: ColorRect = %Effect

## 完整转场流程：淡出 -> 切换场景 -> 淡入
## 参数 scene_path: 目标场景的资源路径
func transition_to(scene_path: String) -> void:
	# 第一阶段：将 progress 从 0 渐变到 1，实现画面淡出
	var tween := create_tween()
	tween.tween_property(effect.material, "shader_parameter/progress", 1.0, 1.0)
	
	await tween.finished
	# 转场动画完成后切换场景
	get_tree().change_scene_to_file(scene_path)
	
	# 第二阶段：将 progress 从 1 渐变到 0，实现新场景淡入
	tween = create_tween()
	tween.tween_property(effect.material, "shader_parameter/progress", 0.0, 1.0)

## 仅显示淡出效果（progress 0 -> 1），返回 Tween 以便外部监听完成事件
func show_transition_in() -> Tween:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(effect.material, "shader_parameter/progress", 1.0, 1.0)
	return tween

## 仅显示淡入效果（progress 1 -> 0），返回 Tween 以便外部监听完成事件
func show_transition_out() -> Tween:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(effect.material, "shader_parameter/progress", 0.0, 1.0)
	return tween
