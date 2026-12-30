extends Control
class_name ObgGameOverMenu

@export var sub_container : VBoxContainer
@export var label_header : Label
@export var label_explanation : Label
@export var forward_btn : Button
@export var anim_player : AnimationPlayer
@export var overlay : Control
@export var game_over_data : ObgGameOverData
@export var texture_emoji : TextureRect

@export var audio_player : AudioStreamPlayer

func _ready():
	overlay.modulate.a = OneButton.config_system.ui_overlay_alpha
	process_mode = Node.PROCESS_MODE_ALWAYS
	sub_container.custom_minimum_size.x = OneButton.config_system.pause_menu_width
	set_visible(false)

func activate(data:ObgGameOverData = null):
	if not data: data = game_over_data
	set_visible(true)
	
	audio_player.stream = OneButton.config_system.audio_game_win if data.we_won else OneButton.config_system.audio_game_loss
	audio_player.play()
	
	texture_emoji.texture = OneButton.config_system.emoji_good if data.we_won else OneButton.config_system.emoji_bad
	if data.has_specific_winning_player():
		texture_emoji.hide()
	
	label_header.add_theme_font_override("font", OneButton.theme.get_font(ObgThemeManager.FontType.HEADING))
	
	if data:
		label_header.text = data.get_header()
		label_explanation.text = data.get_message()

	anim_player.play("go_fade")
	
	await anim_player.animation_finished
	
	get_tree().paused = true
	forward_btn.grab_focus()

func _on_backward_pressed() -> void:
	get_tree().paused = false
	OneButton.goto_menu()

func _on_forward_pressed() -> void:
	get_tree().paused = false
	OneButton.reload_game()
