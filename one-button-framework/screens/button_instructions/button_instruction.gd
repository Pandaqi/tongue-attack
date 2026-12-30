extends Control
class_name ObgButtonInstruction 

enum Type
{
	LOGIN,
	LOGOUT
}

@export var button_visualizer : ObgButtonVisualizer
@export var button_container : ObgButtonVisualizerContainer
@export var label : Label
@export var state_data : ObgStateData

var button : ObgInputButton

func _ready() -> void:
	gui_input.connect(_on_input_event)
	button_container.gui_input.connect(_on_input_event)
	
	if not OneButton.config_system.button_instructions_panel:
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())

func activate(btn: ObgInputButton, tp:Type) -> void:
	set_type(tp)
	set_button(btn)
	refresh_size()

func refresh_size() -> void:
	var icon_size : float = OneButton.config_system.button_instructions_icon_size
	button_container.refresh_size(Vector2.ONE * icon_size)
	label.custom_minimum_size.y = icon_size
	label.custom_minimum_size.x = OneButton.config_system.button_instruction_width
	label.add_theme_font_size_override("font_size", OneButton.config_system.button_instructions_font_size)
	
	

func set_type(tp:Type) -> void:
	if tp == Type.LOGIN:
		label.set_text("BUTTON_NEW_PLAYER")
	
	if tp == Type.LOGOUT:
		label.set_text(get_logout_text())

func get_logout_text() -> String:
	if OneButton.input.is_removal_type(OneButton.input.ButtonRemovalType.NONE):
		return "BUTTON_LOGOUT_RELOAD"
	if OneButton.input.is_removal_type(OneButton.input.ButtonRemovalType.HOLD_COND):
		return "BUTTON_LOGOUT_MODE"
	
	var time : int = ceil(OneButton.input.get_removal_time())
	return "{tr_1} ({time}s)".format({ tr_1 = tr("BUTTON_LOGOUT"), time = time })

func set_button(btn:ObgInputButton) -> void:
	if not btn: 
		button_container.vis.set_button_pause()
		return
	
	button = btn
	button_container.vis.set_button(btn)

func _on_input_event(ev:InputEvent) -> void:
	var is_click := ev is InputEventScreenTouch
	if not is_click: return
	if ev.pressed: return # only trigger on RELEASE
	
	# the logout screen has no button; let it bring up the pause menu
	if not button: 
		state_data.request_paused_state.emit(true)
		return
	
	var clicks_allowed : bool = OneButton.config_system.allow_login_by_clicking_instruction
	if not clicks_allowed and (not button.is_touch()):
		return
	
	OneButton.input.request_login(button)
