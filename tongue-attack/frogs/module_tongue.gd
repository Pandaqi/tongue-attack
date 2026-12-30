extends Node2D
class_name ModuleTongue

@export var entity : Frog
@export var debug := false

var can_stick_to_collectibles := OneButton.config.tongue_can_stick_to_collectibles and OneButton.config.tongue_can_get_stuck
var gets_stuck_at_max_extension := OneButton.config.tongue_stuck_at_max_extension and OneButton.config.tongue_can_get_stuck
var can_stick_to_other_tongues := OneButton.config.tongue_can_stick_to_other_tongue and OneButton.config.tongue_can_get_stuck

@export var tongue_tip : Node2D
@export var tongue_tip_area : Area2D
@export var tongue_tip_area_offset := Vector2(32.0, -36.0)
@export var tongue_tip_col_shape : CollisionShape2D

# @NOTE: never make the end 0 as then damping will never make it reach start/end pos
@export var speed_bounds := Vector2(3600.0, 1000.0)
@export var direction := Vector2.RIGHT
@export var offset := Vector2(41.0, -66.0)

@export var module_collect : ModuleCollect

@export var audio_tongue : AudioStreamPlayer2D
@export var audio_stuck : AudioStreamPlayer2D

var max_distance := 0.0
var start_pos := Vector2.ZERO
var state := ObgState.NONE
var object_stuck_to : Collectible

enum ObgState
{
	NONE,
	IDLE,
	EXTENDING,
	STUCK,
	RETRACTING
}

signal state_changed(s:ObgState)
signal fully_retracted()
signal fully_extended()
signal tongue_changed(p1:Vector2, p2:Vector2)

func _ready() -> void:
	set_state(ObgState.IDLE)
	tongue_tip_area.body_entered.connect(_on_body_entered)
	tongue_tip_area.area_entered.connect(_on_area_entered)

func set_facing_direction(dir:Vector2) -> void:
	direction = dir
	var x_offset := offset.x if direction.x > 0 else -offset.x
	tongue_tip.set_position(Vector2(x_offset, offset.y))
	start_pos = tongue_tip.position

func _physics_process(dt:float) -> void:
	move(dt)

func is_moving() -> bool:
	return [ObgState.EXTENDING, ObgState.RETRACTING].has(state)

func get_tongue_length() -> float:
	return tongue_tip.position.distance_to(start_pos)

func get_signed_direction() -> int:
	return 1 if state == ObgState.EXTENDING else -1

# We start fast, then slow down over time
func get_speed() -> float:
	var factor := get_tongue_length() / max_distance
	if get_signed_direction() == -1: factor = 1.0 - factor
	factor = pow(factor, 5) # the higher the factor, the more explosive it is at the start
	return lerpf(speed_bounds.x, speed_bounds.y, factor) * OneButton.config.tongue_speed_factor

func change_position(pos:Vector2) -> void:
	tongue_tip.set_position(pos)
	tongue_tip_area.set_position(pos + direction * tongue_tip_area_offset.x + Vector2(0, tongue_tip_area_offset.y))
	tongue_changed.emit(to_global(start_pos), to_global(pos))

func reset_to_start() -> void:
	change_position(start_pos)
	fully_retracted.emit()

func reset_to_end() -> void:
	change_position(start_pos + direction * max_distance)
	fully_extended.emit()

func on_leaf_reposition() -> void:
	reset_to_start()
	set_state(ObgState.IDLE)

func calculate_max_distance() -> void:
	var total_map_width := OneButton.config.map_size.x
	var offset_from_edge := to_global(start_pos).x
	if offset_from_edge > 0.5*total_map_width: 
		offset_from_edge = total_map_width - offset_from_edge
	
	max_distance = total_map_width - 2*absf(offset_from_edge)
	
	if OneButton.config.all_players_have_same_desires and OneButton.input.count() > 1:
		max_distance *= 0.5

func get_tip_area_position() -> Vector2:
	return tongue_tip_area.get_position()

func get_tip_position() -> Vector2:
	return tongue_tip.get_position()

func move(dt:float) -> void:
	if not is_moving(): return
	
	calculate_max_distance()
	
	var dir := get_signed_direction()
	var new_pos := tongue_tip.get_position() + get_speed() * dir * direction * dt
	change_position(new_pos)

	var at_end := get_tongue_length() >= max_distance
	if at_end:
		if gets_stuck_at_max_extension: get_stuck()
		else: set_state(ObgState.RETRACTING)
		reset_to_end()
		return
	
	# if dot prod < 0, the tongue is "behind" starting position now
	var back_at_start := (new_pos - start_pos).normalized().dot(direction) < 0
	if back_at_start:
		set_state(ObgState.IDLE)
		reset_to_start()
		return

func _on_body_entered(body:Node) -> void:
	if state != ObgState.EXTENDING: return
	if not (body is Collectible): return
	if not can_stick_to_collectibles: return
	# if this is something we want to collect, then no, we can't get stuck to it
	# that just ends up being annoying
	if module_collect.get_collection_result(body): return
	get_stuck(body)

func _on_area_entered(area:Area2D) -> void:
	if state != ObgState.EXTENDING: return
	if not (area.get_parent() is ModuleTongue): return
	if not can_stick_to_other_tongues: return
	get_stuck()

func _input(ev:InputEvent) -> void:
	if not debug: return
	if not OS.is_debug_build(): return
	
	if ev.is_action_released("ui_accept"):
		toggle()
	if ev.is_action_released("ui_cancel"):
		get_unstuck()

func _on_input_quick_pressed() -> void:
	toggle()

func _on_input_hold_finished() -> void:
	get_unstuck()

func get_stuck(body:Collectible = null) -> void:
	if state == ObgState.STUCK: return
	
	object_stuck_to = body
	if object_stuck_to: body.freeze(self)
	ObgTweenManager.give_feedback(self, get_tip_area_position(), tr("FB_STUCK"))
	set_state(ObgState.STUCK)

func get_unstuck() -> void:
	if state != ObgState.STUCK: return
	if object_stuck_to:
		object_stuck_to.unfreeze()
		object_stuck_to = null
	set_state(ObgState.RETRACTING)
	ObgTweenManager.give_feedback(self, get_tip_area_position(), tr("FB_UNSTUCK"))

func set_state(s:ObgState) -> void:
	if state == s: return
	
	state = s
	tongue_tip_col_shape.set_deferred("disabled", (s != ObgState.EXTENDING))
	
	if is_moving():
		ObgAudioManager.play_audio_nice(audio_tongue)
	if state == ObgState.STUCK:
		ObgAudioManager.play_audio_nice(audio_stuck)

	state_changed.emit(s)

func toggle() -> void:
	var new_state := state
	
	if state == ObgState.IDLE:
		new_state = ObgState.EXTENDING
	if state == ObgState.EXTENDING:
		new_state = ObgState.RETRACTING
	if state == ObgState.RETRACTING and OneButton.config.tongue_allow_extend_while_retracting:
		new_state = ObgState.EXTENDING
	
	set_state(new_state)
