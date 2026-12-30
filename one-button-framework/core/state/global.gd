extends Node

var config : ConfigData
var config_system : ObgConfigSystemData

var input : ObgInputManager
var audio : ObgAudioManager
var theme : ObgThemeManager
var tween : ObgTweenManager
var state : ObgStateManager

enum GameLoopState
{
	LOADING,
	MENU,
	GAME,
	GAMEOVER
}

var num_plays := 0
var num_reloads := 0
var game_loop_state := GameLoopState.LOADING

@warning_ignore("unused_signal")
signal pause_mode_change()

const GAME := "res://game.tres"

func _init() -> void:
	var game := load(GAME) as ObgGameConfig
	config = game.config
	config_system = game.config_system

func _enter_tree():
	audio = ObgAudioManager.new()
	add_child(audio)
	
	state = ObgStateManager.new()
	add_child(state)
	
	theme = ObgThemeManager.new()
	add_child(theme)
	
	input = ObgInputManager.new()
	add_child(input)

	tween = ObgTweenManager.new()
	add_child(tween)

func _ready() -> void:
	set_state(GameLoopState.MENU)

func get_game_scene() -> String:
	var game_scene : String = "res://" + OneButton.config_system.game_id + "/main.tscn"
	if OneButton.config_system.game_scene:
		game_scene = "res://" + OneButton.config_system.game_scene
	return game_scene

func set_state(gls:GameLoopState) -> void:
	game_loop_state = gls

func goto_menu() -> void:
	num_reloads = 0
	set_state(GameLoopState.MENU)
	get_tree().change_scene_to_file("res://one-button-framework/screens/menu/menu.tscn")

func reload_game() -> void:
	num_reloads += 1
	set_state(GameLoopState.GAME)
	get_tree().reload_current_scene()

func goto_game() -> void:
	num_plays += 1
	set_state(GameLoopState.GAME)
	get_tree().change_scene_to_file(get_game_scene())

func goto_game_over() -> void:
	set_state(GameLoopState.GAMEOVER)
	get_tree().change_scene_to_file("res://one-button-framework/screens/game_over/game_over.tscn")
