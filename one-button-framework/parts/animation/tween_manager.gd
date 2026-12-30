extends Node2D
class_name ObgTweenManager

static var base_duration := Vector2(0.175, 0.35)
static var feedback_scene := preload("res://one-button-framework/parts/animation/feedback/feedback.tscn")

## A tween takes fixed seconds, or bounds to pick them from.
static func duration(d:Variant) -> float:
	return randf_range(d.x, d.y) if d is Vector2 else float(d)

static func force_completion(tw:Tween) -> void:
	tw.pause()
	tw.custom_step(100.0)

static func play_popup_tween(obj:Node, dur_bounds : Variant = base_duration) -> Tween:
	var cur_scale = obj.scale
	var tw := obj.get_tree().create_tween()
	var dur := duration(dur_bounds)
	tw.tween_property(obj, "scale", cur_scale*1.35, 0.33*dur)
	tw.tween_property(obj, "scale", cur_scale, 0.66*dur)
	return tw

static func play_appear_tween(obj:Node, dur_bounds : Variant = base_duration) -> Tween:
	obj.set_scale(Vector2.ZERO)
	var dur := duration(dur_bounds)
	var tw := obj.get_tree().create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)
	tw.tween_property(obj, "scale", Vector2.ONE, dur)
	return tw

static func play_disappear_tween(obj:Node, dur_bounds : Variant = base_duration) -> Tween:
	var dur := duration(dur_bounds)
	var tw := obj.get_tree().create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)
	tw.tween_property(obj, "scale", Vector2.ZERO, dur)
	return tw

static func play_shrink_tween(obj:Node, dur_bounds : Variant = base_duration) -> Tween:
	var dur := duration(dur_bounds)
	var tw := obj.get_tree().create_tween()
	var target_scale = Vector2.ZERO if (obj is Node2D) else Vector3.ZERO
	tw.tween_property(obj, "scale", target_scale, dur)
	return tw

static func play_fadein_tween(obj:Node, dur_bounds : Variant = base_duration) -> Tween:
	obj.modulate.a = 0.0
	var dur := duration(dur_bounds)
	var tw := obj.get_tree().create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(obj, "modulate:a", 1.0, dur)
	return tw 

static func play_fadeout_tween(obj:Node, dur_bounds : Variant = base_duration) -> Tween:
	obj.modulate.a = 1.0
	
	var dur := duration(dur_bounds)
	var tw := obj.get_tree().create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(obj, "modulate:a", 0.0, dur)
	return tw 

static func play_flash_tween(obj:Node, dur_bounds : Variant = base_duration, intensity := 1.5) -> Tween:
	var dur := duration(dur_bounds)
	var tw := obj.get_tree().create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(obj, "modulate", Color.WHITE*intensity, 0.5*dur)
	tw.tween_property(obj, "modulate", Color.WHITE, 0.5*dur)
	return tw 

static func play_rotate_tween(obj:Node, dur_bounds : Variant = base_duration, direction := 1) -> Tween:
	var dur := duration(dur_bounds)
	var tw := obj.get_tree().create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var target_rotation = obj.rotation
	if obj is Node3D: target_rotation.z += direction * 2 * PI
	else: target_rotation += direction * 2 * PI
	tw.tween_property(obj, "rotation", target_rotation, dur)
	return tw

static func give_feedback(container:Node2D, pos := Vector2.ZERO, txt:String = "", tex:Texture2D = null, scl := Vector2.ONE) -> ObgFeedbackSystem:
	var fb : ObgFeedbackSystem = feedback_scene.instantiate()
	container.add_child(fb)
	fb.set_position(pos)
	fb.set_size(scl)
	if tex: fb.set_sprite(tex)
	if txt: fb.set_text(txt)
	return fb
