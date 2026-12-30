class_name ObgInputManager extends Node

enum ButtonRemovalType
{
	HOLD, # hold the button for X seconds
	HOLD_COND, # hold the button while in "pause_mode"
	NONE, # can't log out
}

var keyboard_buttons := []
const mouse_buttons := [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]
const gamepad_buttons := [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]

var buttons : Array[ObgInputButton] = []
var buttons_available_all : Array[ObgInputButton] = []
var buttons_available : Dictionary = {} # InputType, Array[InputButton]
var buttons_used : Array[ObgInputButton] = []

var pause_mode := false

# set to true during gameplay, false to prevent changes during menus and stuff -> see set_active()
var open_to_input := false 

signal button_added(btn:ObgInputButton)
signal button_removed(btn:ObgInputButton)
signal buttons_changed()
## A mouse button pressed or released in the game area. Clicks on UI never get here.
signal mouse_input(ev:InputEventMouseButton)

var _mouse_in_game := {} # button index => its press was in the game area

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # input management should not be locked when paused
	
	add_shared_buttons() # the keys in every game for pause/unpause/navigation
	generate_all_buttons() # fills the input map with everything
	refresh_button_selection() # only makes available what is possible/selected => preferably called on every reload/restart of the game
	Input.joy_connection_changed.connect(_on_gamepad_change)
	
	# @TODO: AAAARGH this doesn't actually work, need to do this manually
	ProjectSettings.set_setting("input_devices/pointing/emulate_touch_from_mouse", true)
	ProjectSettings.set_setting("input_devices/pointing/emulate_mouse_from_touch", true)

func set_active(val:bool) -> void:
	open_to_input = val

func set_paused(p:bool) -> void:
	pause_mode = p

# there are 2 shared buttons: the typical "go forward / go backward" combo
func add_shared_buttons() -> void:
	# "backward" is used to bring up pause menu and quit/return to menu 
	var ev_back_keyboard := InputEventKey.new()
	ev_back_keyboard.keycode = KEY_ESCAPE
	
	var ev_back_gamepad := InputEventJoypadButton.new()
	ev_back_gamepad.button_index = JOY_BUTTON_BACK
	ev_back_gamepad.device = 0
	
	var ev_back_gamepad_alt := InputEventJoypadButton.new()
	ev_back_gamepad_alt.button_index = JOY_BUTTON_START
	ev_back_gamepad_alt.device = 0
	
	InputMap.add_action("ui_backward")
	InputMap.action_add_event("ui_backward", ev_back_keyboard)
	InputMap.action_add_event("ui_backward", ev_back_gamepad)
	InputMap.action_add_event("ui_backward", ev_back_gamepad_alt)
	
	# "forward" is used to replay round or continue after pause
	var ev_keyboard := InputEventKey.new()
	ev_keyboard.keycode = KEY_SPACE
	
	var ev_gamepad := InputEventJoypadButton.new()
	ev_gamepad.button_index = JOY_BUTTON_START
	ev_gamepad.device = 0
	
	InputMap.add_action("ui_forward")
	InputMap.action_add_event("ui_forward", ev_keyboard)
	InputMap.action_add_event("ui_forward", ev_gamepad)
	
	# for some reason, Godot does not map the A controller key to ui_accept by default anymore; so add it ourselves!
	var ev_gamepad_accept := InputEventJoypadButton.new()
	ev_gamepad.button_index = JOY_BUTTON_A
	ev_gamepad.device = 0
	
	InputMap.action_add_event("ui_accept", ev_gamepad_accept)

func generate_all_buttons() -> void:
	# KEYBOARD
	var alphabet = "abcdefghijklmnopqrstuvwxyz0123456789".split("")
	for letter in alphabet:
		keyboard_buttons.append(OS.find_keycode_from_string(letter))
	
	for button_string in keyboard_buttons:
		var btn := ObgInputButton.new(ObgInputButton.InputType.KEYBOARD, button_string)
		register_button(btn)
	
	# MOUSE
	for mouse_button in mouse_buttons:
		var btn := ObgInputButton.new(ObgInputButton.InputType.MOUSE, mouse_button)
		register_button(btn)
	
	# GAMEPADS
	for i in range(OneButton.config_system.input_max_gamepads):
		for gamepad_button in gamepad_buttons:
			var btn := ObgInputButton.new(ObgInputButton.InputType.GAMEPAD, gamepad_button, i)
			register_button(btn)
	
	# TOUCH
	for i in range(OneButton.config_system.input_max_touch):
		var btn := ObgInputButton.new(ObgInputButton.InputType.TOUCH, 0, i)
		register_button(btn)

func register_button(btn:ObgInputButton) -> void:
	btn.add_to_input_map()
	buttons.append(btn)

# @NOTE: There's basically never a reason to turn shuffle off. It only lead to bugs/confusion in the past. Take this argument away?
func refresh_button_selection(shuffle = true) -> void:
	buttons_available = {}
	
	var types_allowed = []
	if OneButton.config_system.input_allow_keyboard:
		types_allowed.append(ObgInputButton.InputType.KEYBOARD)
	if OneButton.config_system.input_allow_mouse:
		types_allowed.append(ObgInputButton.InputType.MOUSE)
	if OneButton.config_system.input_allow_gamepad: 
		types_allowed.append(ObgInputButton.InputType.GAMEPAD)
	if OneButton.config_system.input_allow_touch: 
		types_allowed.append(ObgInputButton.InputType.TOUCH)
	
	# filter out those that aren't allowed (no matter what settings say)
	# -> gamepads not even connected
	# -> don't even have a touch screen
	var num_connected_gamepads := Input.get_connected_joypads().size()
	var has_touch_capability := DisplayServer.is_touchscreen_available()
	for btn in buttons:
		var tp := btn.type
		if not types_allowed.has(tp): continue
		
		var unconnected_gamepad := btn.type == ObgInputButton.InputType.GAMEPAD and btn.device >= num_connected_gamepads
		if unconnected_gamepad: continue
		
		var is_gamepad_accept_button := (btn.type == ObgInputButton.InputType.GAMEPAD and btn.device == 0 and btn.key == JOY_BUTTON_A)
		var gamepad_accept_bad : bool = is_gamepad_accept_button and (not OneButton.config_system.input_allow_gamepad_accept_button)
		if gamepad_accept_bad: continue
		
		var touch_impossible := btn.type == ObgInputButton.InputType.TOUCH and not has_touch_capability
		if touch_impossible: continue
		
		var left_mouse_bad : bool = btn.type == ObgInputButton.InputType.MOUSE and btn.key == MOUSE_BUTTON_LEFT and (not OneButton.config_system.input_allow_left_mouse_button)
		if left_mouse_bad: continue
		
		if not (btn.type in buttons_available): buttons_available[tp] = []
		buttons_available[tp].append(btn)
	
	# randomize the order of them
	if shuffle:
		for type in buttons_available:
			buttons_available[type].shuffle()
	
	# save a flat list with ALL of them that never changes
	# (for checking button validity, used or not)
	buttons_available_all = []
	for key in buttons_available:
		for elem in buttons_available[key]:
			buttons_available_all.append(elem)
	
	# finally, forget whatever state we had before and open them all to be used
	for btn in buttons_available_all:
		btn.unlock()
	
	_on_buttons_changed()

func _on_buttons_changed() -> void:
	await get_tree().process_frame
	buttons_changed.emit()

func _on_gamepad_change(_device:int, _connected:bool) -> void:
	refresh_button_selection()

func get_removal_time() -> float:
	return OneButton.config_system.input_logout_hold_duration

func get_button_by_key(key:String) -> ObgInputButton:
	for button in buttons:
		if button.get_input_map_key() == key: return button
	return null

func get_next_button(tp:ObgInputButton.InputType) -> ObgInputButton:
	if not (tp in buttons_available): return null
	if is_full(): return null
	var options = buttons_available[tp]
	if options.size() <= 0: return null
	return options.front()

func grab_next_button(tp:ObgInputButton.InputType) -> ObgInputButton:
	var btn := get_next_button(tp)
	if not btn: return null
	grab_button(btn)
	return btn

func is_button_grabbable(btn:ObgInputButton) -> bool:
	return buttons_available[btn.type].has(btn)

func grab_button(btn:ObgInputButton) -> void:
	var btn_already_given_out := not is_button_grabbable(btn)
	if btn_already_given_out: return
	
	buttons_available[btn.type].erase(btn)
	buttons_used.append(btn)
	_on_buttons_changed()

func give_back_button(btn:ObgInputButton) -> void:
	var btn_already_given_back := is_button_grabbable(btn)
	if btn_already_given_back: return
	
	btn.lock()
	buttons_used.erase(btn)
	buttons_available[btn.type].append(btn)
	_on_buttons_changed()

## It sends a signal, the PlayerSpawner responds by making the node + officially grabbing the button
func request_login(btn:ObgInputButton) -> void:
	button_added.emit(btn)

## Same thing, it asks the PlayerSpawner to actually remove it if needed
func request_button_removal(btn:ObgInputButton) -> void:
	button_removed.emit(btn)

func get_all_input_types() -> Array:
	return ObgInputButton.InputType.values()

func clear() -> void:
	buttons_used = []
	refresh_button_selection()

func _unhandled_input(ev:InputEvent) -> void:
	if ev is InputEventMouseButton: return # see _input
	check_new_login(ev)

## Mouse buttons are read before the UI is, so a full-screen background can't swallow them,
## and a click on a UI control is told apart from a click in the game.
func _input(ev:InputEvent) -> void:
	if not ev is InputEventMouseButton: return
	if ev.device == InputEvent.DEVICE_ID_EMULATION: return # a touch, which has its own buttons
	if ev.pressed:
		if is_over_ui(ev.position): return
		_mouse_in_game[ev.button_index] = true
	elif not _mouse_in_game.erase(ev.button_index):
		return
	check_new_login(ev)
	mouse_input.emit(ev)

func is_over_ui(pos:Vector2) -> bool:
	for control : Control in get_tree().root.find_children("*", "Control", true, false):
		if control.mouse_filter == Control.MOUSE_FILTER_IGNORE or not control.is_visible_in_tree(): continue
		var usable := control is BaseButton or control is Slider or control is ScrollBar or control is SpinBox \
			or control is LineEdit or control is TextEdit or control is ItemList or control is Tree or control is TabBar \
			or control.focus_mode == Control.FOCUS_ALL
		if usable and Rect2(Vector2.ZERO, control.size).has_point(control.get_global_transform_with_canvas().affine_inverse() * pos):
			return true
	return false

func check_new_login(ev:InputEvent) -> void:
	if not open_to_input: return
	if not OneButton.config_system.input_login_while_playing and not pause_mode: return
	
	# check for logging in
	var login_on_release : bool = OneButton.config_system.input_check_login_on_released
	for type in get_all_input_types():
		var next_button := get_next_button(type)
		if not next_button: continue
		if type == ObgInputButton.InputType.TOUCH: continue
		
		var relevant_key := next_button.get_input_map_key()
		var should_trigger := ev.is_action_released(relevant_key) if login_on_release else ev.is_action_pressed(relevant_key)
		if not should_trigger: continue
		
		# we protect buttons after logging out to prevent instantly logging in with the same button again
		# such that NEXT TIME you press it, we DO continue and log you in
		if login_on_release and next_button.is_locked():
			next_button.unlock()
			continue
		
		request_login(next_button)

func is_full() -> bool:
	return count() >= OneButton.config_system.input_max_players

func has_enough_players() -> bool:
	return count() >= OneButton.config_system.input_min_players_bound

func count() -> int:
	return buttons_used.size()

func can_remove_button_by_hold(_button:ObgInputButton, _time_held:float) -> bool:
	if not open_to_input: return false
	if not OneButton.config_system.input_logout_while_playing and not pause_mode: return false
	if is_removal_type(ButtonRemovalType.HOLD): return true
	if is_removal_type(ButtonRemovalType.HOLD_COND): return pause_mode
	return false

func is_button_possible(btn:ObgInputButton) -> bool:
	if not btn: return true # the player was not activated yet, so don't replace their button as there's nothing to replace
	return buttons_available_all.has(btn)

func get_next_button_any() -> ObgInputButton:
	return buttons_available_all.front()

func get_player_index(btn:ObgInputButton) -> int:
	return buttons_used.find(btn)

func is_removal_type(tp:ButtonRemovalType) -> bool:
	return OneButton.config_system.input_removal_type == tp
