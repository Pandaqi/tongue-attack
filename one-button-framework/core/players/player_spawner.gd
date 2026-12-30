extends Node
class_name ObgPlayerSpawner 

@export var player_creation_node : Node
@export var player_creation_function := "_on_player_spawn_requested"

@export var player_scene : PackedScene
@export var player_data : ObgPlayerData = preload("res://one-button-framework/core/players/player_data.tres")

@export var container : Node
@export var clear_input_on_reload := false

signal player_add_requested(btn:ObgInputButton)
signal player_remove_requested(btn:ObgInputButton)

func _enter_tree() -> void:
	player_data.reset(OneButton.config_system.player_colors)

func _ready() -> void:
	# signals
	OneButton.input.button_added.connect(_on_button_added)
	OneButton.input.button_removed.connect(_on_button_removed)
	OneButton.input.buttons_changed.connect(_on_buttons_changed)
	
	# init calls
	if clear_input_on_reload: OneButton.input.clear()
	var btns_already_in_play = OneButton.input.buttons_used.duplicate()
	for btn in btns_already_in_play:
		place_player(btn)
	
	# @NOTE: delay because if we call now, other objects' _ready() might not have triggered yet
	await get_tree().process_frame
	player_data.setup_finished.emit()
	OneButton.input.buttons_changed.emit()

func _on_button_added(btn:ObgInputButton) -> void:
	place_player(btn)

func _on_button_removed(btn:ObgInputButton) -> void:
	remove_player(btn)

func place_player(btn:ObgInputButton) -> void:
	player_add_requested.emit(btn)
	
	var p : ObgPlayerSystem
	
	if player_scene:
		p = player_scene.instantiate()
		(container if container else self as Node).add_child(p)
	
	if player_creation_node:
		p = player_creation_node.call(player_creation_function, btn)
	
	if not p:
		print("[PlayerSpawner] Error: No valid player object created.")
		return
	
	player_data.add_player(p)
	p.module_input.activate(btn)
	
	if p.has_node("ModuleStatus"):
		p.get_node("ModuleStatus").revive()
	
	p.revived.emit(p)

func remove_player(btn:ObgInputButton) -> void:
	get_viewport().set_input_as_handled()
	player_remove_requested.emit(btn)
	
	var connected_player := get_player_with_button(btn)
	if not connected_player: return
	
	connected_player.module_input.deactivate()
	player_data.remove_player(connected_player)
	
	if connected_player.has_node("ModuleStatus"):
		connected_player.get_node("ModuleStatus").die()
		return
	
	connected_player.killed.emit()
	connected_player.queue_free()

func get_player_with_button(btn:ObgInputButton) -> ObgPlayerSystem:
	for p in player_data.players:
		if p.module_input.button == btn:
			return p
	return null

func _on_buttons_changed() -> void:
	for p in player_data.players:
		var btn : ObgInputButton = p.module_input.button
		if OneButton.input.is_button_possible(btn): continue
		var new_btn : ObgInputButton = OneButton.input.get_next_button_any()
		if not new_btn: continue
		p.module_input.activate(btn)
